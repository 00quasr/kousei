#!/usr/bin/env bash
# Time Machine backup target on the agent server (Samba, only reachable over Tailscale via the firewall)
#
#   sudo bash timemachine-setup.sh /dev/sdX
#
# ERASES the given disk completely. Find the right one first with:
#   lsblk -o NAME,MODEL,SIZE,MOUNTPOINTS
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "✗ Run with sudo."; exit 1; }

DISK=${1:-}
MOUNT=/srv/timemachine
MAX_SIZE=1.6T   # leaves headroom on a 2 TB drive

# --- Safety checks -----------------------------------------------------------
[[ -b "$DISK" ]] || { echo "✗ Usage: sudo bash $0 /dev/sdX"; exit 1; }
[[ "$(lsblk -dno TYPE "$DISK")" == disk ]] || { echo "✗ $DISK is not a whole disk."; exit 1; }
if lsblk -no MOUNTPOINTS "$DISK" | grep -q .; then
  echo "✗ $DISK (or a partition on it) is mounted, possibly the system disk:"
  lsblk -o NAME,SIZE,MOUNTPOINTS "$DISK"; exit 1
fi

apt-get install -y smartmontools samba >/dev/null
echo
lsblk -dno NAME,MODEL,SIZE "$DISK"
echo "Disk health: $(smartctl -H "$DISK" | grep -iE 'result|status' | head -1 | sed 's/.*: //')"
echo
read -rp "Type YES to ERASE $DISK and use it for Time Machine: " ok
[[ "$ok" == YES ]] || { echo "Aborted."; exit 1; }

# --- Format and mount --------------------------------------------------------
wipefs -a "$DISK" >/dev/null
mkfs.ext4 -F -L timemachine "$DISK" >/dev/null
mkdir -p "$MOUNT"
grep -q 'LABEL=timemachine' /etc/fstab || \
  echo "LABEL=timemachine $MOUNT ext4 defaults,nofail 0 2" >> /etc/fstab
systemctl daemon-reload
mount "$MOUNT"
echo "✓ $DISK formatted and mounted at $MOUNT"

# --- Backup user (no shell, no SSH) ------------------------------------------
id timemachine >/dev/null 2>&1 || useradd -M -s /usr/sbin/nologin timemachine
chown timemachine:timemachine "$MOUNT"
chmod 700 "$MOUNT"
echo "→ Set the password your Mac will use to connect:"
smbpasswd -a timemachine

# --- Samba with Apple extensions ---------------------------------------------
[[ -f /etc/samba/smb.conf.orig ]] || cp /etc/samba/smb.conf /etc/samba/smb.conf.orig
cat > /etc/samba/smb.conf <<EOF
[global]
   server role = standalone server
   server min protocol = SMB3
   map to guest = never
   vfs objects = catia fruit streams_xattr
   fruit:metadata = stream
   fruit:model = MacSamba
   fruit:posix_rename = yes
   fruit:veto_appledouble = no
   fruit:nfs_aces = no
   fruit:wipe_intentionally_left_blank_rfork = yes
   fruit:delete_empty_adfiles = yes
   log file = /var/log/samba/%m.log
   max log size = 1000

[TimeMachine]
   path = $MOUNT
   valid users = timemachine
   read only = no
   fruit:time machine = yes
   fruit:time machine max size = $MAX_SIZE
EOF
testparm -s >/dev/null 2>&1 || { echo "✗ Samba config invalid (see: testparm -s)"; exit 1; }
systemctl enable --now smbd >/dev/null
systemctl restart smbd
systemctl disable --now nmbd >/dev/null 2>&1 || true

echo
echo "✓ Time Machine share ready: smb://$(hostname)/TimeMachine (user: timemachine)"
echo "  Reachable only over Tailscale; the firewall blocks it on the local network."
