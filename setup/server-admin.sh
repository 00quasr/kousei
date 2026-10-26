#!/usr/bin/env bash
# Agent server admin setup (Ubuntu Server 26.04). Run as your admin user with sudo.
#
#   sudo bash server-admin.sh base     packages, always-on, battery limit, Tailscale, user "dev"
#   sudo bash server-admin.sh harden   SSH keys only, firewall Tailscale-only (run over Tailscale!)
#   sudo bash server-admin.sh extras   resource caps, Claude sandbox fix, rootless Docker pieces, tuning
#
# Safe to run more than once.
set -euo pipefail

ADMIN_USER="${SUDO_USER:-}"
DEV_USER="dev"
SETUP_DIR="$(cd "$(dirname "$0")/.." && pwd)"   # the kousei folder

die()  { echo "✗ $*" >&2; exit 1; }
ok()   { echo "✓ $*"; }
note() { echo "! $*"; }

[[ $EUID -eq 0 ]] || die "Run with sudo."
[[ -n "$ADMIN_USER" && "$ADMIN_USER" != root ]] || die "Start it with sudo from your normal admin account, not as root."

cpu_arch() {
  case "$(uname -m)" in
    x86_64) echo amd64 ;;
    aarch64|arm64) echo arm64 ;;
    *) die "Unknown architecture: $(uname -m)" ;;
  esac
}

copy_keys_to_dev() {
  local src="/home/$ADMIN_USER/.ssh/authorized_keys"
  [[ -s "$src" ]] || return 1
  install -d -m 700 -o "$DEV_USER" -g "$DEV_USER" "/home/$DEV_USER/.ssh"
  install -m 600 -o "$DEV_USER" -g "$DEV_USER" "$src" "/home/$DEV_USER/.ssh/authorized_keys"
}

base() {
  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y openssh-server git tmux build-essential curl jq python3 \
    bubblewrap socat age podman ufw earlyoom unattended-upgrades htop btop mosh lm-sensors smartmontools
  apt-get install -y gh || note "gh not in the package repo, see cli.github.com"
  ok "Packages installed"

  if ! command -v sops >/dev/null; then
    local v; v=$(curl -fsSL https://api.github.com/repos/getsops/sops/releases/latest | jq -r .tag_name)
    curl -fsSL -o /usr/local/bin/sops "https://github.com/getsops/sops/releases/download/${v}/sops-${v}.linux.$(cpu_arch)"
    chmod +x /usr/local/bin/sops
  fi
  ok "sops $(sops --version 2>/dev/null | head -1)"

  install -d /etc/systemd/logind.conf.d
  cat > /etc/systemd/logind.conf.d/agent-host.conf <<'EOF'
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
EOF
  systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target >/dev/null
  ok "Never sleeps, lid is ignored (after the next reboot)"

  local bat=""
  for f in /sys/class/power_supply/BAT*/charge_control_end_threshold; do
    [[ -e "$f" ]] && { bat="$f"; break; }
  done
  if [[ -n "$bat" ]]; then
    cat > /etc/systemd/system/battery-limit.service <<EOF
[Unit]
Description=Battery charge limit 80%
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'echo 80 > $bat'

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable --now battery-limit.service >/dev/null
    ok "Battery charge limit 80%"
  else
    note "No kernel charge limit, set it in the BIOS or vendor tool"
  fi

  cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF
  systemctl enable --now earlyoom >/dev/null
  systemctl enable --now ssh >/dev/null
  ok "Security updates, earlyoom and SSH active"

  command -v tailscale >/dev/null || curl -fsSL https://tailscale.com/install.sh | sh
  if ! tailscale status >/dev/null 2>&1; then
    echo "→ Open the login link below on your Mac."
    tailscale up
  fi
  ok "Tailscale connected as $(tailscale status --self --json 2>/dev/null | jq -r .Self.HostName)"

  id "$DEV_USER" >/dev/null 2>&1 || adduser --disabled-password --gecos "" "$DEV_USER"
  for g in sudo docker; do gpasswd -d "$DEV_USER" "$g" >/dev/null 2>&1 || true; done
  copy_keys_to_dev && ok "SSH key copied to $DEV_USER" \
    || note "No SSH key for $ADMIN_USER yet: run ssh-copy-id from the Mac, then 'harden'"
  rm -rf "/home/$DEV_USER/kousei"
  cp -r "$SETUP_DIR" "/home/$DEV_USER/kousei"
  chown -R "$DEV_USER:$DEV_USER" "/home/$DEV_USER/kousei"
  ok "User $DEV_USER ready (no sudo, no docker), kousei copied to /home/$DEV_USER/kousei"

  echo
  echo "Next: Tailscale admin console → $(hostname) → Disable key expiry."
  echo "Then from the Mac: ssh laptop-admin, and: sudo bash ~/kousei/setup/server-admin.sh harden"
}

harden() {
  local keys="/home/$ADMIN_USER/.ssh/authorized_keys"
  [[ -s "$keys" ]] || die "No SSH key for $ADMIN_USER. First from the Mac: ssh-copy-id $ADMIN_USER@<IP>"
  ip link show tailscale0 >/dev/null 2>&1 || die "Tailscale is not running. Run 'base' first."

  local from; from=$(who -m | sed -n 's/.*(\(.*\)).*/\1/p')
  if [[ -n "$from" && ! "$from" =~ ^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\. \
        && ! "$from" =~ ^fd7a:115c:a1e0: && ! "$from" =~ \.ts\.net$ ]]; then
    die "Connected from $from, not over Tailscale. Reconnect with 'ssh laptop-admin' and run again."
  fi

  copy_keys_to_dev || die "Could not copy the key for $DEV_USER."

  cat > /etc/ssh/sshd_config.d/00-agent-host.conf <<EOF
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
AllowUsers $ADMIN_USER $DEV_USER
EOF
  sshd -t || die "SSH config invalid, nothing restarted."
  systemctl restart ssh
  ok "SSH: keys only, no root, only $ADMIN_USER and $DEV_USER"

  ufw default deny incoming >/dev/null
  ufw default allow outgoing >/dev/null
  ufw allow in on tailscale0 >/dev/null
  ufw --force enable >/dev/null
  ok "Firewall: incoming only over Tailscale"

  echo
  echo "IMPORTANT: keep this window open and test in a NEW Mac terminal:"
  echo "  ssh laptop        (as $DEV_USER)"
  echo "  ssh laptop-admin  (as $ADMIN_USER)"
  echo "If both work: sudo bash ~/kousei/setup/server-admin.sh extras"
}

extras() {
  local duid; duid=$(id -u "$DEV_USER")
  export DEBIAN_FRONTEND=noninteractive

  # Resource caps for everything dev runs (agents, builds, containers)
  loginctl enable-linger "$DEV_USER"
  # sized for 64 GB RAM and 8 CPU threads; leave the admin user room to log in and fix things
  systemctl set-property "user-$duid.slice" MemoryHigh=50G MemoryMax=54G CPUQuota=700% TasksMax=8192
  ok "dev capped at 54 GB RAM and 7 of 8 CPU threads; linger on"

  # Claude Code sandbox: Ubuntu's bwrap profile blocks the nested namespace the sandbox needs
  if [[ -f /etc/apparmor.d/bwrap-userns-restrict ]]; then
    ln -sf /etc/apparmor.d/bwrap-userns-restrict /etc/apparmor.d/disable/
    apparmor_parser -R /etc/apparmor.d/bwrap-userns-restrict 2>/dev/null || true
  fi
  rm -f /etc/apparmor.d/local/unpriv_bwrap
  cat > /etc/apparmor.d/bwrap <<'EOF'
abi <abi/4.0>,
include <tunables/global>

profile bwrap /usr/bin/bwrap flags=(unconfined) {
  userns,
  include if exists <local/bwrap>
}
EOF
  apparmor_parser -r /etc/apparmor.d/bwrap
  systemctl reload apparmor
  ok "Claude Code sandbox allowed by AppArmor"

  # Rootless Docker for dev (the root Docker daemon stays off)
  apt-get install -y docker.io rootlesskit uidmap slirp4netns dbus-user-session >/dev/null
  systemctl disable --now docker.service docker.socket containerd >/dev/null 2>&1 || true
  gpasswd -d "$DEV_USER" docker >/dev/null 2>&1 || true
  ok "Rootless Docker pieces installed, root Docker off (dev sets it up in its own script)"

  # Boot: don't wait for an unplugged network cable
  mkdir -p /etc/systemd/system/systemd-networkd-wait-online.service.d
  cat > /etc/systemd/system/systemd-networkd-wait-online.service.d/override.conf <<'EOF'
[Service]
ExecStart=
ExecStart=/usr/lib/systemd/systemd-networkd-wait-online --any
EOF
  systemctl daemon-reload
  systemctl reset-failed
  echo 'vm.swappiness=10' > /etc/sysctl.d/99-swappiness.conf
  sysctl --system >/dev/null
  ok "Boot waits for any one network; less eager swapping"

  # Ghostty / cmux terminal type for every user (copied there from the Mac before)
  if [[ -f /home/$ADMIN_USER/.terminfo/x/xterm-ghostty ]]; then
    install -D -m 644 "/home/$ADMIN_USER/.terminfo/x/xterm-ghostty" /etc/terminfo/x/xterm-ghostty
    ok "Ghostty terminal type installed system-wide"
  else
    note "Ghostty terminfo not found for $ADMIN_USER (skip if you don't use Ghostty/cmux)"
  fi

  echo
  echo "Next: sudo reboot. Then from the Mac: ssh laptop, and: bash ~/kousei/setup/server-dev.sh"
}

case "${1:-}" in
  base)   base ;;
  harden) harden ;;
  extras) extras ;;
  *) echo "Usage: sudo bash $0 base | harden | extras"; exit 1 ;;
esac
