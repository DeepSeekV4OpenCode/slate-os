# Slate shell defaults. Keep this small: the OS is a browser and a terminal.
[ -n "$PS1" ] || return 0

PS1='\[\e[38;5;110m\]\u@slate\[\e[0m\]:\[\e[38;5;250m\]\w\[\e[0m\]\$ '
export EDITOR=nano
export PAGER=less
export LESS=-R

alias ll='ls -alF'
alias la='ls -A'
alias ..='cd ..'
alias wifi='slate-wifi'
alias off='slate-off'
alias restart='slate-reboot'
alias update='sudo apt update && sudo apt full-upgrade'

# Make sure interactive shells in tmux still get a sane terminal.
case "${TERM:-}" in
    ""|dumb) export TERM=xterm-256color ;;
esac
