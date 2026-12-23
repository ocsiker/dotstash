#!/usr/bin/env bash

set -euo pipefail

LEFT="DP-2"
RIGHT="HDMI-1"

# Đợi hệ thống nhận diện màn hình
sleep 2

# Thiết lập vị trí vật lý của hai màn hình
xrandr \
  --output "$LEFT" \
  --primary \
  --mode 1280x1024 \
  --rate 75.02 \
  --pos 0x0 \
  --rotate normal \
  --output "$RIGHT" \
  --mode 1280x1024 \
  --rate 75.02 \
  --pos 1280x0 \
  --rotate normal

# Đợi i3 cập nhật output
sleep 1

# Chuyển workspace 1 sang màn hình bên trái
i3-msg 'workspace number 1; move workspace to output DP-2' >/dev/null

# Chuyển workspace 2 sang màn hình bên phải
i3-msg 'workspace number 2; move workspace to output HDMI-1' >/dev/null

# Focus workspace 1 trên màn hình bên trái
i3-msg 'focus output DP-2; workspace number 1' >/dev/null
