#!/usr/bin/env bash
# Agent server dev setup. Run as the user dev (ssh laptop), after the admin "extras" step and a reboot.
#   bash ~/kousei/setup/server-dev.sh
set -uo pipefail

ok()   { echo "✓ $*"; }
note() { echo "! $*"; }
KOUSEI="$(cd "$(dirname "$0")/.." && pwd)"
[[ "$(whoami)" == "dev" ]] || { echo "✗ Run as dev (ssh laptop)."; exit 1; }

mkdir -p ~/bin ~/code ~/.claude ~/.config/sops/age ~/.config/environment.d ~/.config/systemd/user
chmod 700 ~/.config/sops/age
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"

# --- PATH: ~/bin first, so the claude wrapper wins -----------------------------------------
if ! grep -q '# >>> kousei >>>' ~/.bashrc; then
  cat >> ~/.bashrc <<'EOF'

# >>> kousei >>>
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
export DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock
alias cc='claude'
alias ccd='claude --dangerously-skip-permissions'
# <<< kousei <<<
EOF
fi
grep -q 'HOME/bin' ~/.profile || cat >> ~/.profile <<'EOF'
export PATH="$HOME/bin:$HOME/.local/bin:$PATH"
export DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock
EOF
echo "DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock" > ~/.config/environment.d/docker.conf
ok "PATH, DOCKER_HOST, cc and ccd set up"

# --- Node.js 22, pnpm, uv -------------------------------------------------------------------
export NVM_DIR="$HOME/.nvm"
if [[ ! -s "$NVM_DIR/nvm.sh" ]]; then
  v=$(curl -fsSL https://api.github.com/repos/nvm-sh/nvm/releases/latest | jq -r .tag_name)
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${v}/install.sh" | bash
fi
# shellcheck disable=SC1091
. "$NVM_DIR/nvm.sh"
nvm install 22 >/dev/null && nvm alias default 22 >/dev/null
corepack enable >/dev/null 2>&1 || true
ok "Node $(node -v) (pnpm via corepack)"
command -v uv >/dev/null || curl -LsSf https://astral.sh/uv/install.sh | sh
ok "$(uv --version 2>/dev/null || echo 'uv: open a new shell')"

# --- Claude Code + wrapper with per-agent limits -----------------------------------------
[[ -x ~/.local/bin/claude ]] || curl -fsSL https://claude.ai/install.sh | bash
install -m 755 "$KOUSEI/bin/claude" ~/bin/claude
hash -r
ok "Claude Code installed; agents start with 14 GB / 4 threads each ($(command -v claude))"

SETTINGS=~/.claude/settings.json
if [[ -f "$SETTINGS" ]]; then
  cp "$SETTINGS" "$SETTINGS.bak.$(date +%s)"
  jq -s '.[0] * .[1]' "$SETTINGS" "$KOUSEI/claude/settings.json" > "$SETTINGS.tmp" && mv "$SETTINGS.tmp" "$SETTINGS"
else
  cp "$KOUSEI/claude/settings.json" "$SETTINGS"
fi
[[ -f ~/.claude/CLAUDE.md ]] || cp "$KOUSEI/claude/CLAUDE.md" ~/.claude/CLAUDE.md
ok "Model, plugins, deny rules and sandbox set ($SETTINGS); global rules in ~/.claude/CLAUDE.md"

CLAUDE=~/.local/bin/claude   # the real binary: setup commands need no cgroup
$CLAUDE plugin marketplace add https://github.com/affaan-m/ECC.git >/dev/null 2>&1
$CLAUDE plugin marketplace add DietrichGebert/ponytail >/dev/null 2>&1
for p in ecc@ecc ponytail@ponytail; do
  $CLAUDE plugin install "$p" >/dev/null 2>&1 && ok "Plugin $p" || note "Later: claude plugin install $p"
done
mcp() { $CLAUDE mcp get "$1" >/dev/null 2>&1 || $CLAUDE mcp add -s user "$@" >/dev/null 2>&1; }
mcp context7 -- npx -y @upstash/context7-mcp@latest && ok "MCP context7" || note "Later: claude mcp add context7"
mcp playwright -- npx @playwright/mcp@latest --headless --isolated --browser chromium \
  && ok "MCP playwright" || note "Later: claude mcp add playwright"

# --- herdr + skills -------------------------------------------------------------------------
command -v herdr >/dev/null || curl -fsSL https://herdr.dev/install.sh | sh
herdr integration install claude >/dev/null 2>&1 && ok "herdr with Claude integration" \
  || note "Later: herdr integration install claude"
echo "→ Skills: pick global and Claude Code when asked."
npx skills add herdrdev/herdr --skill herdr
npx skills add vercel-labs/skills --skill find-skills

# --- Rootless Docker ------------------------------------------------------------------------
if command -v rootlesskit >/dev/null && [[ -f /usr/share/docker.io/contrib/dockerd-rootless-setuptool.sh ]]; then
  ln -sf /usr/share/docker.io/contrib/dockerd-rootless.sh ~/bin/
  ln -sf /usr/share/docker.io/contrib/dockerd-rootless-setuptool.sh ~/bin/
  ln -sf /usr/bin/docker ~/bin/docker          # the setup tool looks for docker next to itself
  [[ -f ~/.config/systemd/user/docker.service ]] || dockerd-rootless-setuptool.sh install >/dev/null
  systemctl --user enable --now docker >/dev/null 2>&1
  export DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock
  docker info 2>/dev/null | grep -q rootless && ok "Rootless Docker running as dev" || note "Docker check failed: docker info"
else
  note "Rootless Docker pieces missing: run the admin 'extras' step first"
fi

# --- Hourly cleanup of Claude scratchpads in /tmp ---------------------------------------------
install -m 755 "$KOUSEI/bin/claude-scratch-gc.sh" ~/bin/
cp "$KOUSEI"/systemd/claude-scratch-gc.{service,timer} ~/.config/systemd/user/
systemctl --user daemon-reload && systemctl --user enable --now claude-scratch-gc.timer >/dev/null 2>&1 \
  && ok "Scratchpad cleanup runs hourly" || note "Later: systemctl --user enable --now claude-scratch-gc.timer"

# --- Git and GitHub -------------------------------------------------------------------------
if [[ -z "$(git config --global user.name || true)" ]]; then
  read -rp "Git name: " n;   git config --global user.name "$n"
  read -rp "Git email: " e;  git config --global user.email "$e"
fi
git config --global init.defaultBranch main
ok "Git: $(git config --global user.name) <$(git config --global user.email)>"

if command -v gh >/dev/null; then
  if ! gh auth status >/dev/null 2>&1; then
    echo "→ GitHub login: paste your FINE-GRAINED token (not the browser login), then press Enter and Ctrl+D."
    gh auth login --with-token
  fi
  gh auth setup-git
  gh auth status 2>&1 | grep -q 'github_pat_' && ok "GitHub connected with a fine-grained token" \
    || note "GitHub is connected, but not with a fine-grained token (github_pat_…)"
fi

echo
echo "Still by hand:"
echo "  1. claude              → log in with your Max account (open the link on the Mac), then /exit"
echo "  2. From the Mac:       scp ~/.config/sops/age/keys.txt laptop:~/.config/sops/age/keys.txt"
echo "                         ssh laptop 'chmod 600 ~/.config/sops/age/keys.txt'"
echo "  3. From the Mac:       herdr machine add laptop"
