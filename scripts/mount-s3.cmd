@echo off
rem Thay <BUCKET> va <USER> truoc khi chay.
rem Mount S3 aws_folder -> C:\Users\<USER>\local_folder (chay an, khong can giu cua so)
set RCLONE=rclone.exe
start "" "%RCLONE%" mount "aws:<BUCKET>/aws_folder" "C:\Users\<USER>\local_folder" --vfs-cache-mode writes --dir-cache-time 10s --no-console --log-file "C:\Users\<USER>\rclone-mount\rclone.log" --log-level NOTICE
echo Dang ket noi local_folder... (cua so nay tu dong dong)
timeout /t 3 >nul
