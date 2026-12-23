# dotstash

Lưu config của máy i3 vào một thư mục và đặt lại trên máy mới.
Chạy trên Ubuntu và Debian. Không dùng snap, không tự đẩy gì lên mạng.

```
      MÁY CŨ                 Ổ NGOÀI / USB               MÁY MỚI
┌────────────────┐ backup  ┌───────────────┐ khoi-phuc ┌────────────────┐
│ ~/.config      │         │ dotstash/     │           │ ~/.config      │
│ ~/bin, ~/.ssh  ├────────►│   script      ├──────────►│ ~/bin, ~/.ssh  │
│ /etc           │         │   backup/     │           │ /etc, phần mềm │
└────────────────┘         └───────────────┘           └───────┬────────┘
                                                               │ kiem-tra
                                                               ▼
                                                       đủ / thiếu / lỗi
```

| Bạn muốn | Lệnh (chạy trong thư mục `dotstash`) |
|---|---|
| Xem trước sẽ lưu gì | `bash dotstash.sh xem` |
| Lưu config | `bash dotstash.sh backup` |
| Xem trước sẽ khôi phục gì | `bash dotstash.sh khoi-phuc xem` |
| Khôi phục tất cả | `bash dotstash.sh khoi-phuc` |
| Kiểm tra đã đủ chưa | `bash dotstash.sh khoi-phuc kiem-tra` |

Luôn chạy bằng user thường, không thêm `sudo` ở đầu. Script tự hỏi `sudo` khi cần.
Script hiện việc sẽ làm rồi mới hỏi `[y/N]`. Gõ `y` là đồng ý, Enter là không.

## 1. Backup (máy cũ)

```bash
cd ~/dotstash
bash dotstash.sh xem      # chỉ xem, không ghi gì
bash dotstash.sh backup   # hỏi y/n, rồi hỏi mật khẩu mã hoá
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

**Thêm hoặc bớt mục:** sửa `danh-sach.tsv`. Mỗi dòng là mã, loại, đường dẫn, cách nhau bằng phím **Tab**.

| Loại | Ý nghĩa |
|---|---|
| `thuong` | Lưu dạng đọc được, token bên trong được tách ra |
| `khoa` | Mã hoá nguyên file hoặc thư mục |
| `link` | Lưu chính symlink |

**Claude Desktop:** chỉ lưu file cài đặt (có mã hoá) trong `~/.config/Claude` và `~/.config/Claude-3p`. Phiên làm việc, log và cache không được lưu.

## 2. Cài đặt và khôi phục (máy mới)

Chép thư mục `dotstash` (có `backup/` bên trong) vào home của máy mới, rồi:

```bash
sudo apt install gnupg curl git
cd ~/dotstash
bash dotstash.sh khoi-phuc xem    # chỉ xem, không ghi gì
pkill -x fcitx5                   # tắt bộ gõ nếu đang chạy, xem mục Sửa lỗi
bash dotstash.sh khoi-phuc        # làm lần lượt các phần dưới
```

```
┌─────┐   ┌────────┐   ┌──────┐   ┌──────┐   ┌──────────┐   ┌─────────┐
│ goi ├──►│ config ├──►│ font ├──►│ tmux ├──►│ he-thong ├──►│ cai-tay │
└─────┘   └────────┘   └──────┘   └──────┘   └──────────┘   └────┬────┘
                                                                 ▼
                                    ┌───────────┐   ┌──────────────────────┐
                                    │ kiem-tra  │◄──┤ đăng xuất, vào lại   │
                                    └───────────┘   └──────────────────────┘
```

Chạy riêng một phần: `bash dotstash.sh khoi-phuc <phần>`

| Phần | Việc |
|---|---|
| `goi` | Cài gói apt, có i3, fcitx5... Gói tuỳ chọn thì tick thêm |
| `config` | Đặt lại config, script, khoá SSH, token |
| `font` | Tải Iosevka Nerd Font, feather, Grape Nuts |
| `tmux` | Tải plugin tmux |
| `he-thong` | Hiện khác biệt của từng file trong `/etc`, bạn chọn file nào thay |
| `cai-tay` | Cài phần mềm ngoài apt: nvim, SQLcl, Docker, Vivaldi... |

- **Tên user khác máy cũ:** script tự đổi `/home/<tên cũ>` sang home mới và liệt kê các file được đổi.
- **`cai-tay`:** mục thiếu được tick sẵn. Gõ số để bỏ tick, Enter để xong. Script hiện hết lệnh rồi hỏi: `y` chạy hết, `h` hỏi từng mục, `N` thôi. Cài hết cần khoảng 10 GB trống.
- **Cài xong keyd hoặc Vivaldi:** chạy lại `khoi-phuc he-thong` để đặt config của chúng.
- **Tailscale:** cài xong thì chạy `sudo tailscale up` để đăng nhập.
- **Tự cài theo hướng dẫn script in ra:** SQL Developer, Cốc Cốc, Free Download Manager, Z-Library, driver Epson và Canon, các font còn lại.
- **`fstab`, `crypttab`, `grub`:** không tự thay vì gắn với ổ đĩa máy cũ. Script in lệnh `diff` để bạn tự so.

Cuối cùng làm theo mục **VIỆC CÒN LẠI** script in ra, rồi khởi động lại máy.

Chạy khôi phục lần nữa vẫn an toàn: file giống sẵn được để yên, file khác được cất bản cũ rồi mới thay.

## 3. Kiểm tra

```bash
bash dotstash.sh khoi-phuc kiem-tra   # gói, font, plugin, phần mềm; không sửa gì
bash dotstash.sh khoi-phuc xem        # so config và /etc với backup; không sửa gì
```

| Ký hiệu | Nghĩa | Làm gì |
|---|---|---|
| `[ có  ]` | Đã cài | Không cần làm gì |
| `[THIẾU]` | Chưa cài | `bash dotstash.sh khoi-phuc cai-tay` |
| `[ LỖI ]` | Có cài nhưng chưa chạy đúng | Đọc lý do ghi bên cạnh, rồi chạy lại `cai-tay` |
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
 khoi-phuc kiem-tra ──► THIẾU gói ────────► khoi-phuc goi
   │                ──► THIẾU phần mềm ───► khoi-phuc cai-tay
   │                ──► THIẾU font, tmux ─► khoi-phuc font / tmux
   │
   └─ đủ hết mà vẫn lỗi ──► xem bảng dưới ──► vẫn lỗi: lấy lại file cũ
```

| Hiện tượng | Nguyên nhân và cách sửa |
|---|---|
| Mở terminal báo thiếu `ble.sh`, `ble-import`, `.cargo/env` | `.bashrc` gọi phần mềm chưa cài. Chạy `khoi-phuc cai-tay`, rồi đăng nhập lại |
| fcitx5 chạy nhưng mất config, mất Unikey | fcitx5 đang chạy nên khi thoát đã ghi đè file vừa chép. Xem lệnh bên dưới |
| Vivaldi báo `Opening in existing browser session`, `Broken pipe` | Vivaldi đang mở sẵn. Tìm cửa sổ ở workspace khác |
| `cai-tay` báo LỖI ở một mục | Xem file mới nhất `~/.cache/dotstash-cai-*.log`, rồi chạy lại `cai-tay` |
| Clone ipaload bị từ chối | Cần khoá SSH của GitHub. Chạy `khoi-phuc config` trước |
| "không mở được phần mã hoá" | Sai mật khẩu, hoặc hộp nhập tự đóng vì để lâu. Chạy lại `khoi-phuc config` |
| "các file trên đã thay đổi hoặc hỏng" | File trong `backup/` khác lúc lưu. Nếu không phải bạn sửa thì chép lại từ ổ ngoài |
| "có gói cài dở dang" | `sudo dpkg --configure -a && sudo apt-get -f install` |
| Debian không thấy `unrar`, font Microsoft | Bật `contrib non-free` trong kho apt, rồi chạy lại `khoi-phuc goi` |
| Debian 12 không có `eza`, `openjdk-21` | Kho Debian 12 không có hai gói này. Debian 13 có |

**Đặt lại config fcitx5** (chạy trong terminal của i3):

```bash
pkill -x fcitx5; sleep 2
bash dotstash.sh khoi-phuc config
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
├── khoi-phuc.sh         phần khôi phục, dotstash.sh tự gọi
├── loc-token.pl         tìm và tách token
├── danh-sach.tsv        mục cần backup         ◄ sửa được
├── goi-nen-cai.txt      gói apt nên cài        ◄ sửa được
├── goi-tuy-chon.txt     gói apt để tick        ◄ sửa được
├── cai-tay.txt          phần mềm ngoài apt     ◄ sửa được
├── backup/
│   ├── home/            config trong home, token thay bằng @@DOTSTASH_số@@
│   ├── he-thong/        file trong /etc, /usr/local
│   ├── thong-tin/       danh sách gói, quyền file
│   ├── khoa.tar.gpg     khoá SSH, token, mật khẩu (mã hoá AES256)
│   └── kiem-tra.sha256  để phát hiện file hỏng
└── backup.truoc/        bản backup liền trước
```

## 6. Trước khi đưa lên GitHub

- Dùng kho **riêng tư**. `home/` vẫn chứa tên máy, đường dẫn và thói quen của bạn.
- Script nhận ra token theo tên biến và theo dạng quen thuộc. Mật khẩu đặt dưới tên lạ, ví dụ `FOO=...`, có thể lọt. Hãy tự xem lại `home/` trước.
- Đặt git ở thư mục `dotstash`, không đặt trong `backup/`.
- GitHub không nhận file trên 100 MB.

## 7. Đã thử tới đâu (12/2026)

Đã thử:

- Backup, khôi phục, font, tmux, `/etc`, đăng nhập lightdm vào i3: máy ảo Ubuntu 26.04, Debian 13, Debian 12, dùng home giả và token giả.
- Cài thật toàn bộ gói nên cài: container của cả ba bản.
- Cài thật các mục `cai-tay`: container Ubuntu 26.04 và Debian 13.
- Bản backup thật: chủ máy đang khôi phục trong máy ảo của mình, i3, Vivaldi và fcitx5 đã chạy.

Chưa thử:

- Cài thật các gói tuỳ chọn, mới chỉ cho apt chạy giả lập.
- Trong `cai-tay`: Docker Desktop, tải gói ueberzugpp, dịch vụ Docker, Tailscale và keyd, clone ipaload bằng khoá SSH thật, và toàn bộ `cai-tay` trên Debian 12.
- Card màn hình, bluetooth, máy in, âm thanh trên máy thật.
