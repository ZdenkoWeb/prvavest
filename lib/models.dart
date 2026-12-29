/// Podaci o jednoj vesti i jednoj kategoriji, onako kako ih
/// aplikacija koristi. Sve se pravi iz odgovora WordPress API-ja.

class Category {
  final int id;
  final String name;
  final String slug;

  const Category({required this.id, required this.name, required this.slug});

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'] as int,
        name: decodeHtml(json['name']?.toString() ?? ''),
        slug: json['slug']?.toString() ?? '',
      );
}

class Post {
  final int id;
  final String title;
  final String excerpt;
  final String content; // HTML tekst članka
  final String link; // adresa vesti na sajtu
  final DateTime date;
  final String author;
  final String? authorAvatar;
  final String category;
  final int? categoryId;
  final String? imageUrl;

  const Post({
    required this.id,
    required this.title,
    required this.excerpt,
    required this.content,
    required this.link,
    required this.date,
    required this.author,
    required this.category,
    this.authorAvatar,
    this.categoryId,
    this.imageUrl,
  });

  /// Pravi vest iz odgovora WordPress API-ja (sa ?_embed).
  factory Post.fromWordPress(Map<String, dynamic> json) {
    final embedded = json['_embedded'] as Map<String, dynamic>? ?? {};

    // Autor i njegova slika
    var author = '';
    String? avatar;
    final authors = embedded['author'];
    if (authors is List && authors.isNotEmpty && authors.first is Map) {
      final a = authors.first as Map;
      author = decodeHtml(a['name']?.toString() ?? '');
      final urls = a['avatar_urls'];
      if (urls is Map) {
        avatar = (urls['96'] ?? urls['48'] ?? urls['24'])?.toString();
      }
    }

    // Glavna slika (srednja veličina da se brže učitava)
    String? image;
    final media = embedded['wp:featuredmedia'];
    if (media is List && media.isNotEmpty && media.first is Map) {
      final m = media.first as Map;
      final details = m['media_details'];
      final sizes = details is Map ? details['sizes'] : null;
      if (sizes is Map) {
        for (final size in ['medium_large', 'large', 'full']) {
          final s = sizes[size];
          if (s is Map && s['source_url'] != null) {
            image = s['source_url'].toString();
            break;
          }
        }
      }
      image ??= m['source_url']?.toString();
    }

    // Prva kategorija
    var category = '';
    int? categoryId;
    final terms = embedded['wp:term'];
    if (terms is List && terms.isNotEmpty && terms.first is List) {
      final cats = terms.first as List;
      if (cats.isNotEmpty && cats.first is Map) {
        final c = cats.first as Map;
        category = decodeHtml(c['name']?.toString() ?? '');
        categoryId = c['id'] is int ? c['id'] as int : null;
      }
    }
    if (categoryId == null) {
      final ids = json['categories'];
      if (ids is List && ids.isNotEmpty && ids.first is int) {
        categoryId = ids.first as int;
      }
    }

    return Post(
      id: json['id'] as int,
      title: decodeHtml(_rendered(json['title'])),
      excerpt: decodeHtml(stripTags(_rendered(json['excerpt']))),
      content: _rendered(json['content']),
      link: json['link']?.toString() ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      author: author,
      authorAvatar: avatar,
      category: category,
      categoryId: categoryId,
      imageUrl: image,
    );
  }

  /// Za čuvanje vesti u telefonu (Sačuvano).
  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'excerpt': excerpt,
        'content': content,
        'link': link,
        'date': date.toIso8601String(),
        'author': author,
        'authorAvatar': authorAvatar,
        'category': category,
        'categoryId': categoryId,
        'imageUrl': imageUrl,
      };

  factory Post.fromMap(Map<String, dynamic> m) => Post(
        id: m['id'] as int,
        title: m['title']?.toString() ?? '',
        excerpt: m['excerpt']?.toString() ?? '',
        content: m['content']?.toString() ?? '',
        link: m['link']?.toString() ?? '',
        date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
        author: m['author']?.toString() ?? '',
        authorAvatar: m['authorAvatar']?.toString(),
        category: m['category']?.toString() ?? '',
        categoryId: m['categoryId'] is int ? m['categoryId'] as int : null,
        imageUrl: m['imageUrl']?.toString(),
      );

  /// Datum na srpskom, npr. "pre 3 h" ili "21. oktobar 2026."
  String get dateLabel => formatDate(date);

  /// Procena vremena čitanja (oko 200 reči u minuti).
  int get readingMinutes {
    final words = stripTags(content).split(' ').where((w) => w.isNotEmpty);
    final m = (words.length / 200).ceil();
    return m < 1 ? 1 : m;
  }
}

/// Jedan YouTube Short (sa kanala Prva Vest).
class ShortVideo {
  final String title;
  final String url;
  final String thumbnail;
  const ShortVideo(
      {required this.title, required this.url, required this.thumbnail});
}

String _rendered(dynamic field) {
  if (field is Map && field['rendered'] != null) {
    return field['rendered'].toString();
  }
  return field?.toString() ?? '';
}

/// Uklanja HTML oznake iz teksta.
String stripTags(String html) => html
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Pretvara HTML oznake za znakove (npr. &#8220; ili &amp;) u prave znakove.
String decodeHtml(String text) {
  var out = text.replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
    final code = int.tryParse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16);
    return code == null ? m[0]! : String.fromCharCode(code);
  });
  const named = {
    '&quot;': '"',
    '&apos;': "'",
    '&lt;': '<',
    '&gt;': '>',
    '&nbsp;': ' ',
    '&hellip;': '…',
    '&ndash;': '–',
    '&mdash;': '—',
    '&laquo;': '«',
    '&raquo;': '»',
    '&bdquo;': '„',
    '&ldquo;': '“',
    '&rdquo;': '”',
    '&lsquo;': '‘',
    '&rsquo;': '’',
    '&amp;': '&',
  };
  named.forEach((k, v) => out = out.replaceAll(k, v));
  return out.trim();
}

const _months = [
  'januar', 'februar', 'mart', 'april', 'maj', 'jun',
  'jul', 'avgust', 'septembar', 'oktobar', 'novembar', 'decembar',
];

String formatDate(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (!diff.isNegative) {
    if (diff.inMinutes < 60) {
      return 'pre ${diff.inMinutes < 1 ? 1 : diff.inMinutes} min';
    }
    if (diff.inHours < 24) return 'pre ${diff.inHours} h';
    if (diff.inDays == 1) return 'pre 1 dan';
    if (diff.inDays < 7) return 'pre ${diff.inDays} dana';
  }
  return '${d.day}. ${_months[d.month - 1]} ${d.year}.';
}
