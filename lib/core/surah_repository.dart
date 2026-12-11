import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SurahFetchResult {
  final List<Map<String, dynamic>> ayats;
  final bool isOffline;

  const SurahFetchResult({
    required this.ayats,
    required this.isOffline,
  });
}

/// Fetches surah verses from equran.id v2 and caches them locally,
/// falling back to SharedPreferences cache and bundled offline assets.
class SurahRepository {
  const SurahRepository._();

  static const String _cachePrefix = 'cache_surah_';

  static Future<SurahFetchResult> fetchSurah(String surahId) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_cachePrefix$surahId';

    try {
      final response = await http
          .get(Uri.parse('https://equran.id/api/v2/surat/$surahId'))
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>;
        final ayatList = data['ayat'] as List<dynamic>;

        final parsed = <Map<String, dynamic>>[];
        for (int i = 0; i < ayatList.length; i++) {
          final ayat = ayatList[i] as Map<String, dynamic>;
          final audioMap = ayat['audio'] as Map<String, dynamic>?;
          final audioUrl = audioMap?['05']?.toString() ??
              audioMap?['03']?.toString() ??
              '';

          parsed.add({
            'nomor': ayat['nomorAyat'],
            'arab': ayat['teksArab']?.toString() ?? '',
            'latin': ayat['teksLatin']?.toString() ?? '',
            'indo': ayat['teksIndonesia']?.toString() ?? '',
            'audio': audioUrl,
          });
        }

        if (parsed.isNotEmpty) {
          await prefs.setString(cacheKey, jsonEncode(parsed));
          return SurahFetchResult(ayats: parsed, isOffline: false);
        }
      }
    } catch (_) {
      // Fall through to local cache and bundled assets.
    }

    // Fallback 1: previously cached surah in SharedPreferences.
    try {
      final cachedStr = prefs.getString(cacheKey);
      if (cachedStr != null && cachedStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(cachedStr) as List<dynamic>;
        final cached = decoded
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (cached.isNotEmpty) {
          return SurahFetchResult(ayats: cached, isOffline: true);
        }
      }
    } catch (_) {
      // Fall through to bundled offline assets.
    }

    // Fallback 2: bundled assets/detail_surah/surah{id}.json (Juz Amma 78-114).
    final assetStr =
        await rootBundle.loadString('assets/detail_surah/surah$surahId.json');
    final Map<String, dynamic> decoded =
        jsonDecode(assetStr) as Map<String, dynamic>;
    final data = decoded['data'] as Map<String, dynamic>;
    final ayatList = data['ayat'] as List<dynamic>;

    final surahPad = surahId.padLeft(3, '0');
    final bundled = <Map<String, dynamic>>[];
    for (int i = 0; i < ayatList.length; i++) {
      final ayat = ayatList[i] as Map<String, dynamic>;
      final ayatPad = (i + 1).toString().padLeft(3, '0');
      bundled.add({
        'nomor': i + 1,
        'arab': ayat['arabic']?.toString() ?? '',
        'latin': ayat['latin']?.toString() ?? '',
        'indo': ayat['translation']?.toString() ?? '',
        'audio':
            'https://cdn.equran.id/audio-partial/Misyari-Rasyid-Al-Afasi/$surahPad$ayatPad.mp3',
      });
    }

    if (bundled.isEmpty) {
      throw Exception('Surah $surahId data is empty');
    }

    return SurahFetchResult(ayats: bundled, isOffline: true);
  }
}
