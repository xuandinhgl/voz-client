import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

class PostContent extends StatelessWidget {
  const PostContent({super.key, required this.html});

  final String html;

  @override
  Widget build(BuildContext context) {
    final parts = <_ContentPart>[];
    final fragment = html_parser.parseFragment(html);
    for (final node in fragment.nodes) {
      _collect(node, parts);
    }
    if (parts.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final spans = <InlineSpan>[];
        for (final part in parts) {
          if (part is _TextPart) {
            spans.add(TextSpan(text: part.text));
          } else if (part is _ImagePart) {
            if (!part.isInline) spans.add(const TextSpan(text: '\n'));
            spans.add(WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: part.isInline
                  ? SizedBox(
                      width: part.inlineWidth,
                      height: part.inlineHeight,
                      child: _networkImage(context, part, constraints.maxWidth),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth, maxHeight: 520),
                        child:
                            _networkImage(context, part, constraints.maxWidth),
                      ),
                    ),
            ));
            if (!part.isInline) spans.add(const TextSpan(text: '\n'));
          } else if (part is _UnfurlPart) {
            spans.add(const TextSpan(text: '\n'));
            spans.add(WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _UnfurlPreviewCard(
                unfurl: part,
                width: constraints.maxWidth,
              ),
            ));
            spans.add(const TextSpan(text: '\n'));
          } else if (part is _QuotePart) {
            spans.add(const TextSpan(text: '\n'));
            spans.add(WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _QuoteCard(quote: part, width: constraints.maxWidth),
            ));
            spans.add(const TextSpan(text: '\n'));
          }
        }
        return SelectableText.rich(
          TextSpan(children: spans),
          style: const TextStyle(height: 1.5),
        );
      },
    );
  }

  Widget _networkImage(BuildContext context, _ImagePart part, double maxWidth) {
    return Image.network(
      part.url,
      width: part.inlineWidth ?? maxWidth,
      height: part.inlineHeight,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : SizedBox(
              width: part.inlineWidth ?? maxWidth,
              height: part.inlineHeight ?? 100,
              child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
            ),
      errorBuilder: (context, error, stackTrace) => part.isInline
          ? const SizedBox.shrink()
          : Container(
              height: 72,
              alignment: Alignment.center,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Text('Không tải được hình ảnh từ VOZ'),
            ),
    );
  }

  void _collect(dom.Node node, List<_ContentPart> parts) {
    if (node is dom.Text) {
      final text = node.data;
      if (RegExp(r'<(?:img|blockquote|div)\b', caseSensitive: false)
          .hasMatch(text)) {
        final decoded = html_parser.parseFragment(text);
        if (decoded.nodes.any(_containsRichBlock)) {
          for (final child in decoded.nodes) {
            _collect(child, parts);
          }
          return;
        }
      }
      _appendText(parts, text);
      return;
    }

    if (node is! dom.Element) return;
    if (node.classes.contains('reaction') ||
        node.classes.any((name) => name.startsWith('reaction--'))) {
      final image = node.querySelector('img');
      final label = _clean(image?.attributes['alt'] ??
          image?.attributes['title'] ??
          node.attributes['title'] ??
          node.querySelector('.reaction-text')?.text ??
          '');
      final imageSource =
          image?.attributes['data-src'] ?? image?.attributes['src'] ?? '';
      if (imageSource.isNotEmpty && !imageSource.startsWith('data:image/')) {
        final resolved = _resolveUrl(imageSource);
        parts.add(_ImagePart(
          resolved.toString(),
          inlineWidth: 24,
          inlineHeight: 24,
        ));
      } else {
        _appendText(parts, _reactionEmoji(label));
      }
      return;
    }

    if (node.localName == 'blockquote' &&
        node.classes.contains('bbCodeBlock--quote')) {
      final title = node.querySelector('.bbCodeBlock-title')?.text ?? '';
      final author = _clean(node.attributes['data-quote'] ??
          title.replaceFirst(
              RegExp(r'\s+said:?\s*$', caseSensitive: false), ''));
      final content = node.querySelector('.bbCodeBlock-expandContent') ??
          node.querySelector('.bbCodeBlock-content');
      if (content != null) {
        parts.add(_QuotePart(
          author: author.isEmpty ? 'Trích dẫn' : author,
          html: content.innerHtml,
          expandable: node.classes.contains('bbCodeBlock--expandable') ||
              node.querySelector('.bbCodeBlock-expandLink') != null,
        ));
        return;
      }
    }

    if (node.classes.contains('bbCodeBlock--unfurl') ||
        node.attributes['data-unfurl'] == 'true') {
      final imageElement = node.querySelector('.bbCodeBlockUnfurl-image');
      final iconElement = node.querySelector('.bbCodeBlockUnfurl-icon');
      parts.add(_UnfurlPart(
        title: _clean(node.querySelector('.js-unfurl-title')?.text ??
            node.querySelector('.contentRow-header')?.text ??
            ''),
        description: _clean(node.querySelector('.js-unfurl-desc')?.text ??
            node.querySelector('.contentRow-snippet')?.text ??
            ''),
        host: _clean(node.attributes['data-host'] ??
            node.querySelector('.contentRow-minor')?.text ??
            ''),
        url: _resolveUrl(node.attributes['data-url'] ??
            node.querySelector('.js-unfurl-title a')?.attributes['href'] ??
            ''),
        imageUrl: _resolveOptionalUrl(imageElement?.attributes['src'] ??
            imageElement?.attributes['data-src']),
        iconUrl: _resolveOptionalUrl(iconElement?.attributes['src']),
      ));
      return;
    }

    if (node.localName == 'img') {
      final candidates = [
        node.attributes['data-src'],
        node.attributes['data-original'],
        node.attributes['src'],
      ];
      String? source;
      for (final candidate in candidates) {
        if (candidate != null &&
            candidate.isNotEmpty &&
            !candidate.startsWith('data:image/')) {
          source = candidate;
          break;
        }
      }
      if (source != null && source.isNotEmpty) {
        final resolved = _resolveUrl(source);
        final isSmilie = node.classes.contains('smilie') ||
            node.attributes['data-shortname'] != null ||
            resolved.path.contains('/smilies/');
        final declaredWidth = double.tryParse(node.attributes['width'] ?? '');
        final declaredHeight = double.tryParse(node.attributes['height'] ?? '');
        final smallBbImage = node.classes.contains('bbImage') &&
            declaredWidth != null &&
            declaredHeight != null &&
            declaredWidth <= 80 &&
            declaredHeight <= 80;
        parts.add(_ImagePart(
          resolved.toString(),
          isSmilie: isSmilie,
          inlineWidth: isSmilie ? 24 : (smallBbImage ? declaredWidth : null),
          inlineHeight: isSmilie ? 24 : (smallBbImage ? declaredHeight : null),
        ));
      }
      return;
    }

    if (node.localName == 'br') {
      _appendText(parts, '\n');
      return;
    }

    const blockTags = {
      'blockquote',
      'div',
      'li',
      'p',
      'pre',
    };
    final isBlock = blockTags.contains(node.localName);
    if (isBlock) _appendText(parts, '\n');
    for (final child in node.nodes) {
      _collect(child, parts);
    }
    if (isBlock) _appendText(parts, '\n');
  }

  bool _containsRichBlock(dom.Node node) {
    if (node is dom.Element &&
        (node.localName == 'img' ||
            (node.localName == 'blockquote' &&
                node.classes.contains('bbCodeBlock--quote')) ||
            node.classes.contains('bbCodeBlock--unfurl'))) {
      return true;
    }
    return node.nodes.any(_containsRichBlock);
  }

  Uri _resolveUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri == null || !uri.hasScheme
        ? Uri.https('voz.vn').resolve(value)
        : uri;
  }

  Uri? _resolveOptionalUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return _resolveUrl(value);
  }

  String _clean(String value) => value.replaceAll(RegExp(r'\s+'), ' ').trim();

  String _reactionEmoji(String label) {
    final normalized = label.toLowerCase();
    if (normalized.contains('dislike') || normalized.contains('gạch')) {
      return '👎';
    }
    if (normalized.contains('like') || normalized.contains('thích')) {
      return '👍';
    }
    if (normalized.contains('love') || normalized.contains('yêu')) return '❤️';
    if (normalized.contains('haha') || normalized.contains('cười')) return '😂';
    if (normalized.contains('wow') || normalized.contains('ngạc nhiên')) {
      return '😮';
    }
    if (normalized.contains('sad') || normalized.contains('buồn')) return '😢';
    if (normalized.contains('angry') || normalized.contains('giận')) {
      return '😡';
    }
    if (normalized.contains('party') || normalized.contains('celebration')) {
      return '🥳';
    }
    return label.isEmpty ? '👍' : label;
  }

  void _appendText(List<_ContentPart> parts, String text) {
    if (text.isEmpty) return;
    if (parts.isNotEmpty && parts.last is _TextPart) {
      final last = parts.removeLast() as _TextPart;
      parts.add(_TextPart('${last.text}$text'));
    } else {
      parts.add(_TextPart(text));
    }
  }
}

sealed class _ContentPart {}

class _TextPart extends _ContentPart {
  _TextPart(this.text);
  final String text;
}

class _ImagePart extends _ContentPart {
  _ImagePart(
    this.url, {
    this.isSmilie = false,
    this.inlineWidth,
    this.inlineHeight,
  });
  final String url;
  final bool isSmilie;
  final double? inlineWidth;
  final double? inlineHeight;
  bool get isInline => inlineWidth != null || isSmilie;
}

class _UnfurlPart extends _ContentPart {
  _UnfurlPart({
    required this.title,
    required this.description,
    required this.host,
    required this.url,
    required this.imageUrl,
    required this.iconUrl,
  });

  final String title;
  final String description;
  final String host;
  final Uri url;
  final Uri? imageUrl;
  final Uri? iconUrl;
}

class _QuotePart extends _ContentPart {
  _QuotePart({
    required this.author,
    required this.html,
    required this.expandable,
  });

  final String author;
  final String html;
  final bool expandable;
}

class _QuoteCard extends StatefulWidget {
  const _QuoteCard({required this.quote, required this.width});

  final _QuotePart quote;
  final double width;

  @override
  State<_QuoteCard> createState() => _QuoteCardState();
}

class _QuoteCardState extends State<_QuoteCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const quoteColor = Color(0xFFF28A45);
    return Container(
      width: widget.width,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(.55),
        border: const Border(left: BorderSide(color: quoteColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${widget.quote.author} said:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: quoteColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.arrow_circle_up_outlined,
                  size: 20, color: quoteColor),
            ],
          ),
          const SizedBox(height: 6),
          if (_expanded)
            PostContent(html: widget.quote.html)
          else
            Text(
              (html_parser.parseFragment(widget.quote.html).text ?? '').trim(),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(height: 1.5),
            ),
          if (widget.quote.expandable)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32)),
                child:
                    Text(_expanded ? 'Thu gọn trích dẫn' : 'Mở rộng trích dẫn'),
              ),
            ),
        ],
      ),
    );
  }
}

class _UnfurlPreviewCard extends StatelessWidget {
  const _UnfurlPreviewCard({required this.unfurl, required this.width});

  final _UnfurlPart unfurl;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(.32),
        border: Border(
          left: BorderSide(color: theme.colorScheme.primary, width: 2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (unfurl.imageUrl != null) ...[
            SizedBox(
              width: 72,
              height: 52,
              child: Image.network(
                unfurl.imageUrl.toString(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unfurl.title.isEmpty ? unfurl.url.host : unfurl.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (unfurl.description.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    unfurl.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (unfurl.iconUrl != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Image.network(
                          unfurl.iconUrl.toString(),
                          width: 14,
                          height: 14,
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        unfurl.host.isEmpty ? unfurl.url.host : unfurl.host,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
