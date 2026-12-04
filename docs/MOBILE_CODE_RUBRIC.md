# Tiêu chí chấm code ứng dụng mobile — VietLineage

Nguồn: hai file Tiêu_chí_chấm_code_ứng_dụng_mobile.docx (trùng nội dung) và Quan_ly_tieu_de_va_thong_bao_trong_Flutter.docx do thành viên cung cấp. Tham khảo cách tổ chức của mobile_electroshops, main tại 6abfd4411db440ae9b604ddbce0ee50b6c59e4e2. Áp dụng tiêu chí, không sao chép mã hoặc nghiệp vụ bán hàng. Tài liệu 8 package của VietLineage vẫn là kiến trúc chính.

## 15 tiêu chí bắt buộc khi review
1. Cấu trúc project: main chỉ bootstrap, module theo nghiệp vụ, model/repository/controller/screen/widget rõ ràng.
2. Dễ đọc: tên có nghĩa, format thống nhất, comment giải thích invariant/đoạn phức tạp, tránh hàm quá dài.
3. Tách widget: screen làm bố cục, chia widget theo trách nhiệm, tái sử dụng hợp lý; không nhồi hàng trăm dòng vào build.
4. Tách logic khỏi UI: controller điều phối, repository gọi API và map model; callback UI chỉ gửi intent, validate form đơn giản.
5. State: Provider/ChangeNotifier cho nghiệp vụ và state chia sẻ; setState cho state UI cục bộ. Có loading/success/empty/error; tránh global mutable.
6. Navigation: GoRouter + AppRoutes, tham số ID rõ, guard session, back và chuyển clan đúng.
7. Model & data: typed model cho entity; JSON chỉ ở boundary, kiểm tra type/null/scope, không dùng Map trong UI.
8. Lỗi: validation, lỗi mạng/server/permission, retry hữu hạn, thông báo thân thiện, không crash do null hoặc hiển thị raw PII.
9. Responsive: SafeArea khi cần, scroll, Flexible/Expanded đúng chỗ, kiểm tra màn hình nhỏ, bàn phím và text scale; không overflow.
10. Tái sử dụng: AppStrings, AppColors, AppRoutes, AppSizes; dùng shared widgets, không copy-paste.
11. Tài nguyên: AppAssets cho icon/asset path, khai báo asset thật trong pubspec.yaml, ApiEndpoints và API_BASE_URL tập trung, không commit secret.
12. Hiệu năng: ListView.builder cho list dài; const; không gọi API trong build; Provider/ListenableBuilder theo scope; ảnh có kích thước hợp lý.
13. Mở rộng: thêm feature qua interface/controller/mapper/screen, hạn chế coupling giữa màn hình.
14. Coding convention: PascalCase type, camelCase member, snake_case file, dart format, flutter analyze không lỗi/cảnh báo.
15. Hoàn thiện & test: test form/navigation/back/list/scope/auth, CRUD nếu đã triển khai, unit/widget tests và smoke trên thiết bị + BE test.

## Trọng số gợi ý (giữ nguyên tài liệu)
| Nhóm | Tỷ trọng gợi ý |
|---|---:|
| Cấu trúc project | 10% |
| Chất lượng code | 10% |
| Tách widget | 10% |
| Tách logic khỏi UI | 10% |
| Quản lý state | 10% |
| Navigation | 8% |
| Model & dữ liệu | 8% |
| Xử lý lỗi | 8% |
| Responsive UI | 8% |
| Tái sử dụng & constants | 6% |
| Hiệu năng cơ bản | 6% |
| Hoàn thiện & test | 6% |

Tổng trọng số gốc là 100%. Không coi trọng số là điểm đã đạt. Tài nguyên, mở rộng và convention được review trong các nhóm liên quan.

## Quản lý text
- Mọi tiêu đề, label, hint, tooltip, button, snackbar, dialog, validation, empty/error và status label tĩnh ở shared_ui/constants/app_strings.dart; text động dùng hàm có tham số, dữ liệu server vẫn là dữ liệu server.
- Không viết Text('Đăng nhập') hoặc SnackBar chứa thông báo literal; dùng Text(AppStrings.login).
- Chỉ báo saveSuccess sau khi BE xác nhận; không hiển thị raw exception. Không hard-code text ở controller hay API client.
- AppStrings là thư viện Dart thuần, được phép dùng ở application/data/api_client để giữ một nguồn text; domain độc lập. Khi cần đa ngôn ngữ chuyển sang Flutter Localization, không tạo nhiều nguồn text song song.
- Route dùng app/app_routes.dart; màu/kích thước/icon dùng shared_ui/constants; endpoint dùng api_client/api_endpoints.dart.

## Checklist trước PR
- [ ] Tách screen/widget, typed data, state, scope và error đúng.
- [ ] Text/route/color/size/asset/endpoint đã tập trung.
- [ ] Không API trong build; list dài dùng builder.
- [ ] Test form, navigation, màn hình nhỏ và phần thay đổi.
- [ ] dart format, flutter analyze, flutter test và build khi runner có sẵn.
- [ ] Ghi kết quả chạy thực tế, hạn chế và cập nhật memory.md.

Ba ưu tiên của tài liệu: cấu trúc rõ ràng, tách UI thành widget nhỏ, tách logic khỏi UI.

CI: analyze/test/build là các gate; format check tạm advisory trong lần chuẩn hóa đầu tiên vì không có Flutter SDK để format. Sau khi commit kết quả dart format, bỏ continue-on-error của format step. Không merge khi các gate bắt buộc thất bại.
