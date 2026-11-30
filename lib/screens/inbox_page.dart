import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../data/voz_web_repository.dart';
import 'conversation_page.dart';
import 'new_conversation_page.dart';
import '../theme/voz_theme.dart';
import '../widgets/forum_widgets.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key, required this.repository});
  final VozWebRepository repository;
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  List<VozInboxItem> _items = [];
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
      final items = await widget.repository.fetchInbox();
      if (!mounted) return;
      setState(() {
        _items = items;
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
      appBar: AppBar(leading: const BackButton(), title: const Text('Hộp thư')),
      floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final sent = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                    builder: (_) =>
                        NewConversationPage(repository: widget.repository)));
            if (sent == true) _load();
          },
          backgroundColor: vozBlue,
          foregroundColor: Colors.white,
          child: const Icon(Icons.mail_outline)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorPanel(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const Center(child: Text('Chưa có cuộc trò chuyện'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                          itemCount: _items.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            return ListTile(
                                leading: CircleAvatar(
                                    backgroundColor: vozBlue.withOpacity(.12),
                                    child: const Icon(Icons.mail_outline,
                                        color: vozBlue)),
                                title: Text(item.title,
                                    style: TextStyle(
                                        fontWeight: item.unread
                                            ? FontWeight.bold
                                            : FontWeight.normal)),
                                subtitle: Text(
                                    '${item.otherParticipant}  ·  ${item.lastMessage}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => ConversationPage(
                                            repository: widget.repository,
                                            item: item))));
                          })));
}
