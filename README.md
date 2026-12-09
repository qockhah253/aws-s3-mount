# Kết nối và Mount Amazon S3 thành thư mục trên Windows

Dự án hướng dẫn thiết lập kho lưu trữ đám mây Amazon S3, phân quyền truy cập an toàn qua AWS IAM, và mount thư mục trên S3 thành thư mục cục bộ `local_folder` trên Windows bằng Rclone và WinFsp. File thả vào `local_folder` sẽ tự động được upload lên `aws_folder` trên S3.

## 1. Công cụ và thông số sử dụng

- **AWS Region:** `ap-southeast-2` (Asia Pacific - Sydney)
- **S3 Bucket:** `<BUCKET>` (đã ẩn tên thật)
- **Thư mục trên S3:** `aws_folder/`
- **Thư mục trên máy:** `C:\Users\<USER>\local_folder`
- **IAM User:** `s3-mount-user` (quyền AmazonS3FullAccess)
- **AWS CLI:** cấu hình access key, tạo bucket, kiểm tra
- **WinFsp:** trình điều khiển hệ thống tệp ảo cho Windows
- **Rclone:** công cụ giao tiếp và mount AWS S3

## 2. Thiết lập trên AWS Console

1. **Tạo tài khoản AWS Free Tier** (Free plan: 100 USD credit, dùng trong 6 tháng).
2. **Tạo IAM User và Access Key:**
   - Tạo user `s3-mount-user` với quyền **AmazonS3FullAccess**.
   - Tạo Access Key cho mục đích **Command Line Interface (CLI)** và lưu lại để cấu hình.
3. **Tạo S3 Bucket và thư mục:**
   - Tạo bucket `<BUCKET>` tại region `ap-southeast-2`.
   - Tạo thư mục `aws_folder` bên trong bucket.

> Ghi chú: tài khoản nằm trong một AWS Organization chặn tạo bucket ở `ap-southeast-1` (Singapore), nên dùng `ap-southeast-2` (Sydney).

## 3. Cài đặt và cấu hình trên Windows

### Bước 1: Cài AWS CLI, WinFsp và Rclone

```
winget install Amazon.AWSCLI
winget install WinFsp.WinFsp
winget install Rclone.Rclone
```

(Sau khi cài xong, mở lại một cửa sổ dòng lệnh mới để hệ thống nhận diện lệnh `aws` và `rclone`.)

### Bước 2: Cấu hình AWS CLI

```
aws configure
```

- AWS Access Key ID: `<YOUR_ACCESS_KEY_ID>`
- AWS Secret Access Key: `<YOUR_SECRET_ACCESS_KEY>`
- Default region name: `ap-southeast-2`
- Default output format: `json`

### Bước 3: Cấu hình Rclone

```
rclone config create aws s3 provider AWS env_auth true region ap-southeast-2
```

`env_auth true`: Rclone dùng chung access key đã lưu ở bước 2, không cần nhập lại key.

### Bước 4: Kiểm tra kết nối

```
rclone lsd aws:
```

Kết quả trả về tên bucket `<BUCKET>` là kết nối thành công.

## 4. Mount thư mục và kiểm thử

Chạy lệnh sau để mount `aws_folder` thành thư mục `local_folder` trên Windows:

```
rclone mount aws:<BUCKET>/aws_folder C:\Users\<USER>\local_folder --vfs-cache-mode writes --dir-cache-time 10s
```

- `--vfs-cache-mode writes`: ghi tạm file xuống máy rồi mới upload, để có thể tạo và sửa file bình thường trong File Explorer.
- `--dir-cache-time 10s`: làm mới danh sách thư mục mỗi 10 giây.
- Thư mục `local_folder` **không được tạo trước**, Rclone sẽ tự tạo khi mount.

**Kiểm tra:** copy file `abc.txt` vào `local_folder`. File sẽ tự động xuất hiện trong `<BUCKET>/aws_folder/` trên AWS S3 Console.

## 5. Tự động mount khi khởi động máy

- `scripts/mount-s3.cmd`: mount chạy ẩn, không cần giữ cửa sổ.
- `scripts/unmount-s3.cmd`: ngắt kết nối.
- Tạo shortcut tới `mount-s3.cmd` trong thư mục Startup (`Win + R` → `shell:startup`) để tự mount mỗi khi bật máy.

## 6. Minh chứng

| Bước | Ảnh |
|---|---|
| Tài khoản AWS | [01](images/01-aws-account-credit.png) |
| IAM User | [02](images/02-iam-user.png) |
| Cài đặt và kết nối | [03](images/03-cli-setup.png) |
| Before: S3 trống | [04](images/04-before-s3-empty.png) |
| Before: local_folder trống | [05](images/05-before-local-empty.png) |
| After: abc.txt trong local_folder | [06](images/06-after-local-abc.png) |
| After: abc.txt trên S3 | [07](images/07-after-s3-abc.png) |
| Kiểm tra bằng CLI | [08](images/08-cli-verify.png) |
| Tự mount khi khởi động | [09](images/09-startup.png) |
