class VozForum {
  const VozForum({
    required this.id,
    required this.name,
    required this.group,
    required this.url,
    this.threads = '',
    this.messages = '',
  });

  final String id;
  final String name;
  final String group;
  final Uri url;
  final String threads;
  final String messages;
}

class VozThread {
  const VozThread({
    required this.title,
    required this.author,
    required this.replies,
    required this.time,
    required this.url,
    this.prefix = '',
    this.pinned = false,
    this.unread = false,
  });

  final String title;
  final String author;
  final String replies;
  final String time;
  final Uri url;
  final String prefix;
  final bool pinned;
  final bool unread;
}

class VozPost {
  const VozPost({
    required this.author,
    required this.date,
    required this.number,
    required this.content,
    this.postId,
    this.myReactionId,
    this.avatarUrl,
    this.reactionSummary = '',
    this.reactionGlyphs = const [],
  });

  final String author;
  final String date;
  final String number;
  final String content;
  final String? postId;
  final int? myReactionId;
  final Uri? avatarUrl;
  final String reactionSummary;
  final List<String> reactionGlyphs;
}

class VozThreadPage {
  const VozThreadPage({
    required this.title,
    required this.posts,
    required this.url,
    this.currentPage = 1,
    this.totalPages = 1,
    this.pageLinks = const {},
    this.firstPage,
    this.previousPage,
    this.nextPage,
    this.lastPage,
  });

  final String title;
  final List<VozPost> posts;
  final Uri url;
  final int currentPage;
  final int totalPages;
  final Map<int, Uri> pageLinks;
  final Uri? firstPage;
  final Uri? previousPage;
  final Uri? nextPage;
  final Uri? lastPage;
}

class VozInboxItem {
  const VozInboxItem({
    required this.title,
    required this.otherParticipant,
    required this.lastMessage,
    required this.url,
    this.unread = false,
  });

  final String title;
  final String otherParticipant;
  final String lastMessage;
  final Uri url;
  final bool unread;
}

class VozAlert {
  const VozAlert({
    required this.title,
    required this.body,
    required this.time,
    this.url,
  });

  final String title;
  final String body;
  final String time;
  final Uri? url;
}

class VozPage<T> {
  const VozPage({required this.items, this.nextPage});

  final List<T> items;
  final Uri? nextPage;
}
