import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/formatters.dart';
import '../core/iterables.dart';
import '../data/dalil_data.dart';
import '../data/islamic_calendar.dart';
import '../data/prayer_models.dart';
import '../data/schedule.dart';
import '../data/settings_store.dart';
import '../data/sunnah_data.dart';
import 'md_components.dart';
import 'prayer_style.dart';

class SunnahScreen extends StatefulWidget {
  const SunnahScreen({
    super.key,
    required this.settings,
    this.onChanged,
  });

  final SettingsStore settings;
  final VoidCallback? onChanged;

  @override
  State<SunnahScreen> createState() => _SunnahScreenState();
}

class _SunnahScreenState extends State<SunnahScreen> {
  String _expandedCategory = 'rawatib';
  String? _expandedItem;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final store = widget.settings;
        final now = DateTime.now().millisecondsSinceEpoch;
        final zone = store.timeZone;
        final dayStart = ScheduleBuilder.dayStartMillis(now, store);
        final times = store.prayerTimesFor(dayStart);
        final nextTodayTomorrow = <Reminder>[
          ...ScheduleBuilder.buildForDay(store, dayStart,
              forceIncludeAll: true),
          ...ScheduleBuilder.buildForDay(store, dayStart + 86400000,
              forceIncludeAll: true),
        ].where((r) => r.kind == ReminderKind.sunnah).toList();
        final activeNext = <Reminder>[
          ...ScheduleBuilder.buildForDay(store, dayStart),
          ...ScheduleBuilder.buildForDay(store, dayStart + 86400000),
        ].firstOrNullWhere(
          (r) => r.kind == ReminderKind.sunnah && r.triggerMillis > now,
        );
        final enabledCount = SunnahInfo.allScheduled
            .where((info) => store.isSunnahEnabled(info.id))
            .length;

        String? nextTimeFor(String id) {
          final same = nextTodayTomorrow.firstOrNullWhere(
            (r) => r.id.startsWith('sunnah_${id}_') && r.triggerMillis > now,
          );
          return same == null ? null : Formatters.time(same.triggerMillis, zone);
        }

        final referenceNightDay =
            now < times.fajr ? dayStart : dayStart + 86400000;
        final lastThirdStart =
            ScheduleBuilder.lastThirdStartFor(store, referenceNightDay);
        final nightFajr = referenceNightDay == dayStart
            ? times.fajr
            : store.prayerTimesFor(referenceNightDay).fajr;
        final nightMaghrib = referenceNightDay == dayStart
            ? store.prayerTimesFor(dayStart - 86400000).maghrib
            : times.maghrib;
        final tahajjudOptions = <(int, int)>[];
        for (final offset in TahajjudTiming.offsetOptionsMinutes) {
          final at = TahajjudTiming.triggerMillis(
            lastThirdStart,
            nightFajr,
            offset,
          );
          if (at != null) tahajjudOptions.add((offset, at));
        }
        final hijriTonight =
            IslamicCalendar.islamicDateOnNightOf(dayStart, zone);

        return ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 132),
          children: <Widget>[
            const MdPageHeader(
              eyebrow: 'Rawatib & Sunnah',
              title: 'Shalat Sunnah',
              subtitle:
                  'Dipilih per kategori agar mudah dipindai. Buka kategori untuk melihat waktu, '
                  'dalil, dan cara para sahabat menjaganya.',
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: MdCard(
                color: MdColors.greenSoft,
                border: Border.all(
                  color: MdColors.green.withValues(alpha: 0.22),
                  width: 1.5,
                ),
                child: Row(
                  children: <Widget>[
                    const MdIconBadge(
                      icon: Icons.notifications_active,
                      size: 44,
                      container: Colors.white70,
                      color: MdColors.green,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('$enabledCount pengingat aktif',
                              style: MdText.subtitle.copyWith(
                                color: MdColors.green,
                                fontWeight: FontWeight.w800,
                              )),
                          Text(
                            'dari ${SunnahInfo.allScheduled.length} shalat sunnah terjadwal',
                            style: MdText.small,
                          ),
                        ],
                      ),
                    ),
                    if (activeNext != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text('Berikutnya', style: MdText.tiny),
                          Text(
                            Formatters.time(activeNext.triggerMillis, zone),
                            style: MdText.headline.copyWith(
                              color: MdColors.green,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (final category in SunnahCategories.all) ...<Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: _SunnahCategoryCard(
                  category: category,
                  expanded: _expandedCategory == category.id,
                  onToggle: () => setState(() {
                    _expandedCategory =
                        _expandedCategory == category.id ? '' : category.id;
                  }),
                  store: store,
                  onChanged: widget.onChanged,
                  nextTimeFor: nextTimeFor,
                  expandedItem: _expandedItem,
                  onToggleItem: (id) => setState(() {
                    _expandedItem = _expandedItem == id ? null : id;
                  }),
                  times: times,
                  lastThirdStart: lastThirdStart,
                  nightFajr: nightFajr,
                  nightMaghrib: nightMaghrib,
                  tahajjudOptions: tahajjudOptions,
                  hijriTonight: hijriTonight,
                  zone: zone,
                ),
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: MdInfoNote(
                "Penggolongan mu'akkad/ghairu mu'akkad mengikuti pendapat jumhur ulama. "
                'Perbedaan furu’iyah adalah khazanah — pilih yang paling sesuai dengan keyakinan '
                'dan bimbingan guru Anda.',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SunnahCategoryCard extends StatelessWidget {
  const _SunnahCategoryCard({
    required this.category,
    required this.expanded,
    required this.onToggle,
    required this.store,
    required this.onChanged,
    required this.nextTimeFor,
    required this.expandedItem,
    required this.onToggleItem,
    required this.times,
    required this.lastThirdStart,
    required this.nightFajr,
    required this.nightMaghrib,
    required this.tahajjudOptions,
    required this.hijriTonight,
    required this.zone,
  });

  final SunnahCategory category;
  final bool expanded;
  final VoidCallback onToggle;
  final SettingsStore store;
  final VoidCallback? onChanged;
  final String? Function(String id) nextTimeFor;
  final String? expandedItem;
  final ValueChanged<String> onToggleItem;
  final PrayerTimes times;
  final int lastThirdStart;
  final int nightFajr;
  final int nightMaghrib;
  final List<(int, int)> tahajjudOptions;
  final HijriDate hijriTonight;
  final tz.Location zone;

  @override
  Widget build(BuildContext context) {
    final infos = category.infoIds
        .map(SunnahInfo.byId)
        .whereType<SunnahInfo>()
        .toList();
    final activeCount =
        infos.where((info) => info.scheduled && store.isSunnahEnabled(info.id)).length;
    final scheduledCount = infos.where((info) => info.scheduled).length;
    return MdCard(
      padding: EdgeInsets.zero,
      border: Border.all(
        color: expanded
            ? MdColors.blue.withValues(alpha: 0.35)
            : MdColors.line,
        width: 1.5,
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: <Widget>[
                  MdIconBadge(
                    icon: categoryIcon(category),
                    size: 46,
                    container: expanded ? MdColors.blueSoft : MdColors.surfaceVariant,
                    color: expanded ? MdColors.blue : MdColors.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(category.title, style: MdText.title),
                        const SizedBox(height: 2),
                        Text(
                          category.subtitle,
                          maxLines: expanded ? 3 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: MdText.small,
                        ),
                        if (scheduledCount > 0) ...<Widget>[
                          const SizedBox(height: 5),
                          Text(
                            '$activeCount dari $scheduledCount pengingat aktif',
                            style: MdText.tiny.copyWith(
                              color: MdColors.blue,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  MdExpandChevron(expanded: expanded),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _PracticeSection(practices: category.practices),
                        const SizedBox(height: 12),
                        const Divider(height: 1, color: MdColors.line),
                        const SizedBox(height: 8),
                        Text(
                          'Pengingat & detail',
                          style: MdText.label.copyWith(color: MdColors.muted),
                        ),
                        const SizedBox(height: 4),
                        for (final info in infos) ...<Widget>[
                          _SunnahItem(
                            info: info,
                            enabled: store.isSunnahEnabled(info.id),
                            onEnabledChange: (value) {
                              store.setSunnahEnabled(info.id, value);
                              onChanged?.call();
                            },
                            expanded: expandedItem == info.id,
                            onToggle: () => onToggleItem(info.id),
                            nextTime: nextTimeFor(info.id),
                            store: store,
                            onChanged: onChanged,
                            times: times,
                            lastThirdStart: lastThirdStart,
                            nightFajr: nightFajr,
                            nightMaghrib: nightMaghrib,
                            tahajjudOptions: tahajjudOptions,
                            hijriTonight: hijriTonight,
                            zone: zone,
                          ),
                          if (info != infos.last) const SizedBox(height: 7),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _PracticeSection extends StatefulWidget {
  const _PracticeSection({required this.practices});

  final List<SahabatPractice> practices;

  @override
  State<_PracticeSection> createState() => _PracticeSectionState();
}

class _PracticeSectionState extends State<_PracticeSection> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final visible =
        _showAll ? widget.practices : widget.practices.take(2).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MdColors.goldSoft.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: MdColors.gold.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.auto_awesome, size: 17, color: Color(0xFF8A5A00)),
              const SizedBox(width: 6),
              Text(
                'Praktik para sahabat',
                style: MdText.subtitle.copyWith(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 7),
          for (var i = 0; i < visible.length; i++) ...<Widget>[
            if (i > 0) ...<Widget>[
              const SizedBox(height: 8),
              const Divider(height: 1, color: Color(0x22000000)),
              const SizedBox(height: 8),
            ],
            Text(
              visible[i].title,
              style: MdText.subtitle.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(visible[i].detail, style: MdText.small),
            const SizedBox(height: 3),
            Row(
              children: <Widget>[
                const Icon(Icons.verified, size: 13, color: Color(0xFF8A5A00)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    visible[i].source,
                    style: MdText.tiny.copyWith(
                      color: const Color(0xFF8A5A00),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (widget.practices.length > 2)
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                alignment: Alignment.centerLeft,
              ),
              child: Text(
                _showAll
                    ? 'Ringkas praktik'
                    : 'Lihat ${widget.practices.length - 2} praktik lain',
                style: MdText.label.copyWith(color: MdColors.blue),
              ),
            ),
        ],
      ),
    );
  }
}

class _SunnahItem extends StatelessWidget {
  const _SunnahItem({
    required this.info,
    required this.enabled,
    required this.onEnabledChange,
    required this.expanded,
    required this.onToggle,
    required this.nextTime,
    required this.store,
    required this.onChanged,
    required this.times,
    required this.lastThirdStart,
    required this.nightFajr,
    required this.nightMaghrib,
    required this.tahajjudOptions,
    required this.hijriTonight,
    required this.zone,
  });

  final SunnahInfo info;
  final bool enabled;
  final ValueChanged<bool> onEnabledChange;
  final bool expanded;
  final VoidCallback onToggle;
  final String? nextTime;
  final SettingsStore store;
  final VoidCallback? onChanged;
  final PrayerTimes times;
  final int lastThirdStart;
  final int nightFajr;
  final int nightMaghrib;
  final List<(int, int)> tahajjudOptions;
  final HijriDate hijriTonight;
  final tz.Location zone;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: expanded ? MdColors.surfaceVariant : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expanded
              ? MdColors.blue.withValues(alpha: 0.24)
              : MdColors.line,
          width: 1.5,
        ),
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      MdIconBadge(
                        icon: sunnahIcon(info),
                        size: 40,
                        container: enabled ? MdColors.blueSoft : MdColors.surfaceVariant,
                        color: enabled ? MdColors.blue : MdColors.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              info.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: MdText.subtitle,
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 5,
                              runSpacing: 3,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                if (nextTime != null) MdPill(nextTime!),
                                Text(
                                  info.rakaatText,
                                  style: MdText.small.copyWith(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (info.scheduled)
                        Switch(
                          value: enabled,
                          onChanged: onEnabledChange,
                          activeThumbColor: MdColors.blue,
                        )
                      else
                        const MdTag(
                          'Edukasi',
                          container: MdColors.goldSoft,
                          contentColor: Color(0xFF8A5A00),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          info.hukum,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MdText.small,
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 20,
                        color: MdColors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(11, 0, 11, 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const SizedBox(height: 2),
                        const Divider(height: 1, color: MdColors.line),
                        const SizedBox(height: 9),
                        Text(
                          'Waktu',
                          style: MdText.label.copyWith(color: MdColors.blue),
                        ),
                        const SizedBox(height: 2),
                        Text(info.windowText, style: MdText.body),
                        if (info.id == 'dhuha') ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            'Hari ini: Syuruq ${Formatters.time(times.sunrise, zone)}, '
                            'pengingat Dhuha ${Formatters.time(times.sunrise + 20 * 60000, zone)}, '
                            'berhenti ±10 menit sebelum Dzuhur '
                            '(${Formatters.time(times.dhuhr - 10 * 60000, zone)}).',
                            style: MdText.small,
                          ),
                        ],
                        if (info.id == 'tahajjud') ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            'Malam ini: Maghrib ${Formatters.time(nightMaghrib, zone)} → '
                            'Subuh ${Formatters.time(nightFajr, zone)}. '
                            'Awal sepertiga malam terakhir sekitar '
                            '${Formatters.time(lastThirdStart, zone)}.',
                            style: MdText.small,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Pilihan di bawah dihitung dari awal sepertiga malam tersebut — bukan jam tetap — '
                            'sehingga ikut menyesuaikan lokasi dan panjang malam.',
                            style: MdText.small,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Jam pengingat Tahajjud:',
                            style: MdText.label.copyWith(color: MdColors.ink),
                          ),
                          const SizedBox(height: 6),
                          for (final (offset, at) in tahajjudOptions) ...<Widget>[
                            _TahajjudOptionRow(
                              label: _tahajjudOffsetLabel(offset),
                              time: Formatters.time(at, zone),
                              selected: store.tahajjudOffsetMinutes == offset,
                              onTap: () {
                                store.updateTahajjudOffset(offset);
                                onChanged?.call();
                              },
                            ),
                            const SizedBox(height: 7),
                          ],
                          if (tahajjudOptions.isEmpty)
                            Text(
                              'Malam ini jendela sepertiga malam terlalu pendek untuk pengingat. '
                              'Pengingat Tahajjud dilewati sampai malam berikutnya.',
                              style: MdText.small.copyWith(color: Colors.red),
                            )
                          else if (!tahajjudOptions.any((option) =>
                              option.$1 == store.tahajjudOffsetMinutes))
                            Text(
                              'Pilihan tersimpan (+${store.tahajjudOffsetMinutes} menit) melewati batas Subuh '
                              'malam ini. Pilih salah satu waktu di atas agar pengingat tetap terjadwal.',
                              style: MdText.small.copyWith(color: Colors.red),
                            ),
                        ],
                        if (info.id == 'tarawih') ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            hijriTonight.month == 9
                                ? 'Malam ini tanggal Islam $hijriTonight (sejak Maghrib) — pengingat Tarawih '
                                    'aktif setelah Isya bila diaktifkan.'
                                : 'Malam ini tanggal Islam $hijriTonight (sejak Maghrib). Pengingat Tarawih '
                                    'hanya muncul pada malam bulan Ramadhan (tanggal tabular; awal Ramadhan '
                                    'mengikuti sidang isbat pemerintah).',
                            style: MdText.small,
                          ),
                        ],
                        const SizedBox(height: 8),
                        MdQuoteBlock('Keutamaan: ${info.virtue}'),
                        if (info.id == 'istikharah') ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            'Doa Istikharah (HR. Bukhari 6382)',
                            style: MdText.label.copyWith(color: MdColors.blue),
                          ),
                          const SizedBox(height: 6),
                          const MdArabicText(IstikharahDoa.arabic, fontSize: 19),
                          const SizedBox(height: 6),
                          const MdQuoteBlock(IstikharahDoa.translation),
                          const SizedBox(height: 4),
                          Text('Latin: ${IstikharahDoa.latin}', style: MdText.small),
                        ],
                        ..._dalilFor(info),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  static String _tahajjudOffsetLabel(int offset) => switch (offset) {
        0 => 'Awal sepertiga malam',
        30 => '30 menit sesudahnya',
        60 => '1 jam sesudahnya',
        90 => '1 jam 30 menit sesudahnya',
        _ => '$offset menit sesudahnya',
      };

  List<Widget> _dalilFor(SunnahInfo info) {
    final prefix = switch (info.id) {
      'qabliyah_subuh' => 'Dua rakaat sebelum Subuh',
      'qabliyah_dhuhr' ||
      'badiyah_dhuhr' ||
      'badiyah_maghrib' ||
      'badiyah_isya' =>
        '12 rakaat',
      'qabliyah_ashar' => 'Empat rakaat sebelum Ashar',
      'qabliyah_maghrib' => 'Dua rakaat sebelum Maghrib',
      'badiyah_jumat' => 'Shalat empat rakaat setelah Jumat',
      'dhuha' => 'Dhuha:',
      'tahajjud' => 'Qiyamul Lail',
      'witir' => 'Witir itu',
      'tarawih' => 'Tarawih',
      'tahiyatul_masjid' => 'Tahiyatul',
      'istikharah' => 'Istikharah',
      'kusuf' => 'Shalat gerhana',
      _ => null,
    };
    if (prefix == null) return const <Widget>[];
    final dalil = DalilData.all
        .firstOrNullWhere((d) => d.title.startsWith(prefix));
    if (dalil == null) return const <Widget>[];
    return <Widget>[
      const SizedBox(height: 9),
      _DalilBlock(dalil),
    ];
  }
}

class _TahajjudOptionRow extends StatelessWidget {
  const _TahajjudOptionRow({
    required this.label,
    required this.time,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String time;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? MdColors.blueSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? MdColors.blue.withValues(alpha: 0.4)
              : MdColors.line,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
          child: RadioGroup<bool>(
            groupValue: selected,
            onChanged: (_) => onTap(),
            child: Row(
              children: <Widget>[
                Radio<bool>(
                  value: true,
                  activeColor: MdColors.blue,
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    label,
                    style: MdText.subtitle.copyWith(
                      color: selected ? MdColors.blue : MdColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : MdColors.blueSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    time,
                    style: MdText.label.copyWith(
                      color: MdColors.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DalilBlock extends StatelessWidget {
  const _DalilBlock(this.dalil);

  final Dalil dalil;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MdColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MdColors.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(dalil.title, style: MdText.subtitle),
          const SizedBox(height: 6),
          MdArabicText(dalil.arabic, fontSize: 19),
          const SizedBox(height: 6),
          Text(
            dalil.translation,
            style: MdText.body.copyWith(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              const Icon(Icons.verified, size: 14, color: MdColors.blue),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${dalil.source} • ${dalil.grade}',
                  style: MdText.small,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
