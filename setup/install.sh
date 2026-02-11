#!/bin/bash
set -e

KOUSEI_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Kousei Setup ==="
echo ""

# -------------------------
# Detect OS
# -------------------------

OS="unknown"
if [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
elif [[ -f /etc/debian_version ]]; then
    OS="debian"
elif [[ -f /etc/redhat-release ]]; then
    OS="redhat"
fi

echo "Detected OS: $OS"
echo ""

# -------------------------
# Package manager setup
# -------------------------

install_package() {
    if [[ "$OS" == "macos" ]]; then
        brew install "$@"
    elif [[ "$OS" == "debian" ]]; then
        sudo apt install -y "$@"
    elif [[ "$OS" == "redhat" ]]; then
        sudo dnf install -y "$@"
    fi
}

# -------------------------
# macOS: Homebrew
# -------------------------

if [[ "$OS" == "macos" ]]; then
    if ! command -v brew &> /dev/null; then
        echo "[1/8] Installing Homebrew..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # Add to path for Apple Silicon
        if [[ -f /opt/homebrew/bin/brew ]]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi
    else
        echo "[1/8] Homebrew already installed"
    fi
fi

# -------------------------
# Linux: System update
# -------------------------

if [[ "$OS" == "debian" ]]; then
    echo "[1/8] Updating system..."
    sudo apt update && sudo apt upgrade -y
elif [[ "$OS" == "redhat" ]]; then
    echo "[1/8] Updating system..."
    sudo dnf update -y
fi

# -------------------------
# Core packages
# -------------------------

echo "[2/8] Installing core packages..."
if [[ "$OS" == "macos" ]]; then
    brew install git curl wget jq htop tmux gh fzf ripgrep fd
elif [[ "$OS" == "debian" ]]; then
    sudo apt install -y git curl wget unzip jq htop tmux build-essential gh fzf ripgrep fd-find
elif [[ "$OS" == "redhat" ]]; then
    sudo dnf install -y git curl wget unzip jq htop tmux gh fzf ripgrep fd-find
fi

# -------------------------
# Zsh
# -------------------------

echo "[3/8] Installing Zsh..."
if ! command -v zsh &> /dev/null; then
    install_package zsh
fi

# Set zsh as default shell
if [[ "$SHELL" != *"zsh"* ]]; then
    echo "  Setting zsh as default shell..."
    chsh -s "$(which zsh)"
fi

# -------------------------
# Powerlevel10k
# -------------------------

echo "[4/8] Installing Powerlevel10k..."
P10K_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
if [[ ! -d "$P10K_DIR" ]]; then
    # Install without oh-my-zsh (standalone)
    P10K_DIR="$HOME/.powerlevel10k"
    if [[ ! -d "$P10K_DIR" ]]; then
        git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
    fi
fi
echo "  Powerlevel10k installed at $P10K_DIR"

# Install recommended fonts (Meslo Nerd Font)
echo "  Installing Meslo Nerd Font..."
if [[ "$OS" == "macos" ]]; then
    brew tap homebrew/cask-fonts 2>/dev/null || true
    brew install --cask font-meslo-lg-nerd-font 2>/dev/null || echo "  Font may already be installed"
else
    FONT_DIR="$HOME/.local/share/fonts"
    mkdir -p "$FONT_DIR"
    cd "$FONT_DIR"
    for font in Regular Bold Italic "Bold Italic"; do
        file="MesloLGS NF ${font}.ttf"
        if [[ ! -f "$file" ]]; then
            curl -fLo "$file" "https://github.com/romkatv/powerlevel10k-media/raw/master/${file// /%20}"
        fi
    done
    fc-cache -f -v > /dev/null 2>&1 || true
    cd - > /dev/null
fi

# -------------------------
# Node.js
# -------------------------

echo "[5/8] Installing Node.js..."
if ! command -v node &> /dev/null; then
    if [[ "$OS" == "macos" ]]; then
        brew install node@22
    else
        curl -fsSL https://deb.nodesource.com/setup_22.x | sudo bash -
        sudo apt install -y nodejs
    fi
fi
echo "  Node $(node --version)"

# -------------------------
# zellij
# -------------------------

echo "[6/8] Installing zellij..."
if ! command -v zellij &> /dev/null; then
    if [[ "$OS" == "macos" ]]; then
        brew install zellij
    else
        ZELLIJ_VERSION=$(curl -s "https://api.github.com/repos/zellij-org/zellij/releases/latest" | grep -Po '"tag_name": "v\K[0-9.]+')
        curl -Lo /tmp/zellij.tar.gz "https://github.com/zellij-org/zellij/releases/latest/download/zellij-x86_64-unknown-linux-musl.tar.gz"
        tar xf /tmp/zellij.tar.gz -C /tmp
        sudo install /tmp/zellij /usr/local/bin/
        rm -f /tmp/zellij /tmp/zellij.tar.gz
    fi
fi
echo "  zellij $(zellij --version 2>/dev/null | head -1)"

# -------------------------
# lazygit
# -------------------------

echo "[7/8] Installing lazygit..."
if ! command -v lazygit &> /dev/null; then
    if [[ "$OS" == "macos" ]]; then
        brew install lazygit
    else
        LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[0-9.]+')
        curl -Lo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz"
        tar xf /tmp/lazygit.tar.gz -C /tmp lazygit
        sudo install /tmp/lazygit /usr/local/bin/
        rm -f /tmp/lazygit /tmp/lazygit.tar.gz
    fi
fi
echo "  lazygit $(lazygit --version 2>/dev/null | head -1)"

# -------------------------
# Node global packages
# -------------------------

echo "[8/8] Installing npm packages..."
npm install -g @anthropic-ai/claude-code
npm install -g ralphy-cli 2>/dev/null || echo "  ralphy-cli optional"

echo ""
echo "=== Kousei install complete ==="
echo ""
echo "Next steps:"
echo "  1. $KOUSEI_DIR/setup/dotfiles.sh"
echo "  2. $KOUSEI_DIR/setup/skills.sh"
echo "  3. Restart terminal (for zsh)"
echo "  4. gh auth login"
echo "  5. claude auth login"
echo ""
echo "Note: Set your terminal font to 'MesloLGS NF' for icons"
