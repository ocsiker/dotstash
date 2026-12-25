#!/usr/bin/env bash
# khoi-phuc.sh - khôi phục từ thư mục backup/. Gọi qua: bash dotstash.sh restore [phần]
#   preview   xem trước config và gói sẽ thay đổi, không ghi gì
#   packages  cài gói apt
#   config    đặt lại config, script, khoá trong thư mục home
#   fonts     nạp font và tải thêm Iosevka Nerd Font, feather, Grape Nuts
#   tmux      tải TPM và các plugin khai báo trong ~/.tmux.conf
#   system    duyệt từng file trong /etc
#   apps      tick phần mềm ngoài apt để cài; hiện hết lệnh rồi mới hỏi
#   check     xem phần nào đã đủ, thiếu hoặc lỗi; không sửa gì
# Mỗi phần đều hiện trước việc sẽ làm và chỉ làm khi bạn gõ y.
set -u
umask 022
export LC_ALL=C.UTF-8

HERE=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)
export HOME=${HOME%/}
H=$HOME
B=$HERE/backup
KEEP=$H/.dotfiles-cu/$(date +%Y%m%d-%H%M%S)
while [ -e "$KEEP" ]; do KEEP=$KEEP-1; done
TMP='' DRY=0 UNLOCK=''
LOG=()

say()  { printf '%s\n' "$*"; }
h1()   { printf '\n===== %s =====\n' "$*"; }
warn() { printf '  CẢNH BÁO %s\n' "$*" >&2; }
die()  { printf '\nDỪNG: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
short() { case $1 in "$H"/*) printf '~/%s' "${1#"$H"/}" ;; *) printf '%s' "$1" ;; esac; }
ask()  {
  local a
  [ $DRY = 0 ] || { say "(chỉ xem, không làm)"; return 1; }
  printf '%s [y/N] ' "$1"; IFS= read -r a || { echo; return 1; }
  case $a in y|Y|yes) return 0 ;; *) return 1 ;; esac
}
WORK=''
cleanup() {
  case $TMP in */dotstash.*) rm -rf -- "$TMP" ;; esac
  case $WORK in */dotstash-cai.*) rm -rf -- "$WORK" ;; esac
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

[ "$(id -u)" != 0 ] || die "hãy chạy bằng user thường, không dùng sudo. Script tự hỏi sudo khi cần."
. /etc/os-release
DISTRO=$ID
case $DISTRO in ubuntu|debian) ;; *) case " ${ID_LIKE:-} " in *" ubuntu "*) DISTRO=ubuntu ;; *" debian "*) DISTRO=debian ;; *) die "chỉ hỗ trợ Ubuntu và Debian" ;; esac ;; esac

for t in "${XDG_RUNTIME_DIR:-}" /dev/shm; do
  [ -n "$t" ] && [ -w "$t" ] && [ "$(stat -fc %T "$t")" = tmpfs ] && [ "$(df --output=avail -k "$t" | tail -1)" -gt 300000 ] && { TMP=$(mktemp -d "$t/dotstash.XXXXXX"); break; }
done
if [ -z "$TMP" ]; then
  [ -w /dev/shm ] && TMP=$(mktemp -d /dev/shm/dotstash.XXXXXX) || die "không có vùng nhớ tạm (tmpfs)"
fi
: > "$TMP/khong-ma"

need_backup() { [ -f "$B/kiem-tra.sha256" ] || die "không thấy backup tại $B. Hãy đặt thư mục backup cạnh script này."; }
check_backup() {
  need_backup
  say "Kiểm tra bản backup ($(sed -n 's/^Ngày backup: //p' "$B/thong-tin/may.txt"), từ $(sed -n 's/^Hệ điều hành: //p' "$B/thong-tin/may.txt"))..."
  ( cd "$B" && sha256sum -c --quiet kiem-tra.sha256 ) >&2 && return 0
  warn "các file trên đã thay đổi hoặc hỏng so với lúc backup. Nếu chính bạn đã sửa chúng thì có thể tiếp tục."
  [ $DRY = 1 ] || ask "Vẫn tiếp tục?" || exit 1
}

# Mở phần mã hoá vào RAM, chỉ hỏi một lần
unlock() {
  [ -z "$UNLOCK" ] || return 0
  UNLOCK=khong; MAP=$TMP/khong-ma
  have gpg || { warn "chưa có gpg (sudo apt install gnupg)"; return 0; }
  say "Nhập mật khẩu backup để mở phần mã hoá (khoá SSH, token...). Bỏ trống hoặc huỷ nếu chưa cần."
  local g=(gpg --quiet --no-symkey-cache)
  if [ -n "${DOTSTASH_PASSFILE:-}" ]; then g+=(--batch --pinentry-mode loopback --passphrase-file "$DOTSTASH_PASSFILE")
  else GPG_TTY=$(tty) && export GPG_TTY; fi
  mkdir -m 700 "$TMP/bi-mat"
  # Dùng thư mục gpg tạm để không đụng tới ~/.gnupg sắp khôi phục
  mkdir -m 700 "$TMP/gpg"
  "${g[@]}" --homedir "$TMP/gpg" --decrypt "$B/khoa.tar.gpg" 2>"$TMP/loi" | tar -C "$TMP/bi-mat" -xpf - 2>>"$TMP/loi"
  local st=("${PIPESTATUS[@]}")
  have gpgconf && gpgconf --homedir "$TMP/gpg" --kill all 2>/dev/null
  if [ "${st[0]}" = 0 ] && [ "${st[1]}" = 0 ] && [ -f "$TMP/bi-mat/dotstash/ma.tsv" ]; then
    UNLOCK=co; MAP=$TMP/bi-mat/dotstash/ma.tsv; say "  Đã mở."
  else
    rm -rf -- "$TMP/bi-mat"
    grep '^gpg:' "$TMP/loi" | tail -2 | sed 's/^/  /' >&2
    warn "không mở được phần mã hoá. File cần token và các khoá sẽ được bỏ qua, không ghi thiếu."
  fi
}

# Home của user cũ nếu khác bây giờ, để tự đổi đường dẫn trong config
home_cu() {
  local u; u=$(awk -F'\t' '$2 ~ /^home\//{split($1,a,/[ :]/); print a[2]; exit}' "$B/thong-tin/quyen.tsv" 2>/dev/null)
  if [ -n "$u" ] && [ "/home/$u" != "$H" ]; then printf '/home/%s' "$u"; fi
}
DOTSTASH_HOME_CU=$(home_cu); export DOTSTASH_HOME_CU

perm_of() { local x; x=$(awk -F'\t' -v p="$1" '$2==p{print $1; exit}' "$B/thong-tin/quyen.tsv"); printf '%s' "${x:-644 root:root}"; }

# ---------------------------------------------------------------- menu tick
# Vào: ITEMS (tên), GROUPS_ (nhóm), ON (0/1). Ra: ON đã đổi.
menu() {
  local i g a w x y
  while :; do
    g=''
    for i in "${!ITEMS[@]}"; do
      [ "${GROUPS_[i]}" = "$g" ] || { g=${GROUPS_[i]}; printf '\n %s\n' "$g"; }
      printf '  [%s] %3d  %s\n' "$([ "${ON[i]}" = 1 ] && echo x || echo ' ')" $((i + 1)) "${ITEMS[i]}"
    done
    printf '\nGõ số để tick hoặc bỏ tick (vd: 1 4 7-10), t = tất cả, n = bỏ tick hết, Enter = xong: '
    IFS= read -r a || { echo; for i in "${!ON[@]}"; do ON[i]=0; done; return; }
    [ -n "$a" ] || return 0
    for w in ${a//,/ }; do
      case $w in
        t) for i in "${!ON[@]}"; do ON[i]=1; done ;;
        n) for i in "${!ON[@]}"; do ON[i]=0; done ;;
        *) if [[ $w =~ ^([0-9]{1,4})(-([0-9]{1,4}))?$ ]]; then
             x=$((10#${BASH_REMATCH[1]})); y=$((10#${BASH_REMATCH[3]:-$x}))
             for ((i = x; i <= y; i++)); do [ "$i" -ge 1 ] && [ "$i" -le ${#ITEMS[@]} ] && ON[i-1]=$((1 - ON[i-1])); done
           else say "  Không hiểu: $w"; fi ;;
      esac
    done
  done
}

# ---------------------------------------------------------------- gói apt
pci_has() { local d; for d in /sys/bus/pci/devices/*; do [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10ec ] || continue; case $(cat "$d/device") in 0x8168|0x8161) return 0 ;; esac; done; return 1; }

# Chọn tên gói có trong kho; in "co TÊN", "roi TÊN" (đã cài) hoặc "khong TÊN"
resolve() {
  local spec p names
  names=$(printf '%s\n' "$@" | tr '|' '\n')
  # shellcheck disable=SC2086
  apt-cache policy $names 2>/dev/null | awk '/^[^ ].*:$/{p=$0; sub(/:$/,"",p)} /^  Installed:/{i=$2} /^  Candidate:/{print p, i, $2}' > "$TMP/policy"
  for spec in "$@"; do
    local r="khong ${spec%%|*}"
    for p in ${spec//|/ }; do
      local line; line=$(awk -v p="$p" '$1==p{print $2, $3; exit}' "$TMP/policy")
      case $line in '') ;; '(none) (none)') ;; *[0-9]snap[0-9]*) r="snap $p" ;; '(none) '*) r="co $p"; break ;; *) r="roi $p"; break ;; esac
    done
    printf '%s\n' "$r"
  done
}

part_goi() {
  h1 "GÓI APT"
  local grp list p specs=() opt=() i r kind want=() skip=() already=0
  if [ $DRY = 0 ] && ask "Chạy 'sudo apt-get update' để cập nhật danh sách gói?"; then sudo apt-get update || warn "apt-get update báo lỗi, danh sách gói có thể cũ"; fi
  while IFS=: read -r grp list; do case $grp in ''|'#'*) continue ;; esac; for p in $list; do specs+=("$p"); done; done < "$HERE/goi-nen-cai.txt"
  if ! pci_has; then
    for i in "${!specs[@]}"; do [ "${specs[i]}" = r8168-dkms ] && unset 'specs[i]'; done
    say "Bỏ r8168-dkms: máy này không có card Realtek 8168."
  fi
  ITEMS=() GROUPS_=() ON=()
  while IFS=: read -r grp list; do case $grp in ''|'#'*) continue ;; esac; for p in $list; do ITEMS+=("$p"); GROUPS_+=("$grp"); ON+=(0); done; done < "$HERE/goi-tuy-chon.txt"
  if [ $DRY = 0 ]; then say ""; say "Gói tuỳ chọn, tick thêm nếu muốn (chưa cài gì ở bước này):"; menu; fi
  for i in "${!ITEMS[@]}"; do [ "${ON[i]}" = 1 ] && opt+=("${ITEMS[i]}"); done
  while read -r kind r; do
    case $kind in co) want+=("$r") ;; roi) already=$((already + 1)) ;; snap) skip+=("$r (bản này kéo theo snap)") ;; *) skip+=("$r") ;; esac
  done < <(resolve "${specs[@]}" ${opt[@]+"${opt[@]}"})

  say ""; say "Đã có sẵn: $already gói. Sẽ cài: ${#want[@]} gói."
  if [ ${#skip[@]} -gt 0 ]; then
    say "Không có trong kho đang bật, bỏ qua: ${skip[*]}"
    LOG+=("Gói apt bỏ qua: ${skip[*]}")
    if [ "$DISTRO" = debian ]; then say "  (unrar, translate-shell, r8168-dkms, ttf-mscorefonts-installer cần bật mục contrib và non-free trong kho Debian)"; fi
  fi
  [ ${#want[@]} -gt 0 ] || return 0

  # Trên Ubuntu network-manager-gnome kéo theo GNOME và gdm3 (thay lightdm). Chặn nếu máy chưa có.
  local no=()
  for p in gdm3 gnome-shell; do
    [ "$(resolve "$p")" = "co $p" ] && no+=("$p-")
  done

  # Thử giả lập; nếu có gói không cài được thì loại ra từng gói
  if ! apt-get -s install "${want[@]}" ${no[@]+"${no[@]}"} > "$TMP/sim" 2>&1; then
    say "Có gói xung đột, đang tìm..."
    local ok=() bad=()
    for p in "${want[@]}"; do
      if apt-get -s install ${ok[@]+"${ok[@]}"} "$p" ${no[@]+"${no[@]}"} >/dev/null 2>&1; then ok+=("$p"); else bad+=("$p"); fi
    done
    want=(${ok[@]+"${ok[@]}"})
    say "Bỏ qua vì không cài được cùng các gói khác: ${bad[*]}"
    LOG+=("Gói apt xung đột: ${bad[*]}")
    [ ${#want[@]} -gt 0 ] || return 0
    apt-get -s install "${want[@]}" ${no[@]+"${no[@]}"} > "$TMP/sim" 2>&1 || { warn "apt vẫn báo lỗi:"; tail -5 "$TMP/sim"; return 0; }
  fi
  say ""; say "Lệnh sẽ chạy: sudo apt-get install"
  printf '%s\n' "${want[*]} ${no[*]-}" | fold -sw 100 | sed 's/^/    /'
  if [ ${#no[@]} -gt 0 ]; then say "(tên có dấu - ở cuối là gói bị chặn, để không cài kèm GNOME và giữ lightdm)"; fi
  say "Tính cả gói phụ thuộc: $(grep -c '^Inst ' "$TMP/sim") gói."
  if grep -q '^Remv ' "$TMP/sim"; then say "CHÚ Ý, apt sẽ GỠ:"; awk '/^Remv /{print "    " $2}' "$TMP/sim"; else say "Không gỡ gói nào."; fi
  if grep -q '^Inst snapd ' "$TMP/sim"; then warn "danh sách này kéo theo snapd nên không cài. Hãy bỏ bớt gói tuỳ chọn."; return 0; fi
  if ask "Cài?"; then
    if sudo apt-get install "${want[@]}" ${no[@]+"${no[@]}"}; then say "Đã cài xong."; else warn "apt báo lỗi, xem ở trên. Có thể chạy lại phần packages."; LOG+=("Phần packages: apt báo lỗi"); fi
  fi
}

# ---------------------------------------------------------------- config trong home
part_config() {
  h1 "CONFIG TRONG THƯ MỤC HOME"
  unlock
  local f rel perm pulse=0 skipped=0
  [ -e /usr/lib/systemd/user/pulseaudio.service ] && pulse=1
  : > "$TMP/ba"
  declare -A PERM=()
  while IFS=$'\t' read -r perm rel; do PERM[$rel]=${perm%% *}; done < "$B/thong-tin/quyen.tsv"
  while IFS= read -r -d '' f; do
    rel=${f#"$B"/home/}
    if [ $pulse = 0 ]; then case $rel in
      .config/systemd/user/pipewire*|.config/systemd/user/wireplumber*|.config/systemd/user/*.wants/pulseaudio.*) skipped=1; continue ;; esac; fi
    perm=${PERM[home/$rel]:-}; [ -n "$perm" ] || perm=$([ "$rel" = .fehbg ] && echo 755 || echo 644)
    printf '%s\0%s\0%s\0' "$f" "$H/$rel" "$perm" >> "$TMP/ba"
  done < <(find "$B/home" \( -type f -o -type l \) -print0)
  if [ "$UNLOCK" = co ]; then
    while IFS= read -r -d '' f; do
      rel=${f#"$TMP/bi-mat/"}; case $rel in dotstash/chuyen/home/*) rel=${rel#dotstash/chuyen/home/} ;; dotstash/*) continue ;; esac
      perm=600; [ -L "$f" ] || perm=$(stat -c %a -- "$f")
      printf '%s\0%s\0%s\0' "$f" "$H/$rel" "$perm" >> "$TMP/ba"
    done < <(find "$TMP/bi-mat" \( -type f -o -type l \) -print0)
  fi
  perl "$HERE/loc-token.pl" ghep "$MAP" xem "$KEEP" "$TMP/bi-mat" "$TMP/bc" < "$TMP/ba" || die "không xem trước được"
  say ""
  say "Tạo mới: $(grep -c '^MOI' "$TMP/bc") file. Giống sẵn, để yên: $(grep -c '^GIONG' "$TMP/bc")."
  say "Thay file đang có: $(grep -c '^DOI' "$TMP/bc"). File cũ được cất vào $(short "$KEEP")"
  grep '^DOI' "$TMP/bc" | cut -f2 | sed "s#^$H/#    ~/#" | head -40
  [ "$(grep -c '^DOI' "$TMP/bc")" -le 40 ] || say "    ... (danh sách đầy đủ sẽ nằm trong $(short "$KEEP")/danh-sach.txt)"
  if grep -q '^THIEUMA' "$TMP/bc"; then say "Bỏ qua vì cần token trong phần mã hoá:"; grep '^THIEUMA' "$TMP/bc" | cut -f2 | sed "s#^$H/#    ~/#"; LOG+=("Config chưa khôi phục vì chưa mở phần mã hoá: $(grep -c '^THIEUMA' "$TMP/bc") file"); fi
  if [ $skipped = 1 ]; then say "Bỏ qua phần chặn PipeWire vì chưa cài pulseaudio (tránh mất tiếng). Cài xong hãy chạy lại phần config."; LOG+=("Chưa chặn PipeWire vì chưa có pulseaudio"); fi
  if [ -n "$DOTSTASH_HOME_CU" ] && grep -q '^DUONGDAN' "$TMP/bc"; then
    say "Tên user đã khác: tự đổi $DOTSTASH_HOME_CU thành $H trong các file sau:"
    grep '^DUONGDAN' "$TMP/bc" | cut -f2 | sed "s#^$H/#    ~/#"
  fi
  if [ "$(grep -cE '^(MOI|DOI)' "$TMP/bc")" = 0 ]; then say "Không có gì để thay đổi."; return 0; fi
  ask "Khôi phục?" || return 0
  perl "$HERE/loc-token.pl" ghep "$MAP" ghi "$KEEP" "$TMP/bi-mat" "$TMP/bc" < "$TMP/ba" || die "lỗi khi khôi phục. File cũ nằm trong $KEEP"
  mkdir -p "$KEEP" && { echo "# DOI = đã thay (bản cũ nằm trong thư mục này), MOI = tạo mới"; grep -E '^(MOI|DOI|LOI)' "$TMP/bc"; } > "$KEEP/danh-sach.txt"
  chmod 700 "$H/.dotfiles-cu"
  say "Đã khôi phục $(grep -cE '^(MOI|DOI)' "$TMP/bc") file."
  if grep -q '^LOI' "$TMP/bc"; then warn "không ghi được:"; grep '^LOI' "$TMP/bc" | cut -f2 | sed 's/^/    /' >&2; LOG+=("Config lỗi: $(grep -c '^LOI' "$TMP/bc") file"); fi
  for f in .ssh .gnupg .password-store; do [ -d "$H/$f" ] && chmod 700 "$H/$f"; done
  LOG+=("Đăng xuất rồi đăng nhập lại để config, bộ gõ và kho mật khẩu GNOME có hiệu lực")
}

# ---------------------------------------------------------------- font
FONT_BASE=https://raw.githubusercontent.com/adi1090x/rofi/512a585fff6da5b2a90e5948059b062516ddb2e7/fonts
FONTS=(
  "Iosevka-Nerd-Font-Complete.ttf 434b3e0adcdf080018b2813dfd72a53e983633311d40ad1ff954d8f8d7ff4fe7"
  "Icomoon-Feather.ttf 90ac8162af2bebe68bfef2d62e056a8131633d6cc685876ab0c8264213810158"
  "GrapeNuts-Regular.ttf bf9ae20761b540a02058d89d1508e674dfc63c8e146605322b0283626c61a5ed"
)
part_font() {
  h1 "FONT"
  local x name sum d=$H/.fonts/dotstash miss=()
  say "Font JetBrainsMono và FiraCode đã nằm trong phần config."
  for x in "${FONTS[@]}"; do [ -f "$d/${x%% *}" ] || miss+=("$x"); done
  if [ ${#miss[@]} -gt 0 ]; then
    say "Sẽ tải từ kho theme rofi adi1090x (khoảng 1,5 MB) vào $(short "$d"):"
    for x in "${miss[@]}"; do say "    ${x%% *}"; done
    if ask "Tải?"; then
      have curl || { warn "chưa có curl (sudo apt install curl)"; return 0; }
      mkdir -p "$d"
      for x in "${miss[@]}"; do
        name=${x%% *} sum=${x##* }
        if curl -fsSL -o "$TMP/$name" "$FONT_BASE/$name" && echo "$sum  $TMP/$name" | sha256sum -c --quiet >/dev/null 2>&1; then cp -- "$TMP/$name" "$d/$name"; say "  Xong $name"
        else warn "không tải được $name hoặc file tải về không đúng"; LOG+=("Chưa có font $name"); fi
      done
    fi
  fi
  if [ $DRY = 0 ]; then
    if have fc-cache; then fc-cache -f "$H/.fonts" 2>/dev/null; say "Đã nạp lại danh sách font."; else warn "chưa có fc-cache (gói fontconfig)"; fi
  fi
}

# ---------------------------------------------------------------- tmux
# In "tên url nhánh" của các plugin chưa có
tmux_thieu() {
  local conf=$H/.tmux.conf d=$H/.tmux/plugins p name url br
  while IFS= read -r p; do
    br=''; case $p in *'#'*) br=${p#*#}; p=${p%%#*} ;; esac
    case $p in http*://*|git@*) url=$p ;; */*) url=https://github.com/$p ;; *) continue ;; esac
    name=${p##*/}; name=${name%.git}
    [[ $name =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || continue
    [ -d "$d/$name" ] || printf '%s %s %s\n' "$name" "$url" "$br"
  done < <(sed -nE "s/^[[:space:]]*set(-option)?[[:space:]]+-[a-z]+[[:space:]]+@plugin[[:space:]]+['\"]?([^'\"[:space:]]+).*/\2/p" "$conf" | { cat; echo tmux-plugins/tpm; } | sort -u)
}
part_tmux() {
  h1 "PLUGIN TMUX"
  local d=$H/.tmux/plugins p name url br todo
  [ -r "$H/.tmux.conf" ] || { say "Chưa có ~/.tmux.conf, hãy chạy phần config trước."; return 0; }
  mapfile -t todo < <(tmux_thieu)
  if [ ${#todo[@]} = 0 ]; then say "Đã đủ plugin."; return 0; fi
  say "Sẽ tải vào ~/.tmux/plugins:"
  for p in "${todo[@]}"; do say "    ${p#* }"; done
  ask "Tải?" || return 0
  have git || { warn "chưa có git (sudo apt install git)"; return 0; }
  mkdir -p "$d"
  for p in "${todo[@]}"; do
    read -r name url br <<<"$p"
    if GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 --recursive ${br:+--branch "$br"} -- "$url" "$d/$name"; then say "  Xong $name"
    else warn "không tải được $url"; LOG+=("Chưa có plugin tmux $name"); fi
  done
}

# ---------------------------------------------------------------- /etc
THAM_KHAO=' /etc/fstab /etc/crypttab /etc/default/grub '
part_he_thong() {
  h1 "FILE HỆ THỐNG"
  local f dest rel perm mode own src a n=0 hid later=()
  local bk; bk=/var/backups/dotstash-$(date +%Y%m%d-%H%M%S)
  say "Từng file được hiện khác biệt để bạn quyết định. File cũ được chép vào $bk trước khi thay."
  if ! grep -q "$PRETTY_NAME" "$B/thong-tin/may.txt"; then say "Backup lấy từ bản hệ điều hành khác, nên xem kỹ từng file."; fi
  if grep -rqE '@@DOTSTASH_[0-9]+@@' "$B/he-thong" 2>/dev/null; then unlock; fi # unlock chỉ hỏi một lần
  while IFS= read -r -d '' f <&3; do
    dest=${f#"$B/he-thong"}; rel=he-thong$dest; hid=0; src=$f
    case $THAM_KHAO in *" $dest "*) later+=("$dest"); continue ;; esac
    if [ ! -d "$(dirname "$dest")" ]; then say ""; say "$dest: bỏ qua, phần mềm liên quan chưa cài"; LOG+=("Chưa đặt $dest vì phần mềm liên quan chưa cài"); continue; fi
    case $dest in *vivaldi*) [ -d /opt/vivaldi ] || { say ""; say "$dest: bỏ qua, chưa cài Vivaldi"; LOG+=("Chưa đặt $dest vì chưa cài Vivaldi"); continue; } ;; esac
    if [ -n "$DOTSTASH_HOME_CU" ]; then
      perl "$HERE/loc-token.pl" doiten "$DOTSTASH_HOME_CU" "$H" < "$f" > "$TMP/ten" || { warn "$dest: không đổi được tên user"; continue; }
      if ! cmp -s "$f" "$TMP/ten"; then
        f=$TMP/ten src=$TMP/ten; say ""; say "$dest: đã đổi ${DOTSTASH_HOME_CU##*/} thành ${H##*/} trong bản backup"
      fi
    fi
    if grep -qE '@@DOTSTASH_[0-9]+@@' "$f"; then
      hid=1
      [ "$UNLOCK" = co ] || { say ""; say "$dest: bỏ qua, cần mở phần mã hoá"; LOG+=("Chưa đặt $dest vì cần phần mã hoá"); continue; }
      src=$TMP/dien; perl -e 'my %m; open F,$ARGV[0]; while(<F>){chomp;my($n,$x)=split/\t/;$m{$n}=pack"H*",$x} local $/; open G,$ARGV[1]; my $d=<G>; $d=~s/\@\@DOTSTASH_(\d+)\@\@/exists $m{$1}?$m{$1}:exit 1/ge; print $d' "$MAP" "$f" > "$src" || { warn "$dest: thiếu token"; continue; }
    fi
    # hosts của máy cũ thiếu tên máy mới thì sudo báo lỗi, nên thêm vào
    if [ "$dest" = /etc/hosts ] && ! grep -qwF -- "$(uname -n)" "$src"; then
      { cat -- "$src"; printf '\n127.0.1.1\t%s\n' "$(uname -n)"; } > "$TMP/hosts"; src=$TMP/hosts f=$TMP/hosts
    fi
    if cmp -s "$src" "$dest"; then say ""; say "$dest: giống sẵn"; continue; fi
    say ""; say "--- $dest"
    if [ ! -e "$dest" ]; then say "(chưa có trên máy, sẽ tạo mới)"; [ $hid = 1 ] || sed 's/^/  + /' "$f" | head -40
    elif [ ! -r "$dest" ]; then say "(không đọc được bản hiện tại nếu không có sudo)"
    elif [ $hid = 1 ]; then say "(có khác biệt; file chứa token nên không hiện nội dung)"
    else diff -u --label "đang có" --label "backup" "$dest" "$f" | tail -n +3 | head -60 | sed 's/^/  /'; fi
    if [ $DRY = 1 ]; then continue; fi
    printf 'Dùng bản backup cho %s? [y = có, N = không, q = dừng phần này] ' "$dest"
    IFS= read -r a || a=q
    case $a in q|Q) break ;; y|Y|yes) ;; *) continue ;; esac
    perm=$(perm_of "$rel"); mode=${perm%% *}; own=${perm#* }
    getent passwd "${own%%:*}" >/dev/null && getent group "${own##*:}" >/dev/null || own=root:root
    if sudo test -e "$dest" || sudo test -L "$dest"; then
      sudo mkdir -p -m 700 "$bk" && sudo mkdir -p "$bk$(dirname "$dest")" && sudo cp -a -- "$dest" "$bk$dest" || { warn "không cất được bản cũ, để nguyên $dest"; continue; }
    fi
    if sudo install -T -m "$mode" -o "${own%%:*}" -g "${own##*:}" -- "$src" "$dest"; then
      say "  Đã đặt $dest"; n=$((n + 1))
      case $dest in
        /etc/keyd/*) LOG+=("Áp dụng keyd: sudo systemctl enable --now keyd && sudo keyd reload") ;;
        /etc/systemd/system/*.service) LOG+=("Bật dịch vụ: sudo systemctl daemon-reload && sudo systemctl enable ${dest##*/}") ;;
        /etc/udev/*) LOG+=("Nạp quy tắc udev: sudo udevadm control --reload") ;;
        /etc/locale.gen) LOG+=("Tạo ngôn ngữ: sudo locale-gen") ;;
        /etc/samba/*) LOG+=("Áp dụng Samba: sudo systemctl restart smbd") ;;
        /etc/docker/*) LOG+=("Áp dụng Docker: sudo systemctl restart docker") ;;
        /etc/systemd/logind.conf|/etc/lightdm/*|/etc/default/keyboard|/etc/pulse/*|/etc/modprobe.d/*|/etc/environment|/etc/X11/*) LOG+=("Khởi động lại máy để áp dụng $dest") ;;
      esac
    else warn "không ghi được $dest"; fi
  done 3< <(find "$B/he-thong" -type f -print0 | sort -z)
  say ""; say "Đã đặt $n file."
  if [ ${#later[@]} -gt 0 ]; then
    say "Chỉ để tham khảo vì gắn với phần cứng máy cũ, bạn tự so và sửa:"
    for f in "${later[@]}"; do say "    diff $f $B/he-thong$f"; done
  fi
}

# ---------------------------------------------------------------- cài tay
# Thêm các chỗ cài hay gặp, để tìm được cả lệnh chưa nằm trong PATH
PATH_CU=$PATH
tinh_path() {
  local d
  PATH_THEM=$H/.local/bin:$H/.cargo/bin:$H/.fzf/bin:/usr/local/bin:/opt/sqlcl/bin:/opt/oracle/instantclient
  for d in "$H"/.config/nvm/versions/node/*/bin; do [ -d "$d" ] && PATH_THEM=$PATH_THEM:$d; done
}

# Kiểm tra một mục cài tay. Đặt KQ = co | thieu | loi | khong-ro và GHI = lý do. Không sửa gì.
kiem_muc() {
  local k v cmd rc n=0 bad=0 out
  KQ=khong-ro GHI=''; tinh_path
  while read -r k v; do
    n=$((n + 1))
    case $k in
      @pkg) dpkg-query -W -f '${db:Status-Abbrev}' "$v" 2>/dev/null | grep -q '^ii' || { bad=$((bad + 1)); GHI="$GHI, chưa có gói $v"; } ;;
      @file) case $v in '~/'*) v=$H/${v#'~/'} ;; esac; [ -e "$v" ] || { bad=$((bad + 1)); GHI="$GHI, không thấy $(short "$v")"; } ;;
      @service) systemctl is-active --quiet "$v" 2>/dev/null || { KQ=loi; GHI="$GHI, dịch vụ $v chưa chạy"; } ;;
      @cmd|@run)
        cmd=$(PATH=$PATH_CU:$PATH_THEM command -v "${v%% *}")
        if [ -z "$cmd" ]; then bad=$((bad + 1)); GHI="$GHI, không thấy lệnh ${v%% *}"; continue; fi
        PATH=$PATH_CU command -v "${v%% *}" >/dev/null || GHI="$GHI, ${v%% *} nằm ở $(short "$cmd") nhưng chưa có trong PATH"
        if [ $k = @run ]; then
          # shellcheck disable=SC2086
          out=$(cd / && XDG_STATE_HOME=$TMP PATH=$PATH_CU:$PATH_THEM timeout -k 2 40 $v 2>&1 </dev/null); rc=$?
          [ $rc = 0 ] || { KQ=loi; GHI="$GHI, '$v' báo lỗi: $(printf '%s\n' "$out" | grep . | head -1 | cut -c1-120)"; }
        fi ;;
    esac
  done < <(awk -v want="[$1]" '$0==want{p=1; next} /^\[.*\]$/||/^== /{p=0} p && /^@/' "$HERE/cai-tay.txt")
  GHI=${GHI#, }
  if [ $n = 0 ]; then return 0; fi
  if [ $bad = $n ] || { [ $bad -gt 0 ] && [ "$KQ" = loi ] && ! have_muc "$1"; }; then KQ=thieu; elif [ $bad -gt 0 ]; then KQ=loi; elif [ "$KQ" != loi ]; then KQ=co; fi
}
# Có ít nhất một gói, file hoặc lệnh của mục này không (không tính dịch vụ)
have_muc() {
  local k v
  while read -r k v; do
    case $k in
      @pkg) dpkg-query -W -f '${db:Status-Abbrev}' "$v" 2>/dev/null | grep -q '^ii' && return 0 ;;
      @file) case $v in '~/'*) v=$H/${v#'~/'} ;; esac; [ -e "$v" ] && return 0 ;;
      @cmd|@run) PATH=$PATH_CU:$PATH_THEM command -v "${v%% *}" >/dev/null && return 0 ;;
    esac
  done < <(awk -v want="[$1]" '$0==want{p=1; next} /^\[.*\]$/||/^== /{p=0} p && /^@/' "$HERE/cai-tay.txt")
  return 1
}

part_kiem_tra() {
  local x name line g='' i n=0 co=0 thieu=() loi=() miss=() kho=() kind r d=$H/.fonts/dotstash
  say "Chỉ kiểm tra, không sửa gì."
  h1 "GÓI APT NÊN CÀI"
  local specs=() grp list p
  while IFS=: read -r grp list; do case $grp in ''|'#'*) continue ;; esac; for p in $list; do [ "$p" = r8168-dkms ] && ! pci_has && continue; specs+=("$p"); done; done < "$HERE/goi-nen-cai.txt"
  while read -r kind r; do case $kind in roi) n=$((n + 1)) ;; co) miss+=("$r") ;; *) kho+=("$r") ;; esac; done < <(resolve "${specs[@]}")
  say "Đã cài $n/${#specs[@]} gói."
  if [ ${#miss[@]} -gt 0 ]; then say "THIẾU: ${miss[*]}"; LOG+=("Cài gói thiếu: bash dotstash.sh restore packages"); fi
  if [ ${#kho[@]} -gt 0 ]; then say "Không có trong kho đang bật: ${kho[*]}"; fi
  if [ -n "$(dpkg --audit 2>/dev/null)" ]; then say "LỖI: có gói cài dở dang"; LOG+=("Sửa gói cài dở: sudo dpkg --configure -a && sudo apt-get -f install"); fi

  h1 "FONT VÀ PLUGIN TMUX"
  miss=(); for x in "${FONTS[@]}"; do [ -f "$d/${x%% *}" ] || miss+=("${x%% *}"); done
  if [ ${#miss[@]} = 0 ]; then say "Font tải thêm: đủ."; else say "THIẾU font: ${miss[*]}"; LOG+=("Tải font: bash dotstash.sh restore fonts"); fi
  if [ -r "$H/.tmux.conf" ]; then
    x=$(tmux_thieu | cut -d' ' -f1 | tr '\n' ' ')
    if [ -z "$x" ]; then say "Plugin tmux: đủ."; else say "THIẾU plugin tmux: $x"; LOG+=("Tải plugin tmux: bash dotstash.sh restore tmux"); fi
  else say "THIẾU ~/.tmux.conf"; fi

  h1 "PHẦN MỀM CÀI TAY"
  while IFS= read -r line; do
    case $line in
      '== '*) g=${line#== }; printf '\n %s\n' "$g" ;;
      '['*']') name=${line#[}; name=${name%]}; kiem_muc "$name"
        case $KQ in
          co) co=$((co + 1)); printf '  [ có  ] %s%s\n' "$name" "${GHI:+ ($GHI)}" ;;
          thieu) thieu+=("$name"); printf '  [THIẾU] %s\n' "$name" ;;
          loi) loi+=("$name"); printf '  [ LỖI ] %s: %s\n' "$name" "$GHI" ;;
          *) printf '  [  ?  ] %s: tự xem lại\n' "$name" ;;
        esac ;;
    esac
  done < "$HERE/cai-tay.txt"
  say ""; say "Có: $co. Thiếu: ${#thieu[@]}. Lỗi: ${#loi[@]}."
  if [ $((${#thieu[@]} + ${#loi[@]})) -gt 0 ]; then LOG+=("Phần mềm cài tay còn thiếu hoặc lỗi. Cài: bash dotstash.sh restore apps (mục thiếu được tick sẵn, bỏ tick mục không cần)"); fi

  h1 "MỞ TERMINAL CÓ BÁO LỖI KHÔNG"
  # Mở thử một bash đăng nhập giống lúc SSH vào; TMUX=... để .bashrc không tự mở tmux
  x=$(TMUX=kiem-tra PATH=$PATH_CU timeout -k 2 30 setsid -w bash -lic exit </dev/null 2>&1 | grep -aE 'bash|line [0-9]+:' | grep -aE 'No such file|not found|syntax error|Permission denied')
  # ble.sh không nạp trong kiểu mở thử này nên bỏ qua dòng của nó nếu đã cài
  [ -e "$H/.local/share/blesh/ble.sh" ] && x=$(printf '%s\n' "$x" | grep -v 'ble-')
  if [ -z "$x" ]; then say "Không thấy lỗi."; else printf '%s\n' "$x" | awk '!s[$0]++{print "  " $0}' | head -20; LOG+=("Terminal còn báo lỗi khi mở, thường do thiếu phần mềm cài tay ở trên"); fi

  if [ ${#LOG[@]} = 0 ]; then say ""; say "TẤT CẢ ĐỀU ĐỦ."; fi
  say ""; say "Muốn so config và /etc với backup: bash dotstash.sh restore preview"
}

part_cai_tay() {
  h1 "PHẦN MỀM CÀI TAY"
  local line g='' name='' i TEN=()
  ITEMS=() GROUPS_=() ON=()
  while IFS= read -r line; do
    case $line in '#'*) ;; '== '*) g=${line#== } ;; '['*']') name=${line#[}; ITEMS+=("${name%]}"); GROUPS_+=("$g"); ON+=(0) ;; esac
  done < "$HERE/cai-tay.txt"
  if [ $DRY = 1 ]; then say "${#ITEMS[@]} mục, chạy phần apps để tick."; return 0; fi
  say "Đang xem mục nào đã có..."
  for i in "${!ITEMS[@]}"; do
    name=${ITEMS[i]}; TEN+=("$name"); kiem_muc "$name"
    case $KQ in co) ITEMS[i]="$name (đã có)" ;; thieu) ON[i]=1 ;; loi) ON[i]=1; ITEMS[i]="$name (LỖI: $GHI)" ;; esac
  done
  say "Mục thiếu hoặc lỗi được tick sẵn, bỏ tick mục bạn không cần. Chưa cài gì ở bước này."
  menu
  local x tu=() tay=() a k rc truoc log kq=() moi=0
  for i in "${!TEN[@]}"; do
    [ "${ON[i]}" = 1 ] || continue
    if [ -n "$(khoi_muc "${TEN[i]}" | grep '^\$ ')" ]; then tu+=("${TEN[i]}"); else tay+=("${TEN[i]}"); fi
  done
  if [ ${#tay[@]} -gt 0 ]; then
    h1 "BẠN TỰ CÀI (cần chọn model, đăng nhập hoặc không có link tải thẳng)"
    for name in "${tay[@]}"; do printf '\n### %s\n' "$name"; khoi_muc "$name" | sed 's/^/  /'; done
    LOG+=("Tự cài theo hướng dẫn: $(printf '%s; ' "${tay[@]}")")
  fi
  [ ${#tu[@]} -gt 0 ] || return 0

  h1 "SCRIPT SẼ CHẠY CÁC LỆNH SAU"
  for name in "${tu[@]}"; do printf '\n### %s\n' "$name"; khoi_muc "$name" | sed 's/^/  /'; done
  say ""; say "File tải về nằm trong thư mục tạm và được dọn sau khi xong. Mục nào lỗi thì dừng mục đó và chuyển sang mục kế."
  if [ -n "$(dpkg --audit 2>/dev/null)" ]; then warn "có gói cài dở dang. Chạy trước: sudo dpkg --configure -a && sudo apt-get -f install"; return 0; fi
  for x in / "$H"; do
    a=$(df --output=avail -BG "$x" | tail -1 | tr -dc 0-9)
    [ "$a" -ge 10 ] || { warn "ổ chứa $x chỉ còn ${a}G trống. Cài hết các mục cần khoảng 10G."; break; }
  done
  printf 'Chạy %s mục trên? [y = chạy hết, h = hỏi từng mục, N = không] ' "${#tu[@]}"
  IFS= read -r a || a=''; case $a in y|Y|yes) a=y ;; h|H) a=h ;; *) return 0 ;; esac
  sudo -v || { warn "không dùng được sudo"; return 0; }
  mkdir -p "$H/.cache"; WORK=$(mktemp -d "$H/.cache/dotstash-cai.XXXXXX") || return 0
  log=$H/.cache/dotstash-cai-$(date +%Y%m%d-%H%M%S).log
  k=0
  for name in "${tu[@]}"; do
    k=$((k + 1)); printf '\n##### [%s/%s] %s\n' "$k" "${#tu[@]}" "$name"
    if [ $a = h ]; then
      local b; printf 'Cài? [y = có, N = bỏ qua, q = dừng] '; IFS= read -r b || b=q
      case $b in y|Y|yes) ;; q|Q) break ;; *) kq+=("[BỎ QUA] $name"); continue ;; esac
    fi
    mkdir "$WORK/$k"; truoc=$(ls /etc/apt/sources.list.d 2>/dev/null)
    {
      echo 'set -e -o pipefail'
      echo '. /etc/os-release'
      echo 'curl() { command curl -sS "$@"; }'
      printf 'DISTRO=%s\n' "$DISTRO"
      echo 'export GIT_SSH_COMMAND="ssh -o StrictHostKeyChecking=accept-new"'
      khoi_muc "$name" | sed -n 's/^\$ //p' | while IFS= read -r line; do printf 'printf "+ %%s\\n" %q\n%s\n' "$line" "$line"; done
    } > "$WORK/$k.sh"
    printf '\n##### %s\n' "$name" >> "$log"
    ( cd "$WORK/$k" && bash "$WORK/$k.sh" </dev/null 2>&1 ) | tee -a "$log"; rc=${PIPESTATUS[0]}
    if [ "$rc" != 0 ]; then
      # Kho apt vừa thêm mà cài lỗi thì tắt đi, để không làm hỏng các lần apt sau
      ls /etc/apt/sources.list.d 2>/dev/null | while IFS= read -r x; do
        case $x in *.list|*.sources) printf '%s\n' "$truoc" | grep -qxF -- "$x" || { sudo mv -- "/etc/apt/sources.list.d/$x" "/etc/apt/sources.list.d/$x.tat" && say "  Đã tắt kho vừa thêm: $x"; } ;; esac
      done
    fi
    rm -rf -- "${WORK:?}/$k"
    kiem_muc "$name"
    if [ "$rc" = 0 ] && [ "$KQ" = co ]; then kq+=("[  OK  ] $name"); moi=$((moi + 1))
      case $name in keyd*|Vivaldi) LOG+=("Đặt lại config của $name: bash dotstash.sh restore system") ;; esac
    else kq+=("[ LỖI  ] $name${GHI:+: $GHI}"); fi
  done
  h1 "KẾT QUẢ CÀI"
  printf '  %s\n' "${kq[@]}"
  say ""; say "Nhật ký: $(short "$log")"
  [ $moi -gt 0 ] && LOG+=("Đăng xuất rồi đăng nhập lại để terminal nhận các lệnh mới")
  if printf '%s\n' "${kq[@]}" | grep -q '^\[ LỖI'; then LOG+=("Có mục cài lỗi, xem $(short "$log") rồi chạy lại phần apps"); fi
}
# Nội dung một mục trong cai-tay.txt, bỏ các dòng @
khoi_muc() { awk -v want="[$1]" '$0==want{p=1; next} /^\[.*\]$/||/^== /{p=0} p && !/^@/' "$HERE/cai-tay.txt"; }

finish() {
  [ $DRY = 0 ] || return 0
  if [ ${#LOG[@]} -gt 0 ]; then h1 "VIỆC CÒN LẠI"; printf '%s\n' "${LOG[@]}" | awk '!s[$0]++{print "  - " $0}'; fi
  if [ -d "$KEEP" ]; then say ""; say "File cũ: $(short "$KEEP"). Script không tự xoá thư mục này."; fi
}

PHAN=${1:-all}
# Tên phần của bản cũ vẫn dùng được
case $PHAN in xem) PHAN=preview ;; goi) PHAN=packages ;; font) PHAN=fonts ;; he-thong) PHAN=system ;; cai-tay) PHAN=apps ;; kiem-tra) PHAN=check ;; tat-ca) PHAN=all ;; esac
case $PHAN in
  preview) DRY=1; check_backup; part_goi; part_config; part_tmux; part_he_thong ;;
  packages) part_goi ;;
  config) check_backup; part_config ;;
  fonts) part_font ;;
  tmux) part_tmux ;;
  system) check_backup; part_he_thong ;;
  apps) part_cai_tay; LOG+=("Xem lại phần nào còn thiếu: bash dotstash.sh restore check") ;;
  check) part_kiem_tra ;;
  all) check_backup; part_goi; part_config; part_font; part_tmux; part_he_thong; part_cai_tay; LOG+=("Xem phần nào còn thiếu: bash dotstash.sh restore check") ;;
  *) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
finish
