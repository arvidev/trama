#!/usr/bin/env bash
# trama 0.0.7: push main to GitHub, create the GitHub release and publish the
# six packages on pub.dev. The VS Code extension did not change (0.1.1).
#
# Run from the repository root:
#   bash ./release-0.0.7.sh
#
# Every step that changes something outside this machine asks first.
# The current history is saved to a git bundle in ~/ before anything changes.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GH_REPO="arvidev/trama"
VERSION="0.0.7"
# Order matters: each package is published after the ones it depends on.
PACKAGES=(trama_lint trama_core trama trama_flutter trama_components trama_cli)
BUNDLE="$HOME/trama-history-$(date +%Y%m%d-%H%M%S).bundle"

cd "$REPO"

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
fail() { printf '\n\033[1;31mERRO: %s\033[0m\n' "$*" >&2; exit 1; }
ask() {
  local answer
  printf '\n\033[1;33m%s [s/N] \033[0m' "$1"
  read -r answer
  [[ "$answer" =~ ^[sS]$ ]]
}

# --- 1. Pre-flight -----------------------------------------------------------
step "1/6 Conferindo o ambiente"
command -v flutter >/dev/null || fail "flutter não encontrado"
command -v gh >/dev/null || fail "gh não encontrado"
gh auth status >/dev/null 2>&1 || fail "gh sem login: rode 'gh auth login'"
[[ "$(git branch --show-current)" == "main" ]] || fail "não está na main"
[[ -z "$(git status --porcelain --untracked-files=no)" ]] || fail "há mudanças não commitadas"
git fetch -q origin
git merge-base --is-ancestor origin/main main ||
  fail "a origin/main tem commits que a main local não tem; nada foi alterado"
git rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null &&
  fail "a tag v$VERSION já existe"
for p in "${PACKAGES[@]}"; do
  v=$(sed -n 's/^version: //p' "packages/$p/pubspec.yaml")
  [[ "$v" == "$VERSION" ]] || fail "packages/$p está em $v, não em $VERSION"
  head -1 "packages/$p/CHANGELOG.md" | grep -qx "## $VERSION" ||
    fail "packages/$p/CHANGELOG.md não começa com '## $VERSION'"
  code=$(curl -s -o /dev/null -w '%{http_code}' "https://pub.dev/api/packages/$p/versions/$VERSION")
  [[ "$code" == "404" ]] || fail "$p $VERSION já existe no pub.dev (HTTP $code)"
done
AHEAD=$(git rev-list --count origin/main..main)
echo "   ok: main limpa, $AHEAD commit(s) à frente da origin/main, seis pacotes em $VERSION"

# --- 2. Backup ---------------------------------------------------------------
step "2/6 Guardando o histórico atual em $BUNDLE"
git bundle create "$BUNDLE" --all
echo "   para recuperar: git clone $BUNDLE trama-antigo"

# --- 3. Dry-run before touching anything remote ------------------------------
step "3/6 Conferindo a aba do DevTools dentro do trama_flutter"
(
  cd packages/trama_devtools_tab
  flutter pub get >/dev/null
  dart run devtools_extensions validate --package=../trama_flutter
)

step "4/6 Dry-run de publicação dos seis pacotes"
flutter pub get >/dev/null
for p in "${PACKAGES[@]}"; do
  echo "   -- $p"
  (cd "packages/$p" && dart pub publish --dry-run) || fail "dry-run falhou em $p"
done
[[ -z "$(git status --porcelain --untracked-files=no)" ]] ||
  fail "o dry-run mudou arquivos versionados (git status); commite e rode de novo"
git tag "v$VERSION" HEAD

# --- 5. Push and GitHub release ----------------------------------------------
step "5/6 GitHub"
if ask "Enviar a main e a tag v$VERSION para o $GH_REPO (git push, sem --force)?"; then
  git push origin main
  git push origin "v$VERSION"
  echo "   push feito"
else
  echo "   push pulado. A tag v$VERSION ficou só local; o histórico anterior está em $BUNDLE"
  exit 0
fi
if ask "Criar o release v$VERSION no GitHub?"; then
  gh release create "v$VERSION" \
    --repo "$GH_REPO" \
    --title "trama $VERSION" \
    --notes "trama $VERSION: um site de documentação novo (https://trama.arvidev.com), trama server e trama deploy --local (um servidor local para testes, em Docker), e o trama mcp no protocolo MCP stateless (2026-07-28). Notas de cada pacote no CHANGELOG.md dele. A extensão do VS Code continua na 0.1.1 (release v0.0.6)."
  echo "   release criado"
else
  echo "   release pulado"
fi

# --- 6. Publish --------------------------------------------------------------
step "6/6 pub.dev"
if ask "Publicar ${PACKAGES[*]} na versão $VERSION? (não dá para despublicar)"; then
  for p in "${PACKAGES[@]}"; do
    echo "   -- publicando $p"
    (cd "packages/$p" && dart pub publish --force) || fail "falhou ao publicar $p (os anteriores já foram)"
  done
else
  echo "   publicação pulada"
  exit 0
fi

step "Pronto"
for p in "${PACKAGES[@]}"; do echo "   https://pub.dev/packages/$p/versions/$VERSION"; done
echo "   https://github.com/$GH_REPO/releases/tag/v$VERSION"
echo
echo "Histórico anterior guardado em: $BUNDLE"
