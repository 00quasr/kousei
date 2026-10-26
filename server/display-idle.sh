#!/usr/bin/env bash
# Laptop display: backlight off after N minutes without touchpad use, back on when you touch it.
#
#   sudo bash display-idle-setup.sh            set up (default: 5 minutes, touchpad + TrackPoint wake it)
#   sudo bash display-idle-setup.sh remove     undo
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "✗ Run with sudo."; exit 1; }

if [[ "${1:-}" == "remove" ]]; then
  systemctl disable --now display-idle 2>/dev/null || true
  rm -f /etc/systemd/system/display-idle.service /usr/local/sbin/display-idle
  systemctl daemon-reload
  echo "✓ Removed, display stays on."
  exit 0
fi

apt-get install -y python3-evdev >/dev/null

cat > /usr/local/sbin/display-idle <<'EOF'
#!/usr/bin/env python3
"""Turn the backlight off after IDLE seconds without input from wake devices; turn it on at the next touch."""
import glob, os, re, select, time
import evdev

IDLE = int(os.environ.get("IDLE_SECONDS", "300"))
WAKE = re.compile(os.environ.get("WAKE_DEVICES", "touchpad|trackpoint"), re.I)
BL = glob.glob("/sys/class/backlight/*")[0]

def read(name):
    with open(f"{BL}/{name}") as f:
        return f.read().strip()

def write(name, value):
    with open(f"{BL}/{name}", "w") as f:
        f.write(str(value))

def wake_devices():
    devs = []
    for path in evdev.list_devices():
        d = evdev.InputDevice(path)
        if WAKE.search(d.name):
            devs.append(d)
        else:
            d.close()
    return devs

devs = wake_devices()
print("wake devices:", [d.name for d in devs] or "none found", flush=True)
saved = read("brightness")
on, last = True, time.time()

while True:
    if not devs:
        time.sleep(30)
        devs = wake_devices()
        continue
    ready, _, _ = select.select(devs, [], [], 5)
    if ready:
        try:
            for d in ready:
                for _ in d.read():
                    pass
        except OSError:  # device vanished, rescan
            devs = wake_devices()
        last = time.time()
        if not on:
            write("brightness", saved)
            on = True
    elif on and time.time() - last > IDLE:
        saved = read("brightness")  # keep whatever brightness you set
        write("brightness", 0)
        on = False
EOF
chmod 755 /usr/local/sbin/display-idle

cat > /etc/systemd/system/display-idle.service <<'EOF'
[Unit]
Description=Laptop display off when idle, on at touchpad touch
After=multi-user.target

[Service]
Environment=IDLE_SECONDS=300
Environment=WAKE_DEVICES=touchpad|trackpoint
ExecStart=/usr/local/sbin/display-idle
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now display-idle >/dev/null
sleep 1
journalctl -u display-idle -n 3 --no-pager -o cat
echo "✓ Display turns off after 5 minutes without touchpad use and comes back when you touch it."
