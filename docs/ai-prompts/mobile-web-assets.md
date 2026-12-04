# Prompt tích hợp hình ảnh Web vào VietLineage Mobile

Sao chép phần trong khối dưới đây cho AI trên web đã kết nối GitHub.

```text
Bạn làm việc trong repository phonglvn21204/VietLineageMB.
Tiếp tục trên nhánh codex/mobile-web-assets đã được chuẩn bị tài nguyên.
Không push main, không force-push, không tự tạo/merge PR. Tôi sẽ tự tạo PR.
Trước khi sửa, kiểm tra branch/HEAD/working tree và đồng bộ nhánh mà không ghi
đè công việc có sẵn. Không quay về main cũ làm mất bộ tài nguyên.

MỤC TIÊU
Gắn tài nguyên hình ảnh có sẵn vào những màn Mobile thích hợp để giao diện
giống nhận diện VietLineage Web hơn. Đây là task tích hợp UI/branding;
không mở rộng API, không sửa BE/Web, không thay nghiệp vụ sự kiện hoặc tài chính.
Hoàn thành toàn bộ phần tích hợp phù hợp với các màn hiện có và kiểm tra thực tế.

ĐỌC TRƯỚC
- AGENTS.md, toàn bộ memory.md, README.md.
- docs/MOBILE_CODE_RUBRIC.md và docs/DEVELOPMENT_RULES.md.
- docs/mobile-visual-assets.md.
- assets/README.md và assets/web-assets-manifest.json.
- docs/assets/mobile-web-asset-catalog.jpg để nhận biết ảnh thật sự chứa gì.
- lib/shared_ui/constants/app_assets.dart, pubspec.yaml và code các màn liên quan.
- Web tham chiếu dbao3175/VietLineage---FrontEnd tại commit
  9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32: AuthPanel.tsx, HomePage.tsx,
  ApiWebsitePage.tsx, ApiGuestWebsitePage.tsx và api-website.css.
  Các file Web dùng làm tham khảo bố cục, không sao chép HTML/CSS vào Flutter.

TÀI NGUYÊN ĐÃ CHUẨN BỊ
- Logo chính: AppAssets.brandLogo, assets/brand/stitch-logo.png.
- AppAssets.brandLogoVectorReference là logo SVG phụ để tham khảo, không đổi
  nhận diện chính và không đưa SVG vào Image.asset.
- AppAssets.housePhoto: ảnh nhà cổ dành cho banner đăng nhập.
- AppAssets.templePhoto: bìa từ đường chung đang dùng trên Trang chủ.
- AppAssets.familyWebsitePreview: stitch-family-memory.jpg, là ảnh preview
  website có UI và hình gia đình; không phải ảnh chân dung hoặc kết quả AI.
- AppAssets.ceremonyPhoto02/03: ảnh minh họa di sản/nghi lễ.
- AppAssets.familyMemoryPhoto cũ vẫn trỏ ceremony-01.jpg; giữ đúng các nơi đang
  dùng hoặc refactor tên có kiểm tra. Không âm thầm đổi nghĩa alias này.
- AppAssets.banyanIllustration và các decoration trong assets/website-themes/.
- Be Vietnam Pro 400/500/600/700 cho nội dung; Dancing Script chỉ cho tiêu đề
  trang dòng họ khi thích hợp. Font và license đã có, không tải font runtime.
- pubspec.yaml đã khai báo ảnh/font. Không thêm lại file ảnh trùng lặp.

PHẦN BẮT BUỘC
1. Đăng nhập
   Giữ logo thật và form đang hoạt động. Thêm ảnh nhà cổ làm banner gọn phía
   trên hoặc trong thẻ giới thiệu, có tỷ lệ cố định và bo góc theo theme.
   Khi bàn phím mở hoặc màn thấp, banner phải thu gọn/ẩn phù hợp; form, lỗi,
   nút đăng nhập và đường vào khách vẫn cuộn và thao tác được.

2. Trang chủ/Chọn dòng họ
   Giữ bìa từ đường hiện có, đồng bộ vị trí logo và cách dùng ảnh với Web.
   Không biến bìa tĩnh thành ảnh nhà thờ thật của từng dòng họ. Không gán logo
   ứng dụng làm avatar thật của dòng họ/thành viên.
   Clan hiện chỉ có id/name/description: nếu cần avatar/cover thật phải xác minh
   DTO và mở rộng model/mapper đúng contract trước, không đoán endpoint.

3. Thư viện và Phục hồi ảnh
   Chọn ảnh minh họa thích hợp cho phần giới thiệu/hướng dẫn, tách thành widget
   riêng nếu tái sử dụng. Giữ album, ảnh, quyền và trạng thái request lấy từ BE.
   Không nhét ảnh mẫu vào album khi rỗng, không giả kết quả phục hồi before/after,
   không mở luồng AI chưa được triển khai hoặc bỏ qua 403.
   Ảnh website preview có thể bỏ qua nếu không hợp màn thực tế; giải thích lựa
   chọn trong bàn giao, không cố gắn mọi ảnh vào ứng dụng.

4. Icon ứng dụng và splash Android
   Icon launcher hiện còn logo Flutter. Sinh đầy đủ mật độ/biến thể thích hợp
   từ logo PNG chính đã có; giữ tỷ lệ, vùng an toàn và màu nền nhận diện.
   Đồng bộ nền/logo native splash, kiểm tra cả Android trước và từ 12 trở lên.
   Giữ package com.vietlineage.vietlineage_mobile, cấu hình mạng và signing.
   Không dùng flutter create --overwrite. Không thêm plugin lớn chỉ để thay icon.
   Chỉ tuyên bố đã làm iOS nếu runner và môi trường kiểm tra thực sự có sẵn.

PHẦN TÙY CHỌN THEO MÀN HIỆN HỮU
- Cây đa/hoa văn có thể dùng nhẹ ở phần giới thiệu trang dòng họ/khách hiện có.
  Trang khách hiện chủ yếu xem sự kiện chia sẻ: không tạo thêm website editor,
  giả theme server hoặc đẩy nội dung sự kiện xuống quá sâu chỉ để trang trí.
- Giữ alpha của WebP/PNG, dùng contain cho logo/ornament. Với banyan engraving,
  có thể dùng alpha tint/ColorFiltered phù hợp màu giấy/xanh nếu cần.
- SVG hiện chưa có renderer. Ưu tiên PNG/WebP đã có; nếu cần SVG thực sự thì
  giải thích lựa chọn renderer và kiểm thử tương thích, không gọi Image.asset.
- Không dùng năm file excluded trong manifest và không tải thêm ảnh ngoài.

RÀNG BUỘC TRIỂN KHAI
- Giữ kiến trúc 8 package, Provider/Dio/GoRouter và route hiện tại.
- Màu/theme/AppStrings/AppAssets/AppSizes tập trung, không hardcode rải rác.
- Dùng widget nhỏ, const phù hợp; UI không gọi API trực tiếp.
- Ảnh trang trí excludeFromSemantics; ảnh mang nội dung có semanticLabel phù hợp.
- Banner có AspectRatio/chiều cao hữu hạn, BoxFit đúng mục đích, border/clip đúng
  theme. Dùng cacheWidth/cacheHeight tính theo vùng hiển thị và DPR cho ảnh
  3840x2160; không decode nguyên ảnh lớn cho thumbnail hoặc kéo giãn ảnh.
- Không đặt banner lớn trên lịch, form tạo sự kiện, QR, nhập tiền hoặc báo cáo.
- QR, avatar, ảnh sự kiện/album, minh chứng và kết quả AI tiếp tục đến từ API;
  giữ allowlist URL, quyền và cache/session hiện có. Không fallback dữ liệu giả.
- Không sửa lỗi Sự kiện/finance khác trong cùng task, không đổi pubspec.lock hoặc
  nâng Flutter/dependency ngoài nhu cầu thực sự. CI hiện dùng Flutter 3.29.3.

TIÊU CHÍ NGHIỆM THU
- Không còn asset not found/decode error/overflow do phần mới.
- 320 và 393 dp; text scale 1.0 và 2.5; tên dòng họ dài; bàn phím mở; Back;
  loading/error/permission/empty của các màn bị tác động vẫn hoạt động.
- Giữ toàn bộ regression test cũ. Chạy dart format cho file thay đổi,
  flutter analyze, flutter test, build APK debug và xác nhận CI đúng commit.
- Chụp màn hình Đăng nhập, Trang chủ, Thư viện/Phục hồi bị thay đổi và icon/splash
  trên thiết bị/emulator khi môi trường có sẵn. Ghi rõ nếu chỉ có fixture.
- Nếu chỉ làm qua GitHub không có Flutter/thiết bị, dùng CI để xác minh và báo
  đúng phần chưa kiểm thử; không coi ảnh mock hoặc test fixture là BE thật.
- Cập nhật memory.md với việc đã làm, kết quả thật và giới hạn. Commit/push tiếp
  trên codex/mobile-web-assets, gửi SHA, link CI và danh sách màn đã gắn.
  Không dừng ở bản kế hoạch hoặc chỉ thêm asset; hãy hoàn thành phần tích hợp UI.
```
