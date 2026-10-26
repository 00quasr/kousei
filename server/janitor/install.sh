#!/usr/bin/env bash
# Installs agent-janitor with a daily timer (05:30).
#   sudo bash install.sh            install
#   sudo bash install.sh remove     uninstall
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "✗ Run with sudo."; exit 1; }

if [[ "${1:-}" == "remove" ]]; then
  systemctl disable --now agent-janitor.timer 2>/dev/null || true
  rm -f /etc/systemd/system/agent-janitor.{service,timer} /usr/local/sbin/agent-janitor
  systemctl daemon-reload
  echo "✓ Removed (config and logs kept in /etc and /var/log)."; exit 0
fi

install -m 755 "$(dirname "$0")/agent-janitor" /usr/local/sbin/agent-janitor

[[ -f /etc/agent-janitor.conf ]] || cat > /etc/agent-janitor.conf <<'EOF'
# agent-janitor settings (defaults shown)
#MAX_AGE_HOURS=12
#IDLE_CPU_TICKS=5
#PATTERN='node|next-server|chrome|chromium|vite|esbuild|playwright|tsx|jest|vitest|webpack|turbo'
#PRUNE_CONTAINERS=yes
#NTFY_TOPIC=pick-a-long-random-name
EOF

cat > /etc/systemd/system/agent-janitor.service <<'EOF'
[Unit]
Description=agent janitor: health check and safe cleanup

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/agent-janitor --apply
Nice=10
IOSchedulingClass=idle
EOF

cat > /etc/systemd/system/agent-janitor.timer <<'EOF'
[Unit]
Description=Run agent janitor daily

[Timer]
OnCalendar=*-*-* 05:30
RandomizedDelaySec=15m
Persistent=true

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now agent-janitor.timer >/dev/null
echo "✓ Installed. Next run: $(systemctl show agent-janitor.timer -p NextElapseUSecRealtime --value)"
echo "  Try a dry run first: sudo agent-janitor"
