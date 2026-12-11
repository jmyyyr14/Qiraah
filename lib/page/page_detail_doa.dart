import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';
import '../model/response_data_doa.dart';
import '../widget/editorial_components.dart';

class PageDetailDoa extends StatefulWidget {
  final ResponseDataDoa doa;
  final bool isMarked;
  final Function onToggleMark;

  const PageDetailDoa({
    super.key,
    required this.doa,
    this.isMarked = false,
    required this.onToggleMark,
  });

  @override
  State<PageDetailDoa> createState() => _PageDetailDoaState();
}

class _PageDetailDoaState extends State<PageDetailDoa> {
  late bool isMarked;

  @override
  void initState() {
    super.initState();
    isMarked = widget.isMarked;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: Text(widget.doa.doa ?? 'Detail Doa'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: EditorialIconButton(
              tooltip: isMarked ? 'Hapus penanda doa' : 'Tandai doa',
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
                setState(() => isMarked = !isMarked);
                widget.onToggleMark();
              },
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                decoration: BoxDecoration(
                  color: c.subtleSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isMarked ? c.accent : c.border,
                    width: isMarked ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  widget.doa.ayat ?? '',
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: AppTypography.arabic(context, fontSize: 28),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Bacaan Latin',
                style: AppTypography.body(
                  context,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.doa.latin ?? '',
                style: AppTypography.body(
                  context,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  height: 1.7,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Divider(height: 1, color: c.border),
              const SizedBox(height: 20),
              Text(
                'Terjemahan',
                style: AppTypography.body(
                  context,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.doa.artinya ?? '',
                style: AppTypography.body(
                  context,
                  fontSize: 15.5,
                  height: 1.7,
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
