# Concepts

Dal is a distributed version control system with its own repository format and workflow. Several choices depart from Git on purpose.

## No staging area

Dal has no index or staging area. `dal commit -m "..."` records every tracked and non-ignored file in the working tree as it stands on disk. To commit only part of your work, pass one or more paths at the end of `dal commit` or `dal amend`.

Files listed in `.dalignore` (at the root or in subfolders) or `.dal/exclude` (private to one repository) are skipped unless they are already tracked.

## Permanent change ids

Every commit stores two identifiers:

* Its object id, a 64 character SHA-256 hash of its kind, size and encoded payload.
* A 16 byte random change id generated when the commit is first created.

When you run `dal amend` or `dal pick`, Dal writes a new commit with a new object id and copies the original change id. History rewrites therefore stay traceable back to the same logical change.

## Undo of any operation

Every ref update appends a row to `.dal/operations` recording the timestamp, actor, description, previous and next `head`, and every ref movement.

Commands that would discard uncommitted files (`dal restore` and `dal merge --abort`) first snapshot the working tree under the hidden ref `saves/last`.

Running `dal undo` reverses the most recent operation that has not already been undone:

* Undoing a `commit` or `amend` moves the branch back while leaving the edited files in the working tree.
* Undoing a `restore` or `merge --abort` restores the files saved in `saves/last`.
* Undoing a branch switch, merge, pick, revert, branch deletion or tag change restores both the refs and the working tree.

Running `dal undo` again steps further back through the log.

## Reviews as versions of a change

Instead of opening a pull request bound to a remote branch name, `dal review [BRANCH]` packages the commits above the target branch and sends them to the server's `/dal/review` endpoint.

When reviewers ask for edits, amend your commit locally and run `dal review` again. Because the change id stays the same, the server can attach the new commits as a new version of the existing review under `reviews/`.

## Temporary copies

On the web host nobody keeps a fork. Someone without write access opens a temporary copy, pushes a branch to it and proposes that branch as a review of the original. The copy shares its packs with the original, so making one takes no time and hardly any space. It is deleted when the review lands, or 14 days after the last push.

## Journal and packed blocks

New objects do not go straight into a full pack. On commit, Dal compresses each new object with a lightweight byte compressor (`squeeze`) and appends all new objects to `.dal/recent`, followed by 48 byte rows in `.dal/recent.index`. One commit takes two file appends regardless of how many files changed.

When a batch is large (`>= 4 MiB`), when the journal grows past 20,000 objects or 64 MiB (packed automatically by `tidy`), when data is sent over the network, or when you run `dal gc`, objects are grouped into sealed `DALPACK1` files. Inside a pack, small objects are placed in Zstandard compressed blocks with intra-block deltas. Because a delta's base is always earlier in the same block, each block is self-contained and can be verified or unpacked independently across CPU cores.

See [Repository format](format.md) for byte level details.

## Partial clones on demand

By default, `dal clone URL` creates a partial clone (`partial = origin` in `.dal/config`). It asks the remote for `files tip`, downloading all commits, all folder objects and only the file contents referenced by the tip commits.

Older file contents stay on the server until a command needs them (`dal diff`, `dal show`, `dal merge`, `dal switch`, `dal restore` or `dal check`). When needed, the object store fetches all missing ids in one `POST /dal/objects` round trip and stores them locally.

Pass `--full` to `dal clone` to download every file object upfront. See [Protocol](protocol.md) for the exact wire messages and [Commands](commands.md) for CLI usage.
