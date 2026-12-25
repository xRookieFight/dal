# Roadmap

Dal is approaching its first release (`0.1.0`). The engine, the command line client and the web host in `web/` work together and are tested as one.

## Known limits today

* One pack can be at most 2 GB.
* Whole files are held in memory during reads, writes, compression and delta work, with a 512 MiB limit per object.
* `dal gc` reads and writes the whole repository each time. New versions are not stored as deltas of objects that are already packed.
* A switch across many files is slower after `dal gc` than before it.
* No Windows testing or Windows release binaries.
* No commit or tag signing.
* No submodules.
* No SSH transport (HTTP, HTTPS and local paths only).
* No import from or export to Git repositories.
* The messages of the command line client are in English only. The web host speaks English and Turkish.

## Planned work

* Stream large files and lift the 2 GB single pack limit.
* Pack only what is new, and open packed blocks faster.
* Add Git repository import and export.
* Add commit and tag signing.
* Add Windows CI testing and release packages.
