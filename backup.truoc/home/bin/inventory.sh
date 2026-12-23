#!/usr/bin/env bash
# Kiểm kê máy, chỉ đọc. Kết quả: ~/inventory.txt
out=~/inventory.txt
exec >"$out" 2>/dev/null
h() {
  echo
  echo "=== $1 ==="
}
h "OS"
cat /etc/os-release | head -3
uname -r
h "Gói cài tay"
command -v apt-mark && apt-mark showmanual
command -v pacman && pacman -Qqe
command -v dnf && dnf repoquery --userinstalled -q
h "AUR/ngoài repo"
command -v pacman && pacman -Qqm
h "Flatpak"
flatpak list --app --columns=application
h "Snap"
snap list
h "pip --user"
pip list --user --format=freeze
h "npm -g"
npm ls -g --depth=0
h "cargo"
cargo install --list | grep -v '^ '
h "go bin"
ls ~/go/bin
h "/opt"
ls /opt
h "~/.local/bin"
ls ~/.local/bin
h "AppImage"
find ~ -maxdepth 3 -iname '*.AppImage'
h "~/.config"
du -sh ~/.config/* | sort -h
h "Dotfiles ở ~"
ls -d ~/.[!.]* | grep -vE 'cache|local$'
h "Font riêng"
ls ~/.local/share/fonts ~/.fonts
h "systemd --user"
systemctl --user list-unit-files --state=enabled
h "Crontab"
crontab -l
h "Docker"
docker --version
docker images --format '{{.Repository}}:{{.Tag}}'
h "Oracle"
command -v sql sqlplus
echo "$ORACLE_HOME $TNS_ADMIN"
echo "Xong: $out" >&2
