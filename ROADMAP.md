# Roadmap

Dal is approaching its first release (`0.1.0`). The core engine and command line client are working, and the web host in `web/` is in progress.

## Known limits today

* One pack can be at most 2 GB.
* Whole files are held in memory during reads, writes, compression and delta work, with a 512 MiB limit per object.
* No Windows testing or Windows release binaries.
* No commit or tag signing.
* No submodules.
* No SSH transport (HTTP, HTTPS and local paths only).
* No import from or export to Git repositories.

## Planned work

* Finish the web host in `web/`, including repository browsing, access tokens and change based reviews.
* Stream large files and lift the 2 GB single pack limit.
* Add Git repository import and export.
* Add commit and tag signing.
* Add Windows CI testing and release packages.
