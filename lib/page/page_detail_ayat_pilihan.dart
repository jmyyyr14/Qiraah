import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_theme.dart';
import '../core/surah_repository.dart';
import '../widget/editorial_components.dart';

class PageDetailAyatPilihan extends StatefulWidget {
  final int surahNumber;
  final List<int> ayatNumbers;

  const PageDetailAyatPilihan({
    super.key,
    required this.surahNumber,
    required this.ayatNumbers,
  });

  @override
  State<PageDetailAyatPilihan> createState() => _PageDetailAyatPilihanState();
}

class _PageDetailAyatPilihanState extends State<PageDetailAyatPilihan> {
  List<Map<String, dynamic>> ayatList = [];
  bool isLoading = true;
  bool isOfflineFallback = false;
  String? errorMessage;
  late final AudioPlayer _player;
  StreamSubscription<PlayerState>? _playerSub;

  String surahName = '';
  Set<String> markedAyatKeys = {};
  final ScrollController _scrollController = ScrollController();
  int? lastMarkedAyat;
  int? currentPlayingIndex;
  bool isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    surahName = getSurahName(widget.surahNumber);
    loadMarkedAyat();
    fetchAyatDetail();

    _playerSub = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed && mounted) {
        setState(() {
          isPlaying = false;
          currentPlayingIndex = null;
        });
      }
    });
  }

  String getSurahName(int surahNumber) {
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
    return namaSurahMap[surahNumber] ?? 'Surah $surahNumber';
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _player.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchAyatDetail() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        isOfflineFallback = false;
        errorMessage = null;
      });
    }

    try {
      final result =
          await SurahRepository.fetchSurah(widget.surahNumber.toString());
      final filteredAyat = result.ayats.where((ayat) {
        final nomorRaw = ayat['nomor'];
        final int? nomor = nomorRaw is int
            ? nomorRaw
            : int.tryParse(nomorRaw?.toString() ?? '');
        return nomor != null && widget.ayatNumbers.contains(nomor);
      }).toList();

      if (!mounted) return;
      setState(() {
        ayatList = filteredAyat;
        isOfflineFallback = result.isOffline;
        isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) scrollToLastMarkedAyat();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        ayatList = [];
        errorMessage =
            'Gagal memuat ayat pilihan. Periksa koneksi internet Anda lalu coba lagi.';
      });
    }
  }

  Future<void> playAudio(String audioUrl, int ayatNumber, [int? index]) async {
    final fallbackSurah = widget.surahNumber.toString().padLeft(3, '0');
    final fallbackAyat = ayatNumber.toString().padLeft(3, '0');
    final resolvedUrl = audioUrl.isNotEmpty
        ? audioUrl
        : 'https://everyayah.com/data/Abdurrahmaan_As-Sudais_64kbps/$fallbackSurah$fallbackAyat.mp3';

    try {
      if (index != null && currentPlayingIndex == index && isPlaying) {
        await _player.pause();
        if (mounted) setState(() => isPlaying = false);
      } else {
        if (index != null && currentPlayingIndex != index) {
          await _player.setUrl(resolvedUrl);
        } else if (index == null) {
          await _player.setUrl(resolvedUrl);
        }
        await _player.play();
        if (mounted) {
          setState(() {
            currentPlayingIndex = index;
            isPlaying = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Gagal memutar audio: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memutar audio ayat')),
        );
      }
    }
  }

  String generateAyatKey(int surah, int ayat) => '$surah:$ayat';

  Future<void> loadMarkedAyat() async {
    final prefs = await SharedPreferences.getInstance();
    final savedKeys = prefs.getStringList('marked_ayats') ?? [];

    final lastMarkedKey =
        prefs.getString('last_marked_ayat_${widget.surahNumber}');
    if (lastMarkedKey != null && lastMarkedKey.isNotEmpty) {
      final parts = lastMarkedKey.split(':');
      if (parts.length == 2) {
        lastMarkedAyat = int.tryParse(parts[1]);
      }
    }

    if (!mounted) return;
    setState(() {
      markedAyatKeys = savedKeys.toSet();
    });
  }

  void scrollToLastMarkedAyat() {
    if (lastMarkedAyat == null ||
        ayatList.isEmpty ||
        !_scrollController.hasClients) {
      return;
    }

    final indexToScroll = ayatList.indexWhere((ayat) {
      final ayatNumber = ayat['nomor'] is int
          ? ayat['nomor'] as int
          : int.tryParse(ayat['nomor'].toString());
      return ayatNumber == lastMarkedAyat;
    });

    if (indexToScroll != -1) {
      _scrollController.animateTo(
        indexToScroll * 240.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> toggleAyatMark(int surah, int ayat) async {
    final prefs = await SharedPreferences.getInstance();
    final key = generateAyatKey(surah, ayat);
    final isCurrentlyMarked = markedAyatKeys.contains(key);

    setState(() {
      if (isCurrentlyMarked) {
        markedAyatKeys.remove(key);
      } else {
        markedAyatKeys.add(key);
        lastMarkedAyat = ayat;
      }
    });

    await prefs.setStringList('marked_ayats', markedAyatKeys.toList());

    if (!isCurrentlyMarked) {
      await prefs.setString('last_marked_ayat_${widget.surahNumber}', key);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCurrentlyMarked
                ? 'Penanda dihapus dari $surahName ayat $ayat'
                : '$surahName ayat $ayat ditandai',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: Text(surahName),
      ),
      body: ResponsiveBody(
        child: isLoading
            ? EditorialStateView.loading(message: 'Memuat ayat pilihan...')
            : errorMessage != null
                ? EditorialStateView.error(
                    title: 'Ayat tidak dapat dimuat',
                    description: errorMessage!,
                    onRetry: fetchAyatDetail,
                  )
                : ayatList.isEmpty
                    ? EditorialStateView.empty(
                        icon: Icons.menu_book_outlined,
                        title: 'Ayat tidak ditemukan',
                        description:
                            'Data ayat pilihan untuk surah ini belum tersedia.',
                        actionLabel: 'Muat Ulang',
                        onAction: fetchAyatDetail,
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
                                    onPressed: fetchAyatDetail,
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
                              itemCount: ayatList.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final ayat = ayatList[index];
                                final ayatNumber = ayat['nomor'] is int
                                    ? ayat['nomor'] as int
                                    : int.tryParse(ayat['nomor'].toString()) ??
                                        0;
                                final audioUrl =
                                    ayat['audio']?.toString() ?? '';
                                final latinText =
                                    ayat['latin']?.toString() ?? '';
                                final key = generateAyatKey(
                                  widget.surahNumber,
                                  ayatNumber,
                                );
                                final isMarked = markedAyatKeys.contains(key);
                                final isThisPlaying =
                                    isPlaying && currentPlayingIndex == index;

                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: c.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isMarked ? c.accent : c.border,
                                      width: isMarked ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          VerseNumberBadge(
                                            number: ayatNumber.toString(),
                                            size: 38,
                                            highlighted: isMarked,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '$surahName · Ayat $ayatNumber',
                                                  style: AppTypography.body(
                                                    context,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    tabular: true,
                                                  ),
                                                ),
                                                if (isMarked)
                                                  Text(
                                                    'Ditandai',
                                                    style: AppTypography.body(
                                                      context,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: c.accent,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          EditorialIconButton(
                                            tooltip: isThisPlaying
                                                ? 'Jeda audio'
                                                : 'Putar audio ayat',
                                            backgroundColor: isThisPlaying
                                                ? c.heroGold
                                                : c.subtleSurface,
                                            icon: CrossFadeIcon(
                                              isActive: isThisPlaying,
                                              activeIcon: Icon(
                                                Icons.pause_rounded,
                                                size: 20,
                                                color: c.heroOnGold,
                                              ),
                                              inactiveIcon: Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 2,
                                                ),
                                                child: Icon(
                                                  Icons.play_arrow_rounded,
                                                  size: 22,
                                                  color: c.primary,
                                                ),
                                              ),
                                            ),
                                            onPressed: () => playAudio(
                                              audioUrl,
                                              ayatNumber,
                                              index,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          EditorialIconButton(
                                            tooltip: isMarked
                                                ? 'Hapus penanda ayat'
                                                : 'Tandai ayat',
                                            icon: CrossFadeIcon(
                                              isActive: isMarked,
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
                                            onPressed: () {
                                              HapticFeedback.selectionClick();
                                              toggleAyatMark(
                                                widget.surahNumber,
                                                ayatNumber,
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 16,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.subtleSurface,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          ayat['arab']?.toString() ??
                                              '[Teks Arab tidak tersedia]',
                                          softWrap: true,
                                          textAlign: TextAlign.right,
                                          textDirection: TextDirection.rtl,
                                          style: AppTypography.arabic(
                                            context,
                                            fontSize: 28,
                                          ),
                                        ),
                                      ),
                                      if (latinText.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          latinText,
                                          style: AppTypography.body(
                                            context,
                                            fontSize: 13.5,
                                            height: 1.55,
                                            color: c.textSecondary,
                                          ).copyWith(
                                            fontStyle: FontStyle.italic,
                                          ),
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
                                        ayat['indo']?.toString() ??
                                            '[Terjemahan tidak tersedia]',
                                        style: AppTypography.body(
                                          context,
                                          fontSize: 15,
                                          height: 1.65,
                                        ),
                                      ),
                                    ],
                                  ),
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
