import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_theme.dart';
import '../model/response_data_doa.dart';
import '../widget/editorial_components.dart';
import 'page_detail_ayat_pilihan.dart';
import 'page_detail_doa.dart';
import 'page_detail_surah.dart';
import 'page_list_ayat_pilihan.dart';
import 'page_list_surah.dart';

class _SurahHafalanItem {
  final int surahNumber;
  final String surahId;
  final String nama;
  final String asma;
  final int totalAyat;
  final int markedAyat;

  const _SurahHafalanItem({
    required this.surahNumber,
    required this.surahId,
    required this.nama,
    required this.asma,
    required this.totalAyat,
    required this.markedAyat,
  });
}

class _AyatPilihanGroup {
  final int surahNumber;
  final String surahName;
  final List<int> markedAyats;
  final List<int> sourceAyats;

  const _AyatPilihanGroup({
    required this.surahNumber,
    required this.surahName,
    required this.markedAyats,
    required this.sourceAyats,
  });
}

class PageHafalan extends StatefulWidget {
  const PageHafalan({super.key});

  @override
  State<PageHafalan> createState() => _PageHafalanState();
}

class _PageHafalanState extends State<PageHafalan> {
  bool _isLoading = true;
  List<_SurahHafalanItem> _surahItems = [];
  List<_AyatPilihanGroup> _ayatGroups = [];
  List<ResponseDataDoa> _doaItems = [];

  @override
  void initState() {
    super.initState();
    _loadTrackingData();
  }

  Future<void> _loadTrackingData() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. Load Juz Amma bookmarks (batas_hafalan_surah_*)
      final surahJsonStr =
          await rootBundle.loadString('assets/list_surah/list_surah.json');
      final List<dynamic> surahJson = jsonDecode(surahJsonStr) as List<dynamic>;
      final Map<String, Map<String, dynamic>> surahMap = {
        for (final s in surahJson)
          s['nomor'].toString(): Map<String, dynamic>.from(s as Map),
      };

      final surahKeys = prefs
          .getKeys()
          .where((k) => k.startsWith('batas_hafalan_surah_'))
          .toList();

      final loadedSurah = <_SurahHafalanItem>[];
      for (final key in surahKeys) {
        final surahId = key.replaceFirst('batas_hafalan_surah_', '');
        final markedAyat = prefs.getInt(key);
        if (markedAyat == null) continue;

        final info = surahMap[surahId];
        final surahNum = int.tryParse(surahId) ?? 0;
        final totalAyat =
            int.tryParse(info?['ayat']?.toString() ?? '') ?? markedAyat;

        loadedSurah.add(
          _SurahHafalanItem(
            surahNumber: surahNum,
            surahId: surahId,
            nama: info?['nama']?.toString() ?? 'Surah $surahId',
            asma: info?['asma']?.toString() ?? '',
            totalAyat: totalAyat > 0 ? totalAyat : 1,
            markedAyat: markedAyat,
          ),
        );
      }
      loadedSurah.sort((a, b) => a.surahNumber.compareTo(b.surahNumber));

      // 2. Load Ayat Pilihan bookmarks (marked_ayats)
      final markedAyatKeys = prefs.getStringList('marked_ayats') ?? [];
      final Map<int, List<int>> groupedAyat = {};
      for (final raw in markedAyatKeys) {
        final parts = raw.split(':');
        if (parts.length != 2) continue;
        final surahNum = int.tryParse(parts[0]);
        final ayatNum = int.tryParse(parts[1]);
        if (surahNum == null || ayatNum == null) continue;
        groupedAyat.putIfAbsent(surahNum, () => []).add(ayatNum);
      }

      final loadedAyatGroups = <_AyatPilihanGroup>[];
      final sortedSurahNums = groupedAyat.keys.toList()..sort();
      for (final surahNum in sortedSurahNums) {
        final marked = groupedAyat[surahNum]!..sort();
        final sourceSet = <int>{};
        for (final entry in ayatPilihanList) {
          if (entry['surah'] == surahNum) {
            sourceSet.addAll(List<int>.from(entry['ayat'] as List));
          }
        }
        final sourceList = sourceSet.isNotEmpty
            ? (sourceSet.toList()..sort())
            : List<int>.from(marked);

        loadedAyatGroups.add(
          _AyatPilihanGroup(
            surahNumber: surahNum,
            surahName: namaSurahMap[surahNum] ?? 'Surah $surahNum',
            markedAyats: marked,
            sourceAyats: sourceList,
          ),
        );
      }

      // 3. Load Doa Harian bookmarks (marked_doa_ids)
      final markedDoaIds = (prefs.getStringList('marked_doa_ids') ?? []).toSet();
      final loadedDoa = <ResponseDataDoa>[];
      if (markedDoaIds.isNotEmpty) {
        final doaJsonStr =
            await rootBundle.loadString('assets/doa_harian/doa_harian.json');
        final List<dynamic> doaJson = jsonDecode(doaJsonStr) as List<dynamic>;
        for (final raw in doaJson) {
          final doa = ResponseDataDoa.fromJson(raw);
          if (doa.id != null && markedDoaIds.contains(doa.id)) {
            loadedDoa.add(doa);
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _surahItems = loadedSurah;
        _ayatGroups = loadedAyatGroups;
        _doaItems = loadedDoa;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _removeSurahBookmark(_SurahHafalanItem item) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('batas_hafalan_surah_${item.surahId}');
    await _loadTrackingData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Penanda ${item.nama} dihapus')),
      );
    }
  }

  Future<void> _removeAyatGroup(_AyatPilihanGroup group) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('marked_ayats') ?? [];
    final prefix = '${group.surahNumber}:';
    saved.removeWhere((k) => k.startsWith(prefix));
    await prefs.setStringList('marked_ayats', saved);
    await prefs.remove('last_marked_ayat_${group.surahNumber}');
    await _loadTrackingData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Penanda ${group.surahName} dihapus')),
      );
    }
  }

  Future<void> _toggleDoaBookmark(ResponseDataDoa doa) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getStringList('marked_doa_ids') ?? []).toSet();
    final id = doa.id ?? '';
    final wasMarked = saved.contains(id);
    if (wasMarked) {
      saved.remove(id);
    } else {
      saved.add(id);
    }
    await prefs.setStringList('marked_doa_ids', saved.toList());
    await _loadTrackingData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasMarked
                ? "Penanda dihapus dari '${doa.doa ?? 'Doa'}'"
                : "'${doa.doa ?? 'Doa'}' ditandai",
          ),
        ),
      );
    }
  }

  Future<void> _openAndRefresh(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    _loadTrackingData();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasAny = _surahItems.isNotEmpty ||
        _ayatGroups.isNotEmpty ||
        _doaItems.isNotEmpty;
    final totalMarkedAyatPilihan = _ayatGroups.fold<int>(
      0,
      (sum, g) => sum + g.markedAyats.length,
    );

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: const Text('Hafalan'),
      ),
      body: ResponsiveBody(
        child: _isLoading
            ? EditorialStateView.loading(message: 'Memuat data hafalan...')
            : !hasAny
                ? EditorialStateView.empty(
                    icon: Icons.bookmark_border_rounded,
                    title: 'Belum ada penanda hafalan',
                    description:
                        'Tandai batas ayat di Juz Amma, Ayat Pilihan, atau Doa Harian untuk melacak bacaan Anda di sini.',
                    actionLabel: 'Buka Juz Amma',
                    onAction: () => _openAndRefresh(const PageListSurah()),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    children: [
                      // Ringkasan Progres Card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: c.accent.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ringkasan Progres',
                              style: AppTypography.heading(
                                context,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_surahItems.length} / 37 surah Juz Amma ditandai',
                              style: AppTypography.body(
                                context,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: c.accent,
                                tabular: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (_surahItems.length / 37).clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: c.subtleSurface,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(c.accent),
                              ),
                            ),
                            if (totalMarkedAyatPilihan > 0 ||
                                _doaItems.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                '$totalMarkedAyatPilihan ayat pilihan · ${_doaItems.length} doa harian ditandai',
                                style: AppTypography.body(
                                  context,
                                  fontSize: 12.5,
                                  color: c.textSecondary,
                                  tabular: true,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (_surahItems.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Batas Hafalan Juz Amma',
                          style: AppTypography.heading(context, fontSize: 17),
                        ),
                        const SizedBox(height: 10),
                        ...List.generate(_surahItems.length, (index) {
                          final item = _surahItems[index];
                          final progress =
                              (item.markedAyat / item.totalAyat).clamp(0.0, 1.0);
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index == _surahItems.length - 1 ? 0 : 10,
                            ),
                            child: EditorialTap(
                              onTap: () => _openAndRefresh(
                                PageDetailSurah(
                                  strId: item.surahId,
                                  strSurah: item.nama,
                                ),
                              ),
                              backgroundColor: c.surface,
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: c.border, width: 1),
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 12, 8, 12),
                                child: Row(
                                  children: [
                                    VerseNumberBadge(
                                      number: item.surahId,
                                      size: 40,
                                      highlighted: true,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  item.nama,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography.body(
                                                    context,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              if (item.asma.isNotEmpty) ...[
                                                const SizedBox(width: 8),
                                                Text(
                                                  item.asma,
                                                  textDirection:
                                                      TextDirection.rtl,
                                                  style: AppTypography.arabic(
                                                    context,
                                                    fontSize: 18,
                                                    color: c.accent,
                                                    height: 1.3,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Ayat ${item.markedAyat} dari ${item.totalAyat}',
                                            style: AppTypography.body(
                                              context,
                                              fontSize: 12.5,
                                              color: c.textSecondary,
                                              tabular: true,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(3),
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              minHeight: 4,
                                              backgroundColor: c.subtleSurface,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                c.accent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    EditorialIconButton(
                                      tooltip: 'Hapus penanda',
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: c.textSecondary,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        _removeSurahBookmark(item);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],

                      if (_ayatGroups.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Ayat Pilihan Ditandai',
                          style: AppTypography.heading(context, fontSize: 17),
                        ),
                        const SizedBox(height: 10),
                        ...List.generate(_ayatGroups.length, (index) {
                          final group = _ayatGroups[index];
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index == _ayatGroups.length - 1 ? 0 : 10,
                            ),
                            child: EditorialTap(
                              onTap: () => _openAndRefresh(
                                PageDetailAyatPilihan(
                                  surahNumber: group.surahNumber,
                                  ayatNumbers: group.sourceAyats,
                                ),
                              ),
                              backgroundColor: c.surface,
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: c.border, width: 1),
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 12, 8, 12),
                                child: Row(
                                  children: [
                                    VerseNumberBadge(
                                      number: group.surahNumber.toString(),
                                      size: 40,
                                      highlighted: true,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            group.surahName,
                                            style: AppTypography.body(
                                              context,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Ayat ${group.markedAyats.join(', ')}',
                                            style: AppTypography.body(
                                              context,
                                              fontSize: 12.5,
                                              color: c.textSecondary,
                                              tabular: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    EditorialIconButton(
                                      tooltip: 'Hapus penanda',
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: c.textSecondary,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        _removeAyatGroup(group);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],

                      if (_doaItems.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Doa Harian Ditandai',
                          style: AppTypography.heading(context, fontSize: 17),
                        ),
                        const SizedBox(height: 10),
                        ...List.generate(_doaItems.length, (index) {
                          final doa = _doaItems[index];
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: index == _doaItems.length - 1 ? 0 : 10,
                            ),
                            child: EditorialTap(
                              onTap: () => _openAndRefresh(
                                PageDetailDoa(
                                  doa: doa,
                                  isMarked: true,
                                  onToggleMark: () => _toggleDoaBookmark(doa),
                                ),
                              ),
                              backgroundColor: c.surface,
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: c.border, width: 1),
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 12, 8, 12),
                                child: Row(
                                  children: [
                                    VerseNumberBadge(
                                      number: doa.id ?? '${index + 1}',
                                      size: 40,
                                      highlighted: true,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            doa.doa ?? '-',
                                            style: AppTypography.body(
                                              context,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            doa.ayat?.split('\n').first ?? '-',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textDirection: TextDirection.rtl,
                                            style: AppTypography.arabic(
                                              context,
                                              fontSize: 16,
                                              color: c.textSecondary,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    EditorialIconButton(
                                      tooltip: 'Hapus penanda',
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: c.textSecondary,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        _toggleDoaBookmark(doa);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
      ),
    );
  }
}
