import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../config.dart';
import '../esim.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Ekran za čitanje jedne vesti.
class ArticleScreen extends StatefulWidget {
  final Post post;
  const ArticleScreen({super.key, required this.post});

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  late Future<List<Post>> _related;

  Post get post => widget.post;

  @override
  void initState() {
    super.initState();
    _related = post.categoryId == null
        ? Future.value(<Post>[])
        : WordPressApi.instance
            .fetchPosts(
                perPage: 4, categoryId: post.categoryId, exclude: [post.id])
            .catchError((_) => <Post>[]);
  }

  void _share() {
    SharePlus.instance.share(ShareParams(
      text: '${post.title}\n${post.link}',
      subject: post.title,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: const PrvaVestLogo(height: 30),
        actions: [
          BookmarkButton(post: post, size: 24),
          IconButton(
            tooltip: 'Podeli vest',
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: 32 + bottomInset),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryChip(post.category),
                const SizedBox(height: 10),
                Text(post.title,
                    style: AppText.serif(27, FontWeight.w700, AppConfig.ink,
                        height: 1.18)),
                const SizedBox(height: 12),
                Row(children: [
                  if (post.authorAvatar != null) ...[
                    ClipOval(
                        child: NetImage(
                            url: post.authorAvatar, width: 32, height: 32)),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: 'Autor ',
                          style: AppText.sans(
                              12.5, FontWeight.w400, AppConfig.muted)),
                      TextSpan(
                          text: post.author,
                          style: AppText.sans(
                              12.5, FontWeight.w700, AppConfig.ink)),
                      TextSpan(
                          text:
                              '  ·  ${post.dateLabel}  ·  ${post.readingMinutes} min čitanja',
                          style: AppText.sans(
                              12.5, FontWeight.w400, AppConfig.muted)),
                    ])),
                  ),
                ]),
              ],
            ),
          ),
          if (post.imageUrl != null)
            AspectRatio(
              aspectRatio: 16 / 10,
              child: NetImage(url: post.imageUrl),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: HtmlWidget(
              post.content,
              textStyle:
                  AppText.serif(18, FontWeight.w400, AppConfig.ink, height: 1.6),
              // Podnaslovi u tekstu moraju biti manji od glavnog naslova.
              customStylesBuilder: (element) {
                switch (element.localName) {
                  case 'h1':
                  case 'h2':
                    return {
                      'font-size': '21px',
                      'line-height': '1.3',
                      'font-weight': '700',
                      'margin': '10px 0',
                    };
                  case 'h3':
                  case 'h4':
                    return {
                      'font-size': '19px',
                      'line-height': '1.35',
                      'font-weight': '700',
                    };
                  case 'a':
                    return {'color': '#D9560B'};
                  case 'blockquote':
                    return {
                      'border-left': '3px solid #F97316',
                      'padding-left': '12px',
                      'font-style': 'italic',
                    };
                }
                return null;
              },
              onTapUrl: (url) async {
                await openExternal(url);
                return true;
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Podeli vest'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => openExternal(post.link),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Na sajtu'),
                ),
              ),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 28, 16, 0),
            child: EsimBanner(),
          ),
          FutureBuilder<List<Post>>(
            future: _related,
            builder: (context, snap) {
              final list = snap.data ?? const <Post>[];
              if (list.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(title: 'Pročitajte još'),
                    for (final p in list) ...[
                      PostTile(post: p),
                      const Divider(),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
