#!/bin/sh
# Publishes the screens exported by `trama export` to S3, Google Cloud
# Storage, Azure Blob Storage or Firebase Hosting, with the official CLI of
# each one (aws, gcloud, az, firebase), or to trama_server (bff) with
# curl, and rolls them back.
#
# A STARTING POINT, NOT A PRODUCTION SETUP: a minimal, functional and
# secure start for initial usability tests of trama. Review and adapt its
# security, authentication, storage, keys and operations to your company.
# The trama repository is public and you use it at your own risk: the
# trama project takes no responsibility for protecting your screens or
# data (keeping people outside your company from downloading your screens
# to reuse them elsewhere is your job).
#
#   sh scripts/trama_publish.sh publish <export dir>   # build/publish/market
#   sh scripts/trama_publish.sh rollback [<id>]        # the previous one by default
#   sh scripts/trama_publish.sh history                # * marks the live one
#   sh scripts/trama_publish.sh current                # prints the live manifest
#
# What a publication does, so clients never see a half-published state:
#   1. uploads files/, whose names carry their hash and never change;
#   2. keeps a copy of the manifest in manifests/<id>.json and lists it in
#      manifests/index.txt (the last TRAMA_KEEP ones);
#   3. replaces manifest.json, the only file apps read again: one write,
#      so an app sees the old manifest or the new one;
#   4. deletes the copies past TRAMA_KEEP. Files are never deleted: older
#      app versions may still open older candidates.
# A rollback writes a kept copy back to manifest.json; the files it lists
# are still there. Firebase Hosting has no single-file write: every
# publication and rollback deploys the whole folder (the new files plus
# those of the kept manifests, read from the live site) as one release.
# trama_server does steps 2 to 4 itself: the script uploads every file
# but the source maps (PUT, idempotent), then posts the manifest, which
# the server publishes only once every file it lists is there.
#
# Settings (environment variables):
#   TRAMA_PROVIDER         s3, gcs, azure, firebase or bff (default: bff)
#   TRAMA_NAMESPACE        the namespace of the screens (default: market)
#   TRAMA_PREFIX           the folder above the namespaces (default: trama)
#   TRAMA_KEEP             how many manifests to keep for rollback (default: 10)
#   TRAMA_S3_BUCKET        s3: the bucket
#   TRAMA_GCS_BUCKET       gcs: the bucket
#   TRAMA_AZURE_CONTAINER  azure: the container (and AZURE_STORAGE_ACCOUNT)
#   TRAMA_AZURE_AUTH_MODE  azure: login (default) or key
#   TRAMA_FIREBASE_PROJECT firebase: the project
#   TRAMA_FIREBASE_SITE    firebase: the hosting site (default: the project's)
#   TRAMA_PUBLIC_URL       firebase: where the site is served, as
#                          https://<site>.web.app
#   TRAMA_SERVER_URL       bff: the trama_server, as https://screens.example.com
#   TRAMA_PUBLISH_KEY      bff: its publish key, a secret: never printed, and
#                          given to curl on stdin, not on its command line
#   TRAMA_ALLOW_HTTP       bff: true to send the key over plain http:// to a
#                          host other than localhost (a local network only)
# The app reads <public url>/<TRAMA_PREFIX>/<TRAMA_NAMESPACE>/manifest.json
# (bff: <TRAMA_SERVER_URL>/trama/<TRAMA_NAMESPACE>/manifest.json; the
# server keeps its own TRAMA_KEEP manifests).
set -eu

provider=${TRAMA_PROVIDER:-bff}
namespace=${TRAMA_NAMESPACE:-market}
prefix=${TRAMA_PREFIX:-trama}
keep=${TRAMA_KEEP:-10}
files_cache=${TRAMA_FILES_CACHE:-public, max-age=31536000, immutable}
manifest_cache=${TRAMA_MANIFEST_CACHE:-public, max-age=60}
base=${prefix:+$prefix/}$namespace
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fail() {
  echo "trama_publish: $*" >&2
  exit 1
}

need() {
  eval "value=\${$1:-}"
  [ -n "$value" ] || fail "set $1"
}

sha() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -c1-12
  else
    shasum -a 256 "$1" | cut -c1-12
  fi
}

# The files a manifest lists, one per line.
listed() {
  grep -o '"file" *: *"[^"]*"' "$1" | sed 's/.*"\([^"]*\)"$/\1/'
}

# --- object storage: get KEY OUT, put FILE KEY CACHE, put_dir DIR KEY CACHE,
# --- delete KEY. Keys are relative to the bucket or container.

s3_get() { aws s3 cp "s3://$TRAMA_S3_BUCKET/$1" "$2" --only-show-errors >/dev/null 2>&1; }
s3_put() {
  aws s3 cp "$1" "s3://$TRAMA_S3_BUCKET/$2" --cache-control "$3" \
    --content-type application/json --only-show-errors
}
s3_put_dir() {
  aws s3 sync "$1" "s3://$TRAMA_S3_BUCKET/$2" --cache-control "$3" \
    --content-type application/json --only-show-errors
}
s3_delete() { aws s3 rm "s3://$TRAMA_S3_BUCKET/$1" --only-show-errors; }

gcs_get() { gcloud storage cp "gs://$TRAMA_GCS_BUCKET/$1" "$2" >/dev/null 2>&1; }
gcs_put() {
  gcloud storage cp "$1" "gs://$TRAMA_GCS_BUCKET/$2" --cache-control="$3" \
    --content-type=application/json --quiet
}
gcs_put_dir() {
  gcloud storage rsync "$1" "gs://$TRAMA_GCS_BUCKET/$2" --recursive \
    --cache-control="$3" --content-type=application/json --quiet
}
gcs_delete() { gcloud storage rm "gs://$TRAMA_GCS_BUCKET/$1" --quiet; }

azure_get() {
  az storage blob download --auth-mode "${TRAMA_AZURE_AUTH_MODE:-login}" \
    --container-name "$TRAMA_AZURE_CONTAINER" --name "$1" --file "$2" \
    --only-show-errors >/dev/null 2>&1
}
azure_put() {
  az storage blob upload --auth-mode "${TRAMA_AZURE_AUTH_MODE:-login}" \
    --container-name "$TRAMA_AZURE_CONTAINER" --name "$2" --file "$1" \
    --overwrite --content-cache-control "$3" --content-type application/json \
    --only-show-errors >/dev/null
}
azure_put_dir() {
  az storage blob upload-batch --auth-mode "${TRAMA_AZURE_AUTH_MODE:-login}" \
    --destination "$TRAMA_AZURE_CONTAINER" --source "$1" --destination-path "$2" \
    --overwrite --content-cache-control "$3" --content-type application/json \
    --only-show-errors >/dev/null
}
azure_delete() {
  az storage blob delete --auth-mode "${TRAMA_AZURE_AUTH_MODE:-login}" \
    --container-name "$TRAMA_AZURE_CONTAINER" --name "$1" --only-show-errors
}

# --- Firebase Hosting: reads go to the live site; writes go to a staged
# --- folder that deploy() releases at once.

firebase_get() { curl -fsSL "${TRAMA_PUBLIC_URL%/}/$1" -o "$2" 2>/dev/null; }

# --- trama_server (bff): its publish API, with curl.

# curl with the publish key. The key goes in a curl config read from
# stdin (printf is built into the shell), so it is never on a command line
# that ps shows, in the output or in a file.
bff_curl() {
  printf 'header = "Authorization: Bearer %s"\n' "$TRAMA_PUBLISH_KEY" |
    curl --config - --silent --show-error --connect-timeout 30 "$@"
}

# The string KEY of the JSON in FILE (a JSON of one line, as the server
# writes it), with its \" and \\ unescaped.
json_string() {
  sed -n -E "s/.*\"$1\" *: *\"(([^\"\\\\]|\\\\.)*)\".*/\1/p" "$2" |
    head -n 1 | sed -e 's/\\"/"/g' -e 's/\\\\/\\/g'
}

# bff_call METHOD PATH OUT [curl options]: the body of the answer goes to
# OUT and its status to $status. Redirects are not followed: the key goes
# to TRAMA_SERVER_URL only.
bff_call() {
  method=$1
  path=$2
  out=$3
  shift 3
  status=$(bff_curl -X "$method" -o "$out" -w '%{http_code}' "$@" "$api/$path") ||
    fail "$method $path: could not reach $TRAMA_SERVER_URL"
}

# Fails unless the last bff_call (METHOD PATH OUT) answered 2xx, with the
# error, message and details the server sent.
bff_check() {
  case $status in
    2??) return 0 ;;
  esac
  error=$(json_string error "$3")
  [ -n "$error" ] || fail "$1 $2: HTTP $status $(head -c 300 "$3")"
  details=$(sed -n 's/.*"details" *: *\(.*\)}$/\1/p' "$3" | cut -c1-500)
  fail "$1 $2: HTTP $status $error: $(json_string message "$3")${details:+ $details}"
}

bff_request() {
  bff_call "$@"
  bff_check "$1" "$2" "$3"
}

bff_publish() {
  source=${1:-}
  [ -n "$source" ] || fail "usage: trama_publish.sh publish <export dir>"
  [ -f "$source/manifest.json" ] && [ -d "$source/files" ] ||
    fail "$source has no manifest.json and files/: run trama export first"
  # The server refuses source maps: they stay on this machine.
  (cd "$source" && find files -type f -name '*.json' ! -name '*.map.json') |
    sort >"$work/files.txt"
  created=0
  unchanged=0
  while read -r file; do
    bff_request PUT "$file" "$work/answer.json" \
      -H 'Content-Type: application/json' --data-binary "@$source/$file"
    if [ "$(json_string status "$work/answer.json")" = unchanged ]; then
      unchanged=$((unchanged + 1))
    else
      created=$((created + 1))
    fi
  done <"$work/files.txt"
  echo "trama_publish: uploaded $created files ($unchanged already there)"
  bff_request POST manifest "$work/answer.json" \
    -H 'Content-Type: application/json' --data-binary "@$source/manifest.json"
  echo "trama_publish: published $(json_string id "$work/answer.json") to bff:$TRAMA_SERVER_URL ($namespace)"
}

bff_rollback() {
  query=
  if [ -n "${1:-}" ]; then
    case $1 in
      *[!0-9A-Za-z-]*) fail "$1 is not a kept manifest (see history)" ;;
    esac
    query="?id=$1"
  fi
  bff_request POST "rollback$query" "$work/answer.json"
  echo "trama_publish: rolled back bff:$TRAMA_SERVER_URL ($namespace) to $(json_string id "$work/answer.json")"
}

bff_history() {
  bff_request GET history "$work/history.txt"
  cat "$work/history.txt"
}

bff_current() {
  bff_call GET current "$work/live.json"
  [ "$status" != 404 ] || fail "nothing published at bff:$TRAMA_SERVER_URL ($namespace)"
  bff_check GET current "$work/live.json"
  cat "$work/live.json"
}

case $provider in
  s3) need TRAMA_S3_BUCKET ;;
  gcs) need TRAMA_GCS_BUCKET ;;
  azure) need TRAMA_AZURE_CONTAINER ;;
  firebase) need TRAMA_FIREBASE_PROJECT; need TRAMA_PUBLIC_URL ;;
  bff)
    need TRAMA_SERVER_URL
    need TRAMA_PUBLISH_KEY
    lower=abcdefghijklmnopqrstuvwxyz
    case $namespace in
      [$lower]*) ;;
      *) fail "TRAMA_NAMESPACE is not a namespace: $namespace" ;;
    esac
    case $namespace in
      *[!${lower}0123456789_]*) fail "TRAMA_NAMESPACE is not a namespace: $namespace" ;;
    esac
    case $TRAMA_PUBLISH_KEY in
      *[!!-~]* | *[\"\\]*)
        fail "TRAMA_PUBLISH_KEY must be printable ASCII without spaces, quotes or backslashes (openssl rand -hex 32)" ;;
    esac
    case $TRAMA_SERVER_URL in
      https://?*) ;;
      http://localhost | http://localhost[:/]* | http://127.0.0.1 | http://127.0.0.1[:/]* | http://\[::1\]*) ;;
      http://?*)
        [ "${TRAMA_ALLOW_HTTP:-}" = true ] ||
          fail "TRAMA_SERVER_URL is plain http://, so the publish key would travel in clear: use https:// (or TRAMA_ALLOW_HTTP=true on a local network)" ;;
      *) fail "TRAMA_SERVER_URL must be the URL of the server, as https://screens.example.com" ;;
    esac
    api=${TRAMA_SERVER_URL%/}/publish/$namespace
    ;;
  *) fail "TRAMA_PROVIDER must be s3, gcs, azure, firebase or bff, not $provider" ;;
esac

get() { "${provider}_get" "$@"; }

# The ids of the kept manifests, oldest first, in $work/index.txt.
read_index() {
  get "$base/manifests/index.txt" "$work/index.txt" || : >"$work/index.txt"
}

# The id of the live manifest (empty when there is none).
live_id() {
  get "$base/manifest.json" "$work/live.json" || return 0
  hash=$(sha "$work/live.json")
  grep -- "-$hash\$" "$work/index.txt" | tail -n 1 || true
}

# Firebase: stages the kept manifests and every file they list, plus
# [$1], the folder of a new export, then deploys with manifest.json from
# $2 and the index of $work/index.txt.
firebase_release() {
  site=$work/site
  dir=$site/public/$base
  mkdir -p "$dir/manifests"
  if [ -n "${1:-}" ]; then cp -R "$1/files" "$dir/"; fi
  while read -r id; do
    copy=$dir/manifests/$id.json
    if [ -n "${1:-}" ] && [ "$id" = "$new_id" ]; then
      cp "$1/manifest.json" "$copy"
    else
      firebase_get "$base/manifests/$id.json" "$copy" ||
        fail "could not read manifests/$id.json from $TRAMA_PUBLIC_URL"
    fi
    for file in $(listed "$copy"); do
      [ -f "$dir/$file" ] && continue
      mkdir -p "$(dirname "$dir/$file")"
      firebase_get "$base/$file" "$dir/$file" ||
        fail "could not read $file from $TRAMA_PUBLIC_URL"
    done
  done <"$work/index.txt"
  cp "$work/index.txt" "$dir/manifests/index.txt"
  cp "$2" "$dir/manifest.json"
  site_key=
  if [ -n "${TRAMA_FIREBASE_SITE:-}" ]; then
    site_key="\"site\": \"$TRAMA_FIREBASE_SITE\", "
  fi
  cat >"$site/firebase.json" <<JSON
{
  "hosting": {
    $site_key"public": "public",
    "headers": [
      {"source": "**/*.json", "headers": [{"key": "Cache-Control", "value": "$files_cache"}]},
      {"source": "**/manifest.json", "headers": [{"key": "Cache-Control", "value": "$manifest_cache"}]},
      {"source": "**/manifests/index.txt", "headers": [{"key": "Cache-Control", "value": "no-cache"}]}
    ]
  }
}
JSON
  (cd "$site" && firebase deploy --only hosting --project "$TRAMA_FIREBASE_PROJECT" --non-interactive)
}

publish() {
  source=${1:-}
  [ -n "$source" ] || fail "usage: trama_publish.sh publish <export dir>"
  [ -f "$source/manifest.json" ] && [ -d "$source/files" ] ||
    fail "$source has no manifest.json and files/: run trama export first"
  new_id=$(date -u +%Y%m%dT%H%M%SZ)-$(sha "$source/manifest.json")
  read_index
  echo "$new_id" >>"$work/index.txt"
  total=$(wc -l <"$work/index.txt")
  drop=$((total > keep ? total - keep : 0))
  cp "$work/index.txt" "$work/kept.txt"
  : >"$work/dropped.txt"
  if [ "$drop" -gt 0 ]; then
    sed "1,${drop}d" "$work/index.txt" >"$work/kept.txt"
    sed -n "1,${drop}p" "$work/index.txt" >"$work/dropped.txt"
  fi
  if [ "$provider" = firebase ]; then
    mv "$work/kept.txt" "$work/index.txt"
    firebase_release "$source" "$source/manifest.json"
  else
    "${provider}_put_dir" "$source/files" "$base/files" "$files_cache"
    "${provider}_put" "$source/manifest.json" "$base/manifests/$new_id.json" "$files_cache"
    "${provider}_put" "$work/index.txt" "$base/manifests/index.txt" "no-cache"
    "${provider}_put" "$source/manifest.json" "$base/manifest.json" "$manifest_cache"
    "${provider}_put" "$work/kept.txt" "$base/manifests/index.txt" "no-cache"
    while read -r id; do
      "${provider}_delete" "$base/manifests/$id.json"
    done <"$work/dropped.txt"
  fi
  echo "trama_publish: published $new_id to $provider:$base"
}

rollback() {
  read_index
  live=$(live_id)
  target=${1:-}
  if [ -z "$target" ]; then
    [ -n "$live" ] || fail "the live manifest is not in manifests/index.txt; pass the id"
    target=$(grep -B 1 -x -- "$live" "$work/index.txt" | head -n 1)
    [ "$target" != "$live" ] || fail "$live is the oldest manifest kept; nothing to roll back to"
  fi
  grep -qx -- "$target" "$work/index.txt" || fail "$target is not a kept manifest (see history)"
  get "$base/manifests/$target.json" "$work/target.json" ||
    fail "could not read manifests/$target.json"
  if [ "$provider" = firebase ]; then
    firebase_release "" "$work/target.json"
  else
    "${provider}_put" "$work/target.json" "$base/manifest.json" "$manifest_cache"
  fi
  echo "trama_publish: rolled back $provider:$base to $target"
}

history() {
  read_index
  live=$(live_id)
  while read -r id; do
    if [ "$id" = "$live" ]; then echo "* $id"; else echo "  $id"; fi
  done <"$work/index.txt"
}

current() {
  get "$base/manifest.json" "$work/live.json" || fail "nothing published at $provider:$base"
  cat "$work/live.json"
}

command=${1:-}
[ $# -gt 0 ] && shift
case $command in
  publish | rollback | history | current)
    if [ "$provider" = bff ]; then "bff_$command" "$@"; else "$command" "$@"; fi ;;
  *) fail "usage: trama_publish.sh publish <export dir> | rollback [<id>] | history | current" ;;
esac
