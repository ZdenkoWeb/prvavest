import 'package:flutter/material.dart';

/// Osnovna podešavanja aplikacije. Ako nešto menjaš na sajtu
/// (logo, boje, kategorije), dovoljno je da promeniš ovde.
class AppConfig {
  static const String appName = 'Prva Vest';
  static const String siteUrl = 'https://prvavest.com';
  static const String apiBase = '$siteUrl/wp-json/wp/v2';

  /// Logo se učitava direktno sa sajta.
  static const String logoUrl =
      '$siteUrl/wp-content/uploads/2022/07/prva-vest-logo-.png';

  /// YouTube Shorts kanala Prva Vest (isti kao na sajtu).
  static const String shortsFeed =
      'https://www.youtube.com/feeds/videos.xml?playlist_id=UUSH7_19BHG2-tM83QSdDuvTXQ';
  static const String shortsAll = 'https://www.youtube.com/@prva1vest/shorts';

  /// Boje sa sajta.
  static const Color brandColor = Color(0xFFF97316); // narandžasta (dugmad)
  static const Color brandTextColor = Color(0xFFD9560B); // za sitan tekst
  static const Color accentLight = Color(0xFFFF8A3D); // "bez rominga"
  static const Color ink = Color(0xFF020425); // naslovi (tamnoplava)
  static const Color muted = Color(0xFF5F6368);
  static const Color esimDark = Color(0xFF111216); // pozadina eSIM bloka

  /// Kartice sa kategorijama na vrhu, tim redosledom.
  /// Ovo su "slug"-ovi sa sajta (deo adrese posle /kategorija/).
  static const List<String> categorySlugs = [
    'izbori-2026',
    'politika',
    'drustvo',
    'hronika',
    'ekonomija',
    'svet',
    'eu',
    'sport',
    'beograd',
    'srbija',
    'tehnologija',
    'kolumna',
  ];

  /// Blokovi rubrika na naslovnoj, kao na sajtu.
  static const List<String> homeSections = [
    'svet',
    'ekonomija',
    'politika',
    'sport',
    'drustvo',
    'tehnologija',
    'srbija',
  ];

  /// Koliko vesti se učitava odjednom.
  static const int pageSize = 20;
}
