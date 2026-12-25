# Architecture

Dal is split into a core engine under `engine/`, a command line client in `cmd/dal.iyi`, a version module in `version.iyi` and a web host under `web/`. The engine and CLI depend only on the İyi standard library.

## Module map

### Storage and encoding

* `engine/errors.iyi`: defines `DalError`, the error type returned by every fallible engine function (`T | DalError`).
* `engine/bytes.iyi`: varints, big endian fixed width integers, hex conversion, binary detection and a bounds checked `Reader`.
* `engine/squeeze.iyi`: fast byte oriented LZ compressor (`squeeze`, `expand_squeezed`) used for journal objects.
* `engine/digest.iyi`: SHA-256 for object ids, with the SHA instructions of x86_64 processors that have them, and the XXH64 checksum of sealed files.
* `engine/delta.iyi`: block hash `DeltaIndex` and `apply_delta` for intra-block deltas in packs.
* `engine/objects.iyi`: `FILE`, `FOLDER` and `COMMIT` ids, folder entry sorting and validation (`safe_name?`, `safe_path?`), `Person` and `Commit` codecs.
* `engine/disk.iyi`: platform file sync (`fsync` / `FlushFileBuffers`), atomic `replace_file`, `append_file`, `Mapped` memory mapped reads and fast directory `Eye` (`statx` on Linux, `File.info?` elsewhere).
* `engine/pack.iyi`: `DALPACK1` pack and `DALINDX1` index creation, XXH64 sealing, parallel `scan_pack`, `tighten` block packing, cached block reads and parallel block warming.
* `engine/journal.iyi`: append only `recent` data file and 48 byte row `recent.index`, protected by `recent.lock`.
* `engine/store.iyi`: `ObjectStore` combining the journal, packs, in-memory commit cache, batched writes (`batch`), block reuse when repacking (`copy_blocks`), on-demand partial clone source (`need`), `share` for a copy of a whole repository that uses the same pack files, and `repack`.

### Repository and metadata

* `engine/config.iyi`: `key = value` config reader and atomic writer (`0600` file permissions for user tokens).
* `engine/refs.iyi`: `RefTable`, `valid_ref?`, atomic `RefStore#update`, `.dal/operations` log and `RefStore#undo`.
* `engine/repository.iyi`: `Repository` entry point (`init`, `open`, `discover`), `busy` lock management, revision parsing (`resolve`), priority queue history walk (`log`), `merge_base`, tree diffing (`split`), incremental folder writing (`patch_folder`), `missing`, `verify`, `check`, `gc` and `tidy`.

### Working tree, diff and merge

* `engine/ignore.iyi`: `.dalignore` and `.dal/exclude` wildcard and rule matcher (`IgnoreRules`).
* `engine/diff.iyi`: Myers line diff (`compare`, `hunks`), rename pairing (`compare_files`) and parallel `diff_all` / `diff_files`.
* `engine/merge.iyi`: three way text merge (`merge_texts`), tree merge (`merge_files`, `merge_commits`) and file vs folder clash detection.
* `engine/worktree.iyi`: `Worktree` scanner with sealed stat cache (`.dal/state`), parallel hashing and writing, `status`, `commit`, `restore`, `switch`, `merge`, `abort`, `pick`, `undo` and `saves/last` snapshots.

### Remotes and CLI

* `engine/wire.iyi`: HTTP-independent server side protocol handlers (`answer_refs`, `answer_fetch`, `answer_objects`, `admit`, `answer_push`).
* `engine/remote.iyi`: HTTP and local `Remote`, bearer auth, `connect` for partial clones, `fetch`, `push`, `push_request` and `clone`.
* `cmd/dal.iyi`: argument parser, ANSI coloring (disabled when stdout is not a TTY or `NO_COLOR` is set), editor invocation and dispatch to `Repository`, `Worktree` and `remote`.

## Locking and atomicity

Dal uses advisory file locks and atomic renames so concurrent commands do not corrupt state:

* `.dal/busy`: acquired shared when a `Repository` opens. `dal gc` upgrades to an exclusive lock before repacking and deleting old packs. `tidy` tries a non-blocking exclusive lock after a command finishes and skips settling the journal if another command is active.
* `.dal/lock`: held exclusively during `RefStore#update` while validating expected old ref values, appending to `.dal/operations` and replacing `.dal/refs`.
* `.dal/recent.lock`: held exclusively during `Journal#append` while writing data to `recent` and then index rows to `recent.index`.
* `replace_file`: writes to a random sibling file, flushes, fsyncs (unless `sync: false` for the rebuildable `.dal/state` cache) and renames into place.

## Working tree state

`.dal/state` lists every file with its size, change time and id, in the order a walk finds them, along with the folder and commit they are known to match. A status walks the tree and compares it with the list row by row. When nothing differs it is done without reading a folder object.

* Times are the change time (`ctime`) where the platform has it, which a program cannot set back.
* A file touched within the current tick of the clock behind file times could change again and look the same. Its size is written as unknown, and the next command hashes it.
* A switch from a matching state reads only the folders in which the two commits differ, and rewrites only their rows of the list.

## Data flow

### Commit

1. `cmd/dal.iyi` opens `Repository`, attaches the partial clone hook (`connect`) and constructs `Worktree`.
2. `Worktree#commit` opens an `ObjectStore#batch` and calls `capture`.
3. `capture` walks the working tree in parallel level by level (`map_parallel`), hashes changed or uncached files in parallel, writes new folder objects with `patch_folder`, and writes the new commit object.
4. Exiting `batch` flushes objects to the journal (if `< 4 MiB`) or writes a pack directly (`>= 4 MiB`).
5. `RefStore#update` moves the current branch (or detached `head`) and appends a row to `.dal/operations`.
6. Before exiting, `cmd/dal.iyi` calls `repo.tidy`, which settles the journal into a pack when the journal exceeds 20,000 objects or 64 MiB.

### Clone and on-demand fetch

1. `remote.clone` queries `GET /dal/refs`, initializes the target repository, writes `remote.origin` and (unless `--full`) `partial = origin` to `.dal/config`, and calls `connect`.
2. `fetch` sends `POST /dal/fetch` with `files tip` (for partial clones) and receives a `DALPACK1` pack into `ObjectStore#receive`.
3. `Worktree#move_files` uses the blocks `receive` has already opened, opens the others in parallel, and puts files together and writes them across cores.
4. Later, when `diff`, `show`, `merge`, `switch`, `restore` or `ObjectStore#read` needs a file id not present locally, `ObjectStore#need` invokes the `source` callback, fetching all missing ids in one `POST /dal/objects` request and storing the returned pack locally.

### Push and review

1. `push_request` computes `repo.missing(tips, remote_refs)` and encodes header lines plus a `DALPACK1` pack (reusing intact packed blocks where possible via `copy_blocks`).
2. `POST /dal/push` runs `wire.admit` (pack checksum, bounds and completeness verification) followed by ancestor checks and an atomic `RefStore#update`.
3. `POST /dal/review` sends the same request format with one `update heads/<target> <base> <tip>` line to the web server.

See [Repository format](format.md), [Protocol](protocol.md) and [Concepts](concepts.md) for further details.
