# Dal web

Host bare Dal repositories, browse commits and discuss issues and reviews. Run commands from this directory with İyi 0.22.0, Kurt 0.6.0 and SQLite installed. The local module replacement points to the parent Dal checkout. Kurt resolves iyi-web 0.10.0 for large request bodies.

## Development

```sh
kurt db:migrate
kurt dev
```

Open http://127.0.0.1:3000, register a username and create a repository. Under Account, create a token and copy it once. From an existing Dal repository, run the following commands with your own owner and repository names.

```sh
dal login http://127.0.0.1:3000
dal remote origin http://127.0.0.1:3000/OWNER/NAME
dal push
```

The first pushed branch becomes the default. Change it in Settings. Public repositories allow anonymous reads. A reader with a token can submit a stack using `dal review`. Amend a commit and submit again to add a version. A matching change identifier must belong to an open review by the same author against the same target. Writers can land the latest version. Admins also manage visibility, collaborators, branch protection and deletion.

Open a commit message in the file tree for the diff. Open the timestamp for the history of that path. File and directory history follows the first parent and uses the exact path. The repository history includes merged commits. The tree counter displays 1000+ for larger histories. Diff previews cover up to 100 files and 512 KiB of combined input, skipping files above 5000 combined lines. Use the client for the complete diff.

## Copies

Someone who may only read a repository works in a temporary copy of it. Make a copy opens one under their own name, such as /reader/project~1, that they can clone and push to. Propose changes sends a branch of the copy to the original as a review, and proposing an amended commit again adds a version. The copy goes away when the review lands or 14 days after its last push, whichever is first. Whoever may see the original may see the copy. One person can have five copies at a time.

## Profiles and applause

A profile shows a picture, a biography, up to six pinned repositories, recent activity and a ring for each of the last twelve months. Pictures are PNG or JPEG files up to 2 MB, and the place, time and camera in them are removed before they are stored. People without a picture get a drawn branch that follows from their name.

A repository collects applause. One person can clap up to ten times and take it back. The front page and Explore put the most applauded repositories first.

## Languages

The site speaks English and Turkish. It follows the browser until someone picks a language in the footer. Every text is in `config/locales`. To add a language, copy `en.yml`, put the code of the language on its third line, translate the values below it and add the language to `LANGUAGES` in `app/controllers/words.iyi`. A text that is missing appears in English.

## Code colors

Files and diffs are colored on the server by `app/models/paint.iyi`, which knows more than 30 languages. The colors are the `--code` variables in `public/assets/app.css`, one set for light and one for dark. A README.md is shown as formatted text. HTML in it is shown as it was written.

## Configuration

| Variable | Default | Purpose |
| --- | --- | --- |
| KURT_ENV | development | Set to production for HTTPS cookies and HSTS. |
| DATABASE_URL | sqlite3:./db/development.sqlite3 | SQLite metadata database. Kurt uses the environment name for the default filename. |
| DAL_DATA | data | Directory of bare repositories keyed by numeric ID. Keep outside public. |
| KURT_STORAGE | storage | Directory of profile pictures. Keep outside public. |
| DAL_HOST | 127.0.0.1 | Listen address. Set the port with `-p`. |
| DAL_BODY_BYTES | 536870912 | Maximum buffered request size in bytes, including push packs. |
| APP_URL | http://127.0.0.1:3000 | Public origin for review links. Set it explicitly when running on another port. |
| SESSION_SECRET | Random at startup in development | Set a stable secret of at least 32 bytes in production. |

## Tests and CI

Install Bash and curl alongside the build tools. Leave DATABASE_URL unset for CI. Kurt recreates the test database. The protocol test builds the real Dal client and web server, runs them against a temporary SQLite database on a random loopback port and removes its data on exit.

```sh
cd web
unset DATABASE_URL
kurt db:migrate
kurt test
kurt build
```

## Production

Run `kurt build` and deploy `bin/web` and `public/` together. Start from the directory containing both. Give the service account exclusive write access to a persistent directory such as /srv/dal. Generate SESSION_SECRET once with `openssl rand -hex 32` and supply it through the service environment.

```sh
export KURT_ENV=production
export APP_URL=https://dal.example.org
export DATABASE_URL=sqlite3:/srv/dal/site.sqlite3
export DAL_DATA=/srv/dal/repos
export KURT_STORAGE=/srv/dal/storage
./bin/web db:migrate
./bin/web -p 8080
```

Terminate TLS at a reverse proxy. Match its request limit to DAL_BODY_BYTES and limit concurrent uploads according to available memory. Apply per client request limits at the proxy because the built in login and registration limits use the direct peer address. Use /up for health checks. Stop writes while backing up or restoring the database and repository directory together. The SQLite metadata and the Dal ref store have separate transactions.
