import 'package:flutter/material.dart';

import '../api.dart';
import '../config.dart';
import '../esim.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Naslovna strana (kartica "Najnovije"), složena kao na sajtu:
/// eSIM blok, glavna vest, vesti, kolumna, Shorts, blokovi rubrika
/// i na kraju najnovije vesti.
class HomeFeed extends StatefulWidget {
  /// Prebacuje na karticu kategorije (za "Prikaži više").
  final void Function(String slug) onOpenCategory;
  const HomeFeed({super.key, required this.onOpenCategory});

  @override
  State<HomeFeed> createState() => _HomeFeedState();
}

class _Section {
  final Category category;
  final List<Post> posts;
  _Section(this.category, this.posts);
}

class _HomeFeedState extends State<HomeFeed>
    with AutomaticKeepAliveClientMixin {
  final _api = WordPressApi.instance;

  bool _loading = true;
  String? _error;
  List<Post> _latest = [];
  Post? _column;
  List<ShortVideo> _shorts = [];
  List<_Section> _sections = [];

  int _morePage = 1;
  bool _moreLoading = false;
  bool _moreDone = false;
  final List<Post> _more = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<T?> _safe<T>(Future<T> f) async {
    try {
      return await f;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = _latest.isEmpty;
      _error = null;
    });
    try {
      final latest = await _api.fetchPosts(perPage: 20);
      final cats = await _safe(_api.categoriesBySlugs(
              [...AppConfig.homeSections, 'kolumna'])) ??
          <Category>[];

      final kolumna = cats.where((c) => c.slug == 'kolumna').toList();
      final sectionCats = cats.where((c) => c.slug != 'kolumna').toList();

      final results = await Future.wait([
        _safe(_api.fetchShorts()),
        if (kolumna.isNotEmpty)
          _safe(_api.fetchPosts(perPage: 1, categoryId: kolumna.first.id))
        else
          Future.value(null),
        for (final c in sectionCats)
          _safe(_api.fetchPosts(perPage: 4, categoryId: c.id)),
      ]);

      if (!mounted) return;
      setState(() {
        _latest = latest;
        _shorts = (results[0] as List<ShortVideo>?) ?? [];
        final col = results[1] as List<Post>?;
        _column = (col != null && col.isNotEmpty) ? col.first : null;
        _sections = [
          for (var i = 0; i < sectionCats.length; i++)
            if ((results[2 + i] as List<Post>?)?.isNotEmpty ?? false)
              _Section(sectionCats[i], results[2 + i] as List<Post>),
        ];
        _more.clear();
        _morePage = 1;
        _moreDone = latest.length < 20;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error =
          'Vesti trenutno ne mogu da se učitaju. Proveri internet vezu.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_moreLoading || _moreDone) return;
    setState(() => _moreLoading = true);
    try {
      final next = await _api.fetchPosts(page: _morePage + 1, perPage: 20);
      if (!mounted) return;
      setState(() {
        _morePage++;
        final ids = {..._latest.map((p) => p.id), ..._more.map((p) => p.id)};
        _more.addAll(next.where((p) => !ids.contains(p.id)));
        _moreDone = next.length < 20;
      });
    } catch (_) {
      // Dugme "Učitaj još" ostaje, čitalac može da pokuša ponovo.
    } finally {
      if (mounted) setState(() => _moreLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _latest.isEmpty) {
      return ErrorRetry(message: _error!, onRetry: _load);
    }

    final lead = _latest.isNotEmpty ? _latest.first : null;
    final top = _latest.skip(1).take(6).toList();
    final rest = [..._latest.skip(7), ..._more];

    const gap = SizedBox(height: 28);
    final children = <Widget>[
      const EsimBanner(),
      const SizedBox(height: 20),
      if (lead != null) LeadPostCard(post: lead),
      const SizedBox(height: 8),
      for (var i = 0; i < top.length; i++) ...[
        const Divider(),
        if (i < 2)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: PostCard(post: top[i]),
          )
        else
          PostTile(post: top[i]),
      ],
      if (_column != null) ...[gap, _ColumnBlock(post: _column!)],
      if (_shorts.isNotEmpty) ...[gap, _ShortsBlock(shorts: _shorts)],
      for (final s in _sections) ...[
        gap,
        SectionHeader(
          title: s.category.name,
          onMore: () => widget.onOpenCategory(s.category.slug),
        ),
        PostCard(post: s.posts.first),
        for (final p in s.posts.skip(1)) ...[const Divider(), PostTile(post: p)],
      ],
      if (rest.isNotEmpty) ...[
        gap,
        const SectionHeader(title: 'Najnovije vesti'),
        for (final p in rest) ...[PostTile(post: p), const Divider()],
      ],
      if (!_moreDone)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: _moreLoading
                ? const CircularProgressIndicator()
                : OutlinedButton(
                    onPressed: _loadMore,
                    child: const Text('Učitaj još vesti'),
                  ),
          ),
        ),
      const SizedBox(height: 24),
    ];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        children: children,
      ),
    );
  }
}

/// Blok "Kolumna": naslov kolumne, slika i ime autora.
class _ColumnBlock extends StatelessWidget {
  final Post post;
  const _ColumnBlock({required this.post});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Kolumna'),
        InkWell(
          onTap: () => openArticle(context, post),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(post.title,
                  style: AppText.serif(20, FontWeight.w700, AppConfig.ink,
                      height: 1.25)),
              const SizedBox(height: 10),
              Row(children: [
                ClipOval(
                  child: NetImage(
                      url: post.authorAvatar ?? post.imageUrl,
                      width: 44,
                      height: 44),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: 'Autor ',
                        style: AppText.sans(
                            12, FontWeight.w400, AppConfig.muted)),
                    TextSpan(
                        text: post.author,
                        style:
                            AppText.sans(12, FontWeight.w700, AppConfig.ink)),
                  ])),
                ),
                BookmarkButton(post: post),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

/// Blok "Shorts": video snimci sa YouTube kanala, listaju se levo-desno.
class _ShortsBlock extends StatelessWidget {
  final List<ShortVideo> shorts;
  const _ShortsBlock({required this.shorts});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Shorts',
          moreLabel: 'Pogledaj sve',
          onMore: () => openExternal(AppConfig.shortsAll),
        ),
        SizedBox(
          height: 250,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: shorts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final s = shorts[i];
              return SizedBox(
                width: 140,
                child: InkWell(
                  onTap: () => openExternal(s.url),
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(fit: StackFit.expand, children: [
                    NetImage(
                        url: s.thumbnail, radius: BorderRadius.circular(10)),
                    // Tamni preliv odozdo da se vidi naslov
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xCC000000)],
                          stops: [0.45, 1],
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: AppConfig.brandColor,
                        child: Icon(Icons.play_arrow,
                            color: Colors.white, size: 18),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: Text(s.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.sans(
                              12, FontWeight.w700, Colors.white,
                              height: 1.25)),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
