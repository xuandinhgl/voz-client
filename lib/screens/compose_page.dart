import 'package:flutter/material.dart';
import '../data/voz_models.dart';

class ComposePage extends StatefulWidget {
  const ComposePage({super.key, required this.forum, required this.onSubmit});
  final VozForum forum;
  final Future<void> Function(String title, String body) onSubmit;
  @override
  State<ComposePage> createState() => _ComposePageState();
}

class _ComposePageState extends State<ComposePage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _sending = false;
  String? _error;
  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          leading: const BackButton(),
          title: const Text('Tạo chủ đề'),
          actions: [
            IconButton(
                onPressed: _sending ? null : _submit,
                icon: const Icon(Icons.send))
          ]),
      body: Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            InputDecorator(
                decoration: const InputDecoration(
                    labelText: 'Forum', border: OutlineInputBorder()),
                child: Text(widget.forum.name)),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 14),
            TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                    labelText: 'Tiêu đề', border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tiêu đề'
                    : null),
            const SizedBox(height: 14),
            TextFormField(
                controller: _body,
                minLines: 10,
                maxLines: 18,
                decoration: const InputDecoration(
                    labelText: 'Nội dung',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập nội dung'
                    : null),
            const SizedBox(height: 12),
            const Text('Bài viết sẽ được gửi trực tiếp lên VOZ.'),
          ])));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_title.text.trim(), _body.text.trim());
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
