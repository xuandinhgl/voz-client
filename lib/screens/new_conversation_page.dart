import 'package:flutter/material.dart';
import '../data/voz_web_repository.dart';

class NewConversationPage extends StatefulWidget {
  const NewConversationPage({super.key, required this.repository});
  final VozWebRepository repository;
  @override
  State<NewConversationPage> createState() => _NewConversationPageState();
}

class _NewConversationPageState extends State<NewConversationPage> {
  final _formKey = GlobalKey<FormState>();
  final _recipient = TextEditingController();
  final _title = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;
  @override
  void dispose() {
    _recipient.dispose();
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await widget.repository.sendConversation(
          recipient: _recipient.text.trim(),
          title: _title.text.trim(),
          message: _message.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          leading: const BackButton(),
          title: const Text('Tin nhắn mới'),
          actions: [
            IconButton(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send))
          ]),
      body: Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(
                controller: _recipient,
                decoration: const InputDecoration(
                    labelText: 'Người nhận (username)',
                    border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tên người nhận'
                    : null),
            const SizedBox(height: 12),
            TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                    labelText: 'Tiêu đề', border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tiêu đề'
                    : null),
            const SizedBox(height: 12),
            TextFormField(
                controller: _message,
                minLines: 7,
                maxLines: 14,
                decoration: const InputDecoration(
                    labelText: 'Tin nhắn',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập nội dung'
                    : null),
          ])));
}
