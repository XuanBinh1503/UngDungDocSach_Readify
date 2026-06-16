# Readify Firebase Complete v4

Bản v4 đã bổ sung các yêu cầu:

- Firebase Auth đăng nhập/đăng ký/quên mật khẩu/đổi mật khẩu.
- Bắt buộc xác minh email trước khi vào app.
- Firestore lưu sách, chương, thể loại, user, follow, purchase, bookmark, lịch sử đọc, lịch sử giao dịch.
- Firebase Storage upload ảnh bìa và file sách.
- Import sách từ `.txt`, `.docx`, `.pdf`.
- Tự trích xuất chữ từ PDF bằng `syncfusion_flutter_pdf` và tự tách thành chương.
- Admin quản lý sách, thể loại, user, phân quyền, điều chỉnh xu, xem lịch sử giao dịch từng user.
- User theo dõi sách riêng, mua sách riêng, đánh dấu trang riêng.

## 1. Tạo project Flutter

```bash
flutter create readify
cd readify
```

Giải nén gói này, copy toàn bộ nội dung thư mục `readify_firebase_complete_v4/` đè vào project `readify/`.

Sau đó chạy:

```bash
flutter pub get
```

## 2. Tạo Firebase project

Vào Firebase Console và tạo project mới. Bật:

1. Authentication > Sign-in method > Email/Password.
2. Firestore Database.
3. Storage.

## 3. Cài Firebase CLI và FlutterFire CLI

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

Trong thư mục project `readify`, chạy:

```bash
flutterfire configure
```

Chọn Firebase project của bạn và chọn platform cần chạy: `android`, `web`, `windows` nếu cần.

Lệnh này tạo file:

```txt
lib/firebase_options.dart
```

Nếu chưa có file này, project sẽ lỗi ở `main.dart`.

## 4. Deploy rules

Copy nội dung:

```txt
rules/firestore.rules
rules/storage.rules
```

vào Firebase Console hoặc dùng Firebase CLI.

File `firebase.json` đã trỏ sẵn tới 2 file rules.

```bash
firebase deploy --only firestore:rules,storage
```

## 5. Chạy app

Android emulator:

```bash
flutter run -d emulator-xxxx
```

Chrome:

```bash
flutter run -d chrome
```

## 6. Tạo tài khoản admin

1. Đăng ký tài khoản trong app.
2. Mở email và bấm link xác minh.
3. Vào app bấm “Tôi đã xác minh”.
4. Vào Firebase Console > Firestore > `users/{uid}`.
5. Đổi field `role` từ `user` thành `admin`.
6. Đăng xuất rồi đăng nhập lại.

Sau đó vào `Cá nhân > Quản lý sách` hoặc `Cá nhân > Quản lý người dùng`.

## 7. Cấu trúc Firestore

```txt
categories/{categoryId}
  name
  description
  orderIndex

books/{bookId}
  title
  author
  category
  categoryId
  description
  content
  coverUrl
  sourceFileUrl
  sourceFileName
  sourceFileType
  sourceFileSize
  chapterCount
  tags
  isHot
  isPremium
  price
  status

books/{bookId}/chapters/{chapterId}
  title
  content
  orderIndex

users/{uid}
  uid
  name
  email
  role
  coins
  emailVerified

users/{uid}/follows/{bookId}
users/{uid}/purchases/{bookId}
users/{uid}/bookmarks/{bookId_chapterId}
users/{uid}/last_reads/{bookId}
users/{uid}/coin_transactions/{transactionId}
```

## 8. Import sách

Admin vào:

```txt
Cá nhân > Quản lý sách > Thêm sách > Import file sách
```

Hỗ trợ:

- `.txt`: đọc text trực tiếp.
- `.docx`: dùng `docx_to_text`.
- `.pdf`: dùng `syncfusion_flutter_pdf` để trích xuất text.

Lưu ý: PDF dạng scan ảnh sẽ không có chữ để trích xuất. Trường hợp đó cần OCR hoặc chuyển file sang `.docx`/`.txt`.

## 9. Những điểm cần ghi trong báo cáo

- Ứng dụng dùng Firebase Auth để xác thực, không lưu mật khẩu trong Firestore.
- Email verification là bắt buộc trước khi vào hệ thống.
- Follow, purchase, bookmark, last read được lưu theo từng user nên không bị lỗi user này ảnh hưởng user khác.
- Mua sách dùng Firestore transaction để kiểm tra xu, trừ xu, tạo purchase và ghi lịch sử giao dịch trong một luồng.
- Nạp xu trong bản đồ án là mô phỏng, nếu làm sản phẩm thật cần backend và cổng thanh toán.
- Admin có quyền quản lý sách, thể loại, user và lịch sử giao dịch.

## 10. Lỗi thường gặp

### Lỗi thiếu `firebase_options.dart`

Chạy:

```bash
flutterfire configure
```

### Lỗi permission-denied

- Kiểm tra đã deploy Firestore/Storage rules chưa.
- Kiểm tra user đã xác minh email chưa.
- Kiểm tra user admin có `role = admin` chưa.

### PDF không tách được chương

- PDF có thể là ảnh scan.
- Dùng file PDF có text thật hoặc đổi sang `.docx`/`.txt`.

### Không thấy menu admin

- Vào Firestore đổi `users/{uid}.role = admin`.
- Đăng xuất rồi đăng nhập lại.
