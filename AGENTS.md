# Dal development guide

Dal is a version control system written in İyi, with its own repository format, a command line client and a web host.

## Layout

* `engine/`: core repository library (objects, packs, journal, refs, worktree, diff, merge, wire protocol and remote sync)
* `cmd/dal.iyi`: command line client
* `version.iyi`: release version string
* `tests/`: unit and CLI test suites (`*_test.iyi`)
* `web/`: web host application built with kurt, using its own `web/iyi.mod`
* `docs/`: format specification, command reference, protocol, concepts and architecture
* `benchmarks/`: benchmark script (`benchmarks/run.py`)
* `scripts/`: compiler bootstrap and release packaging scripts
* `changelogs/`: release notes per version

## Commands

Use the compiler pinned in `scripts/bootstrap.sh` (İyi 0.22.0).

```sh
make build
make release
make test
make fmt
make check
```

Direct compiler equivalents:

```sh
iyi build cmd/dal.iyi -o dal
iyi build --release cmd/dal.iyi -o dal
iyi test tests
iyi fmt engine cmd tests version.iyi
iyi fmt --check engine cmd tests version.iyi
```

## İyi notes for this codebase

* Expected failures return `T | DalError`. Inside a function returning `DalError`, propagate errors with postfix `!`. Reserve `or_panic` for tests.
* Modules that use raw pointers or C interop (`engine/bytes.iyi`, `engine/delta.iyi`, `engine/digest.iyi`, `engine/disk.iyi`, `engine/squeeze.iyi`) require a module level `@[Unsafe("...")]` annotation. Bounds check every length, offset and distance before touching raw pointers.
* Binary and format code works in bytes (`bytesize`, `byte_at`, `byte_index`, byte slices), never character indices.
* `File.expand_path` without a base directory trusts `PWD`, which can be stale when a caller starts `dal` in another directory. Always pass `Dir.current`.
* Closures passed to `map_parallel` must only capture shareable values and must not mutate shared state.
* Use explicit integer suffixes (`_i64`, `_u8`, `_u32`, `_u64`) and wrapping operators (`&*`, `&+`, `unsafe_shr`) where fixed widths or overflow semantics matter.

## Rules for changes

* Any change to the repository format must update `docs/format.md` and bump the format version (`dal 1` in `engine/repository.iyi` and `engine/wire.iyi`).
* Check hostile input before use. Validate folder entry names with `safe_name?` and `safe_path?`, validate ref names with `valid_ref?`, check parent directories for symlinks before writing to the working tree, enforce object and block size limits before allocating or expanding, verify pack checksums and object ids before moving refs, and never follow HTTP redirects that could forward bearer tokens.
* Do not add a new dependency without a clear reason. The engine and CLI depend only on the İyi standard library.
* Keep `version.iyi`, `CHANGELOG.md` and `changelogs/VERSION.md` in sync for releases.

## Commits

Write a single imperative sentence case title with no prefix, no body and no trailing period.

Example: `Add the object layer`
