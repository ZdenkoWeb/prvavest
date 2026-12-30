// TuristPoint eSIM blok, isti kao na naslovnoj strani prvavest.com.
// Linkovi (sa kodom za praćenje) i kod za popust čitaju se sa sajta
// zajedno sa naslovnom, pa su u aplikaciji uvek isti kao na sajtu.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:html/dom.dart' as dom;
import 'package:url_launcher/url_launcher.dart';

import 'home_feed.dart';

class EsimInfo {
  /// Link ka ceni eSIM-a za jednu zemlju (sa sajta), ili null.
  final String? linkTemplate;
  final String homeUrl;
  final String code;

  const EsimInfo({
    this.linkTemplate,
    this.homeUrl = 'https://www.turistpoint.com/',
    this.code = 'BALTAZAR10',
  });

  /// Čita podatke iz eSIM bloka na naslovnoj strani sajta.
  static EsimInfo fromDocument(dom.Document doc) {
    final box = doc.querySelector('.tpb');
    if (box == null) return const EsimInfo();
    String? template;
    var home = 'https://www.turistpoint.com/';
    for (final a in box.querySelectorAll('a')) {
      final href = a.attributes['href'] ?? '';
      if (template == null && href.contains('my.bnesim.com/pricing_ext')) {
        template = href;
      } else if (href.contains('turistpoint.com')) {
        home = href;
      }
    }
    var code = 'BALTAZAR10';
    final m = RegExp(r'Kod\s+([A-Z0-9]{4,20})').firstMatch(box.text);
    if (m != null) code = m.group(1)!;
    return EsimInfo(linkTemplate: template, homeUrl: home, code: code);
  }

  /// Link za zemlju (dvoslovna oznaka, npr. GR). Bez linka sa sajta
  /// vodi na turistpoint.com.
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

/// Zastavica iz dvoslovne oznake zemlje (npr. GR → 🇬🇷).
String flagOf(String code) => String.fromCharCodes(
    code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));

/// Zemlje koje odgovaraju onome što je čitalac počeo da kuca
/// (prvo one koje počinju tim slovima), najviše [max].
List<MapEntry<String, String>> suggestCountries(String query, {int max = 6}) {
  final q = _norm(query);
  if (q.isEmpty) return const [];
  final starts = <MapEntry<String, String>>[];
  final contains = <MapEntry<String, String>>[];
  for (final e in esimCountries.entries) {
    final n = _norm(e.key);
    if (n.startsWith(q)) {
      starts.add(e);
    } else if (n.contains(q)) {
      contains.add(e);
    }
  }
  return [...starts, ...contains].take(max).toList();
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

const _orange = Color(0xFFF97316);
const _orangeLight = Color(0xFFFF8A3D);
const _darkBg = Color(0xFF111216);

/// TuristPoint eSIM blok, izgleda kao na sajtu.
class EsimBanner extends StatefulWidget {
  const EsimBanner({super.key});

  @override
  State<EsimBanner> createState() => _EsimBannerState();
}

class _EsimBannerState extends State<EsimBanner> {
  final _controller = TextEditingController();

  EsimInfo get _info => HomeFeed.esim;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _search() {
    FocusScope.of(context).unfocus();
    final code = findCountryCode(_controller.text);
    _open(code == null ? _info.homeUrl : _info.linkFor(code));
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _info.code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Kod ${_info.code} je kopiran.'),
        duration: const Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: _darkBg,
        borderRadius: BorderRadius.circular(14),
        gradient: const RadialGradient(
          center: Alignment.topRight,
          radius: 1.3,
          colors: [Color(0xFF7A3A12), _darkBg],
          stops: [0.0, 0.6],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _open(_info.homeUrl),
            child: Row(children: [
              Text('Turist',
                  style: white.copyWith(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const Text('Point',
                  style: TextStyle(
                      color: _orangeLight,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              const Text('Promo',
                  style: TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
          ),
          const SizedBox(height: 12),
          Text.rich(
            const TextSpan(children: [
              TextSpan(text: 'Internet na putu, '),
              TextSpan(
                  text: 'bez rominga', style: TextStyle(color: _orangeLight)),
            ]),
            style: white.copyWith(
                fontSize: 24, fontWeight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 6),
          const Text('eSIM za 200+ zemalja, aktivacija za 2 minuta.',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _search(),
                style: const TextStyle(
                    color: Color(0xFF15171A),
                    fontSize: 15,
                    fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: 'Gde putuješ?',
                  hintStyle:
                      const TextStyle(color: Colors.black45, fontSize: 15),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Pronađi eSIM',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ]),
          // Predlozi zemalja dok čitalac kuca.
          if (suggestCountries(_controller.text).isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final e in suggestCountries(_controller.text))
                    InkWell(
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        _controller.clear();
                        setState(() {});
                        _open(_info.linkFor(e.value));
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Row(children: [
                          Text(flagOf(e.value),
                              style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(e.key,
                                style: const TextStyle(
                                    color: Color(0xFF15171A),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600)),
                          ),
                          const Icon(Icons.chevron_right,
                              color: Colors.black38, size: 20),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in esimChips)
                // Sopstveni dugmić (ne ActionChip), da tema aplikacije
                // ne bi prebojila pozadinu u belo.
                Material(
                  color: const Color(0x26FFFFFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0x40FFFFFF)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _open(_info.linkFor(c.$3)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 9),
                      child: Text(
                        '${c.$1} ${c.$2}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _copyCode,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text.rich(
                TextSpan(children: [
                  const TextSpan(text: 'Kod '),
                  TextSpan(
                    text: _info.code,
                    style: const TextStyle(
                        color: _orangeLight, fontWeight: FontWeight.w800),
                  ),
                  const TextSpan(
                      text: ' za 10% popusta  ·  dodirni za kopiranje'),
                ]),
                style: white.copyWith(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
