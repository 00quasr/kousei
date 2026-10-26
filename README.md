# kousei

Personal dev setup: an always-on Ubuntu server that runs the coding agents, and a MacBook as thin client.
Both are joined by Tailscale; the server takes no traffic from anywhere else.

```
MacBook (zsh, herdr, sops/age)  ──tailscale──▶  server
                                                 ├─ admin user: sudo, updates, firewall
                                                 └─ dev user: no sudo, no docker group
                                                    ├─ Claude Code, each session in its own cgroup (14 GB, 4 threads)
                                                    ├─ herdr panes, rootless Docker, git worktrees
                                                    └─ whole user capped at 54 GB / 7 threads
```

## Before you start (browser)

- Tailscale account. After the server joins: Disable key expiry for it in the admin console.
- GitHub fine-grained token for the agent repos only: Contents and Pull requests (read and write), 90 days.
- In every agent repo protect `main`: pull request required, no force push.

## Setup

```bash
# 1. MacBook
git clone https://github.com/00quasr/kousei ~/kousei
zsh ~/kousei/setup/mac.sh <admin-user> <server-hostname>
# install Tailscale from the App Store and log in

# 2. Server, at its keyboard: sudo apt install -y openssh-server; note the LAN IP (hostname -I)

# 3. MacBook → server over the LAN
ssh-copy-id <admin-user>@<lan-ip>
scp -r ~/kousei <admin-user>@<lan-ip>:~
ssh -t <admin-user>@<lan-ip> 'sudo bash ~/kousei/setup/server-admin.sh base'

# 4. Lock it down, now over Tailscale
ssh laptop-admin
sudo bash ~/kousei/setup/server-admin.sh harden
# keep this window open; in a NEW terminal test: ssh laptop, ssh laptop-admin. Both work? Continue:
infocmp -x xterm-ghostty | ssh laptop-admin -- tic -x -    # on the Mac, only if you use Ghostty
ssh -t laptop-admin 'sudo bash ~/kousei/setup/server-admin.sh extras && sudo reboot'

# 5. Dev environment
ssh laptop
bash ~/kousei/setup/server-dev.sh

# 6. herdr from the Mac
herdr machine add laptop
```

`laptop` (dev user) and `laptop-admin` (admin user) are the SSH shortcuts `mac.sh` writes.

## What each script does

| Script | Runs as | Does |
| --- | --- | --- |
| `setup/mac.sh` | you, on the Mac | herdr, sops, age; SSH key and shortcuts; age key; zsh + powerlevel10k linked from `dotfiles/` |
| `setup/server-admin.sh base` | admin, sudo | packages, never sleeps, battery limit 80 %, security updates, earlyoom, Tailscale, user `dev` |
| `setup/server-admin.sh harden` | admin, sudo | SSH keys only and only admin + dev; firewall allows incoming only on `tailscale0` |
| `setup/server-admin.sh extras` | admin, sudo | caps for the dev user, AppArmor fix for the Claude sandbox, rootless Docker pieces, boot and swap tuning |
| `setup/server-dev.sh` | dev | PATH, Node 22 + pnpm, uv, Claude Code + cgroup wrapper, settings, plugins, MCP servers, herdr + skills, rootless Docker, scratchpad cleanup, git + gh |
| `server/janitor/install.sh` | admin, sudo | daily 05:30 health check; stops leftovers of exited Claude sessions and idle orphaned dev servers, prunes stopped containers. `sudo agent-janitor` alone is a dry run |
| `server/timemachine.sh /dev/sdX` | admin, sudo | erases that disk and serves it as a Time Machine target over Samba (Tailscale only) |
| `server/display-idle.sh` | admin, sudo | laptop as server: backlight off after 5 min, on at a touchpad touch |

## Claude Code

| File | Goes to | What |
| --- | --- | --- |
| `claude/settings.json` | merged into `~/.claude/settings.json` | Opus at xhigh effort, plugins [ECC](https://github.com/affaan-m/ECC) and [ponytail](https://github.com/DietrichGebert/ponytail), deny rules for `.env`, `secrets/`, `~/.ssh`, sops keys; 365 days of transcripts; no commit attribution |
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` (if missing) | global rules, each learned from a real mistake |
| `claude/project-CLAUDE.md` | a repo's `CLAUDE.md` | rules for agents in that repo: own worktree, tests with 2 workers, PR when done, no secrets |
| `bin/claude` | `~/bin/claude` | wrapper: every session runs in its own systemd scope in `agents.slice` (10 GB soft, 14 GB hard, 4 threads) |
| `bin/claude-scratch-gc.sh` + `systemd/` | `~/bin`, user timer | hourly: removes `node_modules`, `.next` and test output from idle Claude scratchpads in `/tmp`; logs an alert when `/tmp`, swap or RAM run low |

MCP servers (user scope): `context7` (library docs) and `playwright` (headless Chromium).
Skills: `herdr` and `find-skills` through `npx skills`.
Shortcuts on the server: `cc` = `claude`, `ccd` = `claude --dangerously-skip-permissions`.

The sandbox block is in place but `enabled: false`: agents are contained by the dev user (no sudo, no docker
group), the cgroup caps and the firewall instead. Set `enabled: true` to turn it on; `extras` already allows it in AppArmor.

## Secrets

Never commit plain `.env` files. Per repo:

```bash
cp ~/kousei/templates/sops.yaml .sops.yaml            # put in your public age key (mac.sh prints it)
sops -e .env > secrets.enc.env
cat ~/kousei/templates/gitignore-snippet.txt >> .gitignore
```

The age private key lives only on the Mac and the server (`~/.config/sops/age/keys.txt`, never in git).

## New project

```bash
ssh laptop
cd ~/code && gh repo clone <user>/<repo> && cd <repo>
cp ~/kousei/claude/project-CLAUDE.md CLAUDE.md          # adjust the commands
git worktree add ../<repo>-feature -b feature/xyz && cd ../<repo>-feature && claude
```

## Checks

| Check | Expected |
| --- | --- |
| `ssh laptop` over a phone hotspot | works |
| `ssh dev@<lan-ip>` from another device | refused |
| `sudo ufw status` | only `tailscale0` allowed |
| Ask Claude to show `~/.ssh` | blocked |
| `git push origin main` | rejected by GitHub |
| Close the MacBook for an hour | agents keep working |

## Font

Set the Mac terminal font to **MesloLGS NF** for the prompt icons.
