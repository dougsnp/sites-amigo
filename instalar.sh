#!/usr/bin/env bash
# Instala os 2 sites do amigo no Caddy desta VPS, sem alterar os sites existentes.
# Uso: cd /root/sites-amigo && bash instalar.sh
set -euo pipefail
cd "$(dirname "$0")"
CF=/etc/caddy/Caddyfile
[ -f "$CF" ] || { echo "ERRO: $CF nao encontrado. Nada foi alterado."; exit 1; }
for d in maronezzi.com pousadaflutuante.com.br; do
  if grep -qs "$d" "$CF"; then echo "ERRO: $d ja aparece no $CF. Nada foi alterado."; exit 1; fi
done
BK="$CF.antes-amigo-$(date +%Y%m%d%H%M%S)"
cp -a "$CF" "$BK"
mkdir -p /var/www/amigo /etc/caddy/amigo
for d in maronezzi.com pousadaflutuante.com.br; do
  rm -rf "/var/www/amigo/$d"; cp -r "$d" "/var/www/amigo/$d"
done
chown -R root:root /var/www/amigo
find /var/www/amigo -type d -exec chmod 755 {} +; find /var/www/amigo -type f -exec chmod 644 {} +
cp amigo.caddy /etc/caddy/amigo/sites.caddy
grep -q '^import /etc/caddy/amigo/\*.caddy' "$CF" || printf '\n# Sites do amigo (isolados)\nimport /etc/caddy/amigo/*.caddy\n' >> "$CF"
if ! caddy validate --config "$CF" --adapter caddyfile; then
  cp -a "$BK" "$CF"; rm -f /etc/caddy/amigo/sites.caddy
  echo "ERRO: config invalida. Caddyfile restaurado, Caddy nao foi recarregado."; exit 1
fi
if systemctl is-active --quiet caddy; then systemctl reload caddy; else caddy reload --config "$CF" --adapter caddyfile; fi
echo
echo "OK: sites instalados. Backup do Caddyfile antigo: $BK"
for d in maronezzi.com pousadaflutuante.com.br; do
  printf '%s -> ' "$d"; curl -s -o /dev/null -w '%{http_code}\n' -H "Host: $d" http://127.0.0.1/
done
echo "(308 = Caddy respondendo e redirecionando para https; o certificado sai quando o DNS apontar para 189.24.43.224)"
