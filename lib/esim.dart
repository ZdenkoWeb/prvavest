import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'theme.dart';

/// Podaci za TuristPoint eSIM blok. Linkovi (sa tvojim kodom za
/// praćenje) i kod za popust čitaju se sa naslovne strane sajta,
/// tako da su u aplikaciji uvek isti kao na sajtu.
class EsimInfo {
  final String? linkTemplate; // link ka ceni eSIM-a za jednu zemlju
  final String homeUrl; // turistpoint.com
  final String code; // kod za popust

  const EsimInfo({
    this.linkTemplate,
    this.homeUrl = 'https://www.turistpoint.com/',
    this.code = 'BALTAZAR10',
  });

  /// Link za zemlju (dvoslovna oznaka, npr. GR). Ako link sa sajta
  /// nije dostupan, vodi na turistpoint.com.
  String linkFor(String countryCode) {
    final t = linkTemplate;
    if (t == null) return homeUrl;
    final re = RegExp(r'([?&])country=[^&]*');
    if (re.hasMatch(t)) {
      return t.replaceFirstMapped(re, (m) => '${m[1]}country=$countryCode');
    }
    return '$t&country=$countryCode';
  }
}

class EsimService {
  EsimService._();
  static final EsimService instance = EsimService._();

  EsimInfo? _cache;

  Future<EsimInfo> load() async {
    if (_cache != null) return _cache!;
    try {
      final res = await http
          .get(Uri.parse('${AppConfig.siteUrl}/'),
              headers: {'User-Agent': 'PrvaVestApp/2.0 (Android)'})
          .timeout(const Duration(seconds: 20));
      final html = res.body;
      final start = html.indexOf('class="tpb');
      if (start < 0) return _cache = const EsimInfo();
      final end = start + 40000 < html.length ? start + 40000 : html.length;
      final block = html.substring(start, end);

      String? template;
      final link = RegExp(
              r'''href=["'](https://my\.bnesim\.com/pricing_ext\.php\?[^"']+)["']''')
          .firstMatch(block);
      if (link != null) template = link.group(1)!.replaceAll('&amp;', '&');

      var home = 'https://www.turistpoint.com/';
      final h = RegExp(r'''href=["'](https://www\.turistpoint\.com[^"']*)["']''')
          .firstMatch(block);
      if (h != null) home = h.group(1)!.replaceAll('&amp;', '&');

      var code = 'BALTAZAR10';
      final c = RegExp(r'Kod\s*(?:<[^>]+>\s*)*([A-Z0-9]{4,20})').firstMatch(block);
      if (c != null) code = c.group(1)!;

      return _cache = EsimInfo(linkTemplate: template, homeUrl: home, code: code);
    } catch (_) {
      return const EsimInfo();
    }
  }
}

/// Zemlje za pretragu "Gde putuješ?" (naziv na srpskom → oznaka).
const Map<String, String> esimCountries = {
  'Grčka': 'GR', 'Turska': 'TR', 'Hrvatska': 'HR', 'Španija': 'ES',
  'Italija': 'IT', 'UAE': 'AE', 'Emirati': 'AE', 'Dubai': 'AE',
  'SAD': 'US', 'Amerika': 'US', 'Velika Britanija': 'GB', 'Engleska': 'GB',
  'London': 'GB', 'Crna Gora': 'ME', 'Bosna i Hercegovina': 'BA',
  'Republika Srpska': 'BA', 'Severna Makedonija': 'MK', 'Makedonija': 'MK',
  'Slovenija': 'SI', 'Albanija': 'AL', 'Bugarska': 'BG', 'Rumunija': 'RO',
  'Mađarska': 'HU', 'Austrija': 'AT', 'Nemačka': 'DE', 'Švajcarska': 'CH',
  'Francuska': 'FR', 'Pariz': 'FR', 'Holandija': 'NL', 'Belgija': 'BE',
  'Portugal': 'PT', 'Češka': 'CZ', 'Slovačka': 'SK', 'Poljska': 'PL',
  'Švedska': 'SE', 'Norveška': 'NO', 'Danska': 'DK', 'Finska': 'FI',
  'Irska': 'IE', 'Island': 'IS', 'Malta': 'MT', 'Kipar': 'CY',
  'Rusija': 'RU', 'Ukrajina': 'UA', 'Gruzija': 'GE', 'Jermenija': 'AM',
  'Azerbejdžan': 'AZ', 'Izrael': 'IL', 'Egipat': 'EG', 'Tunis': 'TN',
  'Maroko': 'MA', 'Katar': 'QA', 'Saudijska Arabija': 'SA', 'Oman': 'OM',
  'Kanada': 'CA', 'Meksiko': 'MX', 'Brazil': 'BR', 'Argentina': 'AR',
  'Kuba': 'CU', 'Dominikanska Republika': 'DO', 'Tajland': 'TH',
  'Vijetnam': 'VN', 'Indonezija': 'ID', 'Bali': 'ID', 'Maldivi': 'MV',
  'Šri Lanka': 'LK', 'Indija': 'IN', 'Kina': 'CN', 'Japan': 'JP',
  'Južna Koreja': 'KR', 'Singapur': 'SG', 'Malezija': 'MY',
  'Filipini': 'PH', 'Australija': 'AU', 'Novi Zeland': 'NZ',
  'Južna Afrika': 'ZA', 'Kenija': 'KE', 'Tanzanija': 'TZ', 'Zanzibar': 'TZ',
};

/// Zemlje koje se prikazuju kao dugmići (kao na sajtu).
const List<(String, String, String)> esimChips = [
  ('🇬🇷', 'Grčka', 'GR'),
  ('🇹🇷', 'Turska', 'TR'),
  ('🇭🇷', 'Hrvatska', 'HR'),
  ('🇪🇸', 'Španija', 'ES'),
  ('🇮🇹', 'Italija', 'IT'),
  ('🇦🇪', 'UAE', 'AE'),
  ('🇺🇸', 'SAD', 'US'),
  ('🇬🇧', 'Velika Britanija', 'GB'),
];

String _norm(String s) {
  const map = {'č': 'c', 'ć': 'c', 'š': 's', 'ž': 'z', 'đ': 'dj'};
  var out = s.toLowerCase().trim();
  map.forEach((k, v) => out = out.replaceAll(k, v));
  return out;
}

/// Pronalazi oznaku zemlje iz onoga što je čitalac ukucao.
String? findCountryCode(String query) {
  final q = _norm(query);
  if (q.length < 2) return null;
  for (final e in esimCountries.entries) {
    if (_norm(e.key) == q) return e.value;
  }
  for (final e in esimCountries.entries) {
    if (_norm(e.key).startsWith(q)) return e.value;
  }
  for (final e in esimCountries.entries) {
    if (_norm(e.key).contains(q)) return e.value;
  }
  return null;
}

Future<void> _open(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// TuristPoint eSIM blok, izgleda kao na naslovnoj sajta.
class EsimBanner extends StatefulWidget {
  const EsimBanner({super.key});

  @override
  State<EsimBanner> createState() => _EsimBannerState();
}

class _EsimBannerState extends State<EsimBanner> {
  final _controller = TextEditingController();
  EsimInfo _info = const EsimInfo();

  @override
  void initState() {
    super.initState();
    EsimService.instance.load().then((i) {
      if (mounted) setState(() => _info = i);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    final code = findCountryCode(_controller.text);
    _open(code == null ? _info.homeUrl : _info.linkFor(code));
  }

  @override
  Widget build(BuildContext context) {
    final sans = AppText.sans;
    return Container(
      decoration: BoxDecoration(
        color: AppConfig.esimDark,
        borderRadius: BorderRadius.circular(14),
        gradient: const RadialGradient(
          center: Alignment.topRight,
          radius: 1.3,
          colors: [Color(0xFF7A3A12), AppConfig.esimDark],
          stops: [0.0, 0.6],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _open(_info.homeUrl),
            child: Row(children: [
              Text('Turist',
                  style: sans(16, FontWeight.w700, Colors.white)),
              Text('Point',
                  style: sans(16, FontWeight.w700, AppConfig.accentLight)),
              const SizedBox(width: 8),
              Text('Promo', style: sans(11, FontWeight.w500, Colors.white70)),
            ]),
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Internet na putu, '),
              TextSpan(
                text: 'bez rominga',
                style: TextStyle(color: AppConfig.accentLight),
              ),
            ]),
            style: sans(24, FontWeight.w700, Colors.white, height: 1.2),
          ),
          const SizedBox(height: 6),
          Text('eSIM za 200+ zemalja, aktivacija za 2 minuta.',
              style: sans(13, FontWeight.w400, Colors.white70)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                style: sans(15, FontWeight.w500, AppConfig.ink),
                decoration: InputDecoration(
                  hintText: 'Gde putuješ?',
                  hintStyle: sans(15, FontWeight.w500, Colors.black45),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _search,
              style: FilledButton.styleFrom(
                backgroundColor: AppConfig.brandColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Pronađi eSIM',
                  style: sans(14, FontWeight.w700, Colors.white)),
            ),
          ]),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in esimChips)
                ActionChip(
                  onPressed: () => _open(_info.linkFor(c.$3)),
                  label: Text('${c.$1} ${c.$2}'),
                  labelStyle: sans(12, FontWeight.w600, Colors.white),
                  backgroundColor: const Color(0x22FFFFFF),
                  side: const BorderSide(color: Color(0x33FFFFFF)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: _info.code));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Kod ${_info.code} je kopiran.'),
                duration: const Duration(seconds: 2),
              ));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'Kod '),
                  TextSpan(
                    text: _info.code,
                    style: const TextStyle(
                        color: AppConfig.accentLight,
                        fontWeight: FontWeight.w800),
                  ),
                  const TextSpan(text: ' za 10% popusta  ·  dodirni za kopiranje'),
                ]),
                style: sans(12, FontWeight.w500, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
