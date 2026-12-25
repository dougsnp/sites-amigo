#!/usr/bin/env bash
# Troca so os arquivos do maronezzi.com. Nao mexe no Caddy, na pousada nem nos outros sites.
set -euo pipefail
cd "$(dirname "$0")"
BASE="${BASE:-/var/www/amigo}"
D="$BASE/maronezzi.com"
[ -f maronezzi.com/index.html ] || { echo "ERRO: arquivos novos nao encontrados. Nada foi alterado."; exit 1; }
[ -d "$D" ] || { echo "ERRO: $D nao existe nesta VPS. Nada foi alterado."; exit 1; }
BK="$BASE/maronezzi.com.antes-$(date +%Y%m%d%H%M%S)"
NOVO="$(mktemp -d "$BASE/.novo.XXXXXX")"
cp -r maronezzi.com/. "$NOVO/"
find "$NOVO" -type d -exec chmod 755 {} +; find "$NOVO" -type f -exec chmod 644 {} +
mv "$D" "$BK"
mv "$NOVO" "$D" || { mv "$BK" "$D"; echo "ERRO: versao anterior restaurada."; exit 1; }
echo "OK: maronezzi.com atualizado"
echo "Para voltar a versao anterior: mv $D $D.novo && mv $BK $D"
