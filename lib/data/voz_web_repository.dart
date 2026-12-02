import 'dart:async';
import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:webview_flutter/webview_flutter.dart';

import 'voz_models.dart';

class VozWebException implements Exception {
  const VozWebException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Reads the public XenForo pages and submits the same forms used by voz.vn.
/// Session cookies are held in memory for this app process only.
class VozWebRepository {
  VozWebRepository() {
    webViewController = WebViewController();
    _controllerReady = _configureController();
  }

  static final Uri baseUri = Uri.https('voz.vn');
  late final WebViewController webViewController;
  late final Future<void> _controllerReady;
  Completer<_PageResponse>? _pageCompleter;
  Completer<_PageResponse>? _scriptCompleter;
  bool _loggedIn = false;

  bool get hasSession => _loggedIn;

  void markSessionAuthenticated() => _loggedIn = true;

  Future<void> _configureController() async {
    await webViewController.setJavaScriptMode(JavaScriptMode.unrestricted);
    await webViewController.addJavaScriptChannel(
      'VozBridge',
      onMessageReceived: (message) {
        final completer = _scriptCompleter;
        if (completer == null || completer.isCompleted) return;
        try {
          final payload = jsonDecode(message.message) as Map<String, dynamic>;
          if (payload['error'] != null) {
            completer.completeError(VozWebException('${payload['error']}'));
          } else {
            completer.complete(_PageResponse(
              uri: _uri('${payload['url'] ?? baseUri}'),
              status: payload['status'] as int? ?? 200,
              body: payload['body'] as String? ?? '',
            ));
          }
        } catch (error) {
          completer.completeError(
              VozWebException('Không đọc được phản hồi VOZ: $error'));
        }
      },
    );
    await webViewController.setNavigationDelegate(NavigationDelegate(
      onPageFinished: (_) => _captureLoadedPage(),
      onWebResourceError: (error) {
        final completer = _pageCompleter;
        if (error.isForMainFrame == true &&
            completer != null &&
            !completer.isCompleted) {
          completer.completeError(VozWebException(
              'Không tải được trang VOZ: ${error.description}'));
        }
      },
    ));
  }

  Future<void> _captureLoadedPage() async {
    final completer = _pageCompleter;
    if (completer == null || completer.isCompleted) return;
    try {
      final body = await webViewController
          .runJavaScriptReturningResult('document.documentElement.outerHTML');
      final currentUrl = await webViewController.currentUrl();
      final rawHtml = body.toString();
      final html =
          rawHtml.startsWith('"') ? jsonDecode(rawHtml) as String : rawHtml;
      completer.complete(_PageResponse(
        uri: _uri(currentUrl ?? baseUri.toString()),
        status: 200,
        body: html,
      ));
    } catch (error) {
      completer
          .completeError(VozWebException('Không đọc được HTML từ VOZ: $error'));
    }
  }

  Uri _uri(String path) =>
      path.startsWith('http') ? Uri.parse(path) : baseUri.resolve(path);

  Future<_PageResponse> _request(Uri uri,
      {String method = 'GET', Map<String, String>? fields}) async {
    await _controllerReady;
    if (uri.host != 'voz.vn') {
      throw const VozWebException('Chỉ hỗ trợ tải dữ liệu từ voz.vn.');
    }
    late final _PageResponse response;
    if (method == 'GET') {
      final completer = Completer<_PageResponse>();
      _pageCompleter = completer;
      await webViewController.loadRequest(uri);
      response = await completer.future.timeout(const Duration(seconds: 40));
      _pageCompleter = null;
    } else {
      final completer = Completer<_PageResponse>();
      _scriptCompleter = completer;
      final encodedFields = Uri(queryParameters: fields ?? const {}).query;
      final urlJson = jsonEncode(uri.toString());
      final methodJson = jsonEncode(method);
      final bodyJson = jsonEncode(encodedFields);
      final script = '''
(async () => {
  try {
    const response = await fetch($urlJson, {
      method: $methodJson,
      credentials: 'include',
      headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'},
      body: $bodyJson,
      redirect: 'follow'
    });
    const body = await response.text();
    VozBridge.postMessage(JSON.stringify({status: response.status, url: response.url, body}));
  } catch (error) {
    VozBridge.postMessage(JSON.stringify({error: String(error)}));
  }
})();
''';
      await webViewController.runJavaScript(script);
      response = await completer.future.timeout(const Duration(seconds: 40));
      _scriptCompleter = null;
    }
    final document = _parse(response.body);
    _syncSession(document);
    final title = document.querySelector('title')?.text.toLowerCase() ?? '';
    if (response.status == 403 ||
        title.contains('just a moment') ||
        response.body.contains('cf-challenge') ||
        response.body.contains('challenge-platform')) {
      throw const VozWebException(
          'VOZ/Cloudflare đang yêu cầu xác minh truy cập. Hãy thử lại sau.');
    }
    if (response.status >= 400) {
      throw VozWebException('VOZ trả về lỗi HTTP ${response.status}.');
    }
    return response;
  }

  void _syncSession(Document document) {
    final hasAuthenticatedNavigation = document.querySelector(
            'a[href*="/logout"], .p-navgroup-link--user, a[data-xf-click="menu"][href*="/account/"]') !=
        null;
    if (hasAuthenticatedNavigation) {
      _loggedIn = true;
    } else if (_findLoginForm(document) != null) {
      _loggedIn = false;
    }
  }

  Document _parse(String body) => html_parser.parse(body);

  Future<List<VozForum>> fetchForums() async {
    final page = await _request(baseUri);
    final document = _parse(page.body);
    final forums = <VozForum>[];
    for (final category in document.querySelectorAll('.block--category')) {
      final group =
          _clean(category.querySelector('.block-header')?.text ?? 'Diễn đàn');
      for (final node in category.querySelectorAll('.node--forum')) {
        final link = node.querySelector('.node-title a');
        final href = link?.attributes['href'];
        if (link == null || href == null) continue;
        final uri = _uri(href);
        final id = RegExp(r'\.(\d+)(?:/|$)').firstMatch(uri.path)?.group(1) ??
            RegExp(r'node--id(\d+)').firstMatch(node.className)?.group(1) ??
            uri.path;
        String stat(String label) {
          for (final pair in node.querySelectorAll('.node-statsMeta dl')) {
            if (_clean(pair.querySelector('dt')?.text ?? '') == label) {
              return _clean(pair.querySelector('dd')?.text ?? '');
            }
          }
          return '';
        }

        forums.add(VozForum(
          id: id,
          name: _clean(link.text),
          group: group,
          url: uri,
          threads: stat('Chủ đề'),
          messages: stat('Bài viết'),
        ));
      }
    }
    if (forums.isEmpty) {
      final title =
          _clean(document.querySelector('title')?.text ?? '(không có tiêu đề)');
      final text = _clean(document.body?.text ?? '');
      final excerpt = text.length > 180 ? text.substring(0, 180) : text;
      throw VozWebException(
          'Không tìm thấy danh sách forum trong trang “$title”. $excerpt');
    }
    return forums;
  }

  Future<VozPage<VozThread>> fetchThreads(Uri forumUrl, {Uri? pageUrl}) async {
    final page = await _request(pageUrl ?? forumUrl);
    final document = _parse(page.body);
    final threads = <VozThread>[];
    for (final row in document.querySelectorAll('.structItem--thread')) {
      final titleLink =
          row.querySelector('.structItem-title a[data-tp-primary]') ??
              row.querySelector('.structItem-title a');
      final href = titleLink?.attributes['href'];
      if (titleLink == null || href == null) continue;
      final author = row.querySelector('.structItem-minor .username')?.text ??
          row.attributes['data-author'] ??
          'Thành viên';
      final replyText =
          row.querySelector('.structItem-cell--meta dl dd')?.text ?? '0';
      final time = row.querySelector('.structItem-latestDate')?.text ??
          row.querySelector('.structItem-startDate time')?.text ??
          '';
      threads.add(VozThread(
        title: _clean(titleLink.text),
        author: _clean(author),
        replies: _clean(replyText),
        time: _clean(time),
        url: _uri(href),
        pinned: row.querySelector('.structItem-status--sticky') != null,
        unread: row.classes.contains('is-unread') ||
            (row.attributes['class'] ?? '')
                .split(RegExp(r'\s+'))
                .contains('is-unread') ||
            titleLink.classes.contains('is-unread') ||
            row.querySelector('.structItem-title.is-unread') != null ||
            href.contains('/unread'),
      ));
    }
    final nextHref =
        document.querySelector('.pageNav-jump--next')?.attributes['href'];
    return VozPage(
      items: threads,
      nextPage: nextHref == null ? null : _uri(nextHref),
    );
  }

  Future<VozThreadPage> fetchThread(Uri threadUrl, {Uri? pageUrl}) async {
    final page = await _request(pageUrl ?? threadUrl);
    final document = _parse(page.body);
    final title = _clean(document.querySelector('.p-title-value')?.text ??
        document.querySelector('h1')?.text ??
        'Chủ đề VOZ');
    final posts = <VozPost>[];
    for (final post in document.querySelectorAll('.message--post')) {
      final content = post.querySelector('.bbWrapper')?.innerHtml ?? '';
      final author = post.querySelector('.message-name .username')?.text ??
          post.attributes['data-author'] ??
          'Thành viên';
      final timeElement = post.querySelector('.message-attribution time');
      final postHref = post
              .querySelector('.message-attribution-opposite a[href*="post-"]')
              ?.attributes['href'] ??
          '';
      final postId =
          RegExp(r'(?:js-)?post-(\d+)').firstMatch(post.id)?.group(1) ??
              RegExp(r'(?:js-)?post-(\d+)').firstMatch(postHref)?.group(1);
      final postNumber = RegExp(r'#(\d+)').firstMatch(post.text)?.group(1) ??
          (posts.length + 1).toString();
      final avatar =
          post.querySelector('.message-avatar img')?.attributes['src'];
      final reactionsBar = post.querySelector('.reactionsBar');
      final reactionGlyphs = <String>{};
      for (final reaction
          in reactionsBar?.querySelectorAll('.reaction') ?? const <Element>[]) {
        final reactionImage = reaction.querySelector('img');
        final reactionLabel = _clean(reactionImage?.attributes['alt'] ??
            reactionImage?.attributes['title'] ??
            reaction.attributes['title'] ??
            reaction.querySelector('.reaction-text')?.text ??
            '');
        reactionGlyphs.add(_reactionGlyph(reactionLabel, reaction.className));
      }
      if (reactionGlyphs.isEmpty && reactionsBar != null) {
        reactionGlyphs.add(_reactionGlyph('', ''));
      }
      final reactionSummary = _clean(reactionsBar?.text ?? '')
          .replaceFirst(RegExp(r'^Reactions\s*:\s*', caseSensitive: false), '');
      final myReactionId = _currentReactionId(post);
      posts.add(VozPost(
        author: _clean(author),
        date: _clean(timeElement?.text ?? ''),
        number: '#$postNumber',
        content: content,
        postId: postId,
        myReactionId: myReactionId,
        avatarUrl: avatar == null ? null : _uri(avatar),
        reactionSummary: reactionSummary,
        reactionGlyphs: reactionGlyphs.toList(),
      ));
      // Avoid holding any markup-derived post URL in state; the page URL is enough.
      if (postHref.isNotEmpty) {}
    }
    Uri? pageNavigationUri(String selector) {
      final href = document.querySelector(selector)?.attributes['href'];
      return href == null ? null : _uri(href);
    }

    int? pageNumberFromUrl(Uri uri) {
      final pathPage = RegExp(r'/page-(\d+)').firstMatch(uri.path)?.group(1);
      return int.tryParse(pathPage ?? uri.queryParameters['page'] ?? '');
    }

    final pageLinks = <int, Uri>{};
    for (final link in document.querySelectorAll('.pageNav-page[href]')) {
      final href = link.attributes['href'];
      if (href == null) continue;
      final uri = _uri(href);
      final number = pageNumberFromUrl(uri) ?? int.tryParse(_clean(link.text));
      if (number != null) pageLinks[number] = uri;
    }
    final simplePageText = _clean(
        document.querySelector('.pageNavSimple-el--current')?.text ?? '');
    final simpleNumbers = RegExp(r'\d+')
        .allMatches(simplePageText)
        .map((match) => int.parse(match.group(0)!))
        .toList();
    final currentPage = int.tryParse(_clean(
            document.querySelector('.pageNav-page--current')?.text ?? '')) ??
        (simpleNumbers.isEmpty ? null : simpleNumbers.first) ??
        pageNumberFromUrl(page.uri) ??
        1;
    pageLinks.putIfAbsent(currentPage, () => page.uri);
    final previousPage =
        pageNavigationUri('.pageNav-jump--prev, .pageNavSimple-el--prev');
    final nextPage =
        pageNavigationUri('.pageNav-jump--next, .pageNavSimple-el--next');
    final firstPage =
        pageNavigationUri('.pageNav-jump--first, .pageNavSimple-el--first') ??
            pageLinks[1];
    if (firstPage != null) pageLinks[1] = firstPage;
    final lastPageLink = document.querySelector('.pageNav-page--later[href]');
    final lastPageHref = lastPageLink?.attributes['href'];
    final lastPage = pageNavigationUri(
          '.pageNav-jump--last, .pageNavSimple-el--last',
        ) ??
        (lastPageHref == null ? null : _uri(lastPageHref));
    if (previousPage != null) {
      pageLinks[pageNumberFromUrl(previousPage) ?? currentPage - 1] =
          previousPage;
    }
    if (nextPage != null) {
      pageLinks[pageNumberFromUrl(nextPage) ?? currentPage + 1] = nextPage;
    }
    final lastPageNumber = lastPage == null
        ? null
        : pageNumberFromUrl(lastPage) ??
            int.tryParse(_clean(lastPageLink?.text ?? ''));
    if (lastPageNumber != null && lastPage != null) {
      pageLinks[lastPageNumber] = lastPage;
    }
    final totalPages = [
      currentPage,
      ...pageLinks.keys,
      if (lastPageNumber != null) lastPageNumber,
      if (simpleNumbers.length > 1) simpleNumbers.last,
    ].reduce((a, b) => a > b ? a : b);
    return VozThreadPage(
      title: title,
      posts: posts,
      url: page.uri,
      currentPage: currentPage,
      totalPages: totalPages,
      pageLinks: pageLinks,
      firstPage: firstPage,
      previousPage: previousPage,
      nextPage: nextPage,
      lastPage: lastPage ?? (currentPage == totalPages ? page.uri : null),
    );
  }

  Future<void> logout() async {
    await WebViewCookieManager().clearCookies();
    _loggedIn = false;
  }

  Future<List<VozInboxItem>> fetchInbox() async {
    _requireSession();
    final page = await _request(_uri('/conversations/'));
    final document = _parse(page.body);
    if (_looksLikeLogin(document)) _requireSession();
    final items = <VozInboxItem>[];
    for (final row in document.querySelectorAll('.structItem--conversation')) {
      final titleLink = row.querySelector('.structItem-title a');
      final href = titleLink?.attributes['href'];
      if (titleLink == null || href == null) continue;
      items.add(VozInboxItem(
        title: _clean(titleLink.text),
        otherParticipant: _clean(row.querySelector('.username')?.text ?? ''),
        lastMessage: _clean(
            row.querySelector('.structItem-latestDate')?.parent?.parent?.text ??
                ''),
        url: _uri(href),
        unread: row.classes.contains('is-unread') ||
            row.querySelector('.structItem-status--unread') != null,
      ));
    }
    return items;
  }

  Future<List<VozAlert>> fetchAlerts() async {
    _requireSession();
    final page = await _request(_uri('/account/alerts'));
    final document = _parse(page.body);
    if (_looksLikeLogin(document)) _requireSession();
    final alerts = <VozAlert>[];
    for (final row in document.querySelectorAll('.block-row, .alert')) {
      final link = row.querySelector('a[href]');
      final text = _clean(row.text);
      if (text.isEmpty || link == null) continue;
      final time = _clean(row.querySelector('time')?.text ?? '');
      alerts.add(VozAlert(
        title: _clean(link.text).isEmpty ? text : _clean(link.text),
        body: text,
        time: time,
        url: _uri(link.attributes['href'] ?? '/account/alerts'),
      ));
    }
    return alerts;
  }

  Future<VozThreadPage> fetchConversation(Uri conversationUrl) async {
    _requireSession();
    final page = await _request(conversationUrl);
    final document = _parse(page.body);
    if (_looksLikeLogin(document)) _requireSession();
    final title = _clean(document.querySelector('.p-title-value')?.text ??
        document.querySelector('h1')?.text ??
        'Cuộc trò chuyện');
    final posts = <VozPost>[];
    for (final post in document
        .querySelectorAll('.message--conversationMessage, .message--post')) {
      final content = post.querySelector('.bbWrapper')?.text ?? '';
      final author = post.querySelector('.message-name .username')?.text ??
          post.attributes['data-author'] ??
          'Thành viên';
      final timeElement = post.querySelector('.message-attribution time');
      posts.add(VozPost(
        author: _clean(author),
        date: _clean(timeElement?.text ?? ''),
        number: '#${posts.length + 1}',
        content: _clean(content),
      ));
    }
    final nextHref =
        document.querySelector('.pageNav-jump--next')?.attributes['href'];
    return VozThreadPage(
      title: title,
      posts: posts,
      url: page.uri,
      nextPage: nextHref == null ? null : _uri(nextHref),
    );
  }

  Future<void> replyToConversation(Uri conversationUrl, String message) async {
    _requireSession();
    final page = await _request(conversationUrl);
    final document = _parse(page.body);
    final form = document.querySelector('form[action*="add-reply"]');
    if (form == null) {
      throw const VozWebException('Không tải được form trả lời hộp thư.');
    }
    final action = form.attributes['action'] ??
        conversationUrl.resolve('add-reply').toString();
    final fields = _formFields(form)..['message'] = message;
    final result = _parse(
        (await _request(_uri(action), method: 'POST', fields: fields)).body);
    _throwFormError(result);
  }

  Future<void> sendConversation({
    required String recipient,
    required String title,
    required String message,
  }) async {
    _requireSession();
    final page = await _request(_uri('/conversations/add'));
    final document = _parse(page.body);
    final form = document.querySelector('form[action*="/conversations/add"]');
    if (form == null) {
      throw const VozWebException('Không tải được form nhắn tin mới.');
    }
    final fields = _formFields(form)
      ..['recipients'] = recipient
      ..['title'] = title
      ..['message'] = message;
    final action = form.attributes['action'] ?? '/conversations/add';
    final result = _parse(
        (await _request(_uri(action), method: 'POST', fields: fields)).body);
    _throwFormError(result);
  }

  Future<void> createThread(Uri forumUrl,
      {required String title, required String message}) async {
    _requireSession();
    final formPage = await _request(forumUrl.resolve('post-thread'));
    final document = _parse(formPage.body);
    final form = document.querySelector('form[action*="post-thread"]');
    if (form == null) {
      throw const VozWebException('Không tải được form tạo chủ đề.');
    }
    final action =
        form.attributes['action'] ?? forumUrl.resolve('post-thread').toString();
    final fields = _formFields(form)
      ..['title'] = title
      ..['message'] = message;
    final result = _parse(
        (await _request(_uri(action), method: 'POST', fields: fields)).body);
    _throwFormError(result);
  }

  Future<void> replyToThread(Uri threadUrl, String message) async {
    _requireSession();
    final page = await _request(threadUrl);
    final document = _parse(page.body);
    final form = document.querySelector('form[action*="add-reply"]');
    if (form == null) {
      throw const VozWebException('Không tải được form trả lời.');
    }
    final action =
        form.attributes['action'] ?? threadUrl.resolve('add-reply').toString();
    final fields = _formFields(form)..['message'] = message;
    final result = _parse(
        (await _request(_uri(action), method: 'POST', fields: fields)).body);
    _throwFormError(result);
  }

  Future<void> reactToPost({
    required Uri threadUrl,
    required String postId,
    required int reactionId,
  }) async {
    _requireSession();
    final page = await _request(threadUrl);
    final document = _parse(page.body);
    final post = document.querySelector('#post-$postId');
    if (post == null) {
      throw const VozWebException('Không tìm thấy bài viết để thả reaction.');
    }
    final token =
        document.querySelector('input[name="_xfToken"]')?.attributes['value'] ??
            '';
    if (token.isEmpty) {
      throw const VozWebException(
          'Không lấy được mã bảo mật VOZ. Hãy tải lại chủ đề.');
    }
    final response = await _request(
      _uri('/posts/$postId/react'),
      method: 'POST',
      fields: {
        '_xfToken': token,
        'content_type': 'post',
        'content_id': postId,
        'reaction_id': '$reactionId',
      },
    );
    _throwFormError(_parse(response.body));
  }

  Map<String, String> _formFields(Element form) {
    final fields = <String, String>{};
    for (final input in form.querySelectorAll('input[name]')) {
      final name = input.attributes['name'];
      if (name == null || name.isEmpty) continue;
      final type = (input.attributes['type'] ?? '').toLowerCase();
      if (type == 'submit' || type == 'button' || type == 'file') continue;
      if ((type == 'checkbox' || type == 'radio') &&
          !input.attributes.containsKey('checked')) continue;
      fields[name] = input.attributes['value'] ?? '';
    }
    for (final textarea in form.querySelectorAll('textarea[name]')) {
      final name = textarea.attributes['name'];
      if (name != null) fields[name] = textarea.text;
    }
    for (final select in form.querySelectorAll('select[name]')) {
      final name = select.attributes['name'];
      final value =
          select.querySelector('option[selected]')?.attributes['value'] ??
              select.querySelector('option')?.attributes['value'];
      if (name != null && value != null) fields[name] = value;
    }
    return fields;
  }

  void _throwFormError(Document document) {
    final error =
        document.querySelector('.blockMessage--error, .formRow-explain');
    if (error != null) throw VozWebException(_clean(error.text));
  }

  bool _looksLikeLogin(Document document) => _findLoginForm(document) != null;

  Element? _findLoginForm(Document document) {
    final actionForm = document.querySelector('form[action*="/login/login"]');
    if (actionForm != null) return actionForm;
    for (final form in document.querySelectorAll('form')) {
      final hasLogin =
          form.querySelector('input[name="login"], input[name="username"]') !=
              null;
      final hasPassword = form.querySelector(
              'input[name="password"], input[type="password"]') !=
          null;
      if (hasLogin && hasPassword) return form;
    }
    return null;
  }

  void _requireSession() {
    if (!hasSession) {
      throw const VozWebException('Bạn cần đăng nhập VOZ trước.');
    }
  }

  String _clean(String value) => value.replaceAll(RegExp(r'\s+'), ' ').trim();

  int? _currentReactionId(Element post) {
    final active = post.querySelector('.actionBar-action--reaction.is-active, '
        '.actionBar-action--reaction[aria-pressed="true"], '
        '.actionBar-action--reaction[aria-current="true"]');
    if (active == null) return null;

    final dataReactionId = int.tryParse(active.attributes['data-reaction-id'] ??
        active.attributes['data-reaction'] ??
        '');
    if (dataReactionId == 1 || dataReactionId == 2) return dataReactionId;

    final href = active.attributes['href'];
    if (href != null) {
      final reactionId = int.tryParse(
          Uri.tryParse(href)?.queryParameters['reaction_id'] ?? '');
      if (reactionId == 1 || reactionId == 2) return reactionId;
    }

    final value = _clean('${active.text} ${active.attributes['title'] ?? ''}')
        .toLowerCase();
    if (value.contains('dislike') ||
        value.contains('unlike') ||
        value.contains('gạch')) {
      return 2;
    }
    if (value.contains('like') ||
        value.contains('thích') ||
        value.contains('ưng')) {
      return 1;
    }
    return null;
  }

  String _reactionGlyph(String label, String classes) {
    final value = label.toLowerCase();
    if (value.contains('unlike') ||
        value.contains('dislike') ||
        value.contains('gạch')) {
      return '👎';
    }
    if (value.contains('like') ||
        value.contains('thích') ||
        classes.contains('reaction--1')) {
      return '👍';
    }
    if (classes.contains('reaction--2')) return '👎';
    if (value.contains('love') || value.contains('yêu')) return '❤️';
    if (value.contains('haha') ||
        value.contains('laugh') ||
        value.contains('cười')) {
      return '😂';
    }
    if (value.contains('wow') || value.contains('ngạc nhiên')) return '😮';
    if (value.contains('sad') || value.contains('buồn')) return '😢';
    if (value.contains('angry') || value.contains('giận')) return '😡';
    if (value.contains('party') ||
        value.contains('celebrat') ||
        value.contains('cheer') ||
        value.contains('hooray') ||
        value.contains('confetti')) {
      return '🥳';
    }
    return label.isEmpty ? '👍' : label;
  }
}

class _PageResponse {
  const _PageResponse(
      {required this.uri, required this.status, required this.body});
  final Uri uri;
  final int status;
  final String body;
}
