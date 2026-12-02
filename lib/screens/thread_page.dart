import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../data/voz_web_repository.dart';
import '../widgets/forum_widgets.dart';
import '../widgets/reply_dialog.dart';

class ThreadPage extends StatefulWidget {
  const ThreadPage(
      {super.key,
      required this.repository,
      required this.thread,
      required this.onLogin});
  final VozWebRepository repository;
  final VozThread thread;
  final VoidCallback onLogin;
  @override
  State<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends State<ThreadPage> {
  List<VozPost> _posts = [];
  Uri? _firstPage;
  Uri? _previousPage;
  Uri? _nextPage;
  Uri? _lastPage;
  Map<int, Uri> _pageLinks = const {};
  int _currentPage = 1;
  int _totalPages = 1;
  String? _error;
  bool _loading = true;
  bool _sending = false;
  String? _reactingPostId;
  Uri? _currentUri;

  bool get _hasPagination =>
      _totalPages > 1 || _previousPage != null || _nextPage != null;

  Widget _pagination() => _ThreadPagination(
        currentPage: _currentPage,
        totalPages: _totalPages,
        pageLinks: _pageLinks,
        firstPage: _firstPage,
        previousPage: _previousPage,
        nextPage: _nextPage,
        lastPage: _lastPage,
        onPageSelected: (uri) => _loadThread(pageUrl: uri),
      );

  @override
  void initState() {
    super.initState();
    _loadThread();
  }

  Future<void> _loadThread({Uri? pageUrl}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.repository
          .fetchThread(widget.thread.url, pageUrl: pageUrl);
      if (!mounted) return;
      setState(() {
        _posts = page.posts;
        _currentUri = page.url;
        _currentPage = page.currentPage;
        _totalPages = page.totalPages;
        _pageLinks = page.pageLinks;
        _firstPage = page.firstPage;
        _previousPage = page.previousPage;
        _nextPage = page.nextPage;
        _lastPage = page.lastPage;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            leading: const BackButton(),
            title: Text(
                widget.thread.prefix.isEmpty ? 'Chủ đề' : widget.thread.prefix,
                style: const TextStyle(fontSize: 14)),
            actions: [
              IconButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(widget.thread.url.toString()))),
                  icon: const Icon(Icons.share_outlined))
            ]),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorPanel(message: _error!, onRetry: _loadThread)
                : Column(children: [
                    Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        color: Theme.of(context).cardColor,
                        child: Text(widget.thread.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15))),
                    Expanded(
                        child: RefreshIndicator(
                            onRefresh: _loadThread,
                            child: ListView(
                                padding: const EdgeInsets.all(12),
                                children: [
                                  ..._posts.map((post) => PostCard(
                                        post: post,
                                        onLike: () => _react(post, 1),
                                        onDislike: () => _react(post, 2),
                                        reacting: post.postId != null &&
                                            _reactingPostId == post.postId,
                                      )),
                                ]))),
                    if (_hasPagination)
                      Container(
                        width: double.infinity,
                        color: Theme.of(context).cardColor,
                        child: _pagination(),
                      ),
                    SafeArea(
                        top: false,
                        child: Container(
                          color: Theme.of(context).cardColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 2),
                          child: SizedBox(
                            height: 40,
                            child: Row(children: [
                              IconButton(
                                  onPressed: _sending ? null : _reply,
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                      width: 40, height: 40),
                                  icon: _sending
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : const Icon(Icons.edit_outlined)),
                              const Spacer(),
                              Text('${widget.thread.replies} trả lời',
                                  style: Theme.of(context).textTheme.bodySmall),
                              const Spacer(),
                              IconButton(
                                  onPressed: () => ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(
                                          content: Text(
                                              widget.thread.url.toString()))),
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                      width: 40, height: 40),
                                  icon: const Icon(Icons.share_outlined))
                            ]),
                          ),
                        )),
                  ]),
      );

  Future<void> _reply() async {
    if (!widget.repository.hasSession) {
      widget.onLogin();
      return;
    }
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const ReplyDialog(
        title: 'Trả lời chủ đề',
        hintText: 'Viết nội dung trả lời…',
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await widget.repository.replyToThread(widget.thread.url, text.trim());
      await _loadThread();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã gửi câu trả lời lên VOZ')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _react(VozPost post, int reactionId) async {
    if (!widget.repository.hasSession) {
      widget.onLogin();
      return;
    }
    final postId = post.postId;
    if (_reactingPostId != null) return;
    if (postId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Không xác định được mã bài viết trên VOZ.')));
      return;
    }
    setState(() => _reactingPostId = postId);
    try {
      await widget.repository.reactToPost(
        threadUrl: _currentUri ?? widget.thread.url,
        postId: postId,
        reactionId: reactionId,
      );
      await _loadThread(pageUrl: _currentUri);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _reactingPostId = null);
    }
  }
}

class _ThreadPagination extends StatelessWidget {
  const _ThreadPagination({
    required this.currentPage,
    required this.totalPages,
    required this.pageLinks,
    required this.firstPage,
    required this.previousPage,
    required this.nextPage,
    required this.lastPage,
    required this.onPageSelected,
  });

  final int currentPage;
  final int totalPages;
  final Map<int, Uri> pageLinks;
  final Uri? firstPage;
  final Uri? previousPage;
  final Uri? nextPage;
  final Uri? lastPage;
  final ValueChanged<Uri> onPageSelected;

  @override
  Widget build(BuildContext context) {
    final pages = pageLinks.keys.toList()..sort();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SizedBox(
        height: 36,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Về trang đầu',
              onPressed: currentPage <= 1 || firstPage == null
                  ? null
                  : () => onPageSelected(firstPage!),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: const Icon(Icons.first_page),
            ),
            IconButton(
              tooltip: 'Trang trước',
              onPressed: previousPage == null
                  ? null
                  : () => onPageSelected(previousPage!),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: const Icon(Icons.chevron_left),
            ),
            DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isDense: true,
                value: currentPage,
                items: [
                  for (final page in pages)
                    DropdownMenuItem<int>(
                      value: page,
                      child: Text('Trang $page'),
                    ),
                ],
                onChanged: (page) {
                  final uri = pageLinks[page];
                  if (uri != null && page != currentPage) onPageSelected(uri);
                },
              ),
            ),
            Text(' / $totalPages'),
            IconButton(
              tooltip: 'Trang tiếp',
              onPressed:
                  nextPage == null ? null : () => onPageSelected(nextPage!),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: 'Đến trang cuối',
              onPressed: currentPage >= totalPages || lastPage == null
                  ? null
                  : () => onPageSelected(lastPage!),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              icon: const Icon(Icons.last_page),
            ),
          ],
        ),
      ),
    );
  }
}
