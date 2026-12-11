# Ứng dụng Quản lý Doanh nghiệp (Flutter)

Bài tập dự án nhóm – Chủ đề 3: **Quản lý Doanh nghiệp (Kho, Nhân sự, Bán hàng, Báo cáo)**.

## 1. Cài đặt & chạy

> ⚠️ Không cài Flutter SDK trong `C:\Program Files` hoặc `C:\Program Files (x86)` – Flutter cần quyền ghi
> vào thư mục SDK và dấu ngoặc `(x86)` làm hỏng `flutter.bat`. Nên đặt SDK tại `C:\src\flutter`.

```bash
cd business_manager
flutter create . --platforms=android,ios,windows   # sinh thư mục nền tảng (không ghi đè lib/, test/)
flutter pub get
flutter test                                        # chạy kiểm thử
flutter run                                         # chạy trên máy ảo / thiết bị thật / Windows
```

Cơ sở dữ liệu SQLite và dữ liệu mẫu (12 mặt hàng, 8 nhân viên, ~2 tháng hóa đơn) được tạo tự động ở lần chạy đầu.

### Tài khoản demo (mật khẩu chung: `123456`)

| Tài khoản | Vai trò | Quyền truy cập |
|---|---|---|
| `admin` | Quản trị viên | Toàn bộ: Tổng quan, Kho, Nhân sự, Bán hàng, Báo cáo; xóa hóa đơn đã hủy |
| `thukho` | Thủ kho | Tổng quan, Kho (CRUD hàng hóa, nhập/xuất kho) |
| `banhang` | Nhân viên bán hàng | Tổng quan, Kho (chỉ xem), Bán hàng (tạo/hủy hóa đơn) |

## 2. Chức năng (đối chiếu tiêu chí chấm điểm)

| Tiêu chí | Đã đáp ứng |
|---|---|
| **UI/UX & Responsive** | Hệ thiết kế Flat (slate + emerald), font **Be Vietnam Pro**, **chế độ Sáng/Tối/Theo hệ thống** (nút trên thanh tiêu đề, được ghi nhớ). Màu chữ đạt tương phản ≥ 4.5:1 (WCAG AA), biểu tượng luôn kèm chữ, vùng chạm ≥ 44px, tôn trọng "giảm chuyển động". Di động: thanh điều hướng dưới; Tablet: thanh bên thu gọn; Máy tính: thanh bên tối có logo & thông tin người dùng. Danh sách tự chuyển sang lưới nhiều cột, form chia 2 cột khi màn hình rộng. Màu sắc quản lý tập trung bằng token (`AppPalette` trong `core/app_theme.dart`). |
| **Đăng nhập** | Form + validator, mật khẩu băm SHA-256, phân quyền 3 vai trò, lưu phiên bằng SharedPreferences (mở lại app không cần đăng nhập), đăng xuất có hộp thoại xác nhận. |
| **CRUD** | Hàng hóa, Nhân viên (Thêm/Sửa dùng chung 1 màn hình), Hóa đơn (tạo, xem chi tiết, hủy, xóa). |
| **Tìm kiếm & Lọc** | Tìm theo thời gian thực, **không phân biệt dấu** (gõ "nguyen" tìm được "Nguyễn"); lọc theo danh mục, hàng sắp hết, phòng ban, trạng thái làm việc, trạng thái/khoảng thời gian hóa đơn. |
| **Form validation** | Bắt buộc nhập, định dạng mã, SĐT Việt Nam, email, số tiền > 0, giá bán ≥ giá nhập, xuất kho không vượt tồn, ngày vào làm không ở tương lai, trùng mã hàng/mã NV. |
| **Dialog xác nhận** | Trước khi xóa hàng hóa/nhân viên/hóa đơn, hủy hóa đơn, tạo hóa đơn, đăng xuất. |
| **Mở rộng** | Cảnh báo tồn kho thấp, **tự động trừ kho khi tạo hóa đơn** (transaction SQLite), hoàn kho khi hủy hóa đơn, lịch sử nhập/xuất, thống kê doanh thu theo ngày/tháng có biểu đồ, top sản phẩm bán chạy. |
| **Kiến trúc** | Model / Service / Screen / Widget tách biệt; SQLite (sqflite) + SharedPreferences. |
| **Ổn định** | Mọi thao tác dữ liệu có try/catch + thông báo lỗi thân thiện, màn hình lỗi có nút "Thử lại", nghiệp vụ kho/hóa đơn chạy trong transaction (lỗi giữa chừng không làm lệch tồn kho). |
| **Kiểm thử** | `test/`: kiểm thử service với SQLite in-memory (đăng nhập, trừ kho, hủy hóa đơn, báo cáo), model, validator và widget màn hình đăng nhập. |

## 3. Cấu trúc mã nguồn

```
lib/
├── main.dart                     # Khởi tạo SQLite (FFI cho desktop), khôi phục phiên, MaterialApp
├── core/                         # Theme, định dạng tiền/ngày, validator, xử lý chuỗi tiếng Việt, lỗi nghiệp vụ
├── models/                       # AppUser, Employee, WarehouseItem, StockTransaction, SalesOrder, ReportSummary
├── services/                     # DatabaseHelper, AuthService, EmployeeService, WarehouseService,
│                                 # SalesService, ReportService, SampleData
├── screens/
│   ├── login_screen.dart
│   ├── home_shell.dart           # Điều hướng responsive theo vai trò
│   ├── dashboard/                # Tổng quan
│   ├── inventory/                # Danh sách kho, form hàng hóa, lịch sử nhập/xuất
│   ├── employees/                # Danh sách & form nhân viên
│   ├── sales/                    # Danh sách, tạo, chi tiết hóa đơn
│   └── reports/                  # Báo cáo doanh thu
└── widgets/                      # Thẻ dùng lại, dialog xác nhận, biểu đồ, bộ chọn sản phẩm...
```

## 4. Kịch bản demo gợi ý (≈ 5 phút)

1. **Đăng nhập sai** (để trống / mật khẩu 3 ký tự / sai mật khẩu) → hiển thị lỗi validate & thông báo.
2. Đăng nhập `admin` → **Tổng quan**: doanh thu hôm nay/tháng, biểu đồ 7 ngày, cảnh báo hàng sắp hết.
3. **Kho hàng**: tìm "chuot" (không dấu) → lọc "Sắp hết hàng" → Nhập kho 20 cái → thử Xuất kho vượt tồn (bị chặn) → Thêm hàng mới (thử trùng mã SKU) → Xóa (hộp thoại xác nhận).
4. **Nhân sự**: lọc theo phòng ban → thêm nhân viên (thử SĐT/email sai) → sửa → xóa.
5. **Bán hàng**: tạo hóa đơn 2 sản phẩm → tổng tiền tự tính → xác nhận → quay lại Kho thấy tồn đã giảm → mở hóa đơn và Hủy → tồn được hoàn lại.
6. **Báo cáo**: chuyển 7 ngày / 30 ngày / 12 tháng, xem top sản phẩm.
7. Thu nhỏ / phóng to cửa sổ (hoặc xoay tablet) để thấy giao diện responsive.
8. **Đăng xuất** → đăng nhập `banhang`/`thukho` để thấy menu thay đổi theo quyền.

## 5. Phân công gợi ý (điền tên thành viên)

| Thành viên | Phụ trách |
|---|---|
| … | Đăng nhập, phân quyền, HomeShell, Dashboard |
| … | Kho hàng: model, WarehouseService, màn hình kho & lịch sử |
| … | Nhân sự: model, EmployeeService, màn hình nhân viên |
| … | Bán hàng & Báo cáo: SalesService, ReportService, màn hình hóa đơn & báo cáo |
| … | Kiểm thử, dữ liệu mẫu, kịch bản demo, slide |

## 6. Định hướng phát triển (Buổi 9)

- Đồng bộ dữ liệu lên server/REST API (Firebase / Node.js), nhiều chi nhánh dùng chung.
- Quản lý khách hàng & nhà cung cấp, công nợ; in/xuất hóa đơn PDF, quét mã vạch sản phẩm.
- Chấm công, tính lương theo ngày công; xuất báo cáo Excel.
- Thông báo đẩy khi hàng sắp hết; chế độ tối (dark mode).
