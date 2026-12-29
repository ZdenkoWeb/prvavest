import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';

/// Sve što aplikacija traži od sajta prolazi kroz ovu klasu.
/// Koristi ugrađeni WordPress REST API (prvavest.com/wp-json/wp/v2).
class WordPressApi {
  WordPressApi._();
  static final WordPressApi instance = WordPressApi._();

  final http.Client _client = http.Client();

  static const _headers = {
    'Accept': 'application/json',
    'User-Agent': 'PrvaVestApp/2.0 (Android)',
  };

  List<Category>? _allCategories;

  Future<dynamic> _get(String path, Map<String, String> query) async {
    final uri = Uri.parse('${AppConfig.apiBase}/$path')
        .replace(queryParameters: query);
    final res = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 20));

    // WordPress vraća 400 kad tražimo stranu posle poslednje.
    if (res.statusCode == 400 &&
        res.body.contains('rest_post_invalid_page_number')) {
      return <dynamic>[];
    }
    if (res.statusCode != 200) {
      throw ApiException('Sajt je vratio grešku ${res.statusCode}.');
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  /// Sve kategorije sa sajta koje imaju bar jednu vest.
  Future<List<Category>> _loadAllCategories() async {
    if (_allCategories != null) return _allCategories!;
    final data = await _get('categories', {
      'per_page': '100',
      '_fields': 'id,name,slug,count',
    }) as List;
    _allCategories = [
      for (final c in data)
        if (((c as Map<String, dynamic>)['count'] as int? ?? 0) > 0)
          Category.fromJson(c),
    ];
    return _allCategories!;
  }

  /// Kategorije poređane po listi slug-ova (npr. AppConfig.categorySlugs).
  Future<List<Category>> categoriesBySlugs(List<String> slugs) async {
    final all = await _loadAllCategories();
    final bySlug = {for (final c in all) c.slug: c};
    return [
      for (final s in slugs)
        if (bySlug.containsKey(s)) bySlug[s]!,
    ];
  }

  Future<List<Category>> fetchCategories() =>
      categoriesBySlugs(AppConfig.categorySlugs);

  /// Vesti. Bez parametara vraća najnovije; može se filtrirati
  /// po kategoriji, pretraživati po reči ili izostaviti neke vesti.
  Future<List<Post>> fetchPosts({
    int page = 1,
    int? perPage,
    int? categoryId,
    String? search,
    List<int> exclude = const [],
  }) async {
    final query = <String, String>{
      'per_page': '${perPage ?? AppConfig.pageSize}',
      'page': '$page',
      '_embed': 'author,wp:featuredmedia,wp:term',
    };
    if (categoryId != null) query['categories'] = '$categoryId';
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (exclude.isNotEmpty) query['exclude'] = exclude.join(',');

    final data = await _get('posts', query) as List;
    return data
        .map((p) => Post.fromWordPress(p as Map<String, dynamic>))
        .toList();
  }

  /// YouTube Shorts kanala Prva Vest (isti spisak kao na sajtu).
  Future<List<ShortVideo>> fetchShorts() async {
    final res = await _client
        .get(Uri.parse(AppConfig.shortsFeed))
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) return [];
    final xml = utf8.decode(res.bodyBytes);
    final out = <ShortVideo>[];
    for (final m in RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(xml)) {
      final e = m.group(1)!;
      final id = RegExp(r'<yt:videoId>([^<]+)</yt:videoId>').firstMatch(e);
      final title = RegExp(r'<title>([\s\S]*?)</title>').firstMatch(e);
      if (id == null) continue;
      final vid = id.group(1)!.trim();
      out.add(ShortVideo(
        title: decodeHtml(title?.group(1) ?? ''),
        url: 'https://www.youtube.com/shorts/$vid',
        thumbnail: 'https://i.ytimg.com/vi/$vid/hqdefault.jpg',
      ));
    }
    return out;
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}
