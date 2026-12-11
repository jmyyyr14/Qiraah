import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';
import '../widget/editorial_components.dart';
import 'page_detail_surah.dart';

class PageListSurah extends StatefulWidget {
  const PageListSurah({super.key});

  @override
  State<PageListSurah> createState() => _PageListSurahState();
}

class _PageListSurahState extends State<PageListSurah> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _listData = [];
  List<dynamic> _filteredData = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final jsonStr =
          await rootBundle.loadString('assets/list_surah/list_surah.json');
      final List<dynamic> jsonData = jsonDecode(jsonStr) as List<dynamic>;

      final juz30Data = jsonData.where((surah) {
        final nomor = int.tryParse(surah['nomor'].toString()) ?? 0;
        return nomor >= 78 && nomor <= 114;
      }).toList();

      if (!mounted) return;
      setState(() {
        _listData = juz30Data;
        _filteredData = juz30Data;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar surah Juz Amma.';
      });
    }
  }

  void _searchList(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      setState(() => _filteredData = _listData);
      return;
    }

    final result = _listData.where((p) {
      final nama = p['nama'].toString().toLowerCase();
      final arti = p['arti'].toString().toLowerCase();
      final nomor = p['nomor'].toString().toLowerCase();
      return nama.contains(trimmed) ||
          arti.contains(trimmed) ||
          nomor.contains(trimmed);
    }).toList();

    setState(() => _filteredData = result);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: const Text('Juz Amma'),
        actions: [
          if (!_isLoading && _errorMessage == null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${_filteredData.length} surah',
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
        child: _isLoading
            ? EditorialStateView.loading(message: 'Memuat daftar surah...')
            : _errorMessage != null
                ? EditorialStateView.error(
                    title: 'Daftar surah tidak dapat dimuat',
                    description: _errorMessage!,
                    onRetry: _loadData,
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: TextField(
                          controller: _searchController,
                          onChanged: _searchList,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Cari nama, arti, atau nomor surah...',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: c.textSecondary,
                              size: 20,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? EditorialIconButton(
                                    tooltip: 'Hapus pencarian',
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: c.textSecondary,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      _searchList('');
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _filteredData.isEmpty
                            ? EditorialStateView.empty(
                                title: 'Surah tidak ditemukan',
                                description:
                                    'Tidak ada surah yang cocok dengan "${_searchController.text}".',
                                actionLabel: 'Reset Pencarian',
                                onAction: () {
                                  _searchController.clear();
                                  _searchList('');
                                },
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                itemCount: _filteredData.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = _filteredData[index];
                                  return _SurahListRow(
                                    nomor: item['nomor'].toString(),
                                    nama: item['nama'].toString(),
                                    arti: item['arti'].toString(),
                                    ayat: item['ayat'].toString(),
                                    asma: item['asma'].toString(),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PageDetailSurah(
                                            strId: item['nomor'].toString(),
                                            strSurah: item['nama'].toString(),
                                          ),
                                        ),
                                      );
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

class _SurahListRow extends StatelessWidget {
  final String nomor;
  final String nama;
  final String arti;
  final String ayat;
  final String asma;
  final VoidCallback onTap;

  const _SurahListRow({
    required this.nomor,
    required this.nama,
    required this.arti,
    required this.ayat,
    required this.asma,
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
            VerseNumberBadge(number: nomor, size: 42, highlighted: true),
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
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        asma,
                        textDirection: TextDirection.rtl,
                        style: AppTypography.arabic(
                          context,
                          fontSize: 19,
                          color: c.accent,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$arti · $ayat ayat',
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
