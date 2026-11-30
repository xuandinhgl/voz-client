import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../data/voz_web_repository.dart';
import '../widgets/forum_widgets.dart';
import '../widgets/reply_dialog.dart';

class ConversationPage extends StatefulWidget {
  const ConversationPage(
      {super.key, required this.repository, required this.item});
  final VozWebRepository repository;
  final VozInboxItem item;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  VozThreadPage? _page;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.repository.fetchConversation(widget.item.url);
      if (mounted) {
        setState(() {
          _page = page;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _reply() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const ReplyDialog(
        title: 'Trả lời tin nhắn',
        hintText: 'Nhập tin nhắn',
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    try {
      await widget.repository.replyToConversation(widget.item.url, text.trim());
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          leading: const BackButton(),
          title: Text(widget.item.title, style: const TextStyle(fontSize: 15))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorPanel(message: _error!, onRetry: _load)
              : Column(children: [
                  Expanded(
                      child: ListView(
                          padding: const EdgeInsets.all(12),
                          children: _page!.posts
                              .map((post) => PostCard(post: post))
                              .toList())),
                  SafeArea(
                      top: false,
                      child: Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: FilledButton.icon(
                                  onPressed: _reply,
                                  icon: const Icon(Icons.reply),
                                  label: const Text('Trả lời')))))
                ]));
}
