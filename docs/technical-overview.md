# Tài liệu kỹ thuật vozForums

## 1. Phạm vi

Ứng dụng là client Flutter cho Android, hiển thị giao diện native và lấy nội dung trực tiếp từ `voz.vn`. Hiện dự án **không có backend riêng** và không gọi API chính thức của VOZ; `VozWebRepository` tải HTML bằng Android WebView rồi phân tích bằng Dart.

Các luồng hiện có gồm danh sách forum và thread, đọc chủ đề/phân trang, đăng nhập, tạo chủ đề/trả lời, reaction ưng/gạch, hộp thư cá nhân, thông báo forum, tab forum ghim và cài đặt giao diện sáng/tối/hệ thống. Lịch sử đọc đã được gỡ.

## 2. Công nghệ và kỹ thuật

- **Flutter / Dart**: UI Material 3, điều hướng, trạng thái màn hình và xử lý bất đồng bộ.
- **Android WebView (`webview_flutter`)**: GET trang VOZ bằng WebView để dùng cùng môi trường cookie và trình duyệt Android. Các thao tác POST chạy `fetch()` bên trong WebView với `credentials: 'include'`.
- **`html` package**: parse tài liệu bằng `html_parser.parse`, truy vấn CSS selector và đọc trường/thuộc tính HTML.
- **Không có API server trung gian**: thao tác phụ thuộc trực tiếp vào trang HTML, form và endpoint của XenForo đang chạy trên VOZ.
- **Session**: đăng nhập diễn ra trong WebView tương tác ở `LoginPage`; repository có WebView ẩn riêng để tải trang/gửi form. App nhận biết trạng thái đăng nhập qua dấu hiệu HTML, còn cookie do WebView quản lý. Trạng thái `_loggedIn` trong Dart chỉ tồn tại trong vòng đời app; đăng xuất gọi `WebViewCookieManager.clearCookies()`.

## 3. Cấu trúc dự án

```text
lib/
├── main.dart                    # App shell, tabs/drawer, theme, tạo repository dùng chung
├── data/
│   ├── voz_models.dart          # Model dữ liệu UI
│   └── voz_web_repository.dart  # WebView, cookie/session, parse HTML, GET/POST
├── screens/                     # Mỗi màn hình một file
│   ├── home_page.dart           # Trang chủ và danh sách forum ghim
│   ├── forum_page.dart          # Danh sách thread, tải thêm và refresh
│   ├── thread_page.dart         # Bài viết, phân trang, reply và reaction
│   ├── login_page.dart          # Đăng nhập VOZ bằng WebView tương tác
│   ├── compose_page.dart        # Tạo thread
│   ├── inbox_page.dart          # Danh sách hộp thư
│   ├── conversation_page.dart   # Nội dung và trả lời hội thoại
│   ├── new_conversation_page.dart # Soạn hội thoại mới
│   ├── alerts_page.dart         # Thông báo forum
│   ├── manage_pins_page.dart    # Quản lý forum ghim
│   └── settings_page.dart      # Cài đặt giao diện/tài khoản
├── widgets/
│   ├── forum_widgets.dart       # Tile forum/thread, card bài viết, trạng thái lỗi
│   ├── post_content.dart        # Render HTML nội dung bài viết, quote, unfurl, ảnh/emot
│   └── reply_dialog.dart        # Dialog nhập nội dung trả lời
└── theme/voz_theme.dart         # Màu/token dùng chung

android/                         # Cấu hình native Android và Gradle
assets/voz-icon-192.webp         # Icon nguồn
docs/                            # Tài liệu dự án
```

`test/` và `tool/` hiện chưa có bộ test/tiện ích ứng dụng đáng kể. Dependency chính xem trong `pubspec.yaml`; rule phân tích Dart nằm trong `analysis_options.yaml`.

## 4. Luồng dữ liệu

1. `VozClientApp` tạo một `VozWebRepository` dùng chung, giữ trong app shell.
2. Màn hình nhận repository/model và gọi method cụ thể, ví dụ `fetchThreads()` hoặc `fetchThread()`.
3. Repository điều khiển WebView: GET thì chờ `onPageFinished` và lấy `document.documentElement.outerHTML`; POST thì chạy JavaScript `fetch()` rồi chuyển status, URL và body về Dart qua JavaScript channel `VozBridge`.
4. HTML được parse thành các model trong `voz_models.dart`; widget không truy vấn DOM trực tiếp.
5. Màn hình giữ state tạm thời như trang hiện tại, danh sách đã tải, trạng thái loading và lỗi.

Đây là một luồng HTML scraping, vì vậy selector/endpoint hiện tại được xem như adapter với giao diện VOZ, không phải hợp đồng API ổn định.

## 5. Điểm DOM/HTML cần duy trì khi VOZ thay đổi

Phần lớn phụ thuộc DOM tập trung trong `lib/data/voz_web_repository.dart`; phần render rich content nằm trong `lib/widgets/post_content.dart`.

| Tính năng | Selector / dữ liệu DOM hiện dùng | Nơi cập nhật |
|---|---|---|
| Nhận biết đã đăng nhập | `a[href*="/logout"]`, `.p-navgroup-link--user`, `a[data-xf-click="menu"][href*="/account/"]` | `VozWebRepository._syncSession`, `LoginPage._checkVisibleSession` |
| Tìm form đăng nhập (chẩn đoán redirect) | `form[action*="/login/login"]`, hoặc form có input `login`/`username` và `password` | `VozWebRepository._findLoginForm` |
| Danh sách forum | `.block--category`, `.block-header`, `.node--forum`, `.node-title a`, `.node-statsMeta dl` | `fetchForums()` |
| Danh sách thread | `.structItem--thread`, `.structItem-title a`, `.structItem-minor .username`, `.structItem-cell--meta dl dd`, `.structItem-latestDate`, `.structItem-startDate time`; trạng thái đọc `is-unread`; ghim `.structItem-status--sticky` | `fetchThreads()` |
| Thread pagination | `.pageNav-jump--next`, `.pageNav-jump--prev`, `.pageNav-page[href]`, `.pageNav-page--current`, `.pageNav-page--later`, `.pageNavSimple-el--current` | `fetchThreads()` / `fetchThread()` |
| Bài viết trong thread | `.message--post`, `#post-<id>` hoặc id `js-post-<id>`, `.bbWrapper`, `.message-name .username`, `.message-attribution time`, `.message-avatar img` | `fetchThread()` |
| Reaction và trạng thái reaction của mình | `.reactionsBar`, `.reaction`; trạng thái chủ tài khoản `.actionBar-action--reaction.is-active` hoặc aria state; id `reaction_id`/`data-reaction-id` | `fetchThread()`, `_currentReactionId()`, `reactToPost()` |
| Inbox | `.structItem--conversation`, `.structItem-title a`, `.username`, `.structItem-latestDate`, `.structItem-status--unread` | `fetchInbox()` |
| Alerts | `.block-row, .alert`, liên kết `a[href]`, `time` | `fetchAlerts()` |
| Nội dung conversation | `.message--conversationMessage` hoặc `.message--post`, `.bbWrapper`, author/time; trang sau `.pageNav-jump--next` | `fetchConversation()` |
| Form reply/tạo thread/tin nhắn | form có action chứa `add-reply`, `post-thread`, `/conversations/add`; trường hidden/text/select được `_formFields()` thu thập | `replyToThread()`, `replyToConversation()`, `createThread()`, `sendConversation()` |
| Nội dung giàu định dạng | `.bbWrapper` truyền dưới dạng HTML; nhận diện quote `.bbCodeBlock--quote`, unfurl `.bbCodeBlock--unfurl`, wrapper ảnh `.bbImageWrapper`, ảnh `.bbImage`, smilie `.smilie`/`.reaction` | `PostContent` trong `post_content.dart` |

Tên tab forum cố định hiện được tìm bằng chuỗi tên forum trong `main.dart` (`Điểm báo`, `Chuyện trò linh tinh`). Nếu VOZ đổi tên forum hoặc endpoint, cần cập nhật cả phần tìm forum và tên hiển thị này.

### Quy trình khi DOM VOZ đổi

1. Tải trang tương ứng trên trình duyệt/WebView với cùng trạng thái đăng nhập và lưu lại một mẫu HTML mới (đã loại thông tin tài khoản/token trước khi đưa vào fixture hoặc chia sẻ).
2. So sánh các selector trong bảng với DOM mới; xác định phần tử ổn định nhất (class ngữ nghĩa, `href`, `data-*`, `id`) thay vì dựa vào vị trí con hoặc text trình bày nếu có lựa chọn tốt hơn.
3. Sửa selector/chuẩn hóa dữ liệu tại repository; tránh đưa logic parse HTML vào widget.
4. Với form, kiểm tra lại `action`, input hidden/token, tên trường và endpoint POST. Đừng suy ra rằng form reply, thread và conversation dùng cùng field.
5. Với paging, kiểm tra URL thực tế cho trang đầu/trước/sau/cuối và đánh số trang; một số XenForo thay đổi markup pager giữa cấu hình đơn giản và đầy đủ.
6. Với reaction, kiểm tra HTML khi chưa reaction, đã ưng và đã gạch. Xác nhận id reaction/endpoint và selector đánh dấu reaction của chính tài khoản; danh sách reaction chung không đủ để suy ra ai là người đang đăng nhập.
7. Kiểm tra trường hợp selector không tìm thấy phần tử: repository nên trả danh sách rỗng hoặc lỗi có ngữ cảnh rõ, không tạo model sai âm thầm. Cập nhật bảng DOM trong tài liệu này cùng lúc với thay đổi.

## 6. Lưu ý maintain

- **Giữ ranh giới rõ**: `voz_web_repository.dart` chịu trách nhiệm HTTP/WebView, parse và submit form; model giữ dữ liệu; screen điều phối state; widget chỉ trình bày.
- **Đừng thay WebView GET bằng HTTP client tùy tiện**: luồng hiện tại cần cookie/session của WebView và VOZ có thể trả Cloudflare challenge với request thường. Nếu đổi cơ chế tải, phải xác minh cookie, redirect, challenge và POST cùng một phiên.
- **Cookie/token là nhạy cảm**: không ghi cookie, `_xfToken`, HTML chứa dữ liệu riêng tư hoặc nội dung hội thoại vào log/fixture. Logout cần tiếp tục xóa cookie.
- **Session hiện không có kho trạng thái tài khoản riêng**: `_loggedIn` chỉ là cờ Dart; khi app khởi chạy lại cần kiểm chứng trạng thái qua trang VOZ. Đừng coi cờ này là bằng chứng máy chủ đã xác thực.
- **Gửi form**: thu thập input hidden từ form trước khi POST vì XenForo thường yêu cầu token và các field ẩn. Giữ kiểm tra lỗi form trong `_throwFormError()` và thêm nhận dạng lỗi nếu markup thay đổi.
- **Không giữ HTML dài hạn**: model chỉ nên chứa dữ liệu cần cho UI. Tránh bổ sung lịch sử đọc/cache bền vững nếu không có chính sách giới hạn và dọn dẹp.
- **Tên class CSS thuộc VOZ**: có thể đổi khi nâng cấp theme XenForo; các selector là điểm dễ hỏng nhất. Ưu tiên fallback có kiểm soát, tránh selector quá rộng có thể lấy nhầm dữ liệu.
- **Nội dung post là HTML không tin cậy**: renderer chỉ nên hỗ trợ whitelist các node/class cần thiết. Khi thêm renderer mới, không thực thi script/link hoặc HTML tùy ý.
- **Ghim forum hiện lưu trong state của app**: `_pinned` được khởi tạo trong `main.dart`, chưa có persistence; nếu cần lưu sau khi khởi động lại, hãy thêm storage có giới hạn và migration rõ ràng.
- **VOZ có thể thay đổi chống bot/quyền truy cập**: phân biệt lỗi selector với redirect đăng nhập, HTTP error và Cloudflare challenge; không retry POST một cách mù quáng vì có thể gửi bài/reaction lặp.

## 7. Lệnh phát triển

```sh
flutter pub get
flutter analyze
flutter run
flutter build apk --debug
```

Khi sửa parser DOM, nên kiểm tra thủ công một trang forum, thread có nhiều loại post/rich content, reaction ở từng trạng thái, và ít nhất một trang không đăng nhập cùng một trang đăng nhập. Không dùng fixture chứa session/token thật.

