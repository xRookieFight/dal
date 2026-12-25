# Contributing

Start with the [issue forms](https://github.com/xRookieFight/dal/issues/new/choose) or [Discussions](https://github.com/xRookieFight/dal/discussions). Report security vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## Development

İyi 0.22.0, a native linker and Make are required. Python 3 is needed for benchmarks. On Linux x86_64 and Apple Silicon, `scripts/bootstrap.sh` installs the pinned compiler into a directory you choose.

```sh
bash scripts/bootstrap.sh "$HOME/.local"
make check
make release
```

The web host also needs Kurt 0.6.0 and SQLite. `scripts/kurt.sh` builds the pinned Kurt into the same directory.

```sh
bash scripts/kurt.sh "$HOME/.local"
cd web
kurt db:migrate
kurt test
```

## Pull requests

Create a short branch such as `feat/review` or `fix/pack-index`. Keep each commit focused with a single imperative sentence case title, no prefix, no body and no trailing period.

Add tests in `tests/` for new behavior and bug fixes. Update `docs/commands.md` when CLI behavior or options change, and update `docs/format.md` or `docs/protocol.md` for storage or network changes.

Format your code with `make fmt` and avoid unrelated reformatting. Do not add dependencies without a clear reason. Respect the [code of conduct](CODE_OF_CONDUCT.md).
