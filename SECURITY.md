# Security

Security fixes target `main`. Dal is early software and has not been audited for production use.

Report vulnerabilities through [GitHub private vulnerability reporting](https://github.com/xRookieFight/dal/security/advisories/new). Include the commit or version, platform, impact and a minimal reproduction with secrets removed. Keep sensitive details out of public issues.

## Security boundaries

* Access tokens saved by `dal login` are stored in plaintext in the user config file (created with mode `0600`) and sent in `Authorization: Bearer` headers. Use HTTPS when connecting to remote servers. The client refuses HTTP redirects so tokens are not sent to another host.
* Packs and pack indices end in XXH64 checksums to detect accidental corruption, and objects are addressed by SHA-256. Dal does not sign commits, tags or packs.
* Folder entries, ref names and working tree parent paths are checked before writing files so a hostile repository cannot write outside the working tree or into `.dal`.
* Decompression and delta application enforce fixed size bounds (`512 MiB` per object, `8 MiB` per compressed block, `64 MiB` unpacked per block) before allocating or writing output.
* Concurrent access relies on advisory file locks (`busy`, `lock`, `recent.lock`) and local filesystem permissions.
