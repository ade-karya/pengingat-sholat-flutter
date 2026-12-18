import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/formatters.dart';
import '../core/iterables.dart';
import '../data/islamic_calendar.dart';
import '../data/prayer_models.dart';
import '../data/progress_store.dart';
import '../data/schedule.dart';
import '../data/settings_store.dart';
import '../services/app_permissions.dart';
import '../services/location_service.dart';
import '../services/mosque_check_service.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';
import 'md_components.dart';
import 'prayer_style.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.settings,
    required this.progress,
    required this.permissions,
    this.onOpenSunnah,
    this.onOpenDalil,
    this.onOpenSettings,
    this.onOpenQibla,
  });

  final SettingsStore settings;
  final ProgressStore progress;
  final AppPermissions permissions;
  final VoidCallback? onOpenSunnah;
  final VoidCallback? onOpenDalil;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenQibla;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _ticker;
  int _now = DateTime.now().millisecondsSinceEpoch;

  String? _feedback;
  bool _feedbackPositive = true;
  Timer? _feedbackTimer;

  bool _showAllSchedule = false;
  int _celebrateKey = 0;
  bool _mosqueChecking = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now().millisecondsSinceEpoch);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _feedbackTimer?.cancel();
    super.dispose();
  }

  void _showFeedback(String message, {bool positive = true}) {
    _feedbackTimer?.cancel();
    setState(() {
      _feedback = message;
      _feedbackPositive = positive;
    });
    _feedbackTimer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  Future<void> _reschedule() async {
    await NotificationService.scheduleAll(widget.settings);
    await WidgetService.update(widget.settings);
  }

  Future<void> _requestGps() async {
    final message = await widget.permissions.requestLocation();
    if (!mounted) return;
    if (message != null) {
      _showFeedback(message, positive: false);
      return;
    }
    final result = await LocationService.refreshNow(widget.settings);
    if (!mounted) return;
    _showFeedback(
      result,
      positive: result.startsWith('Lokasi diperbarui') ||
          result.startsWith('Koordinat diperbarui'),
    );
    await _reschedule();
  }

  void _togglePrayer(PrayerKind kind, int at, bool isFriday, String dayKey) {
    if (_now < at) return;
    HapticFeedback.mediumImpact();
    final progress = widget.progress;
    final wasComplete = progress.completedCount(dayKey);
    if (progress.isDone(dayKey, kind)) {
      progress.undoDone(dayKey, kind);
      _showFeedback(
        'Catatan ${labelFor(kind, isFriday)} dibatalkan.',
        positive: false,
      );
    } else {
      progress.markDone(dayKey, kind);
      final gained = progress.awardXp(dayKey, kind, ProgressStore.xpManual);
      final nowComplete = progress.completedCount(dayKey);
      if (nowComplete > wasComplete) {
        final celebrated = progress.celebrateIfComplete(dayKey);
        if (celebrated) setState(() => _celebrateKey++);
        final buffer = StringBuffer(
          'Alhamdulillah, ${labelFor(kind, isFriday)} tercatat.',
        );
        if (gained > 0) buffer.write(' +$gained XP.');
        if (celebrated) {
          buffer.write(' Bonus lengkap +${ProgressStore.xpDailyBonus} XP!');
        }
        _showFeedback(buffer.toString());
      }
    }
    WidgetService.update(widget.settings);
  }

  Future<void> _checkMosqueNow() async {
    if (_mosqueChecking) return;
    final store = widget.settings;
    final dayStart = ScheduleBuilder.dayStartMillis(_now, store);
    final times = store.prayerTimesFor(dayStart);
    final todayWajib = <(PrayerKind, int)>[
      (PrayerKind.fajr, times.fajr),
      (PrayerKind.dhuhr, times.dhuhr),
      (PrayerKind.asr, times.asr),
      (PrayerKind.maghrib, times.maghrib),
      (PrayerKind.isha, times.isha),
    ];
    final candidate =
        todayWajib.lastOrNullWhere((entry) => entry.$2 <= _now);
    if (candidate == null) {
      _showFeedback('Belum masuk waktu shalat hari ini.', positive: false);
      return;
    }
    if (!await LocationService.hasPermission()) {
      _showFeedback(
        'Izinkan lokasi dulu agar masjid terdekat dapat dicari.',
        positive: false,
      );
      await _requestGps();
      return;
    }
    setState(() => _mosqueChecking = true);
    _showFeedback('Mencari lokasi dan masjid terdekat…');
    final result = await MosqueCheckService.checkNow(
      store: store,
      progress: widget.progress,
      kind: candidate.$1,
      dayStart: dayStart,
    );
    if (!mounted) return;
    setState(() {
      _mosqueChecking = false;
      if (result.celebratedNow) _celebrateKey++;
    });
    _showFeedback(
      result.message,
      positive: result.atMosque || result.xpGained > 0,
    );
    WidgetService.update(store);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.settings,
        widget.progress,
        widget.permissions,
      ]),
      builder: (context, _) {
        final store = widget.settings;
        final progress = widget.progress;
        final zone = store.timeZone;
        final now = _now;
        final dayStart = ScheduleBuilder.dayStartMillis(now, store);
        final dayKey = ProgressStore.dayKey(dayStart, zone);
        final times = store.prayerTimesFor(dayStart);
        final yesterdayIsha =
            store.prayerTimesFor(dayStart - 86400000).isha;
        final reminders = ScheduleBuilder.buildForDay(store, dayStart);
        final tomorrowReminders =
            ScheduleBuilder.buildForDay(store, dayStart + 86400000);
        final all = <Reminder>[...reminders, ...tomorrowReminders];
        final nextWajib = all.firstOrNullWhere(
          (r) => r.kind == ReminderKind.wajib && r.triggerMillis > now,
        );
        final nextAny =
            all.firstOrNullWhere((r) => r.triggerMillis > now);
        final nextSunnah = all.firstOrNullWhere(
          (r) => r.kind == ReminderKind.sunnah && r.triggerMillis > now,
        );
        final hijri =
            IslamicCalendar.islamicDateAt(now, zone, times.maghrib);
        final isFriday =
            tz.TZDateTime.fromMillisecondsSinceEpoch(zone, dayStart).weekday ==
                DateTime.friday;
        final completedCount = progress.completedCount(dayKey);
        final doneKinds = ProgressStore.wajib
            .where((kind) => progress.isDone(dayKey, kind))
            .toSet();
        final streak = progress.streak(dayKey);
        final week = progress.lastSevenDays(dayStart, zone);
        final totalXp = progress.totalXp();
        final levelInfo = XpRules.levelFor(totalXp);
        final mosqueNames = <PrayerKind, String?>{
          for (final kind in ProgressStore.wajib)
            kind: progress.mosqueNameFor(dayKey, kind),
        };
        final xpByKind = <PrayerKind, int>{
          for (final kind in ProgressStore.wajib)
            kind: progress.xpFor(dayKey, kind),
        };

        final todayWajib = <(PrayerKind, int)>[
          (PrayerKind.fajr, times.fajr),
          (PrayerKind.dhuhr, times.dhuhr),
          (PrayerKind.asr, times.asr),
          (PrayerKind.maghrib, times.maghrib),
          (PrayerKind.isha, times.isha),
        ];
        final previousWajib =
            todayWajib.lastOrNullWhere((entry) => entry.$2 <= now)?.$2 ??
                yesterdayIsha;
        final nextAt = nextWajib?.triggerMillis;
        final heroProgress = nextAt != null && nextAt > previousWajib
            ? ((now - previousWajib) / (nextAt - previousWajib))
                .clamp(0.0, 1.0)
            : 0.0;

        return Stack(
          children: <Widget>[
            ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 132),
              children: <Widget>[
                _HomeTopBar(
                  dayStart: dayStart,
                  zone: zone,
                  hijri: hijri.toString(),
                  areaLine: store.areaLine(),
                  countryCode: store.countryCode,
                  countryLabel: store.countryLabel(),
                  autoLocation: store.autoLocation,
                  streak: streak,
                  xp: totalXp,
                  onStreakTap: _showStreakInfo,
                  onSettings: widget.onOpenSettings,
                ),
                if (store.autoLocation && !widget.permissions.locationGranted)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: _LocationBanner(onRequestGps: _requestGps),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _NextPrayerHero(
                    nextWajib: nextWajib,
                    nextSunnah: nextSunnah,
                    nextAny: nextAny,
                    isFriday: isFriday,
                    now: now,
                    progress: heroProgress,
                    previousWajibMillis: previousWajib,
                    zone: zone,
                  ),
                ),
                if (!widget.permissions.exactAlarms)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: _ExactAlarmBanner(
                      onOpen: widget.permissions.requestExactAlarms,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Stack(
                    children: <Widget>[
                      _DailyMissionCard(
                        completedCount: completedCount,
                        doneKinds: doneKinds,
                        totalXp: totalXp,
                        levelInfo: levelInfo,
                        mosqueNames: mosqueNames,
                        xpByKind: xpByKind,
                        mosqueChecking: _mosqueChecking,
                        onMosqueCheck: _checkMosqueNow,
                        week: week,
                        isFriday: isFriday,
                        now: now,
                        times: todayWajib,
                        zone: zone,
                        nextWajib: nextWajib,
                        onToggle: (kind, at) =>
                            _togglePrayer(kind, at, isFriday, dayKey),
                      ),
                      if (_celebrateKey > 0)
                        Positioned.fill(
                          child: MdConfetti(trigger: _celebrateKey),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _QuickActions(
                    onOpenSunnah: widget.onOpenSunnah,
                    onOpenKiblat: widget.onOpenQibla,
                    onOpenDalil: widget.onOpenDalil,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _ScheduleCard(
                    reminders: reminders,
                    times: todayWajib,
                    nextWajib: nextWajib,
                    nextSunnah: nextSunnah,
                    expanded: _showAllSchedule,
                    onToggleExpand: () =>
                        setState(() => _showAllSchedule = !_showAllSchedule),
                    onReminderTap: _showReminder,
                    zone: zone,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(34, 18, 34, 0),
                  child: Text(
                    'Waktu dihitung dari posisi matahari untuk '
                    '${store.areaLine(includeDistrict: true)} '
                    '(${store.latitude.toStringAsFixed(4)}, '
                    '${store.longitude.toStringAsFixed(4)}). '
                    'Ikuti juga pengumuman masjid/otoritas setempat bila ada perbedaan.',
                    textAlign: TextAlign.center,
                    style: MdText.small.copyWith(fontSize: 11.5),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 104,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _feedback == null
                    ? const SizedBox.shrink(key: ValueKey<String>('no-feedback'))
                    : _FeedbackBubble(
                        key: ValueKey<String>(_feedback!),
                        message: _feedback!,
                        positive: _feedbackPositive,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showStreakInfo() {
    final progress = widget.progress;
    final totalXp = progress.totalXp();
    final levelInfo = XpRules.levelFor(totalXp);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        icon: const MdIconBadge(
          icon: Icons.local_fire_department,
          size: 50,
          container: MdColors.goldSoft,
          color: MdColors.orange,
        ),
        title: Text('Rangkaian & nilai', style: MdText.headline),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Rangkaian dihitung dari hari yang memiliki minimal satu shalat tercatat. '
                'Tujuannya menemani konsistensi, bukan menghakimi.',
                style: MdText.body,
              ),
              const SizedBox(height: 10),
              Text(
                'Total shalat tercatat: ${progress.totalCompleted()}',
                style: MdText.subtitle.copyWith(color: MdColors.blue),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  const Icon(Icons.star, size: 17, color: MdColors.gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$totalXp XP • Level ${levelInfo.level} — ${levelInfo.title}',
                      style: MdText.subtitle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  minHeight: 10,
                  value: levelInfo.progress.clamp(0.02, 1.0),
                  backgroundColor: MdColors.blueSoft,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(MdColors.gold),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                levelInfo.xpForNext > 0
                    ? '${levelInfo.xpIntoLevel}/${levelInfo.xpForNext} XP menuju level berikutnya'
                    : 'Level tertinggi sudah tercapai. Semoga istiqamah.',
                style: MdText.small,
              ),
              const SizedBox(height: 10),
              MdInfoNote(
                'Nilai: cek manual +${ProgressStore.xpManual} XP, terdeteksi di masjid '
                '+${ProgressStore.xpMosque} XP, melengkapi 5/5 bonus '
                '+${ProgressStore.xpDailyBonus} XP. Deteksi otomatis membaca lokasi pada '
                "rentang adzan sampai Ba'diyah selesai (Subuh ±20 mnt, Dzuhur ±35 mnt, "
                'Ashar ±25 mnt, Maghrib ±20 mnt, Isya ±30 mnt) hanya bila sakelar di '
                'Pengaturan diaktifkan beserta izin “selalu”.',
              ),
              const SizedBox(height: 8),
              const MdInfoNote(
                'Tidak ada leaderboard dan tidak ada akun. Nama masjid serta XP tersimpan '
                'hanya di perangkat; koordinat dikirim ke OpenStreetMap hanya saat pemeriksaan '
                'masjid. Jika rangkaian terputus, mulai lagi dari satu shalat—tidak ada hukuman.',
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _showReminder(Reminder reminder) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        icon: MdIconBadge(
          icon: reminder.kind == ReminderKind.wajib
              ? Icons.mosque
              : reminder.kind == ReminderKind.sunnah
                  ? Icons.auto_awesome
                  : Icons.alarm,
          size: 50,
        ),
        title: Text(reminder.title, style: MdText.headline),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  MdPill(Formatters.time(reminder.triggerMillis, widget.settings.timeZone)),
                  const SizedBox(width: 8),
                  Text(
                    switch (reminder.kind) {
                      ReminderKind.wajib => 'Waktu wajib',
                      ReminderKind.sunnah => 'Sunnah',
                      ReminderKind.preWajib => 'Persiapan',
                    },
                    style: MdText.small,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(reminder.body, style: MdText.body),
              if (reminder.note.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                MdQuoteBlock(reminder.note),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _FeedbackBubble extends StatelessWidget {
  const _FeedbackBubble({
    super.key,
    required this.message,
    required this.positive,
  });

  final String message;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: positive ? MdColors.blue : const Color(0xFF4A6572),
        borderRadius: BorderRadius.circular(18),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: MdColors.blueDeep.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Icon(
            positive ? Icons.check_circle : Icons.info,
            size: 19,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: MdText.subtitle.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.dayStart,
    required this.zone,
    required this.hijri,
    required this.areaLine,
    required this.countryCode,
    required this.countryLabel,
    required this.autoLocation,
    required this.streak,
    required this.xp,
    required this.onStreakTap,
    required this.onSettings,
  });

  final int dayStart;
  final tz.Location zone;
  final String hijri;
  final String areaLine;
  final String countryCode;
  final String countryLabel;
  final bool autoLocation;
  final int streak;
  final int xp;
  final VoidCallback onStreakTap;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final flag = _flag(countryCode);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Assalamu’alaikum', style: MdText.headline),
                const SizedBox(height: 2),
                Text(Formatters.dateLong(dayStart, zone), style: MdText.small),
                const SizedBox(height: 5),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (flag.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(flag, style: const TextStyle(fontSize: 15)),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.location_on,
                          size: 15,
                          color: MdColors.blue,
                        ),
                      ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  areaLine,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: MdText.label.copyWith(
                                    color: MdColors.blue,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (autoLocation) ...<Widget>[
                                const SizedBox(width: 6),
                                const MdTag(
                                  'AUTO',
                                  container: MdColors.blueSoft,
                                  contentColor: MdColors.blue,
                                ),
                              ],
                            ],
                          ),
                          if (countryLabel.isNotEmpty)
                            Text(
                              countryLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MdText.tiny,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(hijri, style: MdText.tiny),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              _Badge(
                icon: Icons.local_fire_department,
                value: '$streak',
                container: streak > 0 ? MdColors.goldSoft : MdColors.surfaceVariant,
                color: streak > 0 ? MdColors.orange : MdColors.muted,
                onTap: onStreakTap,
              ),
              const SizedBox(height: 6),
              _Badge(
                icon: Icons.star,
                value: '$xp XP',
                container: MdColors.blueSoft,
                color: MdColors.blue,
                iconColor: MdColors.gold,
                onTap: onStreakTap,
              ),
            ],
          ),
          const SizedBox(width: 8),
          Material(
            color: MdColors.surface,
            shape: CircleBorder(
              side: BorderSide(color: MdColors.line, width: 2),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onSettings,
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.settings, size: 21, color: MdColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _flag(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.length != 2) return '';
    final units = <int>[];
    for (final rune in normalized.runes) {
      if (rune < 0x41 || rune > 0x5A) return '';
      units.add(0x1F1E6 + (rune - 0x41));
    }
    return String.fromCharCodes(units);
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.value,
    required this.container,
    required this.color,
    this.iconColor,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final Color container;
  final Color color;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: container,
      shape: StadiumBorder(
        side: BorderSide(color: color.withValues(alpha: 0.12), width: 2),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 16, color: iconColor ?? color),
              const SizedBox(width: 4),
              Text(
                value,
                style: MdText.label.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.onRequestGps});

  final VoidCallback onRequestGps;

  @override
  Widget build(BuildContext context) {
    return MdCard(
      color: MdColors.tealSoft,
      border: Border.all(color: MdColors.teal.withValues(alpha: 0.3), width: 1.5),
      child: Row(
        children: <Widget>[
          const MdIconBadge(
            icon: Icons.my_location,
            container: Colors.white70,
            color: MdColors.teal,
            size: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Lokasi otomatis menyala', style: MdText.subtitle),
                Text(
                  'Izinkan lokasi agar waktu shalat diperbarui setiap aplikasi dibuka.',
                  style: MdText.small,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MdPill(
            'Izinkan',
            onTap: onRequestGps,
            container: MdColors.teal,
            contentColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _NextPrayerHero extends StatelessWidget {
  const _NextPrayerHero({
    required this.nextWajib,
    required this.nextSunnah,
    required this.nextAny,
    required this.isFriday,
    required this.now,
    required this.progress,
    required this.previousWajibMillis,
    required this.zone,
  });

  final Reminder? nextWajib;
  final Reminder? nextSunnah;
  final Reminder? nextAny;
  final bool isFriday;
  final int now;
  final double progress;
  final int previousWajibMillis;
  final tz.Location zone;

  @override
  Widget build(BuildContext context) {
    final name = nextWajib?.title.replaceFirst('Waktu Shalat ', '') ?? '—';
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[MdColors.blue, Color(0xFF6A88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: MdColors.blue.withValues(alpha: 0.35),
            offset: const Offset(8, 14),
            blurRadius: 22,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: <Widget>[
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Positioned(
              right: 20,
              bottom: -30,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MdColors.gold.withValues(alpha: 0.14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const MdTag(
                        'Sholat berikutnya',
                        container: Color(0x24FFFFFF),
                        contentColor: Colors.white,
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.notifications_active,
                              size: 14,
                              color: Color(0xFFFFE08A),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isFriday ? 'Jumat' : 'Hari ini',
                              style: MdText.tiny.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          child: Text(
                            name,
                            key: ValueKey<String>(name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: MdText.font,
                              fontWeight: FontWeight.w900,
                              fontSize: 36,
                              height: 1.05,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        nextWajib == null
                            ? '--:--'
                            : Formatters.time(nextWajib!.triggerMillis, zone),
                        style: const TextStyle(
                          fontFamily: MdText.font,
                          fontWeight: FontWeight.w900,
                          fontSize: 30,
                          height: 1.05,
                          color: Color(0xFFFFE08A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      _HeroPill(
                        icon: Icons.schedule,
                        text:
                            'dalam ${Formatters.compactCountdown(nextWajib?.triggerMillis, now)}',
                      ),
                      if (nextAny != null &&
                          nextAny!.kind == ReminderKind.preWajib) ...<Widget>[
                        const SizedBox(width: 8),
                        Text(
                          'Persiapan ${Formatters.time(nextAny!.triggerMillis, zone)}',
                          style: MdText.tiny.copyWith(
                            color: const Color(0xFFCDEBDA),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 12,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFFFE08A),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        Formatters.time(previousWajibMillis, zone),
                        style: MdText.tiny.copyWith(
                          color: const Color(0xFFCDEBDA),
                        ),
                      ),
                      Text(
                        nextWajib == null
                            ? ''
                            : Formatters.time(nextWajib!.triggerMillis, zone),
                        style: MdText.tiny.copyWith(
                          color: const Color(0xFFCDEBDA),
                        ),
                      ),
                    ],
                  ),
                  if (nextSunnah != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.auto_awesome,
                            size: 15,
                            color: Color(0xFFFFE08A),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Sunnah berikutnya • ${nextSunnah!.title} '
                              '${Formatters.time(nextSunnah!.triggerMillis, zone)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MdText.small.copyWith(
                                color: const Color(0xFFE8F5EE),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isFriday) ...<Widget>[
                    const SizedBox(height: 10),
                    Divider(color: Colors.white.withValues(alpha: 0.16)),
                    const SizedBox(height: 4),
                    Text(
                      'Jumat: Dzuhur diganti shalat Jumat 2 rakaat. Ba’diyah Jumat 4 rakaat (HR. Muslim 881).',
                      style: MdText.small.copyWith(
                        color: const Color(0xFFCDEBDA),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: const Color(0xFFFFE08A)),
          const SizedBox(width: 5),
          Text(
            text,
            style: MdText.label.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyMissionCard extends StatelessWidget {
  const _DailyMissionCard({
    required this.completedCount,
    required this.doneKinds,
    required this.totalXp,
    required this.levelInfo,
    required this.mosqueNames,
    required this.xpByKind,
    required this.mosqueChecking,
    required this.onMosqueCheck,
    required this.week,
    required this.isFriday,
    required this.now,
    required this.times,
    required this.zone,
    required this.nextWajib,
    required this.onToggle,
  });

  final int completedCount;
  final Set<PrayerKind> doneKinds;
  final int totalXp;
  final LevelInfo levelInfo;
  final Map<PrayerKind, String?> mosqueNames;
  final Map<PrayerKind, int> xpByKind;
  final bool mosqueChecking;
  final VoidCallback onMosqueCheck;
  final List<DayProgress> week;
  final bool isFriday;
  final int now;
  final List<(PrayerKind, int)> times;
  final tz.Location zone;
  final Reminder? nextWajib;
  final void Function(PrayerKind kind, int at) onToggle;

  @override
  Widget build(BuildContext context) {
    final message = completedCount >= 5
        ? 'Masya Allah, lengkap! Semoga istiqamah.'
        : completedCount >= 3
            ? 'Sudah lebih dari separuh. Sedikit lagi!'
            : completedCount > 0
                ? 'Satu langkah sudah berarti. Lanjutkan pelan-pelan.'
                : 'Mulai dari satu shalat. Yang kecil, dijaga terus-menerus, lebih dicintai Allah.';
    return MdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Misi hari ini', style: MdText.title.copyWith(fontSize: 18)),
                    const SizedBox(height: 2),
                    Text(
                      '$completedCount dari 5 shalat fardhu',
                      style: MdText.small,
                    ),
                  ],
                ),
              ),
              MdProgressRing(
                progress: completedCount / 5,
                size: 58,
                strokeWidth: 7,
                child: Text(
                  '$completedCount/5',
                  style: MdText.label.copyWith(color: MdColors.blue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              message,
              key: ValueKey<String>(message),
              style: MdText.small,
            ),
          ),
          const SizedBox(height: 10),
          _LevelProgressBar(totalXp: totalXp, levelInfo: levelInfo),
          const SizedBox(height: 12),
          for (final (kind, at) in times) ...<Widget>[
            _PrayerMissionRow(
              kind: kind,
              at: at,
              zone: zone,
              isFriday: isFriday,
              done: doneKinds.contains(kind),
              mosqueName: mosqueNames[kind],
              xp: xpByKind[kind] ?? 0,
              available: now >= at,
              isNext: nextWajib?.triggerMillis == at,
              onTap: () => onToggle(kind, at),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          MdButton(
            text: mosqueChecking ? 'Mencari masjid…' : 'Saya di masjid sekarang',
            onTap: onMosqueCheck,
            icon: Icons.my_location,
            enabled: !mosqueChecking,
            color: MdColors.teal,
          ),
          const SizedBox(height: 5),
          Text(
            'Membaca lokasi sekali untuk shalat yang waktunya sudah masuk, lalu mencari masjid '
            "(OpenStreetMap) dalam ±250 m. Paling pas ditekan pada rentang adzan sampai Ba'diyah.",
            textAlign: TextAlign.center,
            style: MdText.tiny,
          ),
          const MdDivider(height: 26),
          _WeekStrip(week: week),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: completedCount >= 5
                ? Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: MdColors.greenSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: MdColors.green.withValues(alpha: 0.22),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.auto_awesome,
                          size: 20,
                          color: MdColors.green,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Misi selesai. Terima kasih sudah menjaga shalat hari ini.',
                            style: MdText.small.copyWith(
                              color: MdColors.green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _LevelProgressBar extends StatelessWidget {
  const _LevelProgressBar({required this.totalXp, required this.levelInfo});

  final int totalXp;
  final LevelInfo levelInfo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(Icons.star, size: 15, color: MdColors.gold),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                'Level ${levelInfo.level} • ${levelInfo.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MdText.label.copyWith(
                  color: MdColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '$totalXp XP',
              style: MdText.label.copyWith(color: MdColors.blue),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: levelInfo.progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value.clamp(0.02, 1.0),
              minHeight: 10,
              backgroundColor: MdColors.blueSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(MdColors.gold),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          levelInfo.xpForNext > 0
              ? '${levelInfo.xpIntoLevel}/${levelInfo.xpForNext} XP menuju level ${levelInfo.level + 1}'
              : 'Level tertinggi tercapai',
          style: MdText.tiny,
        ),
      ],
    );
  }
}

class _PrayerMissionRow extends StatelessWidget {
  const _PrayerMissionRow({
    required this.kind,
    required this.at,
    required this.zone,
    required this.isFriday,
    required this.done,
    required this.mosqueName,
    required this.xp,
    required this.available,
    required this.isNext,
    required this.onTap,
  });

  final PrayerKind kind;
  final int at;
  final tz.Location zone;
  final bool isFriday;
  final bool done;
  final String? mosqueName;
  final int xp;
  final bool available;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = labelFor(kind, isFriday);
    final accent = prayerAccent(kind);
    final Color container = done
        ? MdColors.greenSoft
        : isNext
            ? MdColors.blueSoft
            : MdColors.surfaceVariant;
    final Color border = done
        ? MdColors.green.withValues(alpha: 0.3)
        : isNext
            ? MdColors.blue.withValues(alpha: 0.25)
            : MdColors.line;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: container,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: available || done ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            child: Row(
              children: <Widget>[
                MdIconBadge(
                  icon: prayerIcon(kind),
                  size: 40,
                  container: accent.withValues(alpha: done ? 0.2 : 0.13),
                  color: accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MdText.subtitle.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isNext && !done) ...<Widget>[
                            const SizedBox(width: 6),
                            const MdTag(
                              'Berikutnya',
                              container: MdColors.blue,
                              contentColor: Colors.white,
                            ),
                          ],
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          Text(
                            Formatters.time(at, zone),
                            style: MdText.label.copyWith(color: MdColors.blue),
                          ),
                          Text(
                            '  •  ${rakaatFor(kind, isFriday)} rakaat',
                            style: MdText.small,
                          ),
                        ],
                      ),
                      Text(
                        done && (mosqueName?.isNotEmpty ?? false)
                            ? 'di $mosqueName • +$xp XP — ketuk untuk membatalkan'
                            : done && xp > 0
                                ? 'Tercatat • +$xp XP — ketuk untuk membatalkan'
                                : done
                                    ? 'Tercatat — ketuk untuk membatalkan'
                                    : available
                                        ? 'Tandai setelah shalat • +10 XP'
                                        : 'Belum masuk waktu',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: MdText.tiny.copyWith(
                          color: done && (mosqueName?.isNotEmpty ?? false)
                              ? MdColors.green
                              : MdColors.muted,
                          fontWeight: done ? FontWeight.w800 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _CheckCircle(
                  checked: done,
                  enabled: available || done,
                  onTap: onTap,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({
    required this.checked,
    required this.enabled,
    required this.onTap,
  });

  final bool checked;
  final bool enabled;
  final VoidCallback onTap;

  static const double size = 46;

  @override
  Widget build(BuildContext context) {
    final container = checked
        ? MdColors.blue
        : enabled
            ? Colors.white
            : MdColors.surfaceVariant;
    final border = checked
        ? MdColors.blue
        : enabled
            ? MdColors.blue.withValues(alpha: 0.45)
            : MdColors.line;
    return AnimatedScale(
      scale: checked ? 1 : 0.94,
      duration: const Duration(milliseconds: 220),
      child: Material(
        color: container,
        shape: CircleBorder(side: BorderSide(color: border, width: 2.5)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: checked
                  ? Icon(Icons.check, size: size * 0.56, color: Colors.white)
                  : enabled
                      ? Container(
                          width: size * 0.24,
                          height: size * 0.24,
                          decoration: BoxDecoration(
                            color: MdColors.blue.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                        )
                      : Icon(
                          Icons.lock,
                          size: size * 0.4,
                          color: MdColors.muted,
                        ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.week});

  final List<DayProgress> week;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.local_fire_department,
              size: 15,
              color: MdColors.orange,
            ),
            const SizedBox(width: 4),
            Text(
              '7 hari terakhir',
              style: MdText.label.copyWith(color: MdColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            for (final day in week)
              Expanded(
                child: Column(
                  children: <Widget>[
                    Text(
                      day.label.length > 3
                          ? day.label.substring(0, 3)
                          : day.label,
                      maxLines: 1,
                      style: MdText.tiny.copyWith(
                        color: day.isToday ? MdColors.blue : MdColors.muted,
                        fontWeight:
                            day.isToday ? FontWeight.w800 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: day.count >= 5
                            ? MdColors.blue
                            : day.count > 0
                                ? MdColors.blueSoft
                                : MdColors.surfaceVariant,
                        border: day.isToday
                            ? Border.all(color: MdColors.blue, width: 2)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        day.count >= 5 ? '✓' : '${day.count}',
                        style: MdText.tiny.copyWith(
                          color: day.count >= 5
                              ? Colors.white
                              : day.count > 0
                                  ? MdColors.blue
                                  : MdColors.muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onOpenSunnah,
    required this.onOpenKiblat,
    required this.onOpenDalil,
  });

  final VoidCallback? onOpenSunnah;
  final VoidCallback? onOpenKiblat;
  final VoidCallback? onOpenDalil;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _QuickTile(
            label: 'Sunnah',
            caption: 'Rawatib & malam',
            icon: Icons.wb_sunny,
            container: MdColors.greenSoft,
            content: MdColors.green,
            onTap: onOpenSunnah,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _QuickTile(
            label: 'Kiblat',
            caption: "Arah Ka'bah",
            icon: Icons.explore,
            container: MdColors.lavenderSoft,
            content: MdColors.lavender,
            onTap: onOpenKiblat,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _QuickTile(
            label: 'Dalil',
            caption: "Qur'an & hadits",
            icon: Icons.menu_book,
            container: MdColors.goldSoft,
            content: const Color(0xFF8A5A00),
            onTap: onOpenDalil,
          ),
        ),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.label,
    required this.caption,
    required this.icon,
    required this.container,
    required this.content,
    required this.onTap,
  });

  final String label;
  final String caption;
  final IconData icon;
  final Color container;
  final Color content;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MdCard(
      padding: const EdgeInsets.all(11),
      radius: 18,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MdIconBadge(
            icon: icon,
            size: 36,
            container: container,
            color: content,
          ),
          const SizedBox(height: 8),
          Text(label, style: MdText.subtitle),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MdText.tiny,
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.reminders,
    required this.times,
    required this.nextWajib,
    required this.nextSunnah,
    required this.expanded,
    required this.onToggleExpand,
    required this.onReminderTap,
    required this.zone,
  });

  final List<Reminder> reminders;
  final List<(PrayerKind, int)> times;
  final Reminder? nextWajib;
  final Reminder? nextSunnah;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<Reminder> onReminderTap;
  final tz.Location zone;

  @override
  Widget build(BuildContext context) {
    final otherReminders =
        reminders.where((r) => r.kind != ReminderKind.wajib).toList();
    final sunnahCount =
        otherReminders.where((r) => r.kind == ReminderKind.sunnah).length;
    return MdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Jadwal hari ini', style: MdText.title),
                    const SizedBox(height: 2),
                    Text(
                      '5 waktu wajib • $sunnahCount pengingat sunnah',
                      style: MdText.small,
                    ),
                  ],
                ),
              ),
              MdPill(
                expanded ? 'Tutup' : 'Semua',
                icon: expanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                onTap: onToggleExpand,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              for (final (kind, at) in times)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: nextWajib?.triggerMillis == at
                          ? MdColors.blueSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: <Widget>[
                        Text(
                          kind.label,
                          maxLines: 1,
                          style: MdText.tiny.copyWith(
                            color: nextWajib?.triggerMillis == at
                                ? MdColors.blue
                                : MdColors.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.time(at, zone),
                          maxLines: 1,
                          style: MdText.mono.copyWith(
                            color: nextWajib?.triggerMillis == at
                                ? MdColors.blue
                                : MdColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (!expanded && nextSunnah != null) ...<Widget>[
            const SizedBox(height: 10),
            const Divider(height: 1, color: MdColors.line),
            const SizedBox(height: 9),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.auto_awesome,
                  size: 16,
                  color: MdColors.gold,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Sunnah berikutnya: ${nextSunnah!.title} • '
                    '${Formatters.time(nextSunnah!.triggerMillis, zone)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: MdText.small,
                  ),
                ),
              ],
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: expanded
                ? Column(
                    children: <Widget>[
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: MdColors.line),
                      const SizedBox(height: 4),
                      if (otherReminders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            'Belum ada pengingat sunnah aktif hari ini.',
                            style: MdText.small,
                          ),
                        )
                      else
                        for (final reminder in otherReminders)
                          _ReminderRow(
                            reminder: reminder,
                            zone: zone,
                            onTap: () => onReminderTap(reminder),
                          ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.reminder,
    required this.zone,
    required this.onTap,
  });

  final Reminder reminder;
  final tz.Location zone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSunnah = reminder.kind == ReminderKind.sunnah;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: MdColors.line, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 43,
                  child: Text(
                    Formatters.time(reminder.triggerMillis, zone),
                    style: MdText.label.copyWith(color: MdColors.blue),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        reminder.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MdText.subtitle.copyWith(fontSize: 13),
                      ),
                      Text(
                        reminder.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MdText.small.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                MdTag(
                  isSunnah ? 'Sunnah' : 'Persiapan',
                  container: isSunnah ? MdColors.goldSoft : MdColors.surfaceVariant,
                  contentColor:
                      isSunnah ? const Color(0xFF8A5A00) : MdColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExactAlarmBanner extends StatelessWidget {
  const _ExactAlarmBanner({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return MdCard(
      color: const Color(0xFFFFE1DE),
      border: Border.all(
        color: const Color(0xFFB3261E).withValues(alpha: 0.35),
        width: 1.5,
      ),
      child: Row(
        children: <Widget>[
          const MdIconBadge(
            icon: Icons.alarm_off,
            size: 40,
            container: Colors.white70,
            color: Color(0xFFB3261E),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Alarm tepat waktu belum aktif',
                  style: MdText.subtitle.copyWith(
                    color: const Color(0xFF410002),
                  ),
                ),
                Text(
                  'Aktifkan “Alarms & reminders” agar pengingat tidak tertunda.',
                  style: MdText.small.copyWith(
                    color: const Color(0xFF410002),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MdPill(
            'Aktifkan',
            onTap: onOpen,
            container: const Color(0xFFB3261E),
            contentColor: Colors.white,
          ),
        ],
      ),
    );
  }
}
