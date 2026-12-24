#!/usr/bin/env bash
# dotstash.sh (bản server) - lưu config dòng lệnh để mang lên server. Không lưu khoá, token, mật khẩu.
#
# Trên máy của bạn:
#   bash dotstash.sh xem      chỉ xem sẽ lưu gì, không ghi gì
#   bash dotstash.sh backup   lưu vào thư mục backup/ cạnh script này
# Trên server:
#   bash dotstash.sh khoi-phuc [xem|goi|config|tmux|cai-tay|kiem-tra]
#                             không ghi phần nào thì làm lần lượt tất cả
#
# Danh sách mục nằm ở danh-sach.tsv. Lệnh backup không dùng mạng và không đẩy gì lên GitHub.
set -u
umask 077
export LC_ALL=C.UTF-8

HERE=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)
H=${HOME%/}
LIST=$HERE/danh-sach.tsv
OUT=$HERE/backup
STAGE='' TMP=''
WARN=0

say()  { printf '%s\n' "$*"; }
warn() { printf '  CẢNH BÁO %s\n' "$*" >&2; WARN=$((WARN + 1)); }
die()  { printf '\nDỪNG: %s\n' "$*" >&2; exit 1; }
short() { case $1 in "$H"/*) printf '~/%s' "${1#"$H"/}" ;; *) printf '%s' "$1" ;; esac; }
ask() { local a; printf '%s [y/N] ' "$1"; IFS= read -r a || return 1; case $a in y|Y|yes) return 0 ;; *) return 1 ;; esac; }

cleanup() {
  # Chỉ dọn hai thư mục tạm do chính lần chạy này tạo ra
  case $STAGE in "$HERE"/.dang-ghi.*) rm -rf -- "$STAGE" ;; esac
  case $TMP in */dotstash.*) rm -rf -- "$TMP" ;; esac
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

read_list() {
  [ -r "$LIST" ] || die "không thấy $LIST"
  KINDS=() PATHS=() CHE=() MISSING=()
  local kind path p
  while IFS=$'\t' read -r kind path; do
    case $kind in ''|'#'*) continue ;; luu|link|che) ;; *) die "danh-sach.tsv: loại '$kind' không hợp lệ (nhớ dùng phím Tab)" ;; esac
    case $path in *..*) die "danh-sach.tsv: đường dẫn '$path' không hợp lệ" ;; '~/'?*) p=$H/${path#'~/'} ;; *) die "danh-sach.tsv: '$path' phải bắt đầu bằng ~/" ;; esac
    # Khoá SSH và GPG không bao giờ đi cùng bản này; ghi đè ~/.ssh trên server còn có thể khoá bạn ở ngoài
    case $kind:$path in che:*) ;; *:'~/.ssh'*|*:'~/.gnupg'*|*:'~/.password-store'*) die "danh-sach.tsv: bản server không lưu $path" ;; esac
    if [ "$kind" = che ]; then [ -r "$p" ] && CHE+=("$p"); continue; fi
    if [ "$kind" = link ]; then [ -L "$p" ] || { MISSING+=("$path"); continue; }
    elif [ ! -r "$p" ]; then MISSING+=("$path"); continue; fi
    KINDS+=("$kind"); PATHS+=("$p")
  done < "$LIST"
}

# Mọi file trong một mục. Chỉ đi theo symlink ở cấp ngoài cùng.
files_of() {
  local p=$1
  if [ -d "$p" ]; then
    find "$p/" \( -name .git -o -name __pycache__ -o -name node_modules \) -prune \
      -o \( -type f -o -type l \) ! -name '*.pyc' -print0
  else printf '%s\0' "$p"; fi
}

xem() {
  local p
  say "Sẽ lưu:"
  for p in ${PATHS[@]+"${PATHS[@]}"}; do printf '  %6s  %s\n' "$(du -shD --exclude=.git "$p" 2>/dev/null | cut -f1)" "$(short "$p")"; done
  if [ ${#MISSING[@]} -gt 0 ]; then say ""; say "Không có trên máy, sẽ bỏ qua:"; printf '  %s\n' "${MISSING[@]}"; fi
  say ""
  say "Không lưu khoá SSH, GPG, file mật khẩu. Token nằm trong các file trên được bỏ trống."
  say "Sẽ ghi vào: $OUT"
  [ -d "$OUT" ] && say "  Bản hiện có được đổi tên thành backup.truoc"
  [ -d "$OUT.truoc" ] && say "  backup.truoc cũ (từ $(date -r "$OUT.truoc" '+%F %H:%M')) sẽ bị XOÁ"
  return 0
}

backup() {
  local t i p f rel n
  [ "$(id -u)" != 0 ] || die "hãy chạy backup bằng user thường trên máy của bạn, không dùng sudo"
  for t in perl find sha256sum; do command -v "$t" >/dev/null || die "thiếu lệnh $t"; done
  [ ! -e "$OUT/.git" ] || die "$OUT đang là một repo git. Hãy đặt git ở $HERE."
  [ ! -e "$OUT/khoa.tar.gpg" ] || die "$OUT là backup của bản desktop. Hãy đặt bản server ở một thư mục riêng."
  [ ${#PATHS[@]} -gt 0 ] || die "không có mục nào để lưu"
  xem
  say ""
  if [ "${1:-}" != --co ]; then ask "Tiếp tục?" || { say "Đã huỷ, chưa ghi gì."; exit 0; }; fi

  # Giá trị token chỉ nằm trong RAM (tmpfs) trong lúc chạy, không ghi ra ổ đĩa
  for t in "${XDG_RUNTIME_DIR:-}" /dev/shm; do
    [ -n "$t" ] && [ -w "$t" ] && [ "$(stat -fc %T "$t")" = tmpfs ] && { TMP=$(mktemp -d "$t/dotstash.XXXXXX"); break; }
  done
  [ -n "$TMP" ] || die "không có vùng nhớ tạm (tmpfs) để xử lý token an toàn"
  STAGE=$(mktemp -d "$HERE/.dang-ghi.XXXXXX") || die "không ghi được vào $HERE"
  mkdir -p "$STAGE/home" "$STAGE/thong-tin"
  : > "$TMP/giatri"; : > "$TMP/cap"; : > "$TMP/nguon"

  say ""; say "1/3 Bỏ token và chép file"
  for i in "${!PATHS[@]}"; do
    if [ "${KINDS[i]}" = link ]; then printf '%s\0' "${PATHS[i]}" >> "$TMP/nguon"
    else files_of "${PATHS[i]}" 2>"$TMP/loi" >> "$TMP/nguon" || while IFS= read -r t; do warn "$t"; done < "$TMP/loi"; fi
  done
  while IFS= read -r -d '' f; do
    f=${f//\/\///}; rel=home/${f#"$H"/}; mkdir -p "$STAGE/${rel%/*}"
    [ -f "$f" ] && printf '%s\t%s\n' "$(stat -Lc '%a %U:%G' -- "$f")" "$rel" >> "$TMP/quyen"
    # Mục là symlink (như ~/.tmux.conf) phải được chép nội dung, nên đổi nguồn thành file thật
    for i in "${!PATHS[@]}"; do
      [ "${PATHS[i]}" = "$f" ] && [ "${KINDS[i]}" = luu ] && [ -L "$f" ] && { f=$(readlink -f -- "$f"); break; }
    done
    printf '%s\0%s\0' "$f" "$STAGE/$rel" >> "$TMP/cap"
  done < "$TMP/nguon"
  for p in ${CHE[@]+"${CHE[@]}"}; do files_of "$p"; done 2>/dev/null | perl "$HERE/loc-token.pl" gom "$TMP/giatri" || die "lỗi khi đọc danh sách token cần che"
  perl "$HERE/loc-token.pl" chep "$TMP/giatri" "$TMP/ma.tsv" "$TMP/baocao" "$TMP/chuyen" < "$TMP/cap" || die "lỗi khi chép file"
  if grep -q '^DANHDAU' "$TMP/baocao"; then
    grep '^DANHDAU' "$TMP/baocao" | cut -f2 | sed 's/^/  /' >&2
    die "các file trên có ký hiệu @@DOTSTASH_số@@, tức là bản desktop khôi phục chưa xong. Hãy khôi phục xong rồi chạy lại."
  fi
  ( . /etc/os-release; echo "Hệ điều hành: $PRETTY_NAME"; echo "Ngày backup: $(date '+%F %H:%M')"; echo "Home: $H" ) > "$STAGE/thong-tin/may.txt"
  # Quyền gốc của từng file, vì git không giữ
  sort -t$'\t' -k2 "$TMP/quyen" > "$STAGE/thong-tin/quyen.tsv"
  { echo "# Chỗ có token đã bị bỏ trống: đường dẫn, dòng, tên biến"
    # Token hay nằm trong ~/dotfiles qua symlink; vẫn in đường dẫn nguồn để dễ tìm
    awk -F'\t' '$1=="TACH"{print $2 "\t" $3 "\t" $4}' "$TMP/baocao" | sed "s#^$H/#~/#"; } > "$STAGE/thong-tin/token-da-bo.txt"

  say "2/3 Soát lại token"
  find "$STAGE" \( -type f -o -type l \) -print0 | perl "$HERE/loc-token.pl" soat "$TMP/giatri" > "$TMP/soat" || {
    sed "s#$STAGE/##; s/^/  /" "$TMP/soat" >&2
    die "vẫn còn chuỗi giống token ở các chỗ trên. Chưa lưu gì, bản backup cũ còn nguyên."
  }

  say "3/3 Hoàn tất"
  ( cd "$STAGE" && find . -type f ! -name kiem-tra.sha256 -print0 | sort -z | xargs -0 sha256sum > kiem-tra.sha256 ) || die "không ghi được file kiểm tra"
  if [ -d "$OUT.truoc" ]; then rm -rf -- "$OUT.truoc" || die "không xoá được backup.truoc"; fi
  if [ -d "$OUT" ]; then mv -T -- "$OUT" "$OUT.truoc" || die "không đổi tên được bản cũ"; fi
  mv -T -- "$STAGE" "$OUT" || { [ -d "$OUT.truoc" ] && mv -T -- "$OUT.truoc" "$OUT"; die "không đặt được bản mới, đã giữ lại bản cũ"; }
  STAGE=''

  say ""
  say "ĐÃ LƯU $(find "$OUT" -type f | wc -l) file ($(du -sh "$OUT" | cut -f1)) vào $OUT"
  n=$(grep -vc '^#' "$OUT/thong-tin/token-da-bo.txt")
  if [ "$n" -gt 0 ]; then
    say "Đã bỏ trống $n chỗ giống token (đường dẫn, dòng, tên biến):"
    grep -v '^#' "$OUT/thong-tin/token-da-bo.txt" | head -30 | sed 's/^/    /'
    [ "$n" -le 30 ] || say "    ... xem đủ ở backup/thong-tin/token-da-bo.txt"
    say "Nếu có dòng không phải token, bạn cần điền lại dòng đó trên server."
  fi
  if [ -s "$TMP/chuyen" ]; then say "KHÔNG LƯU vì bên trong có khoá riêng hoặc token:"; grep '^CHUYEN' "$TMP/baocao" | cut -f2 | sed 's/^/    /'; fi
  n=$(grep -c '^LOI' "$TMP/baocao"); WARN=$((WARN + n))
  say "Cảnh báo: $WARN"
}

case ${1:-} in
  xem)    read_list; xem ;;
  backup) read_list; backup "${2:-}" ;;
  khoi-phuc) shift; exec bash "$HERE/khoi-phuc.sh" "$@" ;;
  *) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
