import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../data/voz_web_repository.dart';
import '../theme/voz_theme.dart';
import '../widgets/forum_widgets.dart';

class ForumPage extends StatefulWidget {
  const ForumPage(
      {super.key,
      required this.forum,
      required this.repository,
      required this.onOpenThread,
      required this.onCompose,
      this.embedded = false});
  final VozForum forum;
  final VozWebRepository repository;
  final ValueChanged<VozThread> onOpenThread;
  final VoidCallback onCompose;
  final bool embedded;
  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  List<VozThread> _threads = [];
  Uri? _nextPage;
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadThreads();
  }

  Future<void> _loadThreads({bool more = false}) async {
    if (more && (_nextPage == null || _loadingMore)) return;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else if (_threads.isEmpty) {
        _loading = true;
      }
      if (!more) {
        _error = null;
      }
    });
    try {
      final page = await widget.repository
          .fetchThreads(widget.forum.url, pageUrl: more ? _nextPage : null);
      if (!mounted) return;
      setState(() {
        _threads = more ? [..._threads, ...page.items] : page.items;
        _nextPage = page.nextPage;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(
                title: Text(widget.forum.name,
                    style: const TextStyle(fontSize: 15)),
                leading: const BackButton()),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorPanel(message: _error!, onRetry: _loadThreads)
                : RefreshIndicator(
                    onRefresh: _loadThreads,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Container(
                            color: Theme.of(context).cardColor,
                            padding: const EdgeInsets.all(14),
                            child: Row(children: [
                              const Icon(Icons.forum_outlined, color: vozBlue),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: Text(
                                      '${widget.forum.threads} chủ đề  ·  ${widget.forum.messages} bài viết',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium)),
                              IconButton(
                                  onPressed: _loadThreads,
                                  icon: const Icon(Icons.refresh, size: 20))
                            ])),
                        const GroupBar('Chủ đề mới'),
                        ..._threads.map((thread) => ThreadTile(
                            thread: thread,
                            onTap: () => widget.onOpenThread(thread))),
                        if (_nextPage != null)
                          Padding(
                              padding: const EdgeInsets.all(16),
                              child: Center(
                                  child: _loadingMore
                                      ? const CircularProgressIndicator()
                                      : OutlinedButton.icon(
                                          onPressed: () =>
                                              _loadThreads(more: true),
                                          icon: const Icon(Icons.expand_more),
                                          label: const Text('Tải thêm')))),
                      ],
                    )),
        floatingActionButton: widget.embedded
            ? null
            : FloatingActionButton(
                onPressed: widget.onCompose,
                backgroundColor: vozBlue,
                foregroundColor: Colors.white,
                child: const Icon(Icons.add)),
      );
}
