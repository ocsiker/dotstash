# Setup fzf
# ---------
if [[ ! "$PATH" == */home/ocsiker/.fzf/bin* ]]; then
  PATH="${PATH:+${PATH}:}/home/ocsiker/.fzf/bin"
fi

eval "$(fzf --bash)"
