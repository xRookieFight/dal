# Repository format

This page describes version 1 of the format. A repository keeps everything in one folder, named .dal inside a working tree. A hosted repository is the same folder without a working tree.

| Path | Content |
|---|---|
| format | The line dal 1 |
| refs | Every ref and the current branch, one table |
| operations | The log of ref changes that dal undo reads |
| config | One key = value setting per line |
| recent, recent.index | The journal, where new objects are appended |
| packs/NAME.pack, packs/NAME.index | Many objects in one file, with a lookup table |
| state | Cache of file sizes, times and ids, safe to delete |
| exclude | Ignore rules that are not shared, optional |
| merge | Present while a merge waits to be committed |
| lock, recent.lock | Held with an advisory file lock while refs change or the journal grows |
| busy | Held shared by every command, and alone by dal gc |

## Primitives

A varint holds seven bits per byte, lowest first, and the high bit marks that more follow. Text is a varint byte count followed by the bytes. An id is a SHA-256 digest, 32 raw bytes in files and 64 lowercase hex digits everywhere else. Fixed width numbers are big endian. A sealed file ends in the XXH64 checksum of everything before it as a 64 bit number.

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

## Sections

Stored data comes in sections. A section is a tag byte, the size of the unpacked body as a varint, the stored size as a varint and the stored bytes.

| Tag | Section |
|---|---|
| kind | One object as it is |
| kind + 16 | One object compressed with Zstandard |
| kind + 64 | One object, squeezed |
| 128 | A block of objects, compressed with Zstandard |

A squeezed body is a list of steps. Each step starts with a byte whose high four bits count literal bytes and whose low four bits hold the copy length minus 4. A count of 15 goes on in the next bytes, which are added up until one of them is below 255. The literal bytes follow the first count, then comes the copy as a 16 bit little endian distance back into the output and the rest of its length. The last step ends after its literal bytes.

New objects are squeezed, because that costs little time. When objects are packed for good or sent to another repository they go into blocks, where many small objects are compressed as one. A block unpacks to at most 8 MiB, and the objects in it to at most 64 MiB. Objects above 4 MiB get a section of their own.

Inside a block each object is a tag byte, a varint size and that many bytes. The tag is the kind, plus 32 for a delta. A delta has another varint before its size, the distance back to where its base starts. The base is always in the same block, so a block can be checked and unpacked without anything around it.

A delta body starts with the base size and the result size as varints. Each instruction is a varint whose lowest bit selects copy and whose other bits hold a length above zero. A copy is followed by a varint offset into the base. Anything else is followed by that many literal bytes.

## Journal

New objects are appended to the file recent, each one a section with one object. The file recent.index gets a row of 48 bytes for each: the id, the offset and the size of the section, both 64 bit. The data is on the disk before the rows are written. Bytes that no row points at are left over from an interrupted write and mean nothing.

## Packs

A pack is a sealed file of the eight bytes DALPACK1, a varint section count and the sections. The same bytes are used to send objects over the network.

An index is a sealed file of the eight bytes DALINDX1, 256 running counts by first id byte as 32 bit numbers, the sorted ids and a 64 bit place for each id. The place is the offset of the section times 2^24. For an object in a block the position inside the unpacked block plus one is added to it.

## Refs

The refs file starts with a head line, followed by one line per ref with the id, a space and the name. The head is a ref name, or an id when no branch is checked out. Names start with heads/, tags/, remotes/, saves/ for work that dal undo can bring back, or reviews/ for the versions of a review on a server. The last line is the word log and how many bytes of the operations file belong to the table. Anything after that was written by a command that did not finish, and the next one cuts it off. The file is replaced as a whole, so several refs can change in one step.
