import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_theme.dart';
import '../widget/editorial_components.dart';
import 'page_detail_ayat_pilihan.dart';
import 'page_detail_surah.dart';
import 'page_hafalan.dart';
import 'page_list_ayat_pilihan.dart';
import 'page_list_doa.dart';
import 'page_list_surah.dart';
import 'page_pengaturan.dart';

class _SavedHafalan {
  final String surahId;
  final String surahName;
  final int ayatNumber;

  const _SavedHafalan({
    required this.surahId,
    required this.surahName,
    required this.ayatNumber,
  });
}

class MenuUtama extends StatefulWidget {
  const MenuUtama({super.key});

  @override
  State<MenuUtama> createState() => _MenuUtamaState();
}

class _MenuUtamaState extends State<MenuUtama> {
  static const List<String> _featuredSurahIds = [
    '114',
    '113',
    '112',
    '108',
    '103',
  ];

  _SavedHafalan? _latestHafalan;
  List<Map<String, dynamic>> _featuredSurahs = [];

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    try {
      final jsonStr =
          await rootBundle.loadString('assets/list_surah/list_surah.json');
      final List<dynamic> surahList = jsonDecode(jsonStr) as List<dynamic>;

      final featured = <Map<String, dynamic>>[];
      for (final id in _featuredSurahIds) {
        for (final item in surahList) {
          if (item['nomor'].toString() == id) {
            featured.add(Map<String, dynamic>.from(item as Map));
            break;
          }
        }
      }

      _SavedHafalan? savedHafalan;
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs
          .getKeys()
          .where((k) => k.startsWith('batas_hafalan_surah_'))
          .toList()
        ..sort();

      if (keys.isNotEmpty) {
        final firstKey = keys.first;
        final surahId = firstKey.replaceFirst('batas_hafalan_surah_', '');
        final ayatNumber = prefs.getInt(firstKey);
        if (ayatNumber != null) {
          String surahName = 'Surah $surahId';
          for (final item in surahList) {
            if (item['nomor'].toString() == surahId) {
              surahName = item['nama'].toString();
              break;
            }
          }
          savedHafalan = _SavedHafalan(
            surahId: surahId,
            surahName: surahName,
            ayatNumber: ayatNumber,
          );
        }
      }

      if (!mounted) return;
      setState(() {
        _featuredSurahs = featured;
        _latestHafalan = savedHafalan;
      });
    } catch (_) {
      // Keep UI responsive even if asset preload fails.
    }
  }

  Future<void> _openRoute(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    _loadHomeData();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: c.scaffold,
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header with Arabic Greeting & Theme Toggle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'أهلاً وسهلاً',
                            textDirection: TextDirection.rtl,
                            style: AppTypography.arabic(
                              context,
                              fontSize: 22,
                              color: c.accent,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Qiraah',
                            style: AppTypography.display(
                              context,
                              fontSize: 26,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    EditorialIconButton(
                      tooltip: isDark ? 'Mode terang' : 'Mode gelap',
                      borderColor: c.border,
                      backgroundColor: c.surface,
                      icon: CrossFadeIcon(
                        isActive: isDark,
                        activeIcon: Icon(
                          Icons.light_mode_rounded,
                          size: 20,
                          color: c.accent,
                        ),
                        inactiveIcon: Icon(
                          Icons.dark_mode_rounded,
                          size: 20,
                          color: c.primary,
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ThemeController.instance.toggle();
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Warm Gold Hero Card (Last Read Bookmark or Juz Amma Entry)
                _HeroGoldCard(
                  savedHafalan: _latestHafalan,
                  onTap: () {
                    if (_latestHafalan != null) {
                      _openRoute(
                        PageDetailSurah(
                          strId: _latestHafalan!.surahId,
                          strSurah: _latestHafalan!.surahName,
                        ),
                      );
                    } else {
                      _openRoute(const PageListSurah());
                    }
                  },
                ),

                const SizedBox(height: 18),

                // 3-Tile Quick Menu Row
                Row(
                  children: [
                    Expanded(
                      child: _QuickMenuTile(
                        title: 'Juz Amma',
                        icon: Icons.auto_stories_rounded,
                        onTap: () => _openRoute(const PageListSurah()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickMenuTile(
                        title: 'Ayat Pilihan',
                        icon: Icons.bookmark_outline_rounded,
                        onTap: () => _openRoute(const PageListAyatPilihan()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickMenuTile(
                        title: 'Doa Harian',
                        icon: Icons.menu_book_rounded,
                        onTap: () => _openRoute(const PageListDoa()),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Pilihan Utama (Ayat Kursi Featured Card)
                _SectionTitleRow(
                  title: 'Pilihan Utama',
                  actionLabel: 'Lihat Semua',
                  onAction: () => _openRoute(const PageListAyatPilihan()),
                ),
                const SizedBox(height: 10),
                EditorialTap(
                  onTap: () => _openRoute(
                    const PageDetailAyatPilihan(
                      surahNumber: 2,
                      ayatNumbers: [255],
                    ),
                  ),
                  backgroundColor: c.surface,
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: c.accent.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AYAT KURSI · AL-BAQARAH 255',
                                style: AppTypography.body(
                                  context,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.accent,
                                  tabular: true,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'اَللّٰهُ لَآ اِلٰهَ اِلَّا هُوَ الْحَيُّ الْقَيُّوْمُ',
                                textDirection: TextDirection.rtl,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.arabic(
                                  context,
                                  fontSize: 20,
                                  color: c.textPrimary,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Baca lengkap teks Arab, latin, terjemahan, dan audio.',
                                style: AppTypography.body(
                                  context,
                                  fontSize: 12.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: c.heroGold,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 2),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              size: 22,
                              color: c.heroOnGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (_featuredSurahs.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SectionTitleRow(
                    title: 'Surah Pendek',
                    actionLabel: 'Lihat Semua',
                    onAction: () => _openRoute(const PageListSurah()),
                  ),
                  const SizedBox(height: 10),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _featuredSurahs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final surah = _featuredSurahs[index];
                      return _FeaturedSurahRow(
                        nomor: surah['nomor'].toString(),
                        nama: surah['nama'].toString(),
                        asma: surah['asma'].toString(),
                        ayat: surah['ayat'].toString(),
                        onTap: () => _openRoute(
                          PageDetailSurah(
                            strId: surah['nomor'].toString(),
                            strSurah: surah['nama'].toString(),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _EditorialBottomBar(
        onOpenHafalan: () => _openRoute(const PageHafalan()),
        onOpenSettings: () => _openRoute(const PagePengaturan()),
      ),
    );
  }
}

class _HeroGoldCard extends StatelessWidget {
  final _SavedHafalan? savedHafalan;
  final VoidCallback onTap;

  const _HeroGoldCard({
    required this.savedHafalan,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasBookmark = savedHafalan != null;

    return EditorialTap(
      onTap: onTap,
      backgroundColor: c.heroGold,
      borderRadius: BorderRadius.circular(18),
      semanticLabel: hasBookmark
          ? 'Lanjutkan baca ${savedHafalan!.surahName} ayat ${savedHafalan!.ayatNumber}'
          : 'Buka Juz Amma, 37 surah pendek',
      child: Stack(
        children: [
          Positioned(
            right: -12,
            bottom: -14,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.14,
                child: SvgPicture.asset(
                  'assets/images/no.svg',
                  width: 112,
                  height: 112,
                  colorFilter: ColorFilter.mode(
                    c.heroOnGold,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      hasBookmark
                          ? Icons.bookmark_rounded
                          : Icons.menu_book_rounded,
                      size: 16,
                      color: c.heroSubOnGold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hasBookmark
                          ? 'Terakhir Ditandai'
                          : 'Juz 30 · 37 Surah',
                      style: AppTypography.body(
                        context,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.heroSubOnGold,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  hasBookmark ? savedHafalan!.surahName : 'Juz Amma',
                  style: AppTypography.display(
                    context,
                    fontSize: 24,
                    color: c.heroOnGold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasBookmark
                      ? 'Batas hafalan di ayat ${savedHafalan!.ayatNumber}'
                      : 'An-Naba sampai An-Nas lengkap dengan audio dan penanda hafalan',
                  style: AppTypography.body(
                    context,
                    fontSize: 13,
                    color: c.heroSubOnGold,
                    tabular: true,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.heroOnGold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasBookmark ? 'Lanjutkan Baca' : 'Buka Juz Amma',
                        style: AppTypography.body(
                          context,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFF5F6F8),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Color(0xFFF5F6F8),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMenuTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickMenuTile({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return EditorialTap(
      onTap: onTap,
      backgroundColor: c.surface,
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.border, width: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: c.subtleSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 22, color: c.accent),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.body(
                context,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionTitleRow({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTypography.heading(context, fontSize: 18),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: c.accent,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _FeaturedSurahRow extends StatelessWidget {
  final String nomor;
  final String nama;
  final String asma;
  final String ayat;
  final VoidCallback onTap;

  const _FeaturedSurahRow({
    required this.nomor,
    required this.nama,
    required this.asma,
    required this.ayat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return EditorialTap(
      onTap: onTap,
      backgroundColor: c.surface,
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c.border, width: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            VerseNumberBadge(number: nomor, size: 40, highlighted: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body(
                            context,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        asma,
                        textDirection: TextDirection.rtl,
                        style: AppTypography.arabic(
                          context,
                          fontSize: 18,
                          color: c.accent,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$ayat ayat',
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
            const SizedBox(width: 10),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: c.heroGold,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 20,
                  color: c.heroOnGold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorialBottomBar extends StatelessWidget {
  final VoidCallback onOpenHafalan;
  final VoidCallback onOpenSettings;

  const _EditorialBottomBar({
    required this.onOpenHafalan,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.home_rounded,
                  label: 'Beranda',
                  isActive: true,
                  onTap: () {},
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.bookmark_outline_rounded,
                  label: 'Hafalan',
                  isActive: false,
                  onTap: onOpenHafalan,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.settings_outlined,
                  label: 'Pengaturan',
                  isActive: false,
                  onTap: onOpenSettings,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return EditorialTap(
      onTap: isActive ? null : onTap,
      enableHaptics: !isActive,
      borderRadius: BorderRadius.circular(12),
      backgroundColor: isActive ? c.subtleSurface : Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isActive ? c.accent : c.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body(
                  context,
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? c.accent : c.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
