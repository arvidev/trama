---
title: Publish to a CDN
description: Ready-made scripts that publish the exported screens to Amazon S3, Google Cloud Storage, Azure Blob Storage or Firebase Hosting with their official CLIs, and roll them back.
---

# Publish to a CDN

`trama export` writes a folder per namespace: `files/`, whose names carry
their hash and never change, and `manifest.json`, the only file the app
reads again. Publishing is uploading that folder so that an app never
sees a half-published state. `trama create` writes a script that does it
with the official CLI of your storage, and a CI job that runs it:

```bash
trama create shop --ci github --publish s3   # or gcs, azure, firebase
```

| Provider | `--publish` | CLI |
|---|---|---|
| Amazon S3 | `s3` | `aws` |
| Google Cloud Storage | `gcs` | `gcloud` |
| Azure Blob Storage | `azure` | `az` |
| Firebase Hosting | `firebase` | `firebase` |

It adds `scripts/trama_publish.sh` and, with `--ci github` or
`--ci gitlab`, a job that publishes on every push to the main branch. In
an existing project, copy [the script](#the-script) into
`scripts/trama_publish.sh` and set `TRAMA_PROVIDER` and
`TRAMA_NAMESPACE`.

## How a publication works {#how-a-publication-works}

The bucket (or container, or site) holds, under
`<TRAMA_PREFIX>/<namespace>/` (`trama/shop/`):

```text
trama/shop/files/home.5713e4190c7c.json   never change, cached for a year
trama/shop/manifest.json                  what apps read, cached for 60 s
trama/shop/manifests/<id>.json            the last 10 published manifests
trama/shop/manifests/index.txt            their ids, oldest first
```

`sh scripts/trama_publish.sh publish <export>`:

1. uploads `files/` (`Cache-Control: public, max-age=31536000, immutable`);
2. keeps a copy of the manifest in `manifests/<id>.json`, where the id is
   the time and the start of its SHA-256 (`20261207T120000Z-0eb663c40a3c`),
   and lists it in `manifests/index.txt`;
3. replaces `manifest.json` (`max-age=60`): one write, so an app reads the
   old manifest or the new one, and every file the new one lists is
   already there;
4. deletes the copies past `TRAMA_KEEP` (10). Files are never deleted:
   older app versions may still open older candidates. A lifecycle rule
   of the bucket can expire files that no kept manifest lists, if you
   need it.

`sh scripts/trama_publish.sh rollback` writes the previous kept copy back
to `manifest.json`; `rollback <id>` picks one, `history` lists them with
`*` on the live one, and `current` prints the live manifest. Apps pick
the change up when their copy of the manifest expires (`manifestMaxAge`
in the app, 5 minutes by default) and the CDN cache of `manifest.json`
does.

**Firebase Hosting** has no single-file write: each deploy replaces the
site at once. The script stages the new export plus the kept manifests
and every file they list (read from the live site at
`TRAMA_PUBLIC_URL`), and deploys that folder as one release; a rollback
deploys the same with the chosen manifest. Use a hosting site only for
the screens of one namespace (`TRAMA_FIREBASE_SITE`): a deploy removes
whatever else the site had.

## The app {#the-app}

Point the remote source of `buildTrama()` at the public URL of the
prefix, as in [Publish the screens](../tutorials/publish.md#read-the-screens-from-a-cdn):

```dart
remote: TramaDev.sourceOr(
  HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
),
```

The bucket, container or site must be readable over HTTPS, directly or
through a CDN that keeps the `Cache-Control` of each file.

## The CI job {#the-ci-job}

On the main branch, after the checks, the job downloads the live manifest
(`current`), exports against it so older candidates stay
(`--previous`, plus `--keep-for app/capabilities/*.json
--require-compatible` once that folder has files) and publishes the
export. Jobs never run two at a time (`concurrency` on GitHub,
`resource_group` on GitLab).

GitHub logs in with OpenID Connect through the official actions; no key
is stored. Set these variables of the repository (Settings, Secrets and
variables, Variables):

| Provider | Variables |
|---|---|
| `s3` | `TRAMA_S3_BUCKET`, `TRAMA_AWS_ROLE` (a role that trusts GitHub), `TRAMA_AWS_REGION` |
| `gcs` | `TRAMA_GCS_BUCKET`, `TRAMA_GCP_WORKLOAD_IDENTITY_PROVIDER`, `TRAMA_GCP_SERVICE_ACCOUNT` |
| `azure` | `TRAMA_AZURE_CONTAINER`, `TRAMA_AZURE_STORAGE_ACCOUNT`, `TRAMA_AZURE_CLIENT_ID`, `TRAMA_AZURE_TENANT_ID`, `TRAMA_AZURE_SUBSCRIPTION_ID` |
| `firebase` | `TRAMA_FIREBASE_PROJECT`, `TRAMA_PUBLIC_URL` (`https://<site>.web.app`), `TRAMA_GCP_WORKLOAD_IDENTITY_PROVIDER`, `TRAMA_GCP_SERVICE_ACCOUNT` |

GitLab runs three jobs in the `deploy` stage: the live manifest (in the
image of the CLI), the export (in the Flutter image) and the publication.
Set CI/CD variables:

| Provider | Image | Variables |
|---|---|---|
| `s3` | `amazon/aws-cli` | `TRAMA_S3_BUCKET`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION` |
| `gcs` | `google/cloud-sdk:slim` | `TRAMA_GCS_BUCKET`, `GCP_SERVICE_ACCOUNT_KEY` (a file variable) |
| `azure` | `mcr.microsoft.com/azure-cli` | `TRAMA_AZURE_CONTAINER`, `AZURE_STORAGE_ACCOUNT`, `AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET`, `AZURE_TENANT_ID` |
| `firebase` | `node:22` | `TRAMA_FIREBASE_PROJECT`, `TRAMA_PUBLIC_URL`, `GOOGLE_APPLICATION_CREDENTIALS` (a file variable) |

The identity needs to read, write and delete objects under the prefix (on
Firebase, to deploy Hosting).

## Run it by hand {#run-it-by-hand}

Logged in with the CLI of the provider, from the root of the project:

```bash
cd screens
trama export --out build/publish
cd ..
TRAMA_S3_BUCKET=my-bucket sh scripts/trama_publish.sh publish screens/build/publish/shop
TRAMA_S3_BUCKET=my-bucket sh scripts/trama_publish.sh history
TRAMA_S3_BUCKET=my-bucket sh scripts/trama_publish.sh rollback
```

To roll back from CI, run the same command in a manual job (GitHub
`workflow_dispatch`, a GitLab job with `when: manual`) with the
credentials of the publish job.

## The script {#the-script}

What `trama create shop --publish s3` writes; the other providers differ
only in the defaults of the first settings.

```sh title="scripts/trama_publish.sh"
#!/bin/sh
# Publishes the screens exported by `trama export` to S3, Google Cloud
# Storage, Azure Blob Storage or Firebase Hosting, with the official CLI of
# each one (aws, gcloud, az, firebase), and rolls them back.
#
#   sh scripts/trama_publish.sh publish <export dir>   # build/publish/shop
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
#
# Settings (environment variables):
#   TRAMA_PROVIDER         s3, gcs, azure or firebase (default: s3)
#   TRAMA_NAMESPACE        the namespace of the screens (default: shop)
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
# The app reads <public url>/<TRAMA_PREFIX>/<TRAMA_NAMESPACE>/manifest.json.
set -eu

provider=${TRAMA_PROVIDER:-s3}
namespace=${TRAMA_NAMESPACE:-shop}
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

case $provider in
  s3) need TRAMA_S3_BUCKET ;;
  gcs) need TRAMA_GCS_BUCKET ;;
  azure) need TRAMA_AZURE_CONTAINER ;;
  firebase) need TRAMA_FIREBASE_PROJECT; need TRAMA_PUBLIC_URL ;;
  *) fail "TRAMA_PROVIDER must be s3, gcs, azure or firebase, not $provider" ;;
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
  publish) publish "$@" ;;
  rollback) rollback "$@" ;;
  history) history ;;
  current) current ;;
  *) fail "usage: trama_publish.sh publish <export dir> | rollback [<id>] | history | current" ;;
esac
```
