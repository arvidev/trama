---
title: Publicar numa CDN
description: Scripts prontos que publicam as telas exportadas no Amazon S3, Google Cloud Storage, Azure Blob Storage ou Firebase Hosting com as CLIs oficiais, e fazem rollback.
---

# Publicar numa CDN

O `trama export` grava uma pasta por namespace: `files/`, cujos nomes
trazem o hash e nunca mudam, e `manifest.json`, o único arquivo que o app
lê de novo. Publicar é subir essa pasta de modo que um app nunca veja uma
publicação pela metade. O `trama create` grava um script que faz isso com
a CLI oficial do seu armazenamento, e um job de CI que o executa:

```bash
trama create shop --ci github --publish s3   # ou gcs, azure, firebase
```

| Provedor | `--publish` | CLI |
|---|---|---|
| Amazon S3 | `s3` | `aws` |
| Google Cloud Storage | `gcs` | `gcloud` |
| Azure Blob Storage | `azure` | `az` |
| Firebase Hosting | `firebase` | `firebase` |

Ele adiciona `scripts/trama_publish.sh` e, com `--ci github` ou
`--ci gitlab`, um job que publica a cada push na branch principal. Num
projeto que já existe, copie [o script](#the-script) para
`scripts/trama_publish.sh` e defina `TRAMA_PROVIDER` e `TRAMA_NAMESPACE`.

## Como uma publicação funciona {#how-a-publication-works}

O bucket (ou contêiner, ou site) guarda, em
`<TRAMA_PREFIX>/<namespace>/` (`trama/shop/`):

```text
trama/shop/files/home.5713e4190c7c.json   nunca mudam, em cache por um ano
trama/shop/manifest.json                  o que os apps leem, em cache por 60 s
trama/shop/manifests/<id>.json            os últimos 10 manifestos publicados
trama/shop/manifests/index.txt            os ids deles, do mais antigo ao mais novo
```

`sh scripts/trama_publish.sh publish <export>`:

1. sobe `files/` (`Cache-Control: public, max-age=31536000, immutable`);
2. guarda uma cópia do manifesto em `manifests/<id>.json`, onde o id é a
   hora e o começo do SHA-256 dele (`20261207T120000Z-0eb663c40a3c`), e a
   lista em `manifests/index.txt`;
3. troca o `manifest.json` (`max-age=60`): uma escrita só, então um app lê
   o manifesto antigo ou o novo, e todo arquivo que o novo lista já está
   lá;
4. apaga as cópias além de `TRAMA_KEEP` (10). Arquivos nunca são
   apagados: versões antigas do app ainda podem abrir candidatos antigos.
   Uma regra de ciclo de vida do bucket pode expirar os arquivos que
   nenhum manifesto guardado lista, se você precisar.

`sh scripts/trama_publish.sh rollback` grava a cópia anterior de volta em
`manifest.json`; `rollback <id>` escolhe uma, `history` lista as cópias
com `*` na que está no ar, e `current` mostra o manifesto no ar. Os apps
veem a mudança quando a cópia deles do manifesto expira
(`manifestMaxAge` no app, 5 minutos por padrão) e o cache da CDN do
`manifest.json` também.

**Firebase Hosting** não grava um arquivo sozinho: cada deploy troca o
site de uma vez. O script monta a exportação nova mais os manifestos
guardados e todo arquivo que eles listam (lidos do site no ar em
`TRAMA_PUBLIC_URL`) e faz o deploy dessa pasta como uma release; um
rollback faz o mesmo com o manifesto escolhido. Use um site do Hosting só
para as telas de um namespace (`TRAMA_FIREBASE_SITE`): um deploy remove o
que mais o site tiver.

## O app {#the-app}

Aponte a fonte remota do `buildTrama()` para a URL pública do prefixo,
como em [Publique as telas](../tutorials/publish.md#read-the-screens-from-a-cdn):

```dart
remote: TramaDev.sourceOr(
  HttpTramaSource(Uri.parse('https://cdn.example.com/trama/')),
),
```

O bucket, contêiner ou site precisa ser legível por HTTPS, direto ou por
uma CDN que mantenha o `Cache-Control` de cada arquivo.

## O job de CI {#the-ci-job}

Na branch principal, depois das verificações, o job baixa o manifesto no
ar (`current`), exporta contra ele para os candidatos antigos ficarem
(`--previous`, mais `--keep-for app/capabilities/*.json
--require-compatible` quando essa pasta já tem arquivos) e publica a
exportação. Dois jobs nunca rodam ao mesmo tempo (`concurrency` no
GitHub, `resource_group` no GitLab).

O GitHub entra com OpenID Connect pelas actions oficiais; nenhuma chave
fica guardada. Defina estas variáveis do repositório (Settings, Secrets
and variables, Variables):

| Provedor | Variáveis |
|---|---|
| `s3` | `TRAMA_S3_BUCKET`, `TRAMA_AWS_ROLE` (um papel que confia no GitHub), `TRAMA_AWS_REGION` |
| `gcs` | `TRAMA_GCS_BUCKET`, `TRAMA_GCP_WORKLOAD_IDENTITY_PROVIDER`, `TRAMA_GCP_SERVICE_ACCOUNT` |
| `azure` | `TRAMA_AZURE_CONTAINER`, `TRAMA_AZURE_STORAGE_ACCOUNT`, `TRAMA_AZURE_CLIENT_ID`, `TRAMA_AZURE_TENANT_ID`, `TRAMA_AZURE_SUBSCRIPTION_ID` |
| `firebase` | `TRAMA_FIREBASE_PROJECT`, `TRAMA_PUBLIC_URL` (`https://<site>.web.app`), `TRAMA_GCP_WORKLOAD_IDENTITY_PROVIDER`, `TRAMA_GCP_SERVICE_ACCOUNT` |

O GitLab executa três jobs no stage `deploy`: o manifesto no ar (na imagem
da CLI), a exportação (na imagem do Flutter) e a publicação. Defina as
variáveis de CI/CD:

| Provedor | Imagem | Variáveis |
|---|---|---|
| `s3` | `amazon/aws-cli` | `TRAMA_S3_BUCKET`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION` |
| `gcs` | `google/cloud-sdk:slim` | `TRAMA_GCS_BUCKET`, `GCP_SERVICE_ACCOUNT_KEY` (uma variável do tipo arquivo) |
| `azure` | `mcr.microsoft.com/azure-cli` | `TRAMA_AZURE_CONTAINER`, `AZURE_STORAGE_ACCOUNT`, `AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET`, `AZURE_TENANT_ID` |
| `firebase` | `node:22` | `TRAMA_FIREBASE_PROJECT`, `TRAMA_PUBLIC_URL`, `GOOGLE_APPLICATION_CREDENTIALS` (uma variável do tipo arquivo) |

A identidade precisa ler, gravar e apagar objetos sob o prefixo (no
Firebase, fazer deploy do Hosting).

## Executar à mão {#run-it-by-hand}

Com a CLI do provedor logada, na raiz do projeto:

```bash
cd screens
trama export --out build/publish
cd ..
TRAMA_S3_BUCKET=my-bucket sh scripts/trama_publish.sh publish screens/build/publish/shop
TRAMA_S3_BUCKET=my-bucket sh scripts/trama_publish.sh history
TRAMA_S3_BUCKET=my-bucket sh scripts/trama_publish.sh rollback
```

Para fazer rollback pelo CI, rode o mesmo comando num job manual
(`workflow_dispatch` no GitHub, um job do GitLab com `when: manual`) com
as credenciais do job de publicação.

## O script {#the-script}

O que o `trama create shop --publish s3` grava; os outros provedores só
mudam os padrões das primeiras configurações.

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
