# Protocol

Dal speaks a line oriented protocol over HTTP and HTTPS, with sealed binary `DALPACK1` payloads for object transfer. The same server side functions in `engine/wire.iyi` are called directly when a remote URL is a local filesystem path.

See [Repository format](format.md) for the binary layout of packs and refs.

## Transport and headers

For an HTTP or HTTPS remote with base URL `URL` (trailing slashes stripped), the client sends requests to `URL/dal/<action>`:

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/dal/refs` | List shared refs and current head |
| `POST` | `/dal/fetch` | Download a pack for wanted commits |
| `POST` | `/dal/objects` | Download specific objects by id |
| `POST` | `/dal/push` | Upload objects and update refs atomically |
| `POST` | `/dal/review` | Upload commits for a review against a branch |

Every request sends:

* `Content-Type: application/x-dal`
* `User-Agent: dal/1`
* `Authorization: Bearer <token>` when `token.<host>` is set in the user config (`<host>` is the host and optional port from the remote URL)

The client sets `redirects: 0` and never follows HTTP redirects, so a redirect cannot forward the bearer token to another host.

## Response handling

* `200 OK`: response body is parsed according to the action.
* `401 Unauthorized`: client stops and tells the user to run `dal login <scheme>://<host>`.
* Any other status: if `Content-Type` starts with `text/plain` and the body is non-empty, the trimmed body is shown as the error; otherwise the client reports `<url> answered <status>`.

## GET /dal/refs

Returns the protocol version line followed by an encoded ref table:

```text
dal 1
head heads/main
d4d6704e6f25ebf259dc51c8ed94916a29376ed0b8151d125d19512adcb2bdd3 heads/main
b4b93367abab7018b67f80321d7d58a4c119b70180d9c4fe19cc9eddb034aceb tags/v0.1.0
```

Only shared refs (`heads/*` and `tags/*`) are listed. Private refs (`remotes/*`, `saves/*`, `reviews/*`) are omitted. The client rejects any response whose first line is not `dal 1`.

## POST /dal/fetch

Request body is newline separated directives:

```text
files tip
want d4d6704e6f25ebf259dc51c8ed94916a29376ed0b8151d125d19512adcb2bdd3
have b4b93367abab7018b67f80321d7d58a4c119b70180d9c4fe19cc9eddb034aceb
```

* `files tip` (optional): omit file objects not referenced by the wanted tip commits. Partial clones send this line.
* `want <id>`: 64 character lowercase hex commit id to fetch. Every wanted id must currently be pointed to by a `heads/*`, `tags/*` or `reviews/*` ref on the server.
* `have <id>`: 64 character lowercase hex commit id the client already holds.

Any unknown non-empty line or unoffered `want` id returns an error.

Response body is a single sealed `DALPACK1` pack containing the missing commits, folders and (unless `files tip` excluded older ones) files.

## POST /dal/objects

Used by partial clones to load file contents on demand.

Request body is one 64 character lowercase hex object id per line (empty lines ignored). At most `1,000,000` ids are allowed in one request. If any id does not exist in the server's object store, the request fails.

Response body is a sealed `DALPACK1` pack containing the requested unique objects.

## POST /dal/push

Request body has a text header, an empty line (`\n\n`) and an optional raw `DALPACK1` pack:

```text
update heads/main b4b93367abab7018b67f80321d7d58a4c119b70180d9c4fe19cc9eddb034aceb d4d6704e6f25ebf259dc51c8ed94916a29376ed0b8151d125d19512adcb2bdd3
option force yes

<DALPACK1 binary bytes, empty if no new objects are needed>
```

Header rules:

* `update <ref> <old> <new>`: `<ref>` must pass `valid_ref?` and start with `heads/` or `tags/`. `<old>` and `<new>` are either a 64 character lowercase hex id or `-` for absent (creating or deleting a ref). A ref may appear at most once.
* `option <key> <value>`: arbitrary key and value. The server currently recognizes `option force yes`.

Server processing (`answer_push` in `engine/wire.iyi`):

1. Rejects empty change lists, and changes to the branch that is checked out if the repository has a working tree.
2. If the pack is non-empty, checks and stores it (`receive`), then verifies that all objects reachable from the new tip commits exist and are valid, stopping at commits already pointed to by existing refs (`admit`).
3. For each updated `heads/*` ref with both `old` and `new`, requires `old` to be an ancestor of `new` unless `option force yes` was sent.
4. If the repository currently has no `heads/*` refs, sets `head` to the first created branch.
5. Applies all ref updates atomically under the ref lock, checking every expected `old` value so concurrent pushes cannot silently overwrite each other.
6. Responds `ok\n`.

## POST /dal/review

The client builds a `PushRequest` body with the exact format of `POST /dal/push`:

* One header line: `update heads/<target> <base> <tip>`, where `<target>` is the requested branch (or the server's `head` branch by default), `<base>` is the server's current commit for `heads/<target>` and `<tip>` is the local `@` commit.
* No options.
* After `\n\n`, a `DALPACK1` pack with all objects reachable from `<tip>` that the server does not already have.

The server handles review storage (typically under `reviews/`) and returns a `200 OK` text response, which `dal review` prints after stripping surrounding whitespace. The web host answers 403 for a temporary copy, whose branches are proposed on its page.

## Local remotes

When a remote URL does not start with `http://` or `https://`, `engine/remote.iyi` opens the target directory with `Repository.open` and calls `answer_refs`, `answer_fetch`, `answer_objects` and `answer_push` in process. `dal review` requires an HTTP or HTTPS server and refuses local folder remotes.
