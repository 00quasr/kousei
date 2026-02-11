# Kousei Zsh Config
# ------------------

# Enable Powerlevel10k instant prompt (must be at top)
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# -------------------------
# Powerlevel10k
# -------------------------

source ~/.powerlevel10k/powerlevel10k.zsh-theme
[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh

# -------------------------
# History
# -------------------------

HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt SHARE_HISTORY
setopt EXTENDED_HISTORY

# -------------------------
# Options
# -------------------------

setopt AUTO_CD
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt CORRECT
setopt NO_BEEP

# -------------------------
# Completion
# -------------------------

autoload -Uz compinit
compinit -C

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# -------------------------
# Key bindings
# -------------------------

bindkey -e
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward
bindkey '^R' history-incremental-search-backward

# -------------------------
# Aliases
# -------------------------

# Navigation
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias p='cd ~/projects'

# List
alias ls='ls --color=auto'
alias ll='ls -lah'
alias la='ls -A'
alias l='ls -CF'

# Git
alias gs='git status -s'
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gl='git pull'
alias gd='git diff'
alias gco='git checkout'
alias gb='git branch'
alias glog='git log --oneline --graph -20'

# GitHub
alias prs='gh pr list'
alias issues='gh issue list'

# Tools
alias lg='lazygit'
alias t='tmux attach 2>/dev/null || tmux new'
alias z='zellij attach 2>/dev/null || zellij'
alias cc='claude'

# Ralphy
alias rp='ralphy --prd PRD.md'
alias rps='ralphy --sonnet --prd PRD.md'
alias rp1='ralphy --sequential --auto-pr --prd PRD.md'

# System
alias sys='echo "Disk:" && df -h / | tail -1 && echo "Memory:" && free -h 2>/dev/null || vm_stat | head -5'
alias procs='ps aux | grep -E "(claude|ralphy)" | grep -v grep'
alias ports='lsof -i -P -n | grep LISTEN'

# Safety
alias rm='rm -i'
alias mv='mv -i'
alias cp='cp -i'

# -------------------------
# Path
# -------------------------

# Homebrew (macOS)
if [[ -f /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Local binaries
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/bin:$PATH"

# -------------------------
# Environment
# -------------------------

export EDITOR='vim'
export VISUAL='vim'
export LANG='en_US.UTF-8'

# fzf
if command -v fzf &> /dev/null; then
    eval "$(fzf --zsh 2>/dev/null)" || source <(fzf --zsh)
fi

# -------------------------
# Functions
# -------------------------

# Quick project navigation
proj() {
    local dir
    dir=$(find ~/projects -maxdepth 2 -type d -name ".git" 2>/dev/null | sed 's/\/.git//' | fzf --height 40% --reverse)
    [[ -n "$dir" ]] && cd "$dir"
}

# Create and cd into directory
mkcd() {
    mkdir -p "$1" && cd "$1"
}

# Git commit with message
gcm() {
    git commit -m "$*"
}

# Search in files
search() {
    rg --color=always --line-number "$@" | fzf --ansi --preview 'bat --color=always --highlight-line {2} {1}' --preview-window '~3:+{2}-3'
}
