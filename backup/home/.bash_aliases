alias vim='nvim'
alias pwo='poweroff'
alias python=python3
alias rsync='rsync --stats --info=progress2'
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'
# Thay thế ls bằng eza với icon và màu sắc
alias ls='eza --icons --group-directories-first'
alias lsd='eza --icons -D'
alias ll='eza --icons -la --group-directories-first'
alias tree='eza --icons --tree'

csrc() {
  cd "$(dirname "$(realpath "$1")")"
}
