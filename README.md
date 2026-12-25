# dotstash

Lưu config của máy i3 vào một thư mục và đặt lại trên máy mới.
Chạy trên Ubuntu và Debian. Không dùng snap, không tự đẩy gì lên mạng.

```
      MÁY CŨ                 Ổ NGOÀI / USB              MÁY MỚI
┌────────────────┐ backup  ┌───────────────┐ restore ┌────────────────┐
│ ~/.config      │         │ dotstash/     │         │ ~/.config      │
│ ~/bin, ~/.ssh  ├────────►│   script      ├────────►│ ~/bin, ~/.ssh  │
│ /etc           │         │   backup/     │         │ /etc, phần mềm │
└────────────────┘         └───────────────┘         └───────┬────────┘
                                                             │ restore check
                                                             ▼
                                                     đủ / thiếu / lỗi
```

## Tất cả lệnh

Chạy trong thư mục `dotstash`, bằng user thường, không thêm `sudo` ở đầu.

| Lệnh | Việc | Sửa máy? |
|---|---|---|
| `bash dotstash.sh preview` | Xem sẽ lưu gì | Không |
| `bash dotstash.sh backup` | Lưu config vào `backup/` | Chỉ ghi `backup/` |
| `bash dotstash.sh restore preview` | Xem sẽ khôi phục gì | Không |
| `bash dotstash.sh restore` | Khôi phục lần lượt tất cả các phần | Có, hỏi trước |
| `bash dotstash.sh restore packages` | Cài gói apt, tick thêm gói tuỳ chọn | Có, hỏi trước |
| `bash dotstash.sh restore config` | Đặt lại config, script, khoá SSH, token | Có, hỏi trước |
| `bash dotstash.sh restore fonts` | Tải Iosevka Nerd Font, feather, Grape Nuts | Có, hỏi trước |
| `bash dotstash.sh restore tmux` | Tải plugin tmux | Có, hỏi trước |
| `bash dotstash.sh restore system` | Duyệt từng file trong `/etc` | Có, hỏi từng file |
| `bash dotstash.sh restore apps` | Cài phần mềm ngoài apt: nvim, SQLcl, Docker, Vivaldi... | Có, hỏi trước |
| `bash dotstash.sh restore check` | Kiểm tra phần nào đủ, thiếu, lỗi | Không |

Khi script hỏi `[y/N]`: gõ `y` là đồng ý, Enter là không.

## 1. Backup (máy cũ)

```bash
cd ~/dotstash
bash dotstash.sh preview
bash dotstash.sh backup    # hỏi y/n, rồi hỏi mật khẩu mã hoá
```

```
config, script ──► tách token ra ──┬──► home/, he-thong/   đọc được
                                   │
                                   └──► token ───┐
                                                 ├──► khoa.tar.gpg   mã hoá
khoá SSH, GPG, mật khẩu ─────────────────────────┘
```

- **Nhớ kỹ mật khẩu mã hoá.** Quên thì không mở lại được khoá SSH và token.
- Xong thì chép cả thư mục `dotstash` sang ổ khác.
- Bản mới nằm ở `backup/`, bản liền trước ở `backup.truoc/`. Bản cũ hơn nữa bị xoá, script báo trước khi làm.

### Thêm hoặc bớt mục backup

Sửa `danh-sach.tsv`. Mỗi dòng gồm mã, loại, đường dẫn, cách nhau bằng phím **Tab**:

```
A1	plain	~/.config/i3
G1	secret	~/.ssh
```

| Loại | Ý nghĩa |
|---|---|
| `plain` | Lưu dạng đọc được, token bên trong được tách ra |
| `secret` | Mã hoá nguyên file hoặc thư mục |
| `link` | Lưu chính symlink |

**Claude Desktop:** chỉ lưu file cài đặt (có mã hoá) trong `~/.config/Claude` và `~/.config/Claude-3p`. Phiên làm việc, log và cache không được lưu.

## 2. Khôi phục (máy mới)

Chép thư mục `dotstash` (có `backup/` bên trong) vào home của máy mới, rồi:

```bash
sudo apt install gnupg curl git
cd ~/dotstash
bash dotstash.sh restore preview
pkill -x fcitx5                    # tắt bộ gõ nếu đang chạy, xem mục Sửa lỗi
bash dotstash.sh restore
```

`restore` làm lần lượt:

```
┌──────────┐  ┌────────┐  ┌───────┐  ┌──────┐  ┌────────┐  ┌──────┐
│ packages ├─►│ config ├─►│ fonts ├─►│ tmux ├─►│ system ├─►│ apps │
└──────────┘  └────────┘  └───────┘  └──────┘  └────────┘  └──┬───┘
                                                              ▼
                              ┌───────────────┐   ┌────────────────────┐
                              │ restore check │◄──┤ đăng xuất, vào lại │
                              └───────────────┘   └────────────────────┘
```

Cuối cùng làm theo mục **VIỆC CÒN LẠI** script in ra, rồi khởi động lại máy.

- **Chạy lại lần nữa vẫn an toàn.** File giống sẵn được để yên, file khác được cất bản cũ rồi mới thay.
- **Tên user khác máy cũ:** script tự đổi `/home/<tên cũ>` sang home mới và liệt kê các file được đổi.
- **`fstab`, `crypttab`, `grub`:** không tự thay vì gắn với ổ đĩa máy cũ. Script in lệnh `diff` để bạn tự so.

### Phần `apps`

1. Mục thiếu được tick sẵn. Gõ số để tick hoặc bỏ tick, `n` để bỏ hết, Enter để xong.
2. Script hiện hết lệnh sẽ chạy, rồi hỏi: `y` chạy hết, `h` hỏi từng mục, `N` thôi.
3. Mục nào lỗi thì script bỏ qua và làm tiếp mục sau. Cuối cùng có bảng kết quả.

Cài hết cần khoảng 10 GB trống. Sau khi cài:

| Phần mềm | Việc cần làm |
|---|---|
| keyd, Vivaldi | Chạy lại `restore system` để đặt config của chúng |
| Tailscale | `sudo tailscale up` để đăng nhập |
| lichhen | `lichhen icloud` để nối với iPhone |
| SQL Developer, Cốc Cốc, Free Download Manager, Z-Library, driver Epson và Canon, các font còn lại | Tự cài theo hướng dẫn script in ra |

## 3. Kiểm tra

```bash
bash dotstash.sh restore check     # gói, font, plugin, phần mềm
bash dotstash.sh restore preview   # so config và /etc với backup
```

| Ký hiệu | Nghĩa | Làm gì |
|---|---|---|
| `[ có  ]` | Đã cài | Không cần làm gì |
| `[THIẾU]` | Chưa cài | `bash dotstash.sh restore apps` |
| `[ LỖI ]` | Có cài nhưng chưa chạy đúng | Đọc lý do ghi bên cạnh, rồi chạy lại `restore apps` |
| `[  ?  ]` | Script không tự kiểm tra được | Bạn tự xem |

Kiểm tra riêng bản backup:

```bash
(cd backup && sha256sum -c --quiet kiem-tra.sha256) && echo "Backup nguyên vẹn"
gpg -d backup/khoa.tar.gpg | tar -t   # thử mật khẩu, chỉ in tên file
```

## 4. Sửa lỗi

```
 Có lỗi
   │
   ▼
 restore check ──► THIẾU gói ────────► restore packages
   │           ──► THIẾU phần mềm ───► restore apps
   │           ──► THIẾU font, tmux ─► restore fonts / restore tmux
   │
   └─ đủ hết mà vẫn lỗi ──► xem bảng dưới ──► vẫn lỗi: lấy lại file cũ
```

| Hiện tượng | Nguyên nhân và cách sửa |
|---|---|
| Mở terminal báo thiếu `ble.sh`, `ble-import`, `.cargo/env` | `.bashrc` gọi phần mềm chưa cài. Chạy `restore apps`, rồi đăng nhập lại |
| fcitx5 chạy nhưng mất config, mất Unikey | fcitx5 đang chạy nên khi thoát đã ghi đè file vừa chép. Xem lệnh bên dưới |
| Vivaldi báo `Opening in existing browser session`, `Broken pipe` | Vivaldi đang mở sẵn. Tìm cửa sổ ở workspace khác |
| `restore apps` báo LỖI ở một mục | Xem file mới nhất `~/.cache/dotstash-cai-*.log`, rồi chạy lại |
| Clone ipaload, lichhen bị từ chối | Cần khoá SSH của GitHub. Chạy `restore config` trước |
| "không mở được phần mã hoá" | Sai mật khẩu, hoặc hộp nhập tự đóng vì để lâu. Chạy lại `restore config` |
| "các file trên đã thay đổi hoặc hỏng" | File trong `backup/` khác lúc lưu. Nếu không phải bạn sửa thì chép lại từ ổ ngoài |
| "có gói cài dở dang" | `sudo dpkg --configure -a && sudo apt-get -f install` |
| Debian không thấy `unrar`, font Microsoft | Bật `contrib non-free` trong kho apt, rồi chạy lại `restore packages` |
| Debian 12 không có `eza`, `openjdk-21` | Kho Debian 12 không có hai gói này. Debian 13 có |

**Đặt lại config fcitx5** (chạy trong terminal của i3):

```bash
pkill -x fcitx5; sleep 2
bash dotstash.sh restore config
fcitx5 -d
```

**Lấy lại file cũ.** Script không tự xoá các bản cất này:

```bash
ls ~/.dotfiles-cu/                                      # chọn ngày giờ
cp -a ~/.dotfiles-cu/<ngày giờ>/.bashrc ~/.bashrc       # file trong home
sudo ls /var/backups/                                   # bản cất của /etc
sudo cp -a /var/backups/dotstash-<ngày giờ>/etc/hosts /etc/hosts
```

**Dùng bản backup liền trước:**

```bash
mv backup backup.hong && mv backup.truoc backup
```

## 5. Thư mục có gì

```
dotstash/
├── dotstash.sh          lệnh chính
├── khoi-phuc.sh         phần restore, dotstash.sh tự gọi
├── loc-token.pl         tìm và tách token
├── danh-sach.tsv        mục cần backup         ◄ sửa được
├── goi-nen-cai.txt      gói apt nên cài        ◄ sửa được
├── goi-tuy-chon.txt     gói apt để tick        ◄ sửa được
├── cai-tay.txt          danh sách của apps     ◄ sửa được
├── backup/
│   ├── home/            config trong home, token thay bằng @@DOTSTASH_số@@
│   ├── he-thong/        file trong /etc, /usr/local
│   ├── thong-tin/       danh sách gói, quyền file
│   ├── khoa.tar.gpg     khoá SSH, token, mật khẩu (mã hoá AES256)
│   └── kiem-tra.sha256  để phát hiện file hỏng
└── backup.truoc/        bản backup liền trước
```

### Thêm phần mềm vào `apps`

Thêm một mục vào `cai-tay.txt`:

```
[tên phần mềm]
@run ten-lenh --version
Ghi chú hiện ra cho bạn đọc.
$ sudo apt-get install -y --no-remove git
```

| Đầu dòng | Ý nghĩa |
|---|---|
| `$ ` | Lệnh cài, script hiện ra rồi mới chạy. Không có dòng này thì mục đó bạn tự cài |
| `@pkg` | `check` xem gói apt này đã cài chưa |
| `@cmd` | `check` xem có lệnh này không |
| `@file` | `check` xem có file này không |
| `@service` | `check` xem dịch vụ này có đang chạy không |
| `@run` | `check` chạy thử lệnh này |

## 6. Trước khi đưa lên GitHub

- Dùng kho **riêng tư**. `home/` vẫn chứa tên máy, đường dẫn và thói quen của bạn.
- Script nhận ra token theo tên biến và theo dạng quen thuộc. Mật khẩu đặt dưới tên lạ, ví dụ `FOO=...`, có thể lọt. Hãy tự xem lại `home/` trước.
- Đặt git ở thư mục `dotstash`, không đặt trong `backup/`.
- GitHub không nhận file trên 100 MB.

## 7. Đã thử tới đâu (12/2026)

Đã thử:

- Backup, khôi phục, font, tmux, `/etc`, đăng nhập lightdm vào i3: máy ảo Ubuntu 26.04, Debian 13, Debian 12, dùng home giả và token giả.
- Cài thật toàn bộ gói nên cài: container của cả ba bản.
- Cài thật các mục `apps`: container Ubuntu 26.04 và Debian 13.
- Bản backup thật: chủ máy đang khôi phục trong máy ảo của mình, i3, Vivaldi và fcitx5 đã chạy.

Chưa thử:

- Cài thật các gói tuỳ chọn, mới chỉ cho apt chạy giả lập.
- Trong `apps`: Docker Desktop, tải gói ueberzugpp, dịch vụ Docker, Tailscale và keyd, clone ipaload và lichhen bằng khoá SSH thật, và toàn bộ `apps` trên Debian 12.
- Card màn hình, bluetooth, máy in, âm thanh trên máy thật.
