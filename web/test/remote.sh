#!/usr/bin/env bash
set -euo pipefail

root=$(mktemp -d /tmp/dal-web.XXXXXXXX)
cleanup() {
  if [[ -n ${server:-} ]]; then
    kill "$server" 2>/dev/null || true
    wait "$server" || true
  fi
  rm -rf "$root"
}
trap cleanup EXIT
(cd .. && iyi build cmd/dal.iyi -o "$root/dal")
iyi build .kurt/build/web.iyi -o "$root/site"
port=$((30000 + RANDOM))
export DAL_HOST=127.0.0.1 DAL_DATA="$root/repos" APP_URL="http://127.0.0.1:$port"
export DATABASE_URL="sqlite3:$root/site.sqlite3" KURT_ENV=development IYI_WEB_ENV=development
export XDG_CONFIG_HOME="$root/config" PATH="$root:$PATH" DAL_NAME=Tester DAL_EMAIL=test NO_COLOR=1
"$root/site" db:migrate
"$root/site" -p "$port" &
server=$!
curl --retry 8 --retry-delay 1 --retry-connrefused -fsS "$APP_URL/up"
kill -0 "$server"

request() {
  curl --max-time 15 -fsS -c "$root/cookies" -b "$root/cookies" "$@"
}
post() {
  local page csrf
  page=$(request "$APP_URL$1")
  csrf=$(grep -o 'name="authenticity_token" value="[^"]*"' <<< "$page" | head -1 | cut -d'"' -f4)
  request --data-urlencode "authenticity_token=$csrf" -d "$3" "$APP_URL$2"
}

post /users/sign_up /users/sign_up 'username=author&password=localtesting'
post /new /new 'repository=demo&branch=main'
key=$(post /account /tokens 'name=client&days=1' | grep -oE '[a-f0-9]{64}')
dal config --user "token.127.0.0.1:$port" "$key"
repo=/author/demo
url="$APP_URL$repo"
[[ $(curl -sS -b "$root/cookies" -o /dev/null -w '%{http_code}' -d '' "$url/dal/push") == 401 ]]
[[ $(curl -sS -b "$root/cookies" -o /dev/null -w '%{http_code}' -d '' "$url/issues") == 403 ]]
mkdir "$root/source"
cd "$root/source"
dal init
dal remote origin "$url"
printf '%s\n' '<script>sample</script>' > README.md
mkdir notes
printf '%s\n' first > notes/start
dal commit -m First
dal push
curl -fsS "$url" | grep -F '&lt;script&gt;sample&lt;/script&gt;'
curl -fsS -D - -o /dev/null "$url/raw?path=README.md" | grep -i 'Content-Disposition: attachment'
dal clone "$url" "$root/copy"
cmp README.md "$root/copy/README.md"
printf '%s\n' second >> README.md
dal commit -m Second
dal push
request "$url" | grep -F 'title="First"'
request "$url" | grep -F 'title="Second"'
request "$url/commits?path=notes" | grep -F 'First'
if request "$url/commits?path=notes" | grep -F 'Second'; then exit 1; fi
if dal push --delete origin main; then exit 1; fi
post "$repo/issues" "$repo/issues" 'title=First&labels=docs'
printf '%s\n' draft >> README.md
dal commit -m Review
[[ $(dal review) == "$url/reviews/2" ]]
review="$repo/reviews/2"
post "$review" "$review" 'operation=approve&v=1&path=README.md&line=3'
printf '%s\n' final >> README.md
dal amend
[[ $(dal review) == "$url/reviews/2" ]]
request "$url/reviews/2?v=2&against=1" | grep -F 'approve (stale)'
request "$url/reviews/2" | grep -F 'Land version 2'
post "$review" "$review" 'operation=land&v=2'
request "$url/reviews/2" | grep -F '>landed<'
dal clone "$url" "$root/landed"
cmp README.md "$root/landed/README.md"
dal check
cd "$root/landed"
dal check
printf '%s\n' alternative > topic
dal commit -m Topic
[[ $(dal review) == "$url/reviews/3" ]]
cd "$root/source"
printf '%s\n' main > unrelated
dal commit -m Unrelated
dal push
review="$repo/reviews/3"
post "$review" "$review" 'operation=land&v=1'
dal clone "$url" "$root/merge"
cmp unrelated "$root/merge/unrelated"
cmp "$root/landed/topic" "$root/merge/topic"
cd "$root/merge"
dal check

# someone who may only read works in a copy
rm "$root/cookies"
post /users/sign_up /users/sign_up 'username=guest&password=localtesting'
for _ in {1..12}; do post "$repo" "$repo/clap" ''; done
request "$url" | grep -F '<b>10</b>'
post "$repo" "$repo/copy" ''
copy="$repo~1"
copy=${copy/author/guest}
dal remote copy "$APP_URL$copy"
printf '%s\n' stranger > stranger
dal commit -m Stranger
[[ $(dal push copy 2>&1 || true) == *'write access required'* ]]
key=$(post /account /tokens 'name=client&days=1' | grep -oE '[a-f0-9]{64}')
dal config --user "token.127.0.0.1:$port" "$key"
dal clone "$APP_URL$copy" "$root/guest"
cd "$root/guest"
printf '%s\n' guest > guest
dal commit -m Guest
dal push
dal remote home "$url"
[[ $(dal push home 2>&1 || true) == *'write access required'* ]]
post "$copy/propose" "$copy/propose" 'branch=main&target=main'
request "$url/reviews/4" | grep -F 'Guest'
printf '%s\n' more >> guest
dal amend
dal push --force
post "$copy/propose" "$copy/propose" 'branch=main&target=main'
request "$url/reviews/4?v=2&against=1" | grep -F 'more'
rm "$root/cookies"
post /users/sign_in /users/sign_in 'username=author&password=localtesting'
post "$repo/reviews/4" "$repo/reviews/4" 'operation=land&v=2'
request "$url/reviews/4" | grep -F '>landed<'
[[ $(curl -sS -o /dev/null -w '%{http_code}' "$APP_URL$copy") == 404 ]]
dal clone "$url" "$root/last"
cmp guest "$root/last/guest"
