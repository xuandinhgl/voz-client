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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor = thread.unread
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant.withOpacity(.78);
    final unreadTileColor = theme.brightness == Brightness.dark
        ? vozBlue.withOpacity(.18)
        : vozBlue.withOpacity(.07);
    return Column(
      children: [
        Container(
          decoration: thread.unread
              ? BoxDecoration(
                  color: unreadTileColor,
                  border: const Border(
                    left: BorderSide(color: vozBlue, width: 3),
                  ),
                )
              : null,
          child: ListTile(
            tileColor: thread.unread ? Colors.transparent : theme.cardColor,
            onTap: onTap,
            leading: CircleAvatar(
                radius: 19,
                backgroundColor: vozBlue.withOpacity(thread.unread ? .25 : .09),
                child: Text(thread.author.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                        color: thread.unread
                            ? vozBlue
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: thread.unread
                            ? FontWeight.bold
                            : FontWeight.normal))),
            title: Text(thread.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: titleColor,
                    fontSize: 14,
                    fontWeight:
                        thread.unread ? FontWeight.w700 : FontWeight.w400)),
            subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                    '${thread.author}  ·  ${thread.time}  ·  ${thread.replies} trả lời',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant
                            .withOpacity(thread.unread ? .9 : .65)))),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (thread.pinned)
                  const Icon(Icons.push_pin_outlined, size: 17, color: vozBlue),
              ],
            ),
          ),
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
}

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onLike,
    this.onDislike,
    this.reacting = false,
  });
  final VozPost post;
  final VoidCallback? onLike;
  final VoidCallback? onDislike;
  final bool reacting;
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
            PostContent(html: post.content),
            if (onLike != null || onDislike != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Ưng',
                    onPressed: reacting ? null : onLike,
                    visualDensity: VisualDensity.compact,
                    icon: reacting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            post.myReactionId == 1
                                ? Icons.thumb_up
                                : Icons.thumb_up_outlined,
                            size: 20,
                            color: post.myReactionId == 1
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                  ),
                  IconButton(
                    tooltip: 'Gạch',
                    onPressed: reacting ? null : onDislike,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      post.myReactionId == 2
                          ? Icons.thumb_down
                          : Icons.thumb_down_outlined,
                      size: 20,
                      color: post.myReactionId == 2
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                  ),
                ],
              ),
            ],
            if (post.reactionSummary.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(.42),
                  border: Border(
                    left: BorderSide(
                        color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      post.reactionGlyphs.join(),
                      style: const TextStyle(fontSize: 18, height: 1),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        post.reactionSummary,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              height: 1.25,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ])));
}
