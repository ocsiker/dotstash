#!/usr/bin/env bash
# khoi-phuc.sh (bản server) - khôi phục từ thư mục backup/. Gọi qua: bash dotstash.sh khoi-phuc [phần]
#   xem      xem trước gói và config sẽ thay đổi, không ghi gì
#   goi      cài gói apt
#   config   đặt lại config trong thư mục home
#   tmux     tải TPM và các plugin khai báo trong ~/.tmux.conf
#   cai-tay  tick phần mềm ngoài apt để cài; hiện hết lệnh rồi mới hỏi
#   kiem-tra xem phần nào đã đủ, thiếu hoặc lỗi; không sửa gì
# Mỗi phần đều hiện trước việc sẽ làm và chỉ làm khi bạn gõ y. Không đụng tới ~/.ssh và không sửa file config có sẵn trong /etc.
set -u
umask 022
export LC_ALL=C.UTF-8

HERE=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)
export HOME=${HOME%/}
H=$HOME
B=$HERE/backup
KEEP=$H/.dotfiles-cu/$(date +%Y%m%d-%H%M%S)
while [ -e "$KEEP" ]; do KEEP=$KEEP-1; done
TMP='' DRY=0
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

if [ "$(id -u)" = 0 ]; then
  # Nhiều server chỉ có user root và không có lệnh sudo
  [ -z "${SUDO_USER:-}" ] || die "đừng thêm sudo ở đầu. Script tự hỏi sudo khi cần."
  sudo() { [ "$1" = -v ] || "$@"; }
else have sudo || die "máy này chưa có sudo. Hãy cài sudo bằng user root trước."; fi
. /etc/os-release
DISTRO=$ID
case $DISTRO in ubuntu|debian) ;; *) case " ${ID_LIKE:-} " in *" ubuntu "*) DISTRO=ubuntu ;; *" debian "*) DISTRO=debian ;; *) die "chỉ hỗ trợ Ubuntu và Debian" ;; esac ;; esac

case $(uname -m) in x86_64) ARCH=x86_64 ;; aarch64|arm64) ARCH=arm64 ;; *) ARCH=khac ;; esac
TMP=$(mktemp -d "${TMPDIR:-/tmp}/dotstash.XXXXXX") || die "không tạo được thư mục tạm"

need_backup() { [ -f "$B/kiem-tra.sha256" ] || die "không thấy backup tại $B. Hãy đặt thư mục backup cạnh script này."; }
check_backup() {
  need_backup
  say "Kiểm tra bản backup ($(sed -n 's/^Ngày backup: //p' "$B/thong-tin/may.txt"), từ $(sed -n 's/^Hệ điều hành: //p' "$B/thong-tin/may.txt"))..."
  ( cd "$B" && sha256sum -c --quiet kiem-tra.sha256 ) >&2 && return 0
  warn "các file trên đã thay đổi hoặc hỏng so với lúc backup. Nếu chính bạn đã sửa chúng thì có thể tiếp tục."
  [ $DRY = 1 ] || ask "Vẫn tiếp tục?" || exit 1
}

# Home của máy cũ nếu khác bây giờ, để tự đổi đường dẫn trong config
home_cu() { local u; u=$(sed -n 's/^Home: //p' "$B/thong-tin/may.txt" 2>/dev/null); if [ -n "$u" ] && [ "$u" != "$H" ]; then printf '%s' "$u"; fi; }
DOTSTASH_HOME_CU=$(home_cu); export DOTSTASH_HOME_CU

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
    if [ "$DISTRO" = debian ]; then say "  (unrar cần bật mục non-free trong kho Debian; Debian 12 không có eza)"; fi
  fi
  [ ${#want[@]} -gt 0 ] || return 0

  # Thử giả lập; nếu có gói không cài được thì loại ra từng gói
  if ! apt-get -s install "${want[@]}" > "$TMP/sim" 2>&1; then
    say "Có gói xung đột, đang tìm..."
    local ok=() bad=()
    for p in "${want[@]}"; do
      if apt-get -s install ${ok[@]+"${ok[@]}"} "$p" >/dev/null 2>&1; then ok+=("$p"); else bad+=("$p"); fi
    done
    want=(${ok[@]+"${ok[@]}"})
    say "Bỏ qua vì không cài được cùng các gói khác: ${bad[*]}"
    LOG+=("Gói apt xung đột: ${bad[*]}")
    [ ${#want[@]} -gt 0 ] || return 0
    apt-get -s install "${want[@]}" > "$TMP/sim" 2>&1 || { warn "apt vẫn báo lỗi:"; tail -5 "$TMP/sim"; return 0; }
  fi
  say ""; say "Lệnh sẽ chạy: sudo apt-get install"
  printf '%s\n' "${want[*]}" | fold -sw 100 | sed 's/^/    /'
  say "Tính cả gói phụ thuộc: $(grep -c '^Inst ' "$TMP/sim") gói."
  if grep -q '^Remv ' "$TMP/sim"; then say "CHÚ Ý, apt sẽ GỠ:"; awk '/^Remv /{print "    " $2}' "$TMP/sim"; else say "Không gỡ gói nào."; fi
  if grep -q '^Inst snapd ' "$TMP/sim"; then warn "danh sách này kéo theo snapd nên không cài. Hãy bỏ bớt gói tuỳ chọn."; return 0; fi
  if ask "Cài?"; then
    if sudo apt-get install -y "${want[@]}"; then say "Đã cài xong."; else warn "apt báo lỗi, xem ở trên. Có thể chạy lại phần goi."; LOG+=("Phần goi: apt báo lỗi"); fi
  fi
}

# ---------------------------------------------------------------- config trong home
part_config() {
  h1 "CONFIG TRONG THƯ MỤC HOME"
  local f rel perm
  : > "$TMP/ba"
  declare -A PERM=()
  while IFS=$'\t' read -r perm rel; do PERM[$rel]=${perm%% *}; done < "$B/thong-tin/quyen.tsv"
  while IFS= read -r -d '' f; do
    rel=${f#"$B"/home/}
    printf '%s\0%s\0%s\0' "$f" "$H/$rel" "${PERM[home/$rel]:-644}" >> "$TMP/ba"
  done < <(find "$B/home" \( -type f -o -type l \) -print0)
  perl "$HERE/loc-token.pl" ghep xem "$KEEP" "$TMP/bc" < "$TMP/ba" || die "không xem trước được"
  say ""
  say "Tạo mới: $(grep -c '^MOI' "$TMP/bc") file. Giống sẵn, để yên: $(grep -c '^GIONG' "$TMP/bc")."
  say "Thay file đang có: $(grep -c '^DOI' "$TMP/bc"). File cũ được cất vào $(short "$KEEP")"
  grep '^DOI' "$TMP/bc" | cut -f2 | sed "s#^$H/#    ~/#" | head -40
  [ "$(grep -c '^DOI' "$TMP/bc")" -le 40 ] || say "    ... (danh sách đầy đủ sẽ nằm trong $(short "$KEEP")/danh-sach.txt)"
  if [ -n "$DOTSTASH_HOME_CU" ] && grep -q '^DUONGDAN' "$TMP/bc"; then
    say "Tự đổi $DOTSTASH_HOME_CU thành $H trong các file sau:"
    grep '^DUONGDAN' "$TMP/bc" | cut -f2 | sed "s#^$H/#    ~/#"
  fi
  if grep -q '^TRONG' "$TMP/bc"; then
    say "Có chỗ token bị bỏ trống, bạn tự điền nếu server cần:"
    grep '^TRONG' "$TMP/bc" | cut -f2 | sed "s#^$H/#    ~/#"
  fi
  if [ "$(grep -cE '^(MOI|DOI)' "$TMP/bc")" = 0 ]; then say "Không có gì để thay đổi."; cargo_env; return 0; fi
  ask "Khôi phục?" || return 0
  perl "$HERE/loc-token.pl" ghep ghi "$KEEP" "$TMP/bc" < "$TMP/ba" || die "lỗi khi khôi phục. File cũ nằm trong $KEEP"
  mkdir -p "$KEEP" && { echo "# DOI = đã thay (bản cũ nằm trong thư mục này), MOI = tạo mới"; grep -E '^(MOI|DOI|LOI)' "$TMP/bc"; } > "$KEEP/danh-sach.txt"
  chmod 700 "$H/.dotfiles-cu"
  say "Đã khôi phục $(grep -cE '^(MOI|DOI)' "$TMP/bc") file."
  if grep -q '^LOI' "$TMP/bc"; then warn "không ghi được:"; grep '^LOI' "$TMP/bc" | cut -f2 | sed 's/^/    /' >&2; LOG+=("Config lỗi: $(grep -c '^LOI' "$TMP/bc") file"); fi
  if grep -q '^TRONG' "$TMP/bc"; then LOG+=("Điền token nếu server cần, vị trí xem ở backup/thong-tin/token-da-bo.txt"); fi
  cargo_env
  LOG+=("Mở một phiên SSH mới để thử, giữ phiên này lại phòng khi .bashrc có lỗi")
}
# .bashrc nạp ~/.cargo/env; server không cài Rust thì mỗi lần đăng nhập sẽ báo thiếu file
cargo_env() {
  [ $DRY = 0 ] && [ ! -e "$H/.cargo/env" ] || return 0
  grep -qsF '.cargo/env' "$H/.bashrc" "$H/.profile" "$H/.bash_exports" "$H/.bash_aliases" || return 0
  mkdir -p "$H/.cargo" && echo '# File trống do dotstash tạo vì chưa cài Rust. Cài rustup thì file này được thay.' > "$H/.cargo/env" &&
    say "Đã tạo ~/.cargo/env trống, để đăng nhập không báo thiếu file."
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
    [ "$k" = @tuy-chon ] && continue
    n=$((n + 1))
    case $k in
      @goi) dpkg-query -W -f '${db:Status-Abbrev}' "$v" 2>/dev/null | grep -q '^ii' || { bad=$((bad + 1)); GHI="$GHI, chưa có gói $v"; } ;;
      @file) case $v in '~/'*) v=$H/${v#'~/'} ;; esac; [ -e "$v" ] || { bad=$((bad + 1)); GHI="$GHI, không thấy $(short "$v")"; } ;;
      @dichvu) systemctl is-active --quiet "$v" 2>/dev/null || { KQ=loi; GHI="$GHI, dịch vụ $v chưa chạy"; } ;;
      @lenh|@chay)
        cmd=$(PATH=$PATH_CU:$PATH_THEM command -v "${v%% *}")
        if [ -z "$cmd" ]; then bad=$((bad + 1)); GHI="$GHI, không thấy lệnh ${v%% *}"; continue; fi
        PATH=$PATH_CU command -v "${v%% *}" >/dev/null || GHI="$GHI, ${v%% *} nằm ở $(short "$cmd") nhưng chưa có trong PATH"
        if [ $k = @chay ]; then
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
      @goi) dpkg-query -W -f '${db:Status-Abbrev}' "$v" 2>/dev/null | grep -q '^ii' && return 0 ;;
      @file) case $v in '~/'*) v=$H/${v#'~/'} ;; esac; [ -e "$v" ] && return 0 ;;
      @lenh|@chay) PATH=$PATH_CU:$PATH_THEM command -v "${v%% *}" >/dev/null && return 0 ;;
    esac
  done < <(awk -v want="[$1]" '$0==want{p=1; next} /^\[.*\]$/||/^== /{p=0} p && /^@/' "$HERE/cai-tay.txt")
  return 1
}

part_kiem_tra() {
  local x name line g='' i n=0 co=0 thieu=() loi=() miss=() kho=() kind r chon=()
  say "Chỉ kiểm tra, không sửa gì."
  h1 "GÓI APT NÊN CÀI"
  local specs=() grp list p
  while IFS=: read -r grp list; do case $grp in ''|'#'*) continue ;; esac; for p in $list; do specs+=("$p"); done; done < "$HERE/goi-nen-cai.txt"
  while read -r kind r; do case $kind in roi) n=$((n + 1)) ;; co) miss+=("$r") ;; *) kho+=("$r") ;; esac; done < <(resolve "${specs[@]}")
  say "Đã cài $n/${#specs[@]} gói."
  if [ ${#miss[@]} -gt 0 ]; then say "THIẾU: ${miss[*]}"; LOG+=("Cài gói thiếu: bash dotstash.sh khoi-phuc goi"); fi
  if [ ${#kho[@]} -gt 0 ]; then say "Không có trong kho đang bật: ${kho[*]}"; fi
  if [ -n "$(dpkg --audit 2>/dev/null)" ]; then say "LỖI: có gói cài dở dang"; LOG+=("Sửa gói cài dở: sudo dpkg --configure -a && sudo apt-get -f install"); fi

  h1 "PLUGIN TMUX"
  if [ -r "$H/.tmux.conf" ]; then
    x=$(tmux_thieu | cut -d' ' -f1 | tr '\n' ' ')
    if [ -z "$x" ]; then say "Plugin tmux: đủ."; else say "THIẾU plugin tmux: $x"; LOG+=("Tải plugin tmux: bash dotstash.sh khoi-phuc tmux"); fi
  else say "THIẾU ~/.tmux.conf"; fi

  h1 "PHẦN MỀM CÀI TAY"
  while IFS= read -r line; do
    case $line in
      '== '*) g=${line#== }; printf '\n %s\n' "$g" ;;
      '['*']') name=${line#[}; name=${name%]}; kiem_muc "$name"
        case $KQ in
          co) co=$((co + 1)); printf '  [ có  ] %s%s\n' "$name" "${GHI:+ ($GHI)}" ;;
          thieu) if tuy_chon "$name"; then chon+=("$name"); printf '  [  -  ] %s: chưa cài, không bắt buộc\n' "$name"; continue; fi
            thieu+=("$name"); printf '  [THIẾU] %s\n' "$name" ;;
          loi) loi+=("$name"); printf '  [ LỖI ] %s: %s\n' "$name" "$GHI" ;;
          *) printf '  [  ?  ] %s: tự xem lại\n' "$name" ;;
        esac ;;
    esac
  done < "$HERE/cai-tay.txt"
  say ""; say "Có: $co. Thiếu: ${#thieu[@]}. Lỗi: ${#loi[@]}."
  if [ $((${#thieu[@]} + ${#loi[@]})) -gt 0 ]; then LOG+=("Phần mềm cài tay còn thiếu hoặc lỗi. Cài: bash dotstash.sh khoi-phuc cai-tay (mục thiếu được tick sẵn, bỏ tick mục không cần)"); fi

  h1 "MỞ TERMINAL CÓ BÁO LỖI KHÔNG"
  # Mở thử một bash đăng nhập giống lúc SSH vào; TMUX=... để .bashrc không tự mở tmux
  x=$(TMUX=kiem-tra PATH=$PATH_CU timeout -k 2 30 setsid -w bash -lic exit </dev/null 2>&1 | grep -aE 'bash|line [0-9]+:' | grep -aE 'No such file|not found|syntax error|Permission denied')
  # ble.sh không nạp trong kiểu mở thử này nên bỏ qua dòng của nó nếu đã cài
  [ -e "$H/.local/share/blesh/ble.sh" ] && x=$(printf '%s\n' "$x" | grep -v 'ble-')
  if [ -z "$x" ]; then say "Không thấy lỗi."; else printf '%s\n' "$x" | awk '!s[$0]++{print "  " $0}' | head -20; LOG+=("Terminal còn báo lỗi khi mở, thường do thiếu phần mềm cài tay ở trên"); fi

  if [ ${#LOG[@]} = 0 ]; then say ""; say "TẤT CẢ ĐỀU ĐỦ."; fi
  say ""; say "Muốn so config với backup: bash dotstash.sh khoi-phuc xem"
}

tuy_chon() { awk -v want="[$1]" '$0==want{p=1; next} /^\[.*\]$/||/^== /{p=0} p && $1=="@tuy-chon"{f=1} END{exit !f}' "$HERE/cai-tay.txt"; }
part_cai_tay() {
  h1 "PHẦN MỀM CÀI TAY"
  local line g='' name='' i TEN=()
  ITEMS=() GROUPS_=() ON=()
  while IFS= read -r line; do
    case $line in '#'*) ;; '== '*) g=${line#== } ;; '['*']') name=${line#[}; ITEMS+=("${name%]}"); GROUPS_+=("$g"); ON+=(0) ;; esac
  done < "$HERE/cai-tay.txt"
  if [ $DRY = 1 ]; then say "${#ITEMS[@]} mục, chạy phần cai-tay để tick."; return 0; fi
  say "Đang xem mục nào đã có..."
  for i in "${!ITEMS[@]}"; do
    name=${ITEMS[i]}; TEN+=("$name"); kiem_muc "$name"
    case $KQ in co) ITEMS[i]="$name (đã có)" ;; thieu) tuy_chon "$name" || ON[i]=1 ;; loi) ON[i]=1; ITEMS[i]="$name (LỖI: $GHI)" ;; esac
  done
  say "Mục cần cho shell, tmux, nvim được tick sẵn. Mục tuỳ chọn thì bạn tự tick. Chưa cài gì ở bước này."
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
    [ "$a" -ge 3 ] || { warn "ổ chứa $x chỉ còn ${a}G trống. Các mục tick sẵn cần khoảng 3G."; break; }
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
      printf 'DISTRO=%s ARCH=%s\n' "$DISTRO" "$ARCH"
      declare -f sudo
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
    else kq+=("[ LỖI  ] $name${GHI:+: $GHI}"); fi
  done
  h1 "KẾT QUẢ CÀI"
  printf '  %s\n' "${kq[@]}"
  say ""; say "Nhật ký: $(short "$log")"
  [ $moi -gt 0 ] && LOG+=("Đăng xuất rồi đăng nhập lại để terminal nhận các lệnh mới")
  if printf '%s\n' "${kq[@]}" | grep -q '^\[ LỖI'; then LOG+=("Có mục cài lỗi, xem $(short "$log") rồi chạy lại phần cai-tay"); fi
}
# Nội dung một mục trong cai-tay.txt, bỏ các dòng @
khoi_muc() { awk -v want="[$1]" '$0==want{p=1; next} /^\[.*\]$/||/^== /{p=0} p && !/^@/' "$HERE/cai-tay.txt"; }

finish() {
  [ $DRY = 0 ] || return 0
  if [ ${#LOG[@]} -gt 0 ]; then h1 "VIỆC CÒN LẠI"; printf '%s\n' "${LOG[@]}" | awk '!s[$0]++{print "  - " $0}'; fi
  if [ -d "$KEEP" ]; then say ""; say "File cũ: $(short "$KEEP"). Script không tự xoá thư mục này."; fi
}

case ${1:-tat-ca} in
  xem) DRY=1; check_backup; part_goi; part_config; part_tmux ;;
  goi) part_goi ;;
  config) check_backup; part_config ;;
  tmux) part_tmux ;;
  cai-tay) part_cai_tay; LOG+=("Xem lại phần nào còn thiếu: bash dotstash.sh khoi-phuc kiem-tra") ;;
  kiem-tra) part_kiem_tra ;;
  tat-ca) check_backup; part_goi; part_config; part_tmux; part_cai_tay; LOG+=("Xem phần nào còn thiếu: bash dotstash.sh khoi-phuc kiem-tra") ;;
  *) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
finish
