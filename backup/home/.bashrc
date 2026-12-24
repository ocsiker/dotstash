# --- 1. CẤU HÌNH CƠ BẢN CỦA BASH ---
[[ $- == *i* ]] && source ~/.local/share/blesh/ble.sh
set -o vi
#
# Sửa lỗi cú pháp: dùng export thay vì set
export XDG_CONFIG_HOME="$HOME/.config/"

ulimit -n 65536
# Nếu không phải chế độ tương tác thì dừng ngay (để script chạy nhanh hơn)
case $- in
*i*) ;;
*) return ;;
esac
# Định nghĩa file lưu lịch sử
export HISTFILE="$HOME/.bash_history"
# Không lưu các lệnh trùng lặp hoặc bắt đầu bằng dấu cách vào lịch sử
HISTCONTROL=ignoreboth

# Nối thêm vào file lịch sử thay vì ghi đè
shopt -s histappend

# Kích thước lịch sử
HISTSIZE=100000
HISTFILESIZE=200000

# Cập nhật kích thước cửa sổ sau mỗi lệnh
shopt -s checkwinsize

# Thiết lập chroot (nếu có)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
  debian_chroot=$(cat /etc/debian_chroot)
fi

# Màu sắc terminal
case "$TERM" in
xterm-color | *-256color) color_prompt=yes ;;
esac

# --- 2. LOAD CÁC FILE CẤU HÌNH PHỤ ---

if [ -f ~/.bash_exports ]; then
  . ~/.bash_exports
fi

if [ -f ~/.bash_aliases ]; then
  . ~/.bash_aliases
fi

# Chạy các option cho fzf
[ -f ~/.fzf.bash ] && source ~/.fzf.bash
if [ -f ~/bin/fzf.bash ]; then
  . ~/bin/fzf.bash
fi

if [ -f ~/bin/classPath.sh ]; then
  . ~/bin/classPath.sh
fi

# Bật tính năng completion có sẵn của hệ thống
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi
#
# Kích hoạt gợi ý Git thủ công
if [ -f ~/.git-completion.bash ]; then
  # shellcheck source=/dev/null
  . ~/.git-completion.bash
fi

# đọc file API của AI
if [ -f ~/.secrets ]; then
  # shellcheck source=/dev/null
  . ~/.secrets
fi
# Biên môi truờng để chạy oravim
if [ -f ~/.config/oracle-lab.env ]; then
  # shellcheck source=/dev/null
  . ~/.config/oracle-lab.env
fi
# --- 3. CẤU HÌNH GIAO DIỆN (PROMPT) ---
parse_git_branch() {
  git branch 2>/dev/null | sed -e '/^[^*]/d' -e 's/* \(.*\)/(\1)/'
}

export PROMPT_DIRTRIM=3

# Mã màu chuẩn: \033 = ESC
# \033[35m = Màu tím
# \033[32m = Màu xanh lá
# \033[91m = Màu đỏ sáng
# \033[0m  = Reset màu

# case "${HOSTNAME}" in
# "mobile")
#   export PS1="\[\033[35m\][mobile]\[\033[32m\]\w\[\033[35m\]☆\[\033[91m\]\$(parse_git_branch)\[\033[0m\]›\[\033[0m\] "
#   ;;
# "home")
#   export PS1="\[\033[35m\][home]\[\033[32m\]\w\[\033[35m\]☆\[\033[91m\]\$(parse_git_branch)\[\033[0m\]›\[\033[0m\] "
#   ;;
# "server")
#   export PS1="\[\033[36m\][server]\[\033[33m\]\w\[\033[36m\]☆\[\033[91m\]\$(parse_git_branch)\[\033[0m\]›\[\033[0m\] "
#   ;;
# *)
#   # Mặc định cho các máy khác
#   export PS1="\[\033[32m\]\u@\h\[\033[00m\]:\[\033[34m\]\w\[\033[91m\]\$(parse_git_branch)\[\033[0m\]\$ "
#   ;;
# esac
case "${HOSTNAME}" in
"mobile")
  export PS1="\[\033[34m\][MOBILE]\[\033[32m\]\w\[\033[35m\]☆\[\033[91m\]\$(parse_git_branch)\[\033[0m\]›\[\033[0m\] "
  ;;

"home")
  export PS1="\[\033[34m\][HOME]\[\033[32m\]\w\[\033[35m\]|\[\033[91m\]\$(parse_git_branch)\[\033[0m\]›\[\033[0m\] "
  ;;

"server")
  export PS1="\[\033[36m\][SERVER]\[\033[33M\]\W\[\033[36M\]☆\[\033[91M\]\$(PARSE_GIT_BRANCH)\[\033[0M\]›\[\033[0M\] "
  ;;

*)
  export PS1="\[\033[32m\]\u@\h\[\033[00m\]:\[\033[34m\]\w\[\033[91m\]\$(parse_git_branch)\[\033[0m\]\$ "
  ;;
esac

# Tiêu đề cửa sổ
PROMPT_COMMAND='history -a; echo -ne "\033]0;$(basename ${PWD})\007"'

# --- 4. CÁC TÙY CHỌN BIND KEY ---
# Lưu ý: Một số lệnh bind có thể bị ble.sh ghi đè, nhưng vẫn giữ lại để tương thích

bind "set completion-ignore-case on"
bind "set show-all-if-ambiguous on"
bind "set mark-directories on"
bind "set mark-symlinked-directories on"
bind "set menu-complete-display-prefix on"
bind "set colored-stats on"
bind "set visible-stats on"

export NVM_DIR="$HOME/.config/nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"                   # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion" # This loads nvm bash_completion
. "$HOME/.cargo/env"
#
# --- 5. KHỞI ĐỘNG BLE.SH (ĐỂ CUỐI CÙNG) ---
# Đặt ở cuối để đảm bảo mọi biến môi trường đã sẵn sàng
ble-import -d integration/fzf-completion
ble-import -d integration/fzf-key-bindings

# TongKhoKr Claude Code configuration (added by install script)
export ANTHROPIC_BASE_URL="https://api.mwapi.dev"
export ANTHROPIC_AUTH_TOKEN="@@DOTSTASH_1@@"
export ANTHROPIC_DEFAULT_OPUS_MODEL="claude-opus-5"
export ANTHROPIC_DEFAULT_SONNET_MODEL="claude-sonnet-5"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="claude-haiku-4-5-20251001"
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
export CLAUDE_CODE_ATTRIBUTION_HEADER=0
