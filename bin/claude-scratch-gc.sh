#!/bin/bash
# Frees /tmp (RAM-backed tmpfs, ~1M inode limit) from rebuildable build output in
# Claude session scratchpads. Only touches a session folder when nothing in it
# (outside the bulky folders) changed for MIN_IDLE minutes and no process runs inside it.
# Removes only node_modules, .next, test-results, playwright-report and storybook-static.
# Run by claude-scratch-gc.timer (hourly). DRY_RUN=1 lists what it would remove.
set -u
ROOT=/tmp/claude-$(id -u)
MIN_IDLE=${MIN_IDLE:-720}
DRY_RUN=${DRY_RUN:-0}
BULKY=(-name node_modules -o -name .next -o -name test-results -o -name playwright-report -o -name storybook-static)

busy_dirs=$(for p in /proc/[0-9]*; do readlink "$p/cwd" 2>/dev/null; done | grep "^$ROOT/" | sort -u)

freed=0
for s in "$ROOT"/*/*/; do
  s=${s%/}
  [ -d "$s" ] || continue
  busy=0
  while IFS= read -r b; do
    case "$b" in "$s" | "$s"/*) busy=1 ;; esac
  done <<< "$busy_dirs"
  [ "$busy" = 1 ] && continue
  recent=$(find "$s" -xdev \( -type d \( "${BULKY[@]}" \) -prune \) -o -mmin "-$MIN_IDLE" -print -quit 2>/dev/null)
  [ -n "$recent" ] && continue
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    if [ "$DRY_RUN" = 1 ]; then echo "would remove $d"; else rm -rf -- "$d" && freed=$((freed + 1)); fi
  done < <(find "$s" -xdev -type d \( "${BULKY[@]}" \) -prune -print 2>/dev/null)
done

inodes=$(df --output=ipcent /tmp | tail -1 | tr -dc 0-9)
space=$(df --output=pcent /tmp | tail -1 | tr -dc 0-9)
swap=$(free | awk '/^Swap:/ { if ($2 > 0) printf "%d", $3 * 100 / $2; else print 0 }')
avail_mb=$(free -m | awk '/^Mem:/ { print $7 }')
msg="removed=$freed /tmp inodes=${inodes}% space=${space}% swap=${swap}% mem_avail=${avail_mb}MB"
echo "$msg"
logger -t claude-scratch-gc "$msg"
if [ "$inodes" -ge 85 ] || [ "$space" -ge 85 ] || [ "$swap" -ge 75 ] || [ "$avail_mb" -lt 2048 ]; then
  logger -p user.warning -t claude-scratch-gc "ALERT $msg"
  mkdir -p "$HOME/.local/state"
  echo "$(date -Is) ALERT $msg" >> "$HOME/.local/state/server-alerts.log"
fi
exit 0
