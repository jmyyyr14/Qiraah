import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../widget/editorial_components.dart';
import 'page_detail_ayat_pilihan.dart';

const Map<int, String> namaSurahMap = {
  2: 'Al-Baqarah',
  3: 'Ali Imran',
  16: 'An-Nahl',
  23: 'Al-Mu\'minun',
  31: 'Luqman',
  48: 'Al-Fath',
  55: 'Ar-Rahman',
  62: 'Al-Jumu\'ah',
};

final List<Map<String, dynamic>> ayatPilihanList = [
  {
    'surah': 2,
    'ayat': [255],
  },
  {
    'surah': 2,
    'ayat': [284, 285, 286],
  },
  {
    'surah': 3,
    'ayat': [133, 134, 135, 136],
  },
  {
    'surah': 23,
    'ayat': List.generate(11, (i) => i + 1),
  },
  {
    'surah': 31,
    'ayat': [12, 13, 14, 15],
  },
  {
    'surah': 16,
    'ayat': [65, 66, 67, 68, 69],
  },
  {
    'surah': 48,
    'ayat': [28, 29],
  },
  {
    'surah': 55,
    'ayat': List.generate(16, (i) => i + 1),
  },
  {
    'surah': 62,
    'ayat': [9, 10, 11],
  },
];

String _formatAyatRange(List<int> ayat) {
  if (ayat.isEmpty) return '';
  if (ayat.length == 1) return 'Ayat ${ayat.first}';
  final isContiguous = ayat.last - ayat.first == ayat.length - 1;
  if (isContiguous) {
    return 'Ayat ${ayat.first} sampai ${ayat.last}';
  }
  return 'Ayat ${ayat.join(', ')}';
}

class PageListAyatPilihan extends StatelessWidget {
  const PageListAyatPilihan({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: const Text('Ayat Pilihan'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${ayatPilihanList.length} bagian',
                style: AppTypography.body(
                  context,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.textSecondary,
                  tabular: true,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          itemCount: ayatPilihanList.length,
          separatorBuilder: (_, __) => Divider(height: 1, color: c.border),
          itemBuilder: (context, index) {
            final item = ayatPilihanList[index];
            final surah = item['surah'] as int;
            final ayat = List<int>.from(item['ayat'] as List);
            final namaSurah = namaSurahMap[surah] ?? 'Surah $surah';

            return EditorialTap(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PageDetailAyatPilihan(
                      surahNumber: surah,
                      ayatNumbers: ayat,
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                child: Row(
                  children: [
                    VerseNumberBadge(number: '${index + 1}', size: 42),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaSurah,
                            style: AppTypography.body(
                              context,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatAyatRange(ayat),
                            style: AppTypography.body(
                              context,
                              fontSize: 13,
                              color: c.textSecondary,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: c.textSecondary,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
