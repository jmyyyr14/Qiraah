import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_theme.dart';
import '../core/surah_repository.dart';
import '../widget/editorial_components.dart';

class PageDetailSurah extends StatefulWidget {
  final String strId;
  final String strSurah;

  const PageDetailSurah({
    super.key,
    required this.strId,
    required this.strSurah,
  });

  @override
  State<PageDetailSurah> createState() => _PageDetailSurahState();
}

class _PageDetailSurahState extends State<PageDetailSurah> {
  final List<Map<String, dynamic>> listAyat = [];
  final AudioPlayer _audioPlayer = AudioPlayer();
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<PlayerState>? _playerSub;

  bool isLoading = true;
  bool isOfflineFallback = false;
  String? errorMessage;
  int? batasHafalan;
  int? currentPlayingIndex;
  bool isPlaying = false;

  @override
  void initState() {
    super.initState();
    loadBatasHafalan();
    fetchAyatData();

    _playerSub = _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed && mounted) {
        setState(() {
          isPlaying = false;
          currentPlayingIndex = null;
        });
      }
    });
  }

  Future<void> fetchAyatData() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        isOfflineFallback = false;
        errorMessage = null;
      });
    }

    try {
      final result = await SurahRepository.fetchSurah(widget.strId);

      if (!mounted) return;
      setState(() {
        listAyat
          ..clear()
          ..addAll(result.ayats);
        isOfflineFallback = result.isOffline;
        isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && batasHafalan != null) {
          _scrollToBatasHafalan();
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage =
            'Gagal memuat ayat surah. Periksa koneksi internet Anda lalu coba lagi.';
      });
    }
  }

  Future<void> playAudio(String url, int index) async {
    try {
      if (currentPlayingIndex == index && isPlaying) {
        await _audioPlayer.pause();
        if (mounted) setState(() => isPlaying = false);
      } else {
        if (currentPlayingIndex != index) {
          await _audioPlayer.setUrl(url);
        }
        await _audioPlayer.play();
        if (mounted) {
          setState(() {
            currentPlayingIndex = index;
            isPlaying = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Error playing audio: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memutar audio ayat')),
        );
      }
    }
  }

  Future<void> tandaiBatasHafalan(int ayatNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('batas_hafalan_surah_${widget.strId}', ayatNumber);
    if (!mounted) return;
    setState(() => batasHafalan = ayatNumber);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Batas hafalan ditandai di ayat $ayatNumber')),
    );
  }

  Future<void> hapusBatasHafalan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('batas_hafalan_surah_${widget.strId}');
    if (!mounted) return;
    setState(() => batasHafalan = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Penanda hafalan berhasil dihapus')),
    );
  }

  Future<void> loadBatasHafalan() async {
    final prefs = await SharedPreferences.getInstance();
    final savedAyat = prefs.getInt('batas_hafalan_surah_${widget.strId}');
    if (mounted) setState(() => batasHafalan = savedAyat);
  }

  void _scrollToBatasHafalan() {
    if (!_scrollController.hasClients) return;
    final index = listAyat.indexWhere((ayat) => ayat['nomor'] == batasHafalan);
    if (index != -1) {
      _scrollController.animateTo(
        index * 220.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _confirmDeleteBookmark() async {
    final c = context.colors;
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus penanda hafalan?'),
        content: const Text(
          'Penanda batas hafalan pada surah ini akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Batal',
              style: TextStyle(color: c.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Hapus',
              style: TextStyle(color: c.error),
            ),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      hapusBatasHafalan();
    }
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _audioPlayer.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: Text('Surah ${widget.strSurah}'),
        actions: [
          if (batasHafalan != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: EditorialIconButton(
                tooltip: 'Hapus penanda hafalan',
                icon: Icon(
                  Icons.bookmark_remove_outlined,
                  color: c.error,
                  size: 22,
                ),
                onPressed: _confirmDeleteBookmark,
              ),
            ),
        ],
      ),
      body: ResponsiveBody(
        child: isLoading
            ? EditorialStateView.loading(message: 'Memuat ayat surah...')
            : errorMessage != null
                ? EditorialStateView.error(
                    title: 'Surah tidak dapat dimuat',
                    description: errorMessage!,
                    onRetry: fetchAyatData,
                  )
                : listAyat.isEmpty
                    ? EditorialStateView.empty(
                        icon: Icons.menu_book_outlined,
                        title: 'Ayat tidak tersedia',
                        description:
                            'Data ayat untuk surah ini belum ditemukan.',
                        actionLabel: 'Muat Ulang',
                        onAction: fetchAyatData,
                      )
                    : Column(
                        children: [
                          if (isOfflineFallback)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: c.subtleSurface,
                                border: Border(
                                  bottom: BorderSide(color: c.border, width: 1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cloud_off_rounded,
                                    size: 16,
                                    color: c.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Menampilkan data offline',
                                      style: AppTypography.body(
                                        context,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: fetchAyatData,
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(44, 44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                    ),
                                    child: const Text('Muat Ulang'),
                                  ),
                                ],
                              ),
                            ),
                          Expanded(
                            child: ListView.separated(
                              controller: _scrollController,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 16, 16, 32),
                              itemCount: listAyat.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final ayat = listAyat[index];
                                final nomorAyat = ayat['nomor'] is int
                                    ? ayat['nomor'] as int
                                    : int.tryParse(ayat['nomor'].toString()) ??
                                        (index + 1);
                                final isBatas = batasHafalan == nomorAyat;
                                final isThisPlaying =
                                    isPlaying && currentPlayingIndex == index;

                                return _AyatCard(
                                  nomorAyat: nomorAyat,
                                  arab: ayat['arab']?.toString() ?? '',
                                  latin: ayat['latin']?.toString() ?? '',
                                  indo: ayat['indo']?.toString() ?? '',
                                  isBookmarked: isBatas,
                                  isPlaying: isThisPlaying,
                                  onPlayToggle: () => playAudio(
                                    ayat['audio'].toString(),
                                    index,
                                  ),
                                  onBookmarkTap: () {
                                    HapticFeedback.selectionClick();
                                    tandaiBatasHafalan(nomorAyat);
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}

class _AyatCard extends StatelessWidget {
  final int nomorAyat;
  final String arab;
  final String latin;
  final String indo;
  final bool isBookmarked;
  final bool isPlaying;
  final VoidCallback onPlayToggle;
  final VoidCallback onBookmarkTap;

  const _AyatCard({
    required this.nomorAyat,
    required this.arab,
    required this.latin,
    required this.indo,
    required this.isBookmarked,
    required this.isPlaying,
    required this.onPlayToggle,
    required this.onBookmarkTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isBookmarked ? c.accent : c.border,
          width: isBookmarked ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              VerseNumberBadge(
                number: nomorAyat.toString(),
                size: 38,
                highlighted: isBookmarked,
              ),
              if (isBookmarked) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.subtleSurface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: c.accent, width: 1),
                  ),
                  child: Text(
                    'Batas Hafalan',
                    style: AppTypography.body(
                      context,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.accent,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              EditorialIconButton(
                tooltip: isPlaying ? 'Jeda audio' : 'Putar audio ayat',
                backgroundColor: isPlaying ? c.heroGold : c.subtleSurface,
                icon: CrossFadeIcon(
                  isActive: isPlaying,
                  activeIcon: Icon(
                    Icons.pause_rounded,
                    size: 20,
                    color: c.heroOnGold,
                  ),
                  inactiveIcon: Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 22,
                      color: c.primary,
                    ),
                  ),
                ),
                onPressed: onPlayToggle,
              ),
              const SizedBox(width: 4),
              EditorialIconButton(
                tooltip: isBookmarked
                    ? 'Ditandai sebagai batas hafalan'
                    : 'Tandai batas hafalan',
                icon: CrossFadeIcon(
                  isActive: isBookmarked,
                  activeIcon: Icon(
                    Icons.bookmark_rounded,
                    size: 22,
                    color: c.accent,
                  ),
                  inactiveIcon: Icon(
                    Icons.bookmark_border_rounded,
                    size: 22,
                    color: c.textSecondary,
                  ),
                ),
                onPressed: onBookmarkTap,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: c.subtleSurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              arab,
              softWrap: true,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: AppTypography.arabic(context, fontSize: 28),
            ),
          ),
          if (latin.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              latin,
              style: AppTypography.body(
                context,
                fontSize: 13.5,
                height: 1.55,
                color: c.textSecondary,
              ).copyWith(fontStyle: FontStyle.italic),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Terjemahan',
            style: AppTypography.body(
              context,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            indo,
            style: AppTypography.body(
              context,
              fontSize: 15,
              height: 1.65,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
