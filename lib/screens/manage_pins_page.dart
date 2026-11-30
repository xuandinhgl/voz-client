import 'package:flutter/material.dart';
import '../data/voz_models.dart';

class ManagePinsPage extends StatefulWidget {
  const ManagePinsPage(
      {super.key,
      required this.forums,
      required this.pinned,
      required this.onToggle});
  final List<VozForum> forums;
  final Set<String> pinned;
  final ValueChanged<VozForum> onToggle;
  @override
  State<ManagePinsPage> createState() => _ManagePinsPageState();
}

class _ManagePinsPageState extends State<ManagePinsPage> {
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Ghim forum')),
      body: ListView(children: [
        const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
                'Điểm báo và Trò chuyện linh tinh là tab cố định. Chọn thêm forum để ghim vào trang chủ.')),
        ...widget.forums.map((forum) {
          final fixed = forum.name.toLowerCase().contains('điểm báo') ||
              forum.name.toLowerCase().contains('chuyện trò linh tinh');
          return CheckboxListTile(
              value: widget.pinned.contains(forum.id),
              title: Text(forum.name),
              subtitle: Text(fixed ? '${forum.group} · cố định' : forum.group),
              onChanged: fixed
                  ? null
                  : (_) {
                      widget.onToggle(forum);
                      setState(() {});
                    });
        })
      ]));
}
