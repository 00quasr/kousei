# kousei

Personal dev config. Shell tools, dotfiles, Claude Code settings.

## Quick Start

```bash
git clone git@github.com:YOUR_USER/kousei.git ~/kousei
cd ~/kousei
chmod +x setup/*.sh scripts/*.sh

# Install everything (zsh, p10k, tools)
./setup/install.sh

# Link dotfiles
./setup/dotfiles.sh

# Install Claude skills
./setup/skills.sh

# Auth
gh auth login
claude auth login
```

## What's Installed

**System:** git, curl, wget, jq, htop, tmux, fzf, ripgrep, fd

**Shell:** zsh + powerlevel10k (with Meslo Nerd Font)

**Tools:** zellij, lazygit, gh

**Node:** claude-code, ralphy-cli

**MCP Servers:** context7, 21st.dev, Neon

## Structure

```
kousei/
├── setup/
│   ├── install.sh        # Full install (cross-platform)
│   ├── dotfiles.sh       # Symlink dotfiles
│   └── skills.sh         # Install Claude skills
├── claude/
│   ├── CLAUDE.md         # Project template
│   └── settings.json     # Claude Code config + MCP servers
├── scripts/
│   └── overnight.sh      # Ralphy overnight runner
├── dotfiles/
│   ├── .zshrc            # Zsh config
│   ├── .p10k.zsh         # Powerlevel10k theme
│   ├── .bash_aliases     # Aliases (also sourced by zsh)
│   ├── .gitconfig        # Git defaults
│   ├── .tmux.conf        # tmux config
│   ├── lazygit/
│   │   └── config.yml
│   └── zellij/
│       └── config.kdl
└── README.md
```

## Aliases

| Alias | Command |
|-------|---------|
| `t` | tmux attach or new |
| `z` | zellij attach or new |
| `lg` | lazygit |
| `cc` | claude |
| `rp` | ralphy --prd PRD.md |
| `rps` | ralphy --sonnet --prd PRD.md |
| `rp1` | ralphy sequential + auto-PR |
| `gs` | git status -s |
| `glog` | git log graph |
| `prs` | gh pr list |
| `p` | cd ~/projects |
| `proj` | fzf project picker |
| `sys` | disk + memory check |
| `procs` | show running claude/ralphy |

## CLAUDE.md Template

```bash
# Copy into your project
cp ~/kousei/claude/CLAUDE.md ~/projects/myapp/CLAUDE.md
```

Edit the `[BRACKETS]` with your project specifics.

## MCP Server Setup

After running `dotfiles.sh`, edit `~/.claude/settings.json` to add your API keys:

```json
{
  "mcpServers": {
    "magic": {
      "env": {
        "TWENTY_FIRST_API_KEY": "your-key-here"
      }
    },
    "Neon": {
      "env": {
        "NEON_API_KEY": "your-key-here"
      }
    }
  }
}
```

## Overnight Ralphy

```bash
# Start inside tmux/zellij first
~/kousei/scripts/overnight.sh ~/projects/myapp PRD.md 50
```

## Platform Support

- **macOS:** Uses Homebrew
- **Linux (Debian/Ubuntu):** Uses apt
- **Linux (RHEL/Fedora):** Uses dnf

## Font

Set your terminal font to **MesloLGS NF** for icons to display correctly.
