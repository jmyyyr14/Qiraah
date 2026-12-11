import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_config.dart';
import '../core/app_theme.dart';
import '../model/response_data_doa.dart';
import '../widget/editorial_components.dart';
import 'page_detail_doa.dart';

class PageListDoa extends StatefulWidget {
  const PageListDoa({super.key});

  @override
  State<PageListDoa> createState() => _PageListDoaState();
}

class _PageListDoaState extends State<PageListDoa> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: ApiConfig.connectionTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
    ),
  );

  List<ResponseDataDoa> doaList = [];
  List<ResponseDataDoa> filteredList = [];
  bool isLoading = true;
  String? errorMessage;
  bool isOfflineFallback = false;
  String query = '';
  Set<String> markedDoaIds = {};
  String? lastMarkedDoaId;

  @override
  void initState() {
    super.initState();
    fetchData();
    loadMarkedDoa();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<ResponseDataDoa> _filterByQuery(List<ResponseDataDoa> items) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return items;
    return items
        .where((doa) => (doa.doa ?? '').toLowerCase().contains(trimmed))
        .toList();
  }

  void _applyLoadedData(
    List<ResponseDataDoa> items, {
    required bool offlineFallback,
  }) {
    if (!mounted) return;
    doaList = items;
    setState(() {
      filteredList = _filterByQuery(items);
      isLoading = false;
      errorMessage = null;
      isOfflineFallback = offlineFallback;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) scrollToLastMarkedDoa();
    });
  }

  Future<void> fetchData() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
        isOfflineFallback = false;
      });
    }

    try {
      final response = await _dio.get(ApiConfig.baseUrl);
      if (response.statusCode == 200) {
        final rawData = response.data is String
            ? jsonDecode(response.data as String)
            : response.data;
        final List<dynamic> data = rawData is List ? rawData : <dynamic>[];
        final items = data.map((e) => ResponseDataDoa.fromJson(e)).toList();
        if (items.isNotEmpty) {
          _applyLoadedData(items, offlineFallback: false);
          return;
        }
      }
      throw Exception('Invalid response from server');
    } catch (_) {
      try {
        final jsonStr =
            await rootBundle.loadString('assets/doa_harian/doa_harian.json');
        final List<dynamic> data = jsonDecode(jsonStr) as List<dynamic>;
        final items = data.map((e) => ResponseDataDoa.fromJson(e)).toList();
        _applyLoadedData(items, offlineFallback: true);
      } catch (_) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
          errorMessage =
              'Gagal memuat data doa. Periksa koneksi internet Anda lalu coba lagi.';
        });
      }
    }
  }

  Future<void> loadMarkedDoa() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIds = prefs.getStringList('marked_doa_ids') ?? [];
    final lastMarkedId = prefs.getString('last_marked_doa');

    if (!mounted) return;
    setState(() {
      markedDoaIds = savedIds.toSet();
      lastMarkedDoaId = lastMarkedId;
    });
  }

  Future<void> toggleDoaMark(String doaId, String doaTitle) async {
    final prefs = await SharedPreferences.getInstance();
    final isCurrentlyMarked = markedDoaIds.contains(doaId);

    setState(() {
      if (isCurrentlyMarked) {
        markedDoaIds.remove(doaId);
      } else {
        markedDoaIds.add(doaId);
        lastMarkedDoaId = doaId;
      }
    });

    await prefs.setStringList('marked_doa_ids', markedDoaIds.toList());
    if (!isCurrentlyMarked) {
      await prefs.setString('last_marked_doa', doaId);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCurrentlyMarked
                ? "Penanda dihapus dari '$doaTitle'"
                : "'$doaTitle' ditandai",
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void scrollToLastMarkedDoa() {
    if (lastMarkedDoaId == null ||
        filteredList.isEmpty ||
        !_scrollController.hasClients) {
      return;
    }

    final indexToScroll =
        filteredList.indexWhere((doa) => doa.id == lastMarkedDoaId);
    if (indexToScroll != -1) {
      _scrollController.animateTo(
        indexToScroll * 80.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void updateSearch(String input) {
    setState(() {
      query = input;
      filteredList = _filterByQuery(doaList);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: const Text('Doa Harian'),
        actions: [
          if (!isLoading && errorMessage == null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${filteredList.length} doa',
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
        child: isLoading
            ? EditorialStateView.loading(message: 'Memuat daftar doa...')
            : errorMessage != null
                ? EditorialStateView.error(
                    title: 'Daftar doa tidak dapat dimuat',
                    description: errorMessage!,
                    onRetry: fetchData,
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
                                onPressed: fetchData,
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
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: TextField(
                          controller: _searchController,
                          onChanged: updateSearch,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Cari judul doa...',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: c.textSecondary,
                            ),
                            suffixIcon: query.isNotEmpty
                                ? EditorialIconButton(
                                    tooltip: 'Hapus pencarian',
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: c.textSecondary,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      updateSearch('');
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      Expanded(
                        child: filteredList.isEmpty
                            ? EditorialStateView.empty(
                                title: 'Doa tidak ditemukan',
                                description:
                                    'Tidak ada doa yang cocok dengan "$query".',
                                actionLabel: 'Reset Pencarian',
                                onAction: () {
                                  _searchController.clear();
                                  updateSearch('');
                                },
                              )
                            : RefreshIndicator(
                                onRefresh: fetchData,
                                color: c.primary,
                                child: ListView.separated(
                                  controller: _scrollController,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                  itemCount: filteredList.length,
                                  separatorBuilder: (_, __) =>
                                      Divider(height: 1, color: c.border),
                                  itemBuilder: (context, index) {
                                    final doa = filteredList[index];
                                    final doaId = doa.id ?? '${index + 1}';
                                    final isMarked =
                                        markedDoaIds.contains(doaId);

                                    return EditorialTap(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PageDetailDoa(
                                              doa: doa,
                                              isMarked: isMarked,
                                              onToggleMark: () => toggleDoaMark(
                                                doaId,
                                                doa.doa ?? 'Doa',
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            VerseNumberBadge(
                                              number: doaId,
                                              size: 40,
                                              highlighted: isMarked,
                                            ),
                                            const SizedBox(width: 14),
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
                                                      fontWeight: isMarked
                                                          ? FontWeight.w700
                                                          : FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    doa.ayat?.split('\n').first ??
                                                        '-',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    textDirection:
                                                        TextDirection.rtl,
                                                    style: AppTypography.arabic(
                                                      context,
                                                      fontSize: 16,
                                                      color: c.textSecondary,
                                                      height: 1.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            EditorialIconButton(
                                              tooltip: isMarked
                                                  ? 'Hapus penanda doa'
                                                  : 'Tandai doa',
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
                                                toggleDoaMark(
                                                  doaId,
                                                  doa.doa ?? 'Doa',
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
