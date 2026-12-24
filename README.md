# dotstash, bản server

Mang shell, tmux, nvim và git của bạn lên server để làm việc qua SSH.
Chạy trên Ubuntu và Debian, không cần màn hình.

Không có: i3 và giao diện, font, khoá SSH, GPG, token, mật khẩu, file trong `/etc`.

| Bạn muốn | Chạy ở đâu | Lệnh |
|---|---|---|
| Xem trước sẽ lưu gì | Máy của bạn | `bash dotstash.sh xem` |
| Lưu config | Máy của bạn | `bash dotstash.sh backup` |
| Xem trước sẽ đổi gì | Server | `bash dotstash.sh khoi-phuc xem` |
| Cài và đặt config | Server | `bash dotstash.sh khoi-phuc` |
| Kiểm tra đã đủ chưa | Server | `bash dotstash.sh khoi-phuc kiem-tra` |

Script luôn hiện việc sẽ làm rồi mới hỏi `[y/N]`. Không thêm `sudo` ở đầu lệnh.

## 1. Tạo branch `server`

Bản này nằm ở một thư mục riêng nên không đụng tới bản desktop. Chạy trong thư mục git của bản desktop:

```bash
cd ~/Downloads/dotstash
git worktree add --orphan -b server ~/dotstash-server
tar -xzf ~/Downloads/dotstash-server.tar.gz -C ~
```

`--orphan` tạo branch trống, không kèm lịch sử cũ. Nhờ vậy `khoa.tar.gpg` của bản desktop không theo lên server. Cần git 2.42 trở lên.

Đừng merge branch này với branch desktop, vì hai bên có file trùng tên.

## 2. Lưu config (máy của bạn)

```bash
cd ~/dotstash-server
bash dotstash.sh backup
git add -f backup && git add . && git commit -m "Config cho server"
```

- Cần `-f`, vì `.gitignore` bên trong config nvim có thể làm git bỏ sót file.
- Token tìm thấy trong file được bỏ trống. Script in ra từng chỗ: đường dẫn, dòng, tên biến. Trong `backup/`, chỗ đó hiện là `@@DOTSTASH_số@@`.
- Script nhận token theo tên biến và dạng quen thuộc, nên vẫn có thể sót. Hãy xem lại `backup/home` trước khi đẩy lên GitHub.

**Thêm hoặc bớt mục:** sửa `danh-sach.tsv`, mỗi dòng là loại và đường dẫn, cách nhau bằng phím **Tab**. Gói apt sửa ở `goi-nen-cai.txt`.

## 3. Đưa lên server

Đẩy branch lên GitHub rồi clone trên server:

```bash
git clone -b server --single-branch <địa chỉ repo> ~/dotstash-server
```

Hoặc chép thẳng qua SSH, không cần GitHub:

```bash
tar -C ~ --exclude=backup.truoc --exclude=.git -czf - dotstash-server | ssh <server> 'tar -xzf -'
```

Trên server:

```bash
cd ~/dotstash-server
bash dotstash.sh khoi-phuc xem    # chỉ xem, không ghi gì
bash dotstash.sh khoi-phuc
```

| Phần | Việc |
|---|---|
| `goi` | Cài gói apt: tmux, fzf, ripgrep, bat... |
| `config` | Đặt lại config, đổi `/home/<tên cũ>` sang home trên server |
| `tmux` | Tải plugin tmux |
| `cai-tay` | Cài ble.sh, fzf, starship, Node, tree-sitter, nvim. Tuỳ chọn: yazi, Docker, Tailscale, SQLcl, SQL*Plus, Rust |

Chạy riêng một phần: `bash dotstash.sh khoi-phuc <phần>`.

Xong thì **mở một phiên SSH mới để thử, đừng đóng phiên đang dùng**, phòng khi `.bashrc` có lỗi.

## 4. Cần biết

- **Khoá SSH:** script không đụng tới `~/.ssh` trên server. Muốn đăng nhập bằng khoá thì chạy trên máy của bạn: `ssh-copy-id <server>`.
- **Token:** server cần token nào thì tự điền vào chỗ trống. Chạy lại `khoi-phuc` không xoá token đã điền, trừ khi backup có bản mới của đúng file đó. Khi ấy bản cũ được cất.
- **File cũ:** được cất vào `~/.dotfiles-cu/<ngày giờ>/`, script không tự xoá. Lấy lại: `cp -a ~/.dotfiles-cu/<ngày giờ>/.bashrc ~/.bashrc`.
- **Clipboard:** `xclip`, `xsel` không dùng được trên server không có màn hình, nên copy từ tmux hoặc nvim về máy bạn có thể không chạy.
- **Server chỉ có root:** chạy được, không cần cài `sudo`.
- **Debian 12:** kho apt không có `eza`. Alias nào gọi `eza` sẽ báo lỗi.
- **Docker, Tailscale:** cài xong Tailscale thì chạy `sudo tailscale up` để đăng nhập.

## 5. Đã thử tới đâu (12/2026)

Đã thử với config giả và token giả, trong container Ubuntu 24.04, 26.04, Debian 12 (chỉ có root) và 13:
backup, tạo branch, clone, cài gói, đặt config, plugin tmux, các mục `cai-tay` tick sẵn.
Các mục tuỳ chọn của `cai-tay` thử trên Debian 12 và 13.

Chưa thử: config thật của bạn, server thật qua SSH, dịch vụ Docker và Tailscale tự chạy, máy ARM (mới chỉ kiểm tra link tải), gói apt tuỳ chọn.
