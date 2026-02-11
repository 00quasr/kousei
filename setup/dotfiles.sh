#!/bin/bash
set -e

KOUSEI_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Linking dotfiles ==="
echo ""

# -------------------------
# Zsh
# -------------------------

ln -sf "$KOUSEI_DIR/dotfiles/.zshrc" ~/.zshrc
echo "  .zshrc"

ln -sf "$KOUSEI_DIR/dotfiles/.p10k.zsh" ~/.p10k.zsh
echo "  .p10k.zsh"

# -------------------------
# tmux
# -------------------------

ln -sf "$KOUSEI_DIR/dotfiles/.tmux.conf" ~/.tmux.conf
echo "  .tmux.conf"

# -------------------------
# zellij
# -------------------------

mkdir -p ~/.config/zellij
ln -sf "$KOUSEI_DIR/dotfiles/zellij/config.kdl" ~/.config/zellij/config.kdl
echo "  zellij/config.kdl"

# -------------------------
# lazygit
# -------------------------

mkdir -p ~/.config/lazygit
ln -sf "$KOUSEI_DIR/dotfiles/lazygit/config.yml" ~/.config/lazygit/config.yml
echo "  lazygit/config.yml"

# -------------------------
# Git config
# -------------------------

if [[ ! -f ~/.gitconfig ]]; then
    cp "$KOUSEI_DIR/dotfiles/.gitconfig" ~/.gitconfig
    echo "  .gitconfig (copied - edit your name/email)"
else
    echo "  .gitconfig exists, skipping"
fi

# -------------------------
# Claude Code settings
# -------------------------

mkdir -p ~/.claude
if [[ ! -f ~/.claude/settings.json ]]; then
    cp "$KOUSEI_DIR/claude/settings.json" ~/.claude/settings.json
    echo "  claude/settings.json (copied)"
else
    echo "  claude/settings.json exists, skipping"
    echo "    Compare with: $KOUSEI_DIR/claude/settings.json"
fi

# -------------------------
# Bash aliases (fallback)
# -------------------------

if [[ -f ~/.bashrc ]]; then
    if ! grep -q "kousei/dotfiles/.bash_aliases" ~/.bashrc 2>/dev/null; then
        echo "" >> ~/.bashrc
        echo "# Kousei" >> ~/.bashrc
        echo "[ -f $KOUSEI_DIR/dotfiles/.bash_aliases ] && source $KOUSEI_DIR/dotfiles/.bash_aliases" >> ~/.bashrc
        echo "  .bash_aliases -> .bashrc"
    else
        echo "  .bash_aliases already in .bashrc"
    fi
fi

echo ""
echo "=== Done ==="
echo ""
echo "Restart your terminal or run: exec zsh"
