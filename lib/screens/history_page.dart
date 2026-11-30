import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../widgets/forum_widgets.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage(
      {super.key, required this.threads, required this.onOpenThread});
  final List<VozThread> threads;
  final ValueChanged<VozThread> onOpenThread;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar:
          AppBar(leading: const BackButton(), title: const Text('Lịch sử đọc')),
      body: threads.isEmpty
          ? const Center(child: Text('Chưa có chủ đề đã đọc'))
          : ListView(
              children: threads
                  .map((thread) => ThreadTile(
                      thread: thread, onTap: () => onOpenThread(thread)))
                  .toList()));
}
