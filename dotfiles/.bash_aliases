# Kousei Bash Aliases
# Also sourced by .zshrc for consistency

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
