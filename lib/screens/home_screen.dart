import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../post_list.dart';
import '../widgets.dart';
import 'home_feed.dart';

/// Početni ekran: logo, traka "NAJNOVIJE", kartice rubrika
/// i naslovna strana kao na sajtu.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = WordPressApi.instance;
  List<Category> _cats = [];
  List<Post> _ticker = [];
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<Category> cats = [];
    List<Post> ticker = [];
    try {
      cats = await _api.fetchCategories();
    } catch (_) {}
    try {
      ticker = await _api.fetchPosts(perPage: 10);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _cats = cats;
      _ticker = ticker;
      _ready = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return Scaffold(
        appBar: AppBar(title: const PrvaVestLogo()),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return DefaultTabController(
      key: ValueKey(_cats.length),
      length: _cats.length + 1,
      child: Builder(builder: (context) {
        void openCategory(String slug) {
          final i = _cats.indexWhere((c) => c.slug == slug);
          if (i >= 0) DefaultTabController.of(context).animateTo(i + 1);
        }

        return Scaffold(
          appBar: AppBar(
            title: const PrvaVestLogo(),
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(_ticker.isEmpty ? 46 : 80),
              child: Column(children: [
                NewsTicker(posts: _ticker),
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    const Tab(height: 44, text: 'NAJNOVIJE'),
                    for (final c in _cats)
                      Tab(height: 44, text: c.name.toUpperCase()),
                  ],
                ),
              ]),
            ),
          ),
          body: TabBarView(
            children: [
              HomeFeed(onOpenCategory: openCategory),
              for (final c in _cats)
                PostListView(key: ValueKey(c.id), categoryId: c.id),
            ],
          ),
        );
      }),
    );
  }
}
