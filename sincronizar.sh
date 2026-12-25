#!/usr/bin/env bash
# Copia os sites do repositorio para a VPS quando ha versao nova.
# So troca arquivos dentro de $BASE. Nunca executa nada que venha do repositorio.
set -euo pipefail
REPO="dougsnp/sites-amigo"
BASE="${BASE:-/var/www/amigo}"
ESTADO="${ESTADO:-/var/lib/sites-amigo}"
sha="$(curl -fsS -m 30 -H 'Accept: application/vnd.github.sha' "https://api.github.com/repos/$REPO/commits/main")" \
  || { echo "Repositorio inacessivel agora. Nada mudou."; exit 0; }
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "ERRO: resposta inesperada do GitHub. Nada mudou."; exit 1; }
[ "$(cat "$ESTADO/versao" 2>/dev/null || true)" = "$sha" ] && exit 0
T="$(mktemp -d "$BASE/.novo.XXXXXX")"; trap 'rm -rf "$T"' EXIT
curl -fsSL -m 180 "https://github.com/$REPO/archive/$sha.tar.gz" | tar -xz --no-same-owner --strip-components=1 -C "$T"
SITES="maronezzi.com pousadaflutuante.com.br"
for d in $SITES; do
  grep -qi '</html>' "$T/$d/index.html" || { echo "ERRO: $d veio incompleto. Nada mudou."; exit 1; }
  [ -z "$(find "$T/$d" ! -type f ! -type d -print -quit)" ] || { echo "ERRO: $d tem arquivo nao permitido. Nada mudou."; exit 1; }
  [ -d "$BASE/$d" ] || { echo "ERRO: $BASE/$d nao existe. Nada mudou."; exit 1; }
done
for d in $SITES; do
  diff -rq "$T/$d" "$BASE/$d" >/dev/null && continue
  find "$T/$d" -type d -exec chmod 755 {} +; find "$T/$d" -type f -exec chmod 644 {} +
  mkdir -p "$BASE/.anteriores"; bk="$BASE/.anteriores/$d-$(date +%Y%m%d%H%M%S)"
  mv "$BASE/$d" "$bk"
  mv "$T/$d" "$BASE/$d" || { mv "$bk" "$BASE/$d"; echo "ERRO: $d voltou para a versao anterior."; exit 1; }
  echo "OK: $d atualizado (${sha:0:7}). Anterior em $bk"
done
echo "$sha" > "$ESTADO/versao"
