import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'models.dart';
import 'saved_store.dart';
import 'screens/article_screen.dart';
import 'theme.dart';

/// Logo Prve Vesti sa sajta. Ako ne može da se učita,
/// prikazuje se natpis.
class PrvaVestLogo extends StatelessWidget {
  final double height;
  const PrvaVestLogo({super.key, this.height = 34});

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: AppConfig.logoUrl,
      height: height,
      fit: BoxFit.contain,
      placeholder: (_, __) => SizedBox(height: height),
      errorWidget: (_, __, ___) => Text('PRVA VEST',
          style: AppText.sans(height * 0.5, FontWeight.w800, AppConfig.ink)),
    );
  }
}

/// Slika sa interneta koja se pamti u telefonu (brže drugi put).
class NetImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BorderRadius radius;

  const NetImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.radius = BorderRadius.zero,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: const Color(0xFFEDEDF0),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Color(0xFFA0A0AA)),
    );
    if (url == null || url!.isEmpty) {
      return ClipRRect(borderRadius: radius, child: placeholder);
    }
    return ClipRRect(
      borderRadius: radius,
      child: CachedNetworkImage(
        imageUrl: url!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      ),
    );
  }
}

/// Oznaka kategorije u okviru, kao na sajtu (npr. [Politika]).
class CategoryChip extends StatelessWidget {
  final String text;
  const CategoryChip(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: AppConfig.brandColor, width: 1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(text,
          style: AppText.sans(11, FontWeight.w600, AppConfig.brandTextColor)),
    );
  }
}

/// Dugme za čuvanje vesti (oznaka u obliku zastavice).
class BookmarkButton extends StatelessWidget {
  final Post post;
  final double size;
  const BookmarkButton({super.key, required this.post, this.size = 20});

  @override
  Widget build(BuildContext context) {
    final store = SavedStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final saved = store.isSaved(post.id);
        return IconButton(
          tooltip: saved ? 'Ukloni iz sačuvanih' : 'Sačuvaj vest',
          visualDensity: VisualDensity.compact,
          iconSize: size,
          icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border,
              color: saved ? AppConfig.brandColor : AppConfig.ink),
          onPressed: () {
            store.toggle(post);
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                content: Text(saved
                    ? 'Vest je uklonjena iz sačuvanih.'
                    : 'Vest je sačuvana.'),
                duration: const Duration(seconds: 2),
              ));
          },
        );
      },
    );
  }
}

/// Red ispod naslova: "Autor Ime · [Kategorija] · vreme" i zastavica.
class MetaLine extends StatelessWidget {
  final Post post;
  final bool showCategory;
  const MetaLine({super.key, required this.post, this.showCategory = true});

  @override
  Widget build(BuildContext context) {
    final small = AppText.sans(11.5, FontWeight.w400, AppConfig.muted);
    final name = AppText.sans(11.5, FontWeight.w700, AppConfig.ink);
    return Row(
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              if (post.author.isNotEmpty)
                Text.rich(TextSpan(children: [
                  TextSpan(text: 'Autor ', style: small),
                  TextSpan(text: post.author, style: name),
                ])),
              if (showCategory) CategoryChip(post.category),
              Text(post.dateLabel, style: small),
            ],
          ),
        ),
        BookmarkButton(post: post),
      ],
    );
  }
}

void openArticle(BuildContext context, Post post) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ArticleScreen(post: post)),
  );
}

Future<void> openExternal(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// Glavna vest: velika slika, ispod krupan naslov.
class LeadPostCard extends StatelessWidget {
  final Post post;
  const LeadPostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openArticle(context, post),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(fit: StackFit.expand, children: [
              NetImage(url: post.imageUrl, radius: BorderRadius.circular(6)),
              if (post.category.isNotEmpty)
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Text(post.category.toUpperCase(),
                      style: AppText.sans(11, FontWeight.w800, Colors.white)
                          .copyWith(
                        letterSpacing: 0.6,
                        shadows: const [
                          Shadow(blurRadius: 6, color: Colors.black54)
                        ],
                      )),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Text(post.title,
              style: AppText.serif(25, FontWeight.w700, AppConfig.ink,
                  height: 1.18)),
          const SizedBox(height: 6),
          MetaLine(post: post, showCategory: false),
        ],
      ),
    );
  }
}

/// Srednja kartica: slika preko cele širine, ispod naslov.
class PostCard extends StatelessWidget {
  final Post post;
  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openArticle(context, post),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: NetImage(
                url: post.imageUrl, radius: BorderRadius.circular(6)),
          ),
          const SizedBox(height: 6),
          MetaLine(post: post),
          Text(post.title,
              style: AppText.serif(18, FontWeight.w700, AppConfig.ink,
                  height: 1.25)),
        ],
      ),
    );
  }
}

/// Mala kartica: slika levo, naslov desno.
class PostTile extends StatelessWidget {
  final Post post;
  const PostTile({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openArticle(context, post),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NetImage(
              url: post.imageUrl,
              width: 112,
              height: 80,
              radius: BorderRadius.circular(6),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.serif(16, FontWeight.w700, AppConfig.ink,
                        height: 1.25),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      CategoryChip(post.category),
                      Text(post.dateLabel,
                          style: AppText.sans(
                              11.5, FontWeight.w400, AppConfig.muted)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Naslov bloka: narandžasta tačka, naziv i "Prikaži više".
class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;
  final String moreLabel;
  const SectionHeader(
      {super.key,
      required this.title,
      this.onMore,
      this.moreLabel = 'Prikaži više'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppConfig.ink, width: 1)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
                color: AppConfig.brandColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: AppText.sans(18, FontWeight.w700, AppConfig.ink)),
          ),
          if (onMore != null)
            TextButton(
              onPressed: onMore,
              style: TextButton.styleFrom(
                  foregroundColor: AppConfig.ink,
                  visualDensity: VisualDensity.compact),
              child: Text('+ $moreLabel',
                  style: AppText.sans(12.5, FontWeight.w600, AppConfig.ink)),
            ),
        ],
      ),
    );
  }
}

/// Narandžasta traka "NAJNOVIJE:" sa naslovima koji se pomeraju.
class NewsTicker extends StatefulWidget {
  final List<Post> posts;
  const NewsTicker({super.key, required this.posts});

  @override
  State<NewsTicker> createState() => _NewsTickerState();
}

class _NewsTickerState extends State<NewsTicker> {
  final _scroll = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      final next = _scroll.offset + 1.2;
      _scroll.jumpTo(next >= max ? 0 : next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.posts.isEmpty) return const SizedBox.shrink();
    final items = [...widget.posts, ...widget.posts, ...widget.posts];
    return Container(
      height: 34,
      color: AppConfig.brandColor,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            color: AppConfig.brandColor,
            child: Text('NAJNOVIJE:',
                style: AppText.sans(12, FontWeight.w800, Colors.white)),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final p = items[i];
                return InkWell(
                  onTap: () => openArticle(context, p),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 18),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(p.dateLabel,
                            style: AppText.sans(
                                10.5, FontWeight.w600, Colors.white)),
                      ),
                      const SizedBox(width: 6),
                      Text(p.title,
                          style: AppText.sans(
                              12.5, FontWeight.w700, Colors.white)),
                    ]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Poruka o grešci sa dugmetom "Pokušaj ponovo".
class ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 40, color: AppConfig.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: onRetry, child: const Text('Pokušaj ponovo')),
          ],
        ),
      ),
    );
  }
}
