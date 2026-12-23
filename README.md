# dotstash

Lưu config của máy i3 vào một thư mục và đặt lại trên máy mới. Chạy trên Ubuntu và Debian.
Không dùng snap, không tự đẩy gì lên mạng.

## Backup (máy đang dùng)

```bash
bash dotstash.sh xem      # xem trước, không ghi gì
bash dotstash.sh backup   # hỏi y/n, rồi hỏi mật khẩu mã hoá
```

Kết quả nằm trong thư mục `backup/` cạnh script. Bản trước đó được giữ lại ở `backup.truoc/`.
Từ lần thứ ba trở đi, bản cũ nhất bị xoá, script báo trước khi làm.

**Nhớ kỹ mật khẩu mã hoá.** Quên thì không mở lại được khoá SSH và token.
Hộp nhập mật khẩu tự đóng nếu để quá lâu. Khi đó chạy lại lệnh, bản backup cũ vẫn còn nguyên.

Muốn thêm hoặc bớt mục, sửa file `danh-sach.tsv`.

## Khôi phục (máy mới)

1. Chép cả thư mục `dotstash` (có `backup/` bên trong) sang máy mới. Nếu tên user khác máy cũ, script tự đổi `/home/<tên cũ>` sang home mới và liệt kê các file được đổi.
2. Chạy bằng user thường, không thêm `sudo` ở đầu:

```bash
sudo apt install gnupg curl git
bash dotstash.sh khoi-phuc xem    # xem trước, không ghi gì
bash dotstash.sh khoi-phuc        # làm lần lượt, hỏi y/n từng phần
```

3. Làm theo mục "VIỆC CÒN LẠI" in ở cuối, rồi khởi động lại máy.

Chạy riêng từng phần: `bash dotstash.sh khoi-phuc <phần>`

| Phần | Việc |
|---|---|
| `goi` | Cài gói apt. Gói không có trong kho được bỏ qua và báo tên |
| `config` | Đặt lại config, script, khoá SSH, token |
| `font` | Tải Iosevka Nerd Font, feather, Grape Nuts |
| `tmux` | Tải plugin tmux |
| `he-thong` | Duyệt từng file trong `/etc` |
| `cai-tay` | Tick phần mềm ngoài apt (nvim, SQLcl, Docker...). Script hiện hết lệnh, hỏi, rồi mới cài. Vài mục như máy in phải tự cài theo hướng dẫn |
| `kiem-tra` | Báo gói, font, plugin, phần mềm cài tay nào đủ, thiếu hay lỗi. Không sửa gì |

Trên Debian, bật thêm `contrib non-free` trong kho apt nếu cần `unrar`.

## File cũ nằm ở đâu

- Trong home: `~/.dotfiles-cu/<ngày giờ>/`
- Trong `/etc`: `/var/backups/dotstash-<ngày giờ>/`

Muốn quay lại thì chép file từ đó về chỗ cũ. Script không tự xoá hai thư mục này.

## Trong `backup/` có gì

| Chỗ | Nội dung | Mã hoá |
|---|---|---|
| `home/`, `he-thong/` | Config đọc được, token đã thay bằng `@@DOTSTASH_số@@` | Không |
| `khoa.tar.gpg` | Khoá SSH, token, mật khẩu | Có (AES256) |
| `thong-tin/` | Danh sách gói, quyền file, chỗ đã tách token | Không |

## Trước khi đưa lên GitHub

- Dùng kho **riêng tư**. `home/` vẫn chứa tên máy, đường dẫn và thói quen của bạn.
- Script nhận ra token theo tên biến và theo dạng quen thuộc. Mật khẩu đặt dưới tên lạ, ví dụ `FOO=...`, có thể lọt. Hãy tự xem lại `home/` trước.
- GitHub không nhận file trên 100 MB.

## Đã thử tới đâu (12/2026)

Đã chạy trong máy ảo Ubuntu 26.04, Debian 13 và Debian 12, bằng home giả và token giả:

- Khôi phục config, khoá, font, plugin tmux và `/etc`, rồi backup lại.
- Đăng nhập qua lightdm vào i3, nền đen hiện đúng.
- Cài thật toàn bộ nhóm "gói nên cài". Phần này cài trong container rồi mới khởi động thành máy ảo; trong máy ảo chỉ cài thêm 3 gói còn thiếu.

Chưa thử:

- Khôi phục bản backup thật của bạn.
- Cài thật các gói tuỳ chọn, mới chỉ cho apt chạy giả lập.
- Trong `cai-tay`: Docker Desktop, tải gói ueberzugpp, dịch vụ Docker, Tailscale và keyd. Các mục tự cài còn lại đã cài thật trong container Ubuntu 26.04 và Debian 13, Debian 12 chưa thử.
- Card màn hình, bluetooth, máy in, âm thanh trên máy thật.
