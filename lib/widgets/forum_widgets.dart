import 'package:flutter/material.dart';

import '../data/voz_models.dart';
import '../theme/voz_theme.dart';
import 'post_content.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 4),
      child: Row(children: [
        Text(title,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const Spacer(),
        if (trailing != null) trailing!
      ]));
}

class GroupBar extends StatelessWidget {
  const GroupBar(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Container(
      color: vozBlue,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Text(title,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600)));
}

class ForumTile extends StatelessWidget {
  const ForumTile(
      {super.key,
      required this.forum,
      required this.pinned,
      required this.onTap,
      required this.onPin});
  final VozForum forum;
  final bool pinned;
  final VoidCallback onTap;
  final VoidCallback onPin;
  @override
  Widget build(BuildContext context) => Material(
      color: Theme.of(context).cardColor,
      child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 9),
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color:
                            Theme.of(context).dividerColor.withOpacity(.35)))),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(forum.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    const SizedBox(height: 3),
                    Text(
                        'Threads ${forum.threads}   Messages ${forum.messages}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(fontSize: 11))
                  ])),
              IconButton(
                  tooltip: pinned ? 'Bỏ ghim' : 'Ghim forum',
                  onPressed: onPin,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(pinned ? Icons.star : Icons.star_border,
                      color: pinned ? vozBlue : Colors.grey))
            ]),
          )));
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại')),
          ])));
}

class ThreadTile extends StatelessWidget {
  const ThreadTile({super.key, required this.thread, required this.onTap});
  final VozThread thread;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(
        children: [
          ListTile(
            tileColor: Theme.of(context).cardColor,
            onTap: onTap,
            leading: CircleAvatar(
                radius: 19,
                backgroundColor: vozBlue.withOpacity(.13),
                child: Text(thread.author.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                        color: vozBlue, fontWeight: FontWeight.bold))),
            title: Text(thread.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                    '${thread.author}  ·  ${thread.time}  ·  ${thread.replies} trả lời',
                    style: Theme.of(context).textTheme.bodySmall)),
            trailing: thread.pinned
                ? const Icon(Icons.push_pin_outlined, size: 17, color: vozBlue)
                : null,
          ),
          Divider(
            height: 1,
            thickness: 0.7,
            indent: 72,
            endIndent: 12,
            color: Theme.of(context).dividerColor.withOpacity(.5),
          ),
        ],
      );
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});
  final VozPost post;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                  radius: 19,
                  backgroundColor: vozBlue.withOpacity(.18),
                  backgroundImage: post.avatarUrl == null
                      ? null
                      : NetworkImage(post.avatarUrl.toString()),
                  child: post.avatarUrl == null
                      ? const Icon(Icons.person, color: vozBlue)
                      : null),
              const SizedBox(width: 9),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(post.author,
                        style: const TextStyle(
                            color: vozBlue, fontWeight: FontWeight.bold)),
                    const Text('Member', style: TextStyle(fontSize: 11))
                  ])),
              Text(post.number, style: Theme.of(context).textTheme.bodySmall)
            ]),
            const SizedBox(height: 12),
            Text(post.date, style: Theme.of(context).textTheme.bodySmall),
            const Divider(),
            PostContent(html: post.content)
          ])));
}
