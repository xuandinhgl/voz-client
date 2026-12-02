# VOZ Forums for Android

Flutter client prototype that renders the app UI natively and reads VOZ pages
from `voz.vn`. A small, hidden Android WebView loads pages through the normal
Android browser engine (including the site's cookies); the app parses the
returned HTML with the `html` package. This is needed because direct HTTP
requests from the app runtime may receive a Cloudflare challenge.

## Implemented

- Live forum directory, forum statistics, pinned forums, and custom pinned tabs.
- Live thread lists with pagination, plus thread posts and pagination.
- VOZ-hosted login page in an interactive WebView and session detection.
- Thread creation and replies.
- Personal conversations: inbox list, conversation view, new conversation, reply.
- Forum alerts.
- Light, dark, and system theme options.

## Code layout

- `lib/main.dart`: app shell, navigation, and shared app state.
- `lib/screens/`: one file per screen (home, forum, thread, inbox,
  conversation, alerts, login, compose, and settings).
- `lib/widgets/forum_widgets.dart`: reusable forum and thread UI components.
- `lib/data/`: VOZ models and HTML-backed repository.
- `lib/theme/voz_theme.dart`: shared color token.

## Run

```sh
flutter pub get
flutter run
```

Authenticated actions (login, posting, inbox, alerts) depend on the current
VOZ HTML forms and require a VOZ account. They need verification with an account
on a real device; the public forum directory and thread-reading flow were
verified on an Android emulator. HTML scraping can break if VOZ changes its
page structure or anti-bot rules. For a durable release, request official API
access/credentials from VOZ and move these operations behind a supported API.

For architecture, implementation details, DOM selectors, and maintenance notes,
see [docs/technical-overview.md](docs/technical-overview.md).
