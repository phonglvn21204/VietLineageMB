# Đối chiếu hình ảnh Web và Mobile — 05/12/2026

Web tham chiếu `9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32`; Mobile nền
`576052704bc428122e73c71d8b83234e0c991961`.
Nhánh chuẩn bị tài nguyên: `codex/mobile-web-assets`.

## Đã có và còn thiếu

| Nhóm | Trước khi bổ sung | Cách sử dụng tiếp theo |
| --- | --- | --- |
| Logo chính | Đã có `AppAssets.brandLogo`, dùng trong BrandHeader | Giữ nguyên nhận diện, dùng cùng logo cho các điểm nhận diện thương hiệu. |
| Font Be Vietnam Pro | Đã có 400/500/600/700 | Giữ cho nội dung, form và điều hướng. |
| Bìa từ đường | Đã có `AppAssets.templePhoto`, đã hiện ở Trang chủ | Ảnh trang trí chung, không gọi là ảnh từ đường thật của dòng họ. |
| Ảnh nhà cổ đăng nhập | Đã có `AppAssets.housePhoto`, chưa dùng ở màn đăng nhập | Banner nhỏ có tỷ lệ cố định; không che form khi mở bàn phím. |
| Ảnh ký ức/website gia đình | Thiếu `stitch-family-memory.jpg` | Đã thêm `AppAssets.familyWebsitePreview`; đây là ảnh preview có UI website, chỉ dùng minh họa giới thiệu. |
| Ảnh nghi lễ 02/03 | Thiếu | Đã thêm `AppAssets.ceremonyPhoto02/03`; dùng ở phần giới thiệu di sản/preview được ghi rõ. |
| Logo SVG phụ | Thiếu | Đã lưu tham khảo; không thay logo chính hoặc gọi bằng Image.asset. |
| Cây đa và hoa văn | Thiếu | Đã thêm bộ trang trí theme tùy chọn, giữ README nguồn. |
| Font tiêu đề thư pháp | Thiếu | Dancing Script kèm OFL; chỉ dành tiêu đề trang dòng họ khi phù hợp. |
| Icon ứng dụng Android | Còn hình Flutter mặc định | AI tích hợp cần sinh các kích thước launcher từ logo chính có sẵn. |
| Màn khởi động native | Nền trắng mặc định; màn Splash Flutter đã có BrandHeader | Đồng bộ native splash với logo/màu nền nếu thực hiện phần native; kiểm tra Android 12+. |

## Cấu trúc bộ tài nguyên

```text
assets/
  brand/                       # logo PNG chính, logo SVG tham khảo
  heritage/                    # bìa, ảnh minh họa nghi lễ và preview website
  fonts/                       # Be Vietnam Pro + OFL hiện có
  website-themes/
    shared/                    # cây đa trong suốt
    rong-phuong/               # rồng, cuốn thư, hồi văn
    rong-may/                  # rồng xanh/đỏ, huy hiệu, cuốn thư đỏ
    co-trang/                  # mái đình, đèn, mây, hoa văn, nền, đào/quạt/ngọc bội
    fonts/                     # Dancing Script + giấy phép
  web-assets-manifest.json      # nguồn, hash, kích thước và phạm vi dùng
  README.md
```

Tất cả đường dẫn hiển thị dùng `AppAssets`; pubspec đã khai báo các thư mục ảnh
và hai họ font. Không có thay đổi dependency, pubspec.lock hoặc layout màn hình.
Không sao chép trùng những file Mobile đã có.

Ảnh xem nhanh nằm ở [catalogue](assets/mobile-web-asset-catalog.jpg).
Các bản raster gốc giữ byte và alpha như Web; ảnh 3840×2160 cần đặt kích thước
decode theo vùng hiển thị khi tích hợp để tiết kiệm bộ nhớ.
Manifest đối chiếu byte của Git blob Web tại commit nguồn; SVG luôn dùng LF
theo .gitattributes để hash không thay đổi giữa Windows và Linux.

## Ưu tiên gắn giao diện

1. Đăng nhập: giữ logo thật; đặt ảnh nhà cổ gọn, có thể thu nhỏ/ẩn banner khi bàn
   phím đang mở. Không đẩy nút đăng nhập ra vùng không cuộn được.
2. Trang chủ: giữ bìa từ đường hiện tại và các lối tắt. Không thêm ảnh nặng cho
   từng mục thu chi. Avatar/cover thật chỉ hiển thị khi API và model có hỗ trợ.
3. Thư viện/Phục hồi: ảnh minh họa tách khỏi danh sách album/kết quả API. Không
   đưa ảnh mẫu vào album trống hoặc trình bày thành before/after do AI thực hiện.
   Màn phục hồi chỉ đang kiểm tra quyền vẫn phải thể hiện đúng giới hạn hiện có.
4. Khách/trang dòng họ: có thể dùng cây đa và tối đa vài hoa văn gọn nếu màn
   hiện hữu cần phần giới thiệu. Không tự tạo website editor hoặc gán theme
   server chưa có dữ liệu.
5. Native Android: thay icon Flutter và đồng bộ splash bằng logo chính, giữ
   package/applicationId và API config. iOS chưa có runner được track trong
   repo này; không tuyên bố đã thay icon/kiểm thử iOS.

## Tài nguyên không nằm trong bộ ảnh tĩnh

| Hình ảnh | Nguồn cần dùng |
| --- | --- |
| Avatar/cover dòng họ, avatar thành viên | DTO/API được BE cho phép theo scope. |
| Ảnh sự kiện/album | Media API và quyền tải ảnh; lỗi hoặc trống giữ trạng thái thật. |
| Ảnh gốc/kết quả phục hồi | Upload và request AI thật, không tự lấy ảnh mẫu làm kết quả. |
| QR chuyển khoản | Transfer instructions từ BE, theo giao dịch và thời hạn. |
| Logo ngân hàng/SePay/Google | Chỉ dùng tài nguyên chính thức khi feature cần; không vẽ logo hoặc đoán ngân hàng từ ảnh. |
| Minh chứng thu/chi/hoàn tiền | File do người dùng tải lên, có quyền xem phù hợp. |

Không cần tìm hoặc tạo thêm ảnh cho bộ lọc, nút, tab và trạng thái. Các mục này
tiếp tục dùng Material icons qua AppAssets và token màu của ứng dụng.

## Phạm vi và nguồn

README nguồn theme được giữ nguyên. Năm ảnh rồng dựng lại có nguồn gốc ảnh ban
đầu chưa rõ được liệt kê là excluded trong manifest, không nằm trong bộ này.
Đây là tập tài nguyên phục vụ ứng dụng VietLineage hiện có; không phải bộ ảnh
chụp dữ liệu thực của tài khoản demo.

Đọc [prompt bàn giao](ai-prompts/mobile-web-assets.md) để AI thực hiện tích hợp.
Kết quả kiểm tra lần chuẩn bị gói được ghi tại mục tương ứng trong memory.md.
