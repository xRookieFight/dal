# Commands

Every command is shown with examples and output recorded from `dal 0.1.0`.

## Revisions, paths and environment

Commands that take a `REV` accept:

* `@` or `HEAD` for the current commit
* A branch, tag or remote tracking name such as `main`, `v0.1.0` or `origin/main`
* A full or abbreviated commit id (at least 4 lowercase hex characters)
* Parent steps after any revision: `~N` follows the first parent `N` times (`~` means `~1`), and `^N` picks the `N`th parent (`^` means `^1`)

Relevant environment variables:

* `DAL_NAME` and `DAL_EMAIL`: override `user.name` and `user.email`
* `DAL_EDITOR` or `EDITOR`: editor used by `dal commit` when `-m` is omitted
* `XDG_CONFIG_HOME`: base directory for user config (`$XDG_CONFIG_HOME/dal/config`, defaults to `~/.config/dal/config`)
* `NO_COLOR`: disable ANSI colors when set

## Help and version

### `dal help`

Prints the command summary. Also available as `dal --help` and `dal -h`.

### `dal version`

Prints the installed version. Also available as `dal --version`.

```sh
$ dal version
dal 0.1.0
```

## Start

### `dal init [PATH] [--bare]`

Creates a new repository in `PATH` (or the current directory). Pass `--bare` to create a repository without a working tree. The initial branch comes from `init.branch` in user config, or `main`.

```sh
$ dal init app
Made a repository in /tmp/dal-doc-test/docrun/app

$ dal init remote.dal --bare
Made a repository in /tmp/dal-doc-test/docrun/remote.dal
```

### `dal clone URL [PATH] [--full]`

Clones an HTTP, HTTPS or local repository into `PATH` (defaults to the last path segment of `URL`). By default, older file contents stay on the remote and are fetched on demand. Pass `--full` to download all file contents upfront.

```sh
$ dal clone /tmp/dal-doc-test/docrun/remote.dal app-copy
Cloned into app-copy, on main
```

## Work

### `dal status`

Shows the checked out branch (or commit when detached), any pending merge conflicts, and added, modified, renamed or deleted files since the last commit.

```sh
$ dal status
On main
  added    README.txt
  added    app.txt
```

### `dal diff [REV [REV]] [-- PATH]`

Shows line by line changes.

* With no revisions, compares the current commit against the working tree.
* With one revision, compares that revision against the working tree.
* With two revisions, compares the first revision against the second.
* Pass `-- PATH...` to restrict output to specific files or folders.

```sh
$ dal diff
diff README.txt README.txt
--- none
+++ README.txt
@@ -0,0 +1,1 @@
+Dal example
diff app.txt app.txt
--- none
+++ app.txt
@@ -0,0 +1,2 @@
+line 1
+line 2
```

```sh
$ dal diff -- app.txt
diff app.txt app.txt
--- app.txt
+++ app.txt
@@ -1,2 +1,2 @@
 line 1
-line 2
+line 2 edited
```

```sh
$ dal diff @~1 @
diff app.txt app.txt
--- app.txt
+++ app.txt
@@ -1,2 +1,2 @@
 line 1
-line 2
+line 2 edited
```

### `dal commit -m TEXT [PATH...]`

Records the working tree (or only the listed paths) as a new commit. If `-m` is omitted outside a merge, `dal` opens `DAL_EDITOR` or `EDITOR`. During a resolved merge, `-m` is optional and defaults to the merge message.

```sh
$ dal commit -m "Add readme" README.txt
99196bd188  Add readme
```

### `dal amend [-m TEXT] [PATH...]`

Replaces the last commit with the current working tree (or listed paths). The commit gets a new object id while keeping its change id and original author. If `-m` is omitted, the existing commit message is reused.

```sh
$ dal amend -m "Initial files"
5f410befb4  Initial files
```

### `dal restore [--from REV] PATH...`

Restores the given files or folders to their contents in `REV` (defaults to `@`). Use `.` to restore the whole working tree. Before overwriting uncommitted edits, `dal` snapshots them under `saves/last` so `dal undo` can recover them.

```sh
$ dal restore app.txt
Restored 1 file
```

### `dal undo`

Reverses the newest operation in `.dal/operations` that has not already been undone. Undoing a commit keeps its file changes in the working tree. Undoing a `restore` or `merge --abort` brings back the discarded edits.

```sh
$ dal undo
Took back: restore
```

## History

### `dal log [REV] [-n COUNT]`

Lists commits reachable from `REV` (defaults to `@`), newest first. Shows up to 20 commits unless `-n` is given.

```sh
$ dal log -n 2
8d58ceb5bd  change be4eac4e  main
Ada <ada@example.com>, 2026-12-24 23:45 +0300
    Edit app.txt

5f410befb4  change 03fb146f
Ada <ada@example.com>, 2026-12-24 23:45 +0300
    Initial files
```

### `dal show [REV]`

Shows one commit's metadata, full message and diff against its first parent. Defaults to `@`.

```sh
$ dal show @
8d58ceb5bd  change be4eac4e  main
Ada <ada@example.com>, 2026-12-24 23:45 +0300
    Edit app.txt

diff app.txt app.txt
--- app.txt
+++ app.txt
@@ -1,2 +1,2 @@
 line 1
-line 2
+line 2 edited
```

### `dal operations`

Lists every recorded ref operation in the repository, newest first.

```sh
$ dal operations
2026-12-24 23:45  commit Edit app.txt
2026-12-24 23:45  undo restore
2026-12-24 23:45  restore
2026-12-24 23:45  amend Initial files
2026-12-24 23:45  commit Add readme
```

## Branches

### `dal branch [NAME [REV]]` and `dal branch --delete NAME`

Lists branches, creates `NAME` at `REV` (defaults to `@`), or deletes `NAME`. Deleting the currently checked out branch is refused.

```sh
$ dal branch feature
feature is at 8d58ceb5bd

$ dal branch
  feature                  8d58ceb5bd  Edit app.txt
* main                     8d58ceb5bd  Edit app.txt

$ dal branch --delete note
Deleted note, it was 3e042125f7
```

### `dal switch NAME [--new]`

Switches to an existing local branch, creates a local branch from `remotes/origin/NAME` if one exists, or checks out a commit directly (detached). Pass `--new` to create a new branch at the current commit and switch to it. Unrelated local changes are kept; conflicting ones stop the switch.

```sh
$ dal switch feature
On feature

$ dal switch --new draft
On draft
```

Checking out a commit directly leaves no branch checked out:

```sh
$ dal switch 3d3acd204c
No branch is checked out, commits here belong to none
```

### `dal merge REV` and `dal merge --abort`

Merges `REV` into the current branch. Fast-forwards when possible, creates a merge commit when clean, or writes conflict markers and exits with status 1 when files conflict. After resolving conflicts, run `dal commit`. Run `dal merge --abort` to discard the merge and restore the working tree (saved for `dal undo`).

```sh
$ dal merge draft
These files have conflicts:
  app.txt
Resolve them and run dal commit, or go back with dal merge --abort

$ dal merge --abort
The merge is gone

$ dal merge feature
Now at 1269844dbd
```

### `dal pick REV`

Applies the changes of one non-merge commit on top of the current branch as a new commit, preserving the original author, message and change id. Requires a clean working tree.

```sh
$ dal pick note
Now at 7bf49ad274
```

### `dal revert REV`

Applies the inverse of one non-merge commit on top of the current branch and commits it. Requires a clean working tree.

```sh
$ dal revert @
Now at b4b93367ab
```

### `dal tag [NAME [REV]]` and `dal tag --delete NAME`

Lists tags, creates tag `NAME` at `REV` (defaults to `@`), or deletes tag `NAME`.

```sh
$ dal tag v0.1.0
v0.1.0 is at b4b93367ab

$ dal tag
  v0.1.0                   b4b93367ab  Revert "Add note"

$ dal tag --delete v0.1.0
Deleted v0.1.0, it was b4b93367ab
```

## Share

### `dal remote [NAME URL]`

Lists configured remotes, or sets `remote.NAME` to `URL` (local paths are expanded to absolute paths).

```sh
$ dal remote origin /tmp/dal-doc-test/docrun/remote.dal

$ dal remote
origin  /tmp/dal-doc-test/docrun/remote.dal
```

### `dal fetch [REMOTE]`

Downloads new commits, remote tracking branches and tags from `REMOTE` (defaults to `origin`), pruning remote tracking branches deleted on the server.

```sh
$ dal fetch
b4b93367ab to d4d6704e6f  origin/main
```

### `dal pull [REMOTE]`

Runs `fetch` for `REMOTE` (defaults to `origin`) and merges `REMOTE/<current-branch>` into the current branch.

```sh
$ dal pull
Now at d4d6704e6f
```

### `dal push [REMOTE] [REF...] [--force] [--delete]`

Pushes branches or tags to `REMOTE` (defaults to `origin`). When no `REF` is given, pushes the current branch. Note that a single positional argument is always treated as the remote name, so specify both remote and ref when naming a ref (for example `dal push origin main`).

Pass `--force` to allow non-fast-forward branch updates, or `--delete` to remove refs on the remote.

```sh
$ dal push origin main
new to b4b93367ab  main

$ dal push origin feature --delete
ac5f65dd74 to gone  feature
```

### `dal review [BRANCH]`

Sends commits on `@` that are not yet on `BRANCH` (defaults to the `origin` remote's `head` branch) to `origin` over `POST /dal/review`. Requires an HTTP or HTTPS remote named `origin`. Amend your commits and run `dal review` again to submit a new version of the same change.

```sh
$ dal review
Review #1 updated: http://127.0.0.1/reviews/1
```

### `dal login URL`

Prompts without echo for an access token and saves it as `token.<host>` in the user config file (`0600` permissions). `URL` must include a scheme such as `https://`.

```sh
$ dal login https://dal.example.com
Access token:
Saved the token for dal.example.com
```

## Care

### `dal config [--user] [KEY [VALUE]]`

Reads or writes repository config (`.dal/config`) or, with `--user`, the user config file (`$XDG_CONFIG_HOME/dal/config`).

* With no arguments, lists all settings (`token.*` values are masked as `(hidden)`).
* With `KEY`, prints the value of `KEY`.
* With `KEY VALUE`, writes the setting.

```sh
$ dal config --user user.name Ada
$ dal config --user user.email ada@example.com
$ dal config --user
user.name = Ada
user.email = ada@example.com
```

### `dal check`

Reads every locally present object reachable from refs and `.dal/operations` and verifies its SHA-256 id against its contents.

```sh
$ dal check
36 objects are fine
```

### `dal gc`

Waits for an exclusive `busy` lock on the repository, drops unreachable objects, and packs all living objects into a single pack file.

```sh
$ dal gc
Packed 36 objects
```

See [Concepts](concepts.md), [Protocol](protocol.md) and [Repository format](format.md) for background on how these commands work.
