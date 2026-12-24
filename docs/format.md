# Repository format

This page describes version 1 of the format. A repository keeps everything in one folder, named .dal inside a working tree. A hosted repository is the same folder without a working tree.

| Path | Content |
|---|---|
| format | The line dal 1 |
| refs | Every ref and the current branch, one table |
| operations | The log of ref changes that dal undo reads |
| config | One key = value setting per line |
| objects/ab/... | Single objects, named by their id |
| packs/ID.pack, packs/ID.index | Many objects in one file, with a lookup table |
| state | Cache of file sizes and times, safe to delete |
| merge | Present while a merge waits to be committed |
| lock | Held with an advisory file lock while refs change |

## Primitives

A varint holds seven bits per byte, lowest first, and the high bit marks that more follow. Text is a varint byte count followed by the bytes. An id is a SHA-256 digest, 32 raw bytes in files and 64 lowercase hex digits everywhere else.

## Objects

An object has a kind and a payload. Its id is the SHA-256 of the kind byte, the payload size as a varint and the payload.

| Kind | Payload |
|---|---|
| 1 file | The bytes of the file, or the target of a symbolic link |
| 2 folder | The entries, each one a type byte, the name as text and an id |
| 3 commit | Folder id, varint parent count, parent ids, 16 byte change id, author, committer, message as text |

Folder entry types are 1 for a file, 2 for an executable file, 3 for a symbolic link and 4 for a folder. Entries are sorted by the bytes of their names and names are unique. A reader refuses a folder that breaks the order or holds an unsafe name, so a repository cannot place files outside its working tree or inside .dal.

A person is a name as text, an email as text, a varint of Unix seconds and a varint of the time zone in minutes plus 1440.

The change id is random. Amending a commit gives it a new id and keeps its change id, so a review can follow a change across rewrites.

## Stored form

A stored object starts with a tag byte. The low four bits hold the kind. Bit 16 marks Zstandard compression, bit 64 marks a squeezed body, never both, and bit 32 marks a delta. Then follow the size of the uncompressed body as a varint, the stored size as a varint, the base id if the object is a delta, and the stored bytes. A single object file contains one stored object and never a delta.

A squeezed body is a list of steps. Each step starts with a byte whose high four bits count literal bytes and whose low four bits hold the copy length minus 4. A count of 15 goes on in the next bytes, which are added up until one of them is below 255. The literal bytes follow the first count, then comes the copy as a 16 bit little endian distance back into the output and the rest of its length. The last step ends after its literal bytes. New objects are squeezed because that costs little time, and dal gc picks the smaller of the two compressions.

A delta starts with the base size and the result size as varints. Each instruction is a varint whose lowest bit selects copy and whose other bits hold a length above zero. A copy is followed by a varint offset into the base. Anything else is followed by that many literal bytes.

## Packs

A pack is the eight bytes DALPACK1, a varint object count, the stored objects and the SHA-256 of everything before it. A delta may only name a base that appears earlier in the same pack, which lets a receiver check a pack in one pass.

An index is the eight bytes DALINDX1, 256 running counts by first id byte as 32 bit numbers, the sorted ids, a 64 bit offset for each id, and a SHA-256 of everything before it. Fixed width numbers are big endian.

## Refs

The refs file starts with a head line, followed by one line per ref with the id, a space and the name. The head is a ref name, or an id when no branch is checked out. Names start with heads/, tags/, remotes/, saves/ for work that dal undo can bring back, or reviews/ for the versions of a review on a server. The file is replaced as a whole, so several refs can change in one step.
