#!/bin/zsh
# MacBook setup (thin client). Usage: zsh setup/mac.sh <admin-user> <server-hostname>, e.g. zsh setup/mac.sh admin myserver
set -euo pipefail
ADMIN=${1:?Admin user of the server, e.g. admin}
HOST=${2:?Server hostname on your tailnet, e.g. myserver}
KOUSEI="$(cd "$(dirname "$0")/.." && pwd)"

command -v brew >/dev/null || { echo "✗ Homebrew missing: https://brew.sh"; exit 1; }
brew install herdr sops age
echo "✓ herdr, sops, age"
[[ -d /Applications/Tailscale.app ]] || echo "! Install Tailscale from the App Store and log in"

[[ -f ~/.ssh/id_ed25519 ]] || ssh-keygen -t ed25519 -C "macbook" -f ~/.ssh/id_ed25519
echo "✓ SSH key"

mkdir -p ~/.ssh && touch ~/.ssh/config && chmod 600 ~/.ssh/config
if ! grep -q '# >>> kousei >>>' ~/.ssh/config; then
  cat >> ~/.ssh/config <<CFG

# >>> kousei >>>
Host laptop
  HostName $HOST
  User dev
  ServerAliveInterval 30
  ForwardAgent no
  AddKeysToAgent yes
  UseKeychain yes

Host laptop-admin
  HostName $HOST
  User $ADMIN
  ServerAliveInterval 30
  ForwardAgent no
  AddKeysToAgent yes
  UseKeychain yes
# <<< kousei <<<
CFG
fi
echo "✓ SSH shortcuts: laptop (dev) and laptop-admin ($ADMIN) → $HOST"

mkdir -p ~/.config/sops/age
if [[ ! -f ~/.config/sops/age/keys.txt ]]; then
  age-keygen -o ~/.config/sops/age/keys.txt; chmod 600 ~/.config/sops/age/keys.txt
fi
echo "✓ age key"

# zsh + powerlevel10k; .zshrc already sets SOPS_AGE_KEY_FILE and the server shortcuts
brew install --cask font-meslo-lg-nerd-font 2>/dev/null || true
[[ -d ~/.powerlevel10k ]] || git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ~/.powerlevel10k
for f in .zshrc .p10k.zsh; do
  [[ -e ~/$f && ! -L ~/$f ]] && mv ~/$f ~/$f.bak
  ln -sf "$KOUSEI/dotfiles/$f" ~/$f
done
[[ -f ~/.gitconfig ]] || { cp "$KOUSEI/dotfiles/.gitconfig" ~/.gitconfig; echo "! Edit name and email in ~/.gitconfig"; }
echo "✓ zsh config linked (set the terminal font to MesloLGS NF)"
echo
echo "Public age key for .sops.yaml:"
grep '^# public key' ~/.config/sops/age/keys.txt | cut -d' ' -f4
