import 'package:flutter_test/flutter_test.dart';
import 'package:prvavest/esim.dart';
import 'package:prvavest/models.dart';

void main() {
  test('HTML znakovi u naslovu se pretvaraju u prave znakove', () {
    expect(decodeHtml('Rijera &#8211; &#8222;Zvezda&#8220; &amp; Kopenhagen'),
        'Rijera – „Zvezda“ & Kopenhagen');
  });

  test('eSIM pretraga prepoznaje zemlje i bez kvačica', () {
    expect(findCountryCode('Grčka'), 'GR');
    expect(findCountryCode('grcka'), 'GR');
    expect(findCountryCode('spanija'), 'ES');
    expect(findCountryCode('Velika'), 'GB');
    expect(findCountryCode('xyz'), isNull);
  });

  test('eSIM link menja samo zemlju, ostalo ostaje isto', () {
    const info = EsimInfo(
        linkTemplate: 'https://my.bnesim.com/pricing_ext.php?a=1&country=GR&b=2');
    expect(info.linkFor('IT'),
        'https://my.bnesim.com/pricing_ext.php?a=1&country=IT&b=2');
    expect(const EsimInfo().linkFor('IT'), 'https://www.turistpoint.com/');
  });
}
