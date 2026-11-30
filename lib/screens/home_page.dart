import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../widgets/forum_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage(
      {super.key,
      required this.forums,
      required this.pinned,
      required this.isLoading,
      required this.error,
      required this.onRetry,
      required this.onTogglePin,
      required this.onForum,
      required this.onManagePins});
  final List<VozForum> forums;
  final Set<String> pinned;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<VozForum> onTogglePin;
  final ValueChanged<VozForum> onForum;
  final VoidCallback onManagePins;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cloud_off_outlined, size: 42),
                const SizedBox(height: 12),
                Text(error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Thử lại')),
              ])));
    }
    final pinnedForums = forums.where((f) => pinned.contains(f.id)).toList();
    final categories = forums.where((f) => !pinned.contains(f.id)).toList();
    return ListView(padding: const EdgeInsets.only(bottom: 20), children: [
      if (pinnedForums.isNotEmpty) ...[
        SectionHeader(
            title: 'Đã ghim',
            trailing: TextButton.icon(
                onPressed: onManagePins,
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Quản lý'))),
        ...pinnedForums.map((forum) => ForumTile(
            forum: forum,
            pinned: true,
            onTap: () => onForum(forum),
            onPin: () => onTogglePin(forum))),
      ] else
        SectionHeader(
            title: 'Tab của bạn',
            trailing: TextButton.icon(
                onPressed: onManagePins,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Thêm forum'))),
      ..._groups(categories).entries.map((entry) =>
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            GroupBar(entry.key),
            ...entry.value.map((forum) => ForumTile(
                forum: forum,
                pinned: false,
                onTap: () => onForum(forum),
                onPin: () => onTogglePin(forum))),
          ])),
    ]);
  }

  Map<String, List<VozForum>> _groups(List<VozForum> items) {
    final result = <String, List<VozForum>>{};
    for (final forum in items) {
      result.putIfAbsent(forum.group, () => []).add(forum);
    }
    return result;
  }
}
