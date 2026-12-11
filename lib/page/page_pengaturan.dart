import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../core/app_theme.dart';
import '../main.dart';
import '../widget/editorial_components.dart';

class PagePengaturan extends StatefulWidget {
  const PagePengaturan({super.key});

  @override
  State<PagePengaturan> createState() => _PagePengaturanState();
}

class _PagePengaturanState extends State<PagePengaturan>
    with WidgetsBindingObserver {
  static const String _notifEnabledKey = 'notif_enabled';
  static const String _notifRepeatDailyKey = 'notif_repeat_daily';
  static const String _notifScheduledAtKey = 'notif_scheduled_at_ms';

  bool notifEnabled = false;
  bool repeatDaily = false;
  TimeOfDay notifTime = const TimeOfDay(hour: 8, minute: 0);
  bool loading = true;
  Timer? _autoOffTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncNotificationState();
  }

  @override
  void dispose() {
    _autoOffTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNotificationState();
    }
  }

  Future<void> _syncNotificationState() async {
    configureLocalTimeZone();
    final prefs = await SharedPreferences.getInstance();

    final int? hour = prefs.getInt('notif_hour');
    final int? minute = prefs.getInt('notif_minute');
    if (hour != null && minute != null) {
      notifTime = TimeOfDay(hour: hour, minute: minute);
    }

    final savedRepeat = prefs.getBool(_notifRepeatDailyKey) ?? false;
    final scheduledAtMs = prefs.getInt(_notifScheduledAtKey);

    final details =
        await flutterLocalNotificationsPlugin.pendingNotificationRequests();
    final hasPending = details.any((r) => r.id == 0);

    bool active;
    if (!savedRepeat) {
      final hasExpired = scheduledAtMs != null &&
          DateTime.now().millisecondsSinceEpoch >= scheduledAtMs;
      if (!hasPending || hasExpired) {
        active = false;
        _autoOffTimer?.cancel();
        await prefs.setBool(_notifEnabledKey, false);
        await prefs.remove(_notifScheduledAtKey);
      } else {
        active = true;
        _armAutoOffTimer(scheduledAtMs);
      }
    } else {
      active = hasPending;
      await prefs.setBool(_notifEnabledKey, hasPending);
    }

    if (!mounted) return;
    setState(() {
      repeatDaily = savedRepeat;
      notifEnabled = active;
      loading = false;
    });
  }

  void _armAutoOffTimer(int? scheduledAtMs) {
    _autoOffTimer?.cancel();
    if (scheduledAtMs == null) return;
    final remaining =
        scheduledAtMs - DateTime.now().millisecondsSinceEpoch + 1500;
    if (remaining > 0 && remaining <= const Duration(hours: 2).inMilliseconds) {
      _autoOffTimer = Timer(
        Duration(milliseconds: remaining),
        _syncNotificationState,
      );
    }
  }

  Future<void> saveNotifTime(TimeOfDay time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notif_hour', time.hour);
    await prefs.setInt('notif_minute', time.minute);
  }

  Future<void> cancelNotification() async {
    _autoOffTimer?.cancel();
    await flutterLocalNotificationsPlugin.cancel(0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifEnabledKey, false);
    await prefs.remove(_notifScheduledAtKey);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notifikasi pengingat dinonaktifkan')),
      );
    }
  }

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_notif_channel',
        'Daily Notifications',
        channelDescription: 'Daily reminder notification',
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_stat_qiraah',
        color: Color(0xFFF0C75E),
        enableVibration: true,
        playSound: true,
        enableLights: true,
      ),
    );
  }

  Future<void> _scheduleWithMode(
    AndroidScheduleMode mode,
    tz.TZDateTime scheduledDate,
  ) async {
    await flutterLocalNotificationsPlugin.cancel(0);
    await flutterLocalNotificationsPlugin.zonedSchedule(
      0,
      'Pengingat Qiraah',
      'Waktunya membaca dan menghafal Al-Qur\'an.',
      scheduledDate,
      _notificationDetails(),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
    );
  }

  Future<void> scheduleDailyNotification() async {
    try {
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      final notifGranted =
          await androidPlugin?.requestNotificationsPermission() ?? true;
      if (!notifGranted) {
        _autoOffTimer?.cancel();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_notifEnabledKey, false);
        await prefs.remove(_notifScheduledAtKey);
        if (mounted) {
          setState(() => notifEnabled = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Izin notifikasi ditolak. Aktifkan izin notifikasi di pengaturan perangkat.',
              ),
              backgroundColor: context.colors.error,
            ),
          );
        }
        return;
      }

      final exactGranted =
          await androidPlugin?.requestExactAlarmsPermission() ?? false;
      final preferredMode = exactGranted
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      final scheduledDate = _nextInstanceOfNotifTime();

      try {
        await _scheduleWithMode(preferredMode, scheduledDate);
      } catch (_) {
        if (preferredMode == AndroidScheduleMode.exactAllowWhileIdle) {
          await _scheduleWithMode(
            AndroidScheduleMode.inexactAllowWhileIdle,
            scheduledDate,
          );
        } else {
          rethrow;
        }
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notifEnabledKey, true);
      await prefs.setBool(_notifRepeatDailyKey, repeatDaily);

      if (!repeatDaily) {
        final targetMs = scheduledDate.millisecondsSinceEpoch;
        await prefs.setInt(_notifScheduledAtKey, targetMs);
        _armAutoOffTimer(targetMs);
      } else {
        await prefs.remove(_notifScheduledAtKey);
        _autoOffTimer?.cancel();
      }

      if (mounted) {
        final label = repeatDaily
            ? 'Pengingat setiap hari aktif pukul ${notifTime.format(context)}'
            : 'Pengingat sekali aktif pukul ${notifTime.format(context)}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(label)),
        );
      }
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Gagal mengaktifkan notifikasi'),
            backgroundColor: context.colors.error,
          ),
        );
      }
    }
  }

  tz.TZDateTime _nextInstanceOfNotifTime() {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      notifTime.hour,
      notifTime.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.scaffold,
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ResponsiveBody(
        child: loading
            ? EditorialStateView.loading(message: 'Memuat pengaturan...')
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                children: [
                  const _SectionHeader(title: 'Tampilan'),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: ThemeController.instance,
                    builder: (context, mode, _) {
                      final isDark = mode == ThemeMode.dark;
                      return _SettingsCard(
                        child: SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          title: Text(
                            'Mode Gelap',
                            style: AppTypography.body(
                              context,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            isDark ? 'Aktif (Gelap)' : 'Aktif (Terang)',
                            style: AppTypography.body(
                              context,
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                          value: isDark,
                          activeTrackColor: c.primary,
                          onChanged: (value) {
                            HapticFeedback.selectionClick();
                            ThemeController.instance.setThemeMode(
                              value ? ThemeMode.dark : ThemeMode.light,
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  const _SectionHeader(title: 'Pengingat'),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          title: Text(
                            'Aktifkan Notifikasi',
                            style: AppTypography.body(
                              context,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            repeatDaily
                                ? 'Berulang setiap hari pada waktu yang dipilih'
                                : 'Aktif sekali, otomatis mati setelah muncul',
                            style: AppTypography.body(
                              context,
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                          value: notifEnabled,
                          activeTrackColor: c.primary,
                          onChanged: (value) {
                            HapticFeedback.selectionClick();
                            setState(() => notifEnabled = value);
                            if (value) {
                              scheduleDailyNotification();
                            } else {
                              cancelNotification();
                            }
                          },
                        ),
                        if (notifEnabled) ...[
                          Divider(height: 1, color: c.border),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.repeat_rounded,
                                  size: 20,
                                  color: c.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Frekuensi',
                                    style: AppTypography.body(
                                      context,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                _FrequencySegment(
                                  repeatDaily: repeatDaily,
                                  onChanged: (isDaily) {
                                    if (repeatDaily == isDaily) return;
                                    HapticFeedback.selectionClick();
                                    setState(() => repeatDaily = isDaily);
                                    scheduleDailyNotification();
                                  },
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: c.border),
                          EditorialTap(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: notifTime,
                              );
                              if (picked != null) {
                                setState(() => notifTime = picked);
                                await saveNotifTime(picked);
                                await scheduleDailyNotification();
                              }
                            },
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 20,
                                    color: c.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Waktu Notifikasi',
                                      style: AppTypography.body(
                                        context,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.subtleSurface,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: c.border,
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      notifTime.format(context),
                                      style: AppTypography.body(
                                        context,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: c.primary,
                                        tabular: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _SectionHeader(title: 'Tentang Aplikasi'),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    child: Column(
                      children: [
                        const _AboutRow(
                          icon: Icons.menu_book_outlined,
                          label: 'Nama Aplikasi',
                          value: 'Qiraah',
                        ),
                        Divider(height: 1, color: c.border),
                        const _AboutRow(
                          icon: Icons.info_outline_rounded,
                          label: 'Versi',
                          value: '1.1.0',
                          tabular: true,
                        ),
                        Divider(height: 1, color: c.border),
                        const _AboutRow(
                          icon: Icons.description_outlined,
                          label: 'Deskripsi',
                          value:
                              'Aplikasi edukasi Islami untuk membantu menghafal surah pendek, ayat pilihan, dan doa harian.',
                        ),
                        Divider(height: 1, color: c.border),
                        const _AboutRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Developer',
                          value: 'jmyyyr14',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FrequencySegment extends StatelessWidget {
  final bool repeatDaily;
  final ValueChanged<bool> onChanged;

  const _FrequencySegment({
    required this.repeatDaily,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final activeBg = isDark ? c.heroGold : c.primary;
    final activeFg = isDark ? c.heroOnGold : c.onPrimary;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.subtleSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SegmentChip(
            label: 'Sekali',
            selected: !repeatDaily,
            activeBg: activeBg,
            activeFg: activeFg,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 2),
          _SegmentChip(
            label: 'Setiap Hari',
            selected: repeatDaily,
            activeBg: activeBg,
            activeFg: activeFg,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeBg;
  final Color activeFg;
  final VoidCallback onTap;

  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.activeFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return EditorialTap(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      backgroundColor: selected ? activeBg : Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 38),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: AppTypography.body(
              context,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? activeFg : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: AppTypography.heading(context, fontSize: 17),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;

  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _AboutRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool tabular;

  const _AboutRow({
    required this.icon,
    required this.label,
    required this.value,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20, color: c.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.body(
                    context,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.body(
                    context,
                    fontSize: 14.5,
                    color: c.textPrimary,
                    tabular: tabular,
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
