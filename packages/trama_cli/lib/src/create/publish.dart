import 'project.dart';

/// Where `trama create --publish` uploads the exported screens.
enum Publish {
  /// Amazon S3, with the `aws` CLI.
  s3('Amazon S3'),

  /// Google Cloud Storage, with the `gcloud` CLI.
  gcs('Google Cloud Storage'),

  /// Azure Blob Storage, with the `az` CLI.
  azure('Azure Blob Storage'),

  /// Firebase Hosting, with the `firebase` CLI.
  firebase('Firebase Hosting');

  const Publish(this.label);

  /// How the messages of `trama create` show it.
  final String label;
}

/// Where the publication script goes, relative to the root of the
/// project.
const publishScriptPath = 'scripts/trama_publish.sh';

/// `scripts/trama_publish.sh` for [project]: [publishScriptTemplate] with
/// its provider and namespace as defaults.
String publishScript(Project project) => publishScriptTemplate
    .replaceAll('{{provider}}', project.publish!.name)
    .replaceAll('{{namespace}}', project.namespace);

/// The folder of the export to publish, relative to the screens package.
const _publishOut = 'build/publish';

/// The shell commands that export the screens against the published
/// manifest, run in the screens package. [published] is where the
/// published manifest is (when there is one), relative to it.
String publishExportCommand(Project p, String published) {
  final capabilities = p.capabilitiesFromScreens;
  return 'args="--out $_publishOut"\n'
      'if [ -f $published ]; then\n'
      '  args="\$args --previous $published"\n'
      '  files=\$(ls $capabilities/*.json 2>/dev/null | paste -sd, -)\n'
      '  if [ -n "\$files" ]; then\n'
      '    args="\$args --keep-for \$files --require-compatible"\n'
      '  fi\n'
      'fi\n'
      'dart run trama_cli:trama export \$args';
}

/// The export of the namespace to publish, relative to the root of the
/// project.
String publishedExport(Project p) =>
    '${p.three ? 'screens/' : ''}$_publishOut/${p.namespace}';

String _indent(String text, int spaces) => [
  for (final line in text.split('\n')) '${' ' * spaces}$line',
].join('\n');

/// The `publish` job of `.github/workflows/trama.yml`: on every push to
/// `main`, after `check`, it exports against the published manifest and
/// publishes. Credentials come from the variables of the repository,
/// through the official login actions (OpenID Connect, no stored key).
String githubPublishJob(Project p) {
  final publish = p.publish!;
  final script = p.three ? '../$publishScriptPath' : publishScriptPath;
  const google =
      '      - uses: google-github-actions/auth@v2\n'
      '        with:\n'
      r'          workload_identity_provider: ${{ vars.TRAMA_GCP_WORKLOAD_IDENTITY_PROVIDER }}'
      '\n'
      r'          service_account: ${{ vars.TRAMA_GCP_SERVICE_ACCOUNT }}'
      '\n';
  final (env, login) = switch (publish) {
    Publish.s3 => (
      const {'TRAMA_S3_BUCKET': 'TRAMA_S3_BUCKET'},
      '      - uses: aws-actions/configure-aws-credentials@v4\n'
          '        with:\n'
          r'          role-to-assume: ${{ vars.TRAMA_AWS_ROLE }}'
          '\n'
          r'          aws-region: ${{ vars.TRAMA_AWS_REGION }}'
          '\n',
    ),
    Publish.gcs => (
      const {'TRAMA_GCS_BUCKET': 'TRAMA_GCS_BUCKET'},
      '$google      - uses: google-github-actions/setup-gcloud@v2\n',
    ),
    Publish.azure => (
      const {
        'TRAMA_AZURE_CONTAINER': 'TRAMA_AZURE_CONTAINER',
        'AZURE_STORAGE_ACCOUNT': 'TRAMA_AZURE_STORAGE_ACCOUNT',
      },
      '      - uses: azure/login@v2\n'
          '        with:\n'
          r'          client-id: ${{ vars.TRAMA_AZURE_CLIENT_ID }}'
          '\n'
          r'          tenant-id: ${{ vars.TRAMA_AZURE_TENANT_ID }}'
          '\n'
          r'          subscription-id: ${{ vars.TRAMA_AZURE_SUBSCRIPTION_ID }}'
          '\n',
    ),
    Publish.firebase => (
      const {
        'TRAMA_FIREBASE_PROJECT': 'TRAMA_FIREBASE_PROJECT',
        'TRAMA_PUBLIC_URL': 'TRAMA_PUBLIC_URL',
      },
      '$google      - run: npm install --global firebase-tools\n',
    ),
  };
  final export =
      'sh $script current > published.json || rm -f published.json\n'
      '${publishExportCommand(p, 'published.json')}';
  return [
    '',
    '  # Publishes the screens to ${publish.label} on every push to main:',
    '  # the files first, manifest.json last. Roll back with',
    '  # `sh $publishScriptPath rollback` (see `history`).',
    '  publish:',
    '    needs: check',
    "    if: github.event_name == 'push' && github.ref == 'refs/heads/main'",
    '    runs-on: ubuntu-latest',
    '    concurrency: trama-publish',
    '    permissions:',
    '      contents: read',
    '      id-token: write',
    '    env:',
    for (final MapEntry(:key, :value) in env.entries)
      '      $key: \${{ vars.$value }}',
    '    steps:',
    '      - uses: actions/checkout@v4',
    '      - uses: subosito/flutter-action@v2',
    '        with:',
    '          channel: stable',
    '          cache: true',
    '      - name: Get the packages',
    '        run: flutter pub get',
    '${login}      - name: Export against the published manifest',
    if (p.three) '        working-directory: screens',
    '        run: |',
    _indent(export, 10),
    '      - name: Publish, the manifest last',
    '        run: sh $publishScriptPath publish ${publishedExport(p)}',
    '',
  ].join('\n');
}

/// The jobs of `.gitlab-ci.yml` that publish on the default branch: the
/// published manifest (in the image of the provider), the export against
/// it (in the Flutter image) and the publication. Credentials come from
/// CI/CD variables.
String gitlabPublishJobs(Project p) {
  final publish = p.publish!;
  final (image, login) = switch (publish) {
    // AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY and AWS_DEFAULT_REGION.
    Publish.s3 => (
      'image:\n    name: amazon/aws-cli:latest\n    entrypoint: [""]',
      null,
    ),
    Publish.gcs => (
      'image: google/cloud-sdk:slim',
      r'gcloud auth activate-service-account --key-file="$GCP_SERVICE_ACCOUNT_KEY"',
    ),
    Publish.azure => (
      'image: mcr.microsoft.com/azure-cli:latest',
      r'az login --service-principal -u "$AZURE_CLIENT_ID" '
          r'-p "$AZURE_CLIENT_SECRET" -t "$AZURE_TENANT_ID" > /dev/null',
    ),
    // GOOGLE_APPLICATION_CREDENTIALS, a variable of type file.
    Publish.firebase => (
      'image: node:22',
      'npm install --global firebase-tools',
    ),
  };
  final loginLine = login == null ? '' : '    - $login\n';
  final export = p.three
      ? '(cd screens\n${publishExportCommand(p, '../published.json')})'
      : publishExportCommand(p, 'published.json');
  return '''

# Publishes the screens to ${publish.label} on the default branch: the
# files first, manifest.json last. Roll back with
# `sh $publishScriptPath rollback` (see `history`).
.trama-publish:
  stage: deploy
  rules:
    - if: \$CI_COMMIT_BRANCH == \$CI_DEFAULT_BRANCH
  resource_group: trama-publish

trama:published:
  extends: .trama-publish
  needs: [trama]
  $image
  script:
$loginLine    - sh $publishScriptPath current > published.json || rm -f published.json
  artifacts:
    paths: [published.json]
    expire_in: 1 day

trama:export:
  extends: .trama-publish
  needs: [trama:published]
  image: ghcr.io/cirruslabs/flutter:stable
  script:
    - flutter pub get
    - |
${_indent(export, 6)}
  artifacts:
    paths: [${publishedExport(p)}/]
    expire_in: 1 day

trama:publish:
  extends: .trama-publish
  needs: [trama:export]
  $image
  script:
$loginLine    - sh $publishScriptPath publish ${publishedExport(p)}
''';
}

/// The publication script, with `{{provider}}` and `{{namespace}}` for
/// the defaults: uploads the files of an export first and switches
/// `manifest.json` last, keeps the last manifests and rolls back to one of
/// them. It runs with `sh` and the official CLI of the provider.
const publishScriptTemplate = r"""
#!/bin/sh
# Publishes the screens exported by `trama export` to S3, Google Cloud
# Storage, Azure Blob Storage or Firebase Hosting, with the official CLI of
# each one (aws, gcloud, az, firebase), and rolls them back.
#
#   sh scripts/trama_publish.sh publish <export dir>   # build/publish/{{namespace}}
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
#   TRAMA_PROVIDER         s3, gcs, azure or firebase (default: {{provider}})
#   TRAMA_NAMESPACE        the namespace of the screens (default: {{namespace}})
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

provider=${TRAMA_PROVIDER:-{{provider}}}
namespace=${TRAMA_NAMESPACE:-{{namespace}}}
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
""";
