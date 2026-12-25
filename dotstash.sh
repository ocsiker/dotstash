#!/usr/bin/env bash
# dotstash.sh - lưu config của máy vào một thư mục, token và khoá được mã hoá.
#
#   bash dotstash.sh preview   chỉ xem sẽ lưu gì, không ghi gì
#   bash dotstash.sh backup    lưu vào thư mục backup/ cạnh script này
#   bash dotstash.sh restore [preview|packages|config|fonts|tmux|system|apps|check]
#                              khôi phục trên máy mới; không ghi phần nào thì làm lần lượt tất cả
#
# Danh sách mục nằm ở danh-sach.tsv. Script không dùng mạng và không đẩy gì lên GitHub.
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
real() { case $1 in '~'/*) printf '%s' "$H/${1#'~/'}" ;; *) printf '%s' "$1" ;; esac; }
short() { case $1 in "$H"/*) printf '~/%s' "${1#"$H"/}" ;; *) printf '%s' "$1" ;; esac; }
# Chỗ của một đường dẫn trong backup: ~/x -> home/x, /etc/x -> he-thong/etc/x
place() { case $1 in "$H"/*) printf 'home/%s' "${1#"$H"/}" ;; *) printf 'he-thong%s' "$1" ;; esac; }

cleanup() {
  # Chỉ dọn hai thư mục tạm do chính lần chạy này tạo ra
  case $STAGE in "$HERE"/.dang-ghi.*) rm -rf -- "$STAGE" ;; esac
  case $TMP in */dotstash.*) rm -rf -- "$TMP" ;; esac
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

read_list() {
  [ -r "$LIST" ] || die "không thấy $LIST"
  IDS=() KINDS=() PATHS=() MISSING=() SUDO=()
  local id kind path p f
  while IFS=$'\t' read -r id kind path; do
    case $id in ''|'#'*) continue ;; esac
    # thuong, khoa là tên loại của bản cũ
    case $kind in thuong) kind=plain ;; khoa) kind=secret ;; esac
    case $kind in plain|secret|link) ;; *) die "danh-sach.tsv: loại '$kind' ở mục $id không hợp lệ" ;; esac
    p=$(real "$path")
    case $p in "$H"/?*|/etc/?*|/usr/local/?*) ;; *) die "danh-sach.tsv: đường dẫn '$path' không hợp lệ" ;; esac
    if [ ! -e "$p" ] && { [ "$kind" != link ] || [ ! -L "$p" ]; }; then
      # File trong thư mục khoá quyền thì -e cũng báo không có
      if [ -r "$(dirname "$p")" ] || [ ! -d "$(dirname "$p")" ]; then MISSING+=("$id  $path"); continue; fi
    fi
    if [ "$kind" != link ] && [ ! -r "$p" ]; then
      case $p in /etc/*) SUDO+=("$p") ;; *) MISSING+=("$id  $path (không đọc được)") ;; esac
      continue
    fi
    IDS+=("$id"); KINDS+=("$kind"); PATHS+=("$p")
  done < "$LIST"
}

# B1: chỉ lấy font đang dùng
liet_ke_font() {
  [ -d "$H/.fonts" ] || return 0
  find "$H/.fonts/" -type f \( -iname '*.ttf' -o -iname '*.otf' -o -iname '*.ttc' \) \
    \( -iname '*jetbrains*' -o -iname '*firacode*' -o -iname '*fira code*' \) -print0
}

# Mọi file trong một mục. Chỉ đi theo symlink ở cấp ngoài cùng.
files_of() {
  local p=$1
  if [ -d "$p" ]; then
    find "$p/" \( -name .git -o -name __pycache__ -o -name node_modules -o -name snap -o -name 'snap.*' \) -prune \
      -o \( -type f -o -type l \) ! -name '*.pyc' -print0
  else printf '%s\0' "$p"; fi
}

xem() {
  local i last=''
  say "Sẽ đọc các mục sau:"
  for i in "${!IDS[@]}"; do
    [ "${IDS[i]}" = "$last" ] || printf '\n  %-4s' "${IDS[i]}"
    last=${IDS[i]}
    printf ' %s%s ' "$(short "${PATHS[i]}")" "$([ "${KINDS[i]}" = secret ] && printf ' [mã hoá]')"
  done
  printf '\n  A9   ~/.fehbg (tạo bản mới, nền đen)\n'
  printf '  B1   %s file font JetBrainsMono và FiraCode trong ~/.fonts\n' "$(liet_ke_font | tr -dc '\0' | wc -c)"
  if [ ${#MISSING[@]} -gt 0 ]; then say ""; say "Không có trên máy, sẽ bỏ qua:"; printf '  %s\n' "${MISSING[@]}"; fi
  if [ ${#SUDO[@]} -gt 0 ]; then say ""; say "Cần sudo mới đọc được:"; printf '  %s\n' "${SUDO[@]}"; fi
  say ""
  say "Sẽ ghi vào: $OUT"
  [ -d "$OUT" ] && say "  Bản hiện có được đổi tên thành backup.truoc"
  [ -d "$OUT.truoc" ] && say "  backup.truoc cũ (từ $(date -r "$OUT.truoc" '+%F %H:%M')) sẽ bị XOÁ"
  return 0
}

ask() { local a; printf '%s [y/N] ' "$1"; IFS= read -r a || return 1; case $a in y|Y|yes) return 0 ;; *) return 1 ;; esac; }

gpg_opts() {
  GPG=(gpg --quiet --no-symkey-cache)
  # Dùng khi chạy thử tự động: đọc mật khẩu từ file thay vì hỏi
  if [ -n "${DOTSTASH_PASSFILE:-}" ]; then GPG+=(--batch --pinentry-mode loopback --passphrase-file "$DOTSTASH_PASSFILE")
  else GPG_TTY=$(tty) && export GPG_TTY; fi
}

tao_nen_den() {
  local d=$STAGE/home/.local/share/dotstash
  mkdir -p "$d" || return 1
  # Ảnh PNG đen 1x1, feh kéo ra cả màn hình
  printf '%s' 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==' | base64 -d > "$d/nen-den.png" &&
  printf '%s\n' '#!/bin/sh' 'feh --no-fehbg --bg-fill "$HOME/.local/share/dotstash/nen-den.png"' > "$STAGE/home/.fehbg" &&
  chmod 700 "$STAGE/home/.fehbg"
}

thong_tin() {
  local d=$STAGE/thong-tin p
  mkdir -p "$d"
  ( . /etc/os-release; echo "Hệ điều hành: $PRETTY_NAME"; echo "Ngày backup: $(date '+%F %H:%M')" ) > "$d/may.txt"
  apt-mark showmanual 2>/dev/null | grep -v snap | sort > "$d/goi-apt.txt"
  for p in "$H"/.config/nvm/versions/node/*/lib/node_modules/* /usr/local/lib/node_modules/*; do [ -d "$p" ] && echo "${p##*/}"; done | sort -u > "$d/goi-npm.txt"
  printf '%s\n' 'Iosevka Nerd Font' 'feather' 'Grape Nuts' > "$d/font-tai-them.txt"
  # Quyền gốc của từng file, vì git không giữ
  { cat "$TMP/quyen-sudo" 2>/dev/null
    while IFS= read -r -d '' p; do p=${p//\/\///}; [ -f "$p" ] && printf '%s\t%s\n' "$(stat -Lc '%a %U:%G' -- "$p")" "$(place "$p")"; done < "$TMP/nguon"; } | sort -t$'\t' -k2 > "$d/quyen.tsv"
}

backup() {
  local t i p f rel n rc
  [ "$(id -u)" != 0 ] || die "hãy chạy bằng user thường, không dùng sudo"
  for t in gpg perl tar find sha256sum base64; do command -v "$t" >/dev/null || die "thiếu lệnh $t (cài bằng: sudo apt install gnupg perl tar)"; done
  [ ! -e "$OUT/.git" ] || die "$OUT đang là một repo git. Hãy đặt git ở $HERE."
  xem
  say ""
  if [ "${1:-}" != --yes ]; then ask "Tiếp tục?" || { say "Đã huỷ, chưa ghi gì."; exit 0; }; fi

  # Giá trị token chỉ nằm trong RAM (tmpfs), không ghi ra ổ đĩa
  for t in "${XDG_RUNTIME_DIR:-}" /dev/shm; do
    [ -n "$t" ] && [ -w "$t" ] && [ "$(stat -fc %T "$t")" = tmpfs ] && { TMP=$(mktemp -d "$t/dotstash.XXXXXX"); break; }
  done
  [ -n "$TMP" ] || die "không có vùng nhớ tạm (tmpfs) để xử lý token an toàn"
  STAGE=$(mktemp -d "$HERE/.dang-ghi.XXXXXX") || die "không ghi được vào $HERE"
  mkdir -p "$TMP/goi/dotstash" "$TMP/sudo" "$STAGE/home"
  : > "$TMP/giatri"; : > "$TMP/cap"; : > "$TMP/nguon"

  if [ ${#SUDO[@]} -gt 0 ]; then
    say ""; say "Các file cần sudo ở trên chỉ được đọc, không bị sửa."
    if [ "${1:-}" != --yes ] && ask "Dùng sudo để đọc chúng?"; then
      for p in "${SUDO[@]}"; do
        if sudo test -f "$p"; then
          mkdir -p "$TMP/sudo$(dirname "$p")" && sudo cat -- "$p" > "$TMP/sudo$p" || { warn "không đọc được $p"; continue; }
          chmod "$(sudo stat -Lc %a "$p")" "$TMP/sudo$p"; chmod u+rw "$TMP/sudo$p"
          mkdir -p "$STAGE/he-thong$(dirname "$p")"
          printf '%s\t%s\n' "$(sudo stat -Lc '%a %U:%G' -- "$p")" "he-thong$p" >> "$TMP/quyen-sudo"
          printf '%s\0%s\0' "$TMP/sudo$p" "$STAGE/he-thong$p" >> "$TMP/cap"
        else warn "không thấy $p"; fi
      done
    else for p in "${SUDO[@]}"; do warn "bỏ qua $p vì không dùng sudo"; done; fi
  fi

  say ""; say "1/5 Lập danh sách file"
  local secret=()
  for i in "${!IDS[@]}"; do
    p=${PATHS[i]}
    case ${KINDS[i]} in
      secret) secret+=("$p") ;;
      link) printf '%s\0' "$p" >> "$TMP/nguon" ;;
      plain)
        files_of "$p" 2>"$TMP/loi" >> "$TMP/nguon" || while IFS= read -r t; do warn "$t"; done < "$TMP/loi" ;;
    esac
  done
  liet_ke_font >> "$TMP/nguon"
  while IFS= read -r -d '' f; do
    f=${f//\/\///}; rel=$(place "$f"); mkdir -p "$STAGE/${rel%/*}"
    printf '%s\0%s\0' "$f" "$STAGE/$rel" >> "$TMP/cap"
  done < "$TMP/nguon"

  say "2/5 Tách token và chép file"
  for p in "${secret[@]}"; do files_of "$p"; done 2>/dev/null | perl "$HERE/loc-token.pl" gom "$TMP/giatri" || die "lỗi khi đọc phần mã hoá"
  # Mục là symlink (như ~/.tmux.conf) phải được chép nội dung, nên đổi nguồn thành file thật
  while IFS= read -r -d '' f && IFS= read -r -d '' t; do
    for i in "${!PATHS[@]}"; do
      [ "${PATHS[i]}" = "$f" ] && [ "${KINDS[i]}" = plain ] && [ -L "$f" ] && { f=$(readlink -f -- "$f"); break; }
    done
    printf '%s\0%s\0' "$f" "$t"
  done < "$TMP/cap" > "$TMP/cap2"
  perl "$HERE/loc-token.pl" chep "$TMP/giatri" "$TMP/goi/dotstash/ma.tsv" "$TMP/baocao" "$TMP/chuyen" < "$TMP/cap2" || die "lỗi khi chép file"
  if grep -q '^DANHDAU' "$TMP/baocao"; then
    grep '^DANHDAU' "$TMP/baocao" | cut -f2 | sed 's/^/  /' >&2
    die "các file trên còn ký hiệu @@DOTSTASH_số@@ thay cho token, tức là lần khôi phục trước chưa mở phần mã hoá. Lưu lúc này sẽ mất token."
  fi
  tao_nen_den || die "không tạo được cấu hình nền đen"
  thong_tin
  { echo "# Chỗ có token đã được tách khỏi file thường: đường dẫn, dòng, tên biến"
    awk -F'\t' '$1=="TACH"{print $2 "\t" $3 "\t" $4}' "$TMP/baocao" | sed "s#^$H/#~/#; s#^$TMP/sudo##"; } > "$STAGE/thong-tin/token-da-tach.txt"

  say "3/5 Soát lại token trong phần không mã hoá"
  find "$STAGE" \( -type f -o -type l \) -print0 | perl "$HERE/loc-token.pl" soat "$TMP/giatri" > "$TMP/soat"
  rc=$?
  if [ $rc != 0 ]; then
    sed "s#$STAGE/##; s/^/  /" "$TMP/soat" >&2
    die "vẫn còn chuỗi giống token ở các chỗ trên. Chưa lưu gì, bản backup cũ còn nguyên."
  fi

  say "4/5 Mã hoá khoá, token và mật khẩu"
  say "    Bạn sẽ đặt mật khẩu cho phần này rồi nhập lại lần nữa để thử mở. Mất mật khẩu là không mở lại được."
  local args=()
  for p in "${secret[@]}"; do
    case $p in "$H"/*) rel=${p#"$H"/} ;; *) die "mục mã hoá phải nằm trong ~: $p" ;; esac
    if [ -d "$p" ]; then args+=("./$rel/.")
    elif [ -L "$p" ]; then mkdir -p "$TMP/goi/$(dirname "$rel")" && cp -pL -- "$p" "$TMP/goi/$rel" && args+=("@$rel")
    else args+=("./$rel"); fi
  done
  while IFS= read -r -d '' f; do
    rel=$(place "$f"); mkdir -p "$TMP/goi/dotstash/chuyen/$(dirname "$rel")" && cp -pL -- "$f" "$TMP/goi/dotstash/chuyen/$rel" || die "không chép được $f"
  done < "$TMP/chuyen"
  local home_args=() a
  for a in "${args[@]}"; do case $a in @*) ;; *) home_args+=("$a") ;; esac; done
  gpg_opts
  tar -C "$H" --warning=no-file-ignored --ignore-failed-read --exclude='./.gnupg/./S.*' --exclude='*.lock' --exclude='./.gnupg/./.#*' \
      -cf - "${home_args[@]}" -C "$TMP/goi" . 2>"$TMP/loi" | "${GPG[@]}" --symmetric --cipher-algo AES256 -o "$STAGE/khoa.tar.gpg"
  local st=("${PIPESTATUS[@]}")
  while IFS= read -r t; do warn "$t"; done < "$TMP/loi"
  [ "${st[1]}" = 0 ] || die "mã hoá không thành công. Bản backup cũ còn nguyên."
  [ "${st[0]}" -le 1 ] || die "không gom đủ file cần mã hoá. Bản backup cũ còn nguyên."
  "${GPG[@]}" --decrypt "$STAGE/khoa.tar.gpg" 2>"$TMP/loi" | tar -tf - > "$TMP/trong" 2>/dev/null
  st=("${PIPESTATUS[@]}")
  { [ "${st[0]}" = 0 ] && [ "${st[1]}" = 0 ]; } || die "không mở lại được phần mã hoá (sai mật khẩu?). Bản backup cũ còn nguyên."
  grep -q 'dotstash/ma.tsv$' "$TMP/trong" || die "phần mã hoá bị thiếu dữ liệu. Bản backup cũ còn nguyên."
  for p in "${secret[@]}"; do grep -qF -- "${p#"$H"/}" "$TMP/trong" || die "phần mã hoá thiếu $(short "$p"). Bản backup cũ còn nguyên."; done

  say "5/5 Hoàn tất"
  ( cd "$STAGE" && find . -type f ! -name kiem-tra.sha256 -print0 | sort -z | xargs -0 sha256sum > kiem-tra.sha256 ) || die "không ghi được file kiểm tra"
  if [ -d "$OUT.truoc" ]; then rm -rf -- "$OUT.truoc" || die "không xoá được backup.truoc"; fi
  if [ -d "$OUT" ]; then mv -T -- "$OUT" "$OUT.truoc" || die "không đổi tên được bản cũ"; fi
  mv -T -- "$STAGE" "$OUT" || { [ -d "$OUT.truoc" ] && mv -T -- "$OUT.truoc" "$OUT"; die "không đặt được bản mới, đã giữ lại bản cũ"; }
  STAGE=''

  n=$(find "$OUT" -type f | wc -l)
  say ""
  say "ĐÃ LƯU $n file ($(du -sh "$OUT" | cut -f1)) vào $OUT"
  say "  Phần mã hoá: khoa.tar.gpg ($(du -h "$OUT/khoa.tar.gpg" | cut -f1)), đã mở thử được"
  say "  Token đã tách khỏi file thường: $(grep -c '^TACH' "$TMP/baocao") chỗ (xem backup/thong-tin/token-da-tach.txt)"
  if [ -s "$TMP/chuyen" ]; then say "  File chứa khoá nên đã chuyển sang phần mã hoá:"; grep '^CHUYEN' "$TMP/baocao" | cut -f2 | sed 's/^/    /'; fi
  n=$(grep -c '^LOI' "$TMP/baocao"); WARN=$((WARN + n))
  [ ${#MISSING[@]} -gt 0 ] && say "  Mục không có trên máy: ${#MISSING[@]}"
  say "  Cảnh báo: $WARN"
  say ""
  say "Nên chép cả thư mục $HERE sang ổ khác, ví dụ ~/Alpha hoặc ~/Sigma."
}

case ${1:-} in
  # xem, khoi-phuc là tên lệnh của bản cũ
  preview|xem) read_list; xem ;;
  backup) read_list; backup "${2:-}" ;;
  restore|khoi-phuc) shift; exec bash "$HERE/khoi-phuc.sh" "$@" ;;
  *) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
