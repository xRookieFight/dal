# Dal

Dal is a version control system written in [İyi](https://github.com/iyilang/iyi). It has an engine with its own [repository format](docs/format.md), a command line client and a web host. The name is Turkish for branch.

![The front page of the web host](docs/images/home.png)

Dal is young, so keep another copy of anything you put in it.

## What is different

* There is no staging area. A commit takes the files as they are, or only the paths you name.
* `dal undo` takes back the last operation, whatever it was, and then the one before it.
* A change keeps its id when you amend it. A review follows the change from version to version.
* A clone brings all commits and folders, and loads old file contents when something needs them.
* On the web host you work in a temporary copy of a repository you cannot write to. It goes away once your work has landed.

Read more in [Concepts](docs/concepts.md).

## Install

Take the binary for your system from the [latest release](https://github.com/xRookieFight/dal/releases/latest): `dal-linux-amd64`, `dal-linux-arm64` or `dal-darwin-arm64`.

```sh
curl -fLO https://github.com/xRookieFight/dal/releases/latest/download/dal-linux-amd64
gh attestation verify dal-linux-amd64 --repo xRookieFight/dal
install -Dm755 dal-linux-amd64 ~/.local/bin/dal
```

The second line is optional and checks that the file was built by this repository.

To build it yourself you need [İyi 0.22.0](https://github.com/iyilang/iyi) and a native linker. On Linux x86_64 and Apple Silicon, the first line installs the pinned compiler.

```sh
bash scripts/bootstrap.sh "$HOME/.local"
make install
```

This puts `dal` in `~/.local/bin`. Set `PREFIX` for another place.

## Use

```sh
dal config --user user.name Ada
dal config --user user.email ada@example.com

dal init project
cd project
echo "hello" > note.txt
dal commit -m "Add a note"
dal log
dal undo
```

`dal help` lists every command, and [Commands](docs/commands.md) shows each one with its output.

## Web host

The host in [web/](web/README.md) serves repositories to the client and shows them in the browser. It has colored code and diffs, issues, reviews with versions, profiles, applause and a feed, in English and Turkish.

![A repository on the web host, in Turkish and in dark mode](docs/images/repository-tr.png)

To try it with Docker, run this in a checkout of the repository. It uses the image `ghcr.io/xrookiefight/dal`, and `--build` makes one from the source instead.

```sh
export SESSION_SECRET=$(openssl rand -hex 32)
docker compose up
```

Then open http://localhost:8080.

## Speed

The same work on 10000 files and 300 commits, on a GitHub runner with 4 threads and Git 2.56.1. Times are medians of 15 rounds, packing is measured once.

| Work | git | dal | dal is |
|---|---:|---:|---:|
| First commit of 10000 files | 918.2 ms | 373.0 ms | 2.46x |
| Status, nothing changed | 18.7 ms | 20.6 ms | 0.91x |
| Commit one changed file | 31.6 ms | 36.9 ms | 0.86x |
| Log, 300 commits | 4.3 ms | 3.4 ms | 1.27x |
| Diff across 200 commits | 67.5 ms | 53.7 ms | 1.26x |
| Switch 200 commits back and forth | 153.6 ms | 144.6 ms | 1.06x |
| Pack everything | 873.4 ms | 731.2 ms | 1.19x |
| Clone, full history | 661.9 ms | 466.3 ms | 1.42x |
| Clone, contents on demand | 772.9 ms | 449.4 ms | 1.72x |
| Size on disk when packed | 11.5 MB | 11.1 MB | 1.04x |

Git is still a little faster at a status and at a small commit. [Benchmarks](benchmarks/README.md) explains what is measured and where Dal does worse.

## Project

* [Documentation](docs/README.md)
* [Roadmap and known limits](ROADMAP.md)
* [Contributing](CONTRIBUTING.md)
* [Security](SECURITY.md)

[Apache 2.0](LICENSE)
