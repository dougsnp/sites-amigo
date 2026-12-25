#!/usr/bin/env bash
# Rode uma vez como root. Liga a atualizacao automatica dos 2 sites, a cada 5 minutos.
# Nao mexe no Caddy, no firewall nem nos outros sites. Desligar: systemctl disable --now sites-amigo.timer
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "ERRO: rode como root. Nada foi alterado."; exit 1; }
[ -d /var/www/amigo ] || { echo "ERRO: /var/www/amigo nao existe. Nada foi alterado."; exit 1; }
install -m 755 sincronizar.sh /usr/local/sbin/sites-amigo-sincronizar
cat > /etc/systemd/system/sites-amigo.service <<'U'
[Unit]
Description=Atualiza maronezzi.com e pousadaflutuante.com.br a partir do GitHub
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/sites-amigo-sincronizar
StateDirectory=sites-amigo
ProtectSystem=strict
ReadWritePaths=/var/www/amigo
ProtectHome=yes
PrivateTmp=yes
NoNewPrivileges=yes
U
cat > /etc/systemd/system/sites-amigo.timer <<'U'
[Unit]
Description=Procura versao nova dos sites a cada 5 minutos

[Timer]
OnBootSec=2min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
U
systemctl daemon-reload
systemctl start sites-amigo.service || { journalctl -u sites-amigo.service -n 15 --no-pager; echo "ERRO: a primeira atualizacao falhou, e a automatica nao foi ligada."; exit 1; }
systemctl enable --now sites-amigo.timer
journalctl -u sites-amigo.service -n 5 --no-pager -o cat
echo "PRONTO: atualizacao automatica ligada"
