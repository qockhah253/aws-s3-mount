# Mount Amazon S3 về máy cá nhân (Windows)

## Đề bài

Thiết lập tài khoản AWS (free tier). Tìm cách mount một storage của AWS về máy cá nhân để có thể thả file vào thư mục đã mount và dữ liệu tự upload lên AWS.

```
Before                                   After
-AWS:   aws_folder: <empty>              -Local: local_folder: copy abc.txt vào
-Local: local_folder: <empty>                    aws_folder <-> local_folder
        aws_folder <-> local_folder      -AWS:   aws_folder: abc.txt
```

## Chọn storage nào? S3 có mount được không?

**Có.** S3 là *object storage*, không phải ổ đĩa, nên cần một công cụ trung gian để giả lập thành hệ thống file.

| Storage AWS | Mount về máy Windows? | Free tier |
|---|---|---|
| **S3 + rclone + WinFsp** | ✅ Hiện thành một thư mục / ổ đĩa | ✅ |
| S3 + Mountpoint for S3 / s3fs | Chỉ chạy trên Linux/macOS | ✅ |
| EFS (NFS) | ❌ Chỉ mount được từ bên trong VPC của AWS | ✅ nhưng không mount về máy cá nhân được |
| Storage Gateway (SMB/NFS) | ✅ nhưng phải dựng máy ảo gateway | ❌ Tốn phí |

→ Chọn **Amazon S3 + rclone mount**.

## Công cụ

| Công cụ | Vai trò | Cài đặt |
|---|---|---|
| AWS CLI v2 | Cấu hình credentials, tạo bucket, kiểm tra | `winget install Amazon.AWSCLI` |
| rclone | Mount S3 thành thư mục | `winget install Rclone.Rclone` |
| WinFsp | Driver filesystem (FUSE) cho Windows, rclone cần để mount | `winget install WinFsp.WinFsp` |

## Các bước thực hiện

### 1. Tài khoản AWS và IAM user

1. Đăng ký AWS (Free plan: 100 USD credit, dùng trong 6 tháng).
2. IAM → Users → **Create user** `s3-mount-user` → Attach policy **AmazonS3FullAccess**.
3. User → Security credentials → **Create access key** (loại CLI).
4. Trên máy chạy `aws configure` rồi nhập Access Key, Secret Key, region và output `json`.

Kiểm tra:

```powershell
aws sts get-caller-identity
# arn:aws:iam::<ACCOUNT_ID>:user/s3-mount-user
```

### 2. Tạo bucket và `aws_folder` (trạng thái "Before")

```powershell
aws s3api create-bucket --bucket <BUCKET> --region ap-southeast-2 `
  --create-bucket-configuration LocationConstraint=ap-southeast-2
aws s3api put-object --bucket <BUCKET> --key aws_folder/
```

> Ghi chú: tài khoản nằm trong một AWS Organization có Service Control Policy (SCP) chặn `s3:CreateBucket` ở `ap-southeast-1` (Singapore), nên dùng `ap-southeast-2` (Sydney).

### 3. Cấu hình rclone

```powershell
rclone config create aws s3 provider AWS env_auth true region ap-southeast-2
```

`env_auth = true` cho rclone dùng chung credentials của AWS CLI (`~/.aws/credentials`), nên không phải lưu key vào file cấu hình rclone. Xem `scripts/rclone.conf.example`.

### 4. Mount

```powershell
rclone mount aws:<BUCKET>/aws_folder C:\Users\<USER>\local_folder --vfs-cache-mode writes --dir-cache-time 10s
```

- `local_folder` **không được tồn tại trước**, rclone sẽ tự tạo khi mount.
- `--vfs-cache-mode writes`: file được ghi tạm xuống máy rồi mới upload, để các ứng dụng như Notepad và Word lưu file bình thường.
- `--dir-cache-time 10s`: thay đổi trên S3 hiện về máy sau khoảng 10 giây.

### 5. Kiểm tra (trạng thái "After")

```powershell
Copy-Item abc.txt C:\Users\<USER>\local_folder\
aws s3 ls s3://<BUCKET>/aws_folder/
# 2026-12-09 08:31:58         28 abc.txt
```

Kết quả: `abc.txt` xuất hiện trên S3 ngay sau khi copy vào `local_folder`. ✅

### 6. Chạy nền và tự mount khi khởi động máy

- `scripts/mount-s3.cmd`: mount chạy ẩn (`--no-console`), ghi log ra `rclone.log`.
- `scripts/unmount-s3.cmd`: ngắt kết nối.
- Tạo shortcut tới `mount-s3.cmd` trong thư mục Startup (`Win + R` → `shell:startup`) để tự mount mỗi lần đăng nhập Windows.

## Minh chứng

> Số tài khoản AWS, tên bucket, Access key ID và tên đăng nhập đã được che (`[da che]`, `<ACCOUNT_ID>`, `<BUCKET>`).

### 1. Tài khoản AWS (Free plan, 100 USD credit)
![AWS account](images/01-aws-account-credit.png)

### 2. IAM user `s3-mount-user` có quyền AmazonS3FullAccess
![IAM user](images/02-iam-user.png)

### 3. Công cụ đã cài và kết nối AWS
![CLI setup](images/03-cli-setup.png)

### 4–5. Before: `aws_folder` trên S3 và `local_folder` trên máy đều trống
![Before S3](images/04-before-s3-empty.png)
![Before local](images/05-before-local-empty.png)

### 6–7. After: copy `abc.txt` vào `local_folder`, file xuất hiện trên S3
![After local](images/06-after-local-abc.png)
![After S3](images/07-after-s3-abc.png)

### 8. Kiểm tra bằng CLI: nội dung file trên S3 trùng với file local, rclone chạy nền (~50 MB RAM)
![CLI verify](images/08-cli-verify.png)

### 9. Tự mount khi khởi động Windows (shortcut trong thư mục Startup)
![Startup](images/09-startup.png)

## Hành vi của thư mục mount

| Thao tác ở `local_folder` | Trên S3 |
|---|---|
| Copy file vào | Upload |
| Sửa và lưu | Ghi đè object |
| Đổi tên | Đổi key |
| Xoá | **Xoá object** (không có thùng rác) |
| Tạo thư mục con | Tạo prefix |

- File không nằm vĩnh viễn trên ổ cứng. Chỉ có bộ đệm tạm (`%LOCALAPPDATA%\rclone\vfs`), tự dọn sau khoảng 1 giờ.
- rclone khi để không tốn khoảng 30–60 MB RAM.
- Chi phí: S3 Standard ở Sydney khoảng 0.025 USD/GB/tháng, upload miễn phí. Với bài này chi phí gần như bằng 0.

## Bảo mật

- Không commit access key. `.gitignore` đã loại `credentials`, `*.csv` và `rclone.conf`.
- Dùng IAM user riêng thay vì root. Bucket để private, chặn truy cập public.
