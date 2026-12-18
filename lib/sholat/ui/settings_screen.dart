import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/cities.dart';
import '../data/location_details.dart';
import '../data/prayer_models.dart';
import '../data/settings_store.dart';
import '../services/app_permissions.dart';
import '../services/background_service.dart';
import '../services/location_service.dart';
import '../services/update_service.dart';
import 'md_components.dart';
import 'prayer_style.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.permissions,
    this.onChanged,
    this.onOpenQibla,
  });

  final SettingsStore settings;
  final AppPermissions permissions;
  final VoidCallback? onChanged;
  final VoidCallback? onOpenQibla;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _gpsMessage;

  Future<void> _refreshGps() async {
    final message = await widget.permissions.requestLocation();
    if (!mounted) return;
    if (message != null) {
      setState(() => _gpsMessage = message);
      return;
    }
    final result = await LocationService.refreshNow(widget.settings);
    if (!mounted) return;
    setState(() => _gpsMessage = result);
    widget.onChanged?.call();
  }

  Future<void> _requestMosquePermission() async {
    final message = await widget.permissions.requestMosqueLocation();
    if (!mounted) return;
    setState(() => _gpsMessage = message);
  }

  Future<void> _pickCity() async {
    final city = await showDialog<City>(
      context: context,
      builder: (context) => _CityPickerDialog(
        selectedName: widget.settings.cityName,
        isGps: widget.settings.isGps,
      ),
    );
    if (city == null) return;
    widget.settings.setCity(city);
    widget.onChanged?.call();
  }

  Future<void> _pickMethod() async {
    final method = await showDialog<CalculationMethod>(
      context: context,
      builder: (context) => _MethodDialog(selected: widget.settings.method),
    );
    if (method == null) return;
    widget.settings.updateMethod(method);
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.settings,
        widget.permissions,
      ]),
      builder: (context, _) {
        final store = widget.settings;
        final permissions = widget.permissions;
        final mosqueStatus = !store.mosqueCheckEnabled
            ? 'Nonaktif — lokasi tidak dibaca pada jam shalat.'
            : permissions.backgroundLocationGranted
                ? 'Izin “selalu” aktif: lokasi dibaca pada rentang shalat wajib.'
                : permissions.locationGranted
                    ? 'Baru izin “saat aplikasi dibuka”. Izinkan “selalu” agar deteksi berjalan pada jam shalat.'
                    : 'Izin lokasi belum diberikan.';

        return ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 132),
          children: <Widget>[
            const MdPageHeader(
              eyebrow: 'Preferensi',
              title: 'Pengaturan',
              subtitle:
                  'Sesuaikan lokasi, metode hisab, dan pengingat. Semua data tersimpan di perangkat Anda.',
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Lokasi & Jadwal',
                icon: Icons.location_on,
                children: <Widget>[
                  _LocationSummary(store: store),
                  const SizedBox(height: 8),
                  MdSwitchRow(
                    title: 'Lokasi otomatis saat dibuka',
                    subtitle:
                        'GPS disegarkan dengan jeda aman tiap aplikasi dibuka; memilih kota manual mematikannya.',
                    checked: store.autoLocation,
                    icon: Icons.my_location,
                    onChanged: (value) {
                      store.updateAutoLocation(value);
                      widget.onChanged?.call();
                    },
                  ),
                  const SizedBox(height: 8),
                  MdButton(
                    text: 'Perbarui lokasi sekarang',
                    onTap: _refreshGps,
                    icon: Icons.my_location,
                  ),
                  if (_gpsMessage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    MdInfoNote(_gpsMessage!),
                  ],
                  const SizedBox(height: 6),
                  const MdInfoNote(
                    'Saat dibuka: koordinat terakhir < 10 menit langsung dipakai tanpa GPS; fix baru paling cepat '
                    'sekali per 3 menit dan berhenti setelah 6 detik. Jadwal hanya disusun ulang bila berpindah '
                    '> 1 km atau zona waktu berubah. Nama negara/provinsi/kota dibaca sekali lalu disimpan 30 hari.',
                  ),
                  const SizedBox(height: 8),
                  _SettingRow(
                    title: 'Pilih kota / wilayah manual',
                    value: store.areaLine(includeDistrict: true),
                    onTap: _pickCity,
                  ),
                  const SizedBox(height: 6),
                  _SettingRow(
                    title: 'Metode perhitungan',
                    value: '${store.method.label} — ${store.method.description}',
                    onTap: _pickMethod,
                  ),
                  if (widget.onOpenQibla != null) ...<Widget>[
                    const SizedBox(height: 6),
                    _SettingRow(
                      title: 'Arah kiblat',
                      value: "Kompas arah Ka'bah dari lokasi Anda",
                      onTap: widget.onOpenQibla!,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Masjid & Nilai (XP)',
                icon: Icons.mosque,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: store.mosqueCheckEnabled &&
                                  permissions.backgroundLocationGranted
                              ? MdColors.green
                              : store.mosqueCheckEnabled
                                  ? MdColors.gold
                                  : MdColors.muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(mosqueStatus, style: MdText.small)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  MdSwitchRow(
                    title: 'Deteksi masjid pada jam shalat',
                    subtitle:
                        'Izinkan aplikasi membaca lokasi pada rentang tiap shalat wajib untuk mengetahui masjidnya.',
                    checked: store.mosqueCheckEnabled,
                    icon: Icons.mosque,
                    onChanged: (enabled) {
                      store.updateMosqueCheckEnabled(enabled);
                      if (enabled) {
                        _requestMosquePermission();
                      } else {
                        BackgroundService.cancelMosqueChecks();
                      }
                      widget.onChanged?.call();
                    },
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Rentang baca lokasi — mulai masuk waktu (adzan) sampai Ba'diyah selesai: "
                    'Subuh ±20 menit, Dzuhur ±35 menit, Jumat ±30 menit, Ashar ±25 menit '
                    '(tanpa Ba\'diyah), Maghrib ±20 menit, Isya ±30 menit. Pemeriksaan dilakukan '
                    'saat adzan, 10 menit kemudian (setelah iqamah), dan 3 menit sebelum rentang berakhir. '
                    'Di rentang itu pula tombol “Saya di masjid sekarang” di Beranda dapat dipakai '
                    '(izin aplikasi dibuka sudah cukup untuk tombol ini).',
                    style: MdText.small,
                  ),
                  const SizedBox(height: 8),
                  if (!permissions.backgroundLocationGranted) ...<Widget>[
                    MdButton(
                      text: 'Izinkan lokasi selalu',
                      onTap: () async {
                        widget.settings.updateMosqueCheckEnabled(true);
                        await _requestMosquePermission();
                        widget.onChanged?.call();
                      },
                      icon: Icons.my_location,
                      color: MdColors.teal,
                    ),
                    const SizedBox(height: 8),
                  ],
                  const MdInfoNote(
                    'Bila berada dalam ±250 m dari masjid (data OpenStreetMap), shalat tercatat otomatis '
                    'bernama masjidnya: cek manual +10 XP, terdeteksi di masjid +25 XP, melengkapi 5/5 '
                    'bonus +20 XP. Koordinat hanya dikirim ke OpenStreetMap saat pemeriksaan (atau saat '
                    'menekan tombol masjid); tidak ada akun, peringkat, atau pelacakan berkelanjutan. '
                    'Bila data masjid tidak ditemukan / internet mati, cek manual tetap berjalan.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Hisab & Pengingat Awal',
                icon: Icons.explore,
                children: <Widget>[
                  _SubLabel('Mazhab untuk waktu Ashar'),
                  const SizedBox(height: 6),
                  for (final madhab in Madhab.values) ...<Widget>[
                    _ChoiceRow(
                      title: madhab.label,
                      subtitle: madhab.description,
                      selected: store.madhab == madhab,
                      onTap: () {
                        store.updateMadhab(madhab);
                        widget.onChanged?.call();
                      },
                    ),
                    const SizedBox(height: 7),
                  ],
                  _SubLabel('Ikhtiyat — menit pengaman sebelum waktu wajib'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final value in <int>[0, 1, 2])
                        MdChoiceChip(
                          label: value == 0 ? '0 menit' : '+$value menit',
                          selected: store.ikhtiyatMinutes == value,
                          onTap: () {
                            store.setIkhtiyat(value);
                            widget.onChanged?.call();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const MdInfoNote(
                    'Kemenag menambahkan ikhtiyat ±2 menit. Jadwal Kemenag resmi juga dapat berbeda 1–2 menit '
                    'karena ketinggian tempat & pembulatan — bila berbeda, dahulukan jadwal resmi setempat.',
                  ),
                  const SizedBox(height: 12),
                  _SubLabel('Pengingat awal sebelum waktu wajib'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final value in <int>[0, 5, 10, 15])
                        MdChoiceChip(
                          label: value == 0 ? 'Mati' : '$value menit',
                          selected: store.preReminderMinutes == value,
                          onTap: () {
                            store.setPreReminder(value);
                            widget.onChanged?.call();
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Notifikasi',
                icon: Icons.notifications_active,
                children: <Widget>[
                  MdSwitchRow(
                    title: 'Bunyikan suara notifikasi',
                    checked: store.soundEnabled,
                    onChanged: (value) {
                      store.setSound(value);
                      widget.onChanged?.call();
                    },
                  ),
                  MdSwitchRow(
                    title: 'Getarkan perangkat',
                    checked: store.vibrateEnabled,
                    onChanged: (value) {
                      store.setVibrate(value);
                      widget.onChanged?.call();
                    },
                  ),
                  const SizedBox(height: 6),
                  const MdInfoNote(
                    'Pastikan mode Jangan Ganggu (DND) tidak memblokir aplikasi, dan baterai tidak dibatasi '
                    'secara agresif untuk aplikasi ini (Pengaturan baterai → Tanpa batasan), agar alarm tidak '
                    'terlambat pada sebagian ponsel.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Shalat Wajib yang Diingatkan',
                icon: Icons.mosque,
                children: <Widget>[
                  for (final kind in <PrayerKind>[
                    PrayerKind.fajr,
                    PrayerKind.dhuhr,
                    PrayerKind.asr,
                    PrayerKind.maghrib,
                    PrayerKind.isha,
                  ])
                    MdSwitchRow(
                      title: kind == PrayerKind.dhuhr
                          ? 'Dzuhur (Jumat diganti shalat Jumat)'
                          : kind.label,
                      subtitle: '${kind.rakaat} rakaat • ${kind.arabic}',
                      checked: store.isWajibEnabled(kind),
                      icon: wajibIcon(kind),
                      onChanged: (value) {
                        store.setWajibEnabled(kind, value);
                        widget.onChanged?.call();
                      },
                    ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pengingat sunnah diatur di tab Sunnah. Qabliyah dijadwalkan setelah masuk waktu '
                    '(setelah adzan, sebelum shalat fardhu).',
                    style: MdText.small,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: _UpdateSectionCard(),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionCard(
                title: 'Tentang Hisab & Kehati-hatian',
                icon: Icons.menu_book,
                children: <Widget>[
                  _SubLabel('Cara hisab'),
                  const SizedBox(height: 3),
                  const Text(
                    'Aplikasi menghitung waktu matahari (deklinasi & equation of time) untuk koordinat lokasi Anda. '
                    'Batas Subuh/Isya ditentukan sudut matahari di bawah ufuk sesuai metode yang dipilih '
                    '(Kemenag: Subuh −20°, Isya −18°). Ini adalah ijtihad hisab para ahli falak — bukan wahyu — '
                    'sehingga perbedaan 1–3 menit antar lembaga adalah hal yang wajar.',
                    style: MdText.body,
                  ),
                  const SizedBox(height: 10),
                  _SubLabel('Dasar syar’i'),
                  const SizedBox(height: 3),
                  const Text(
                    "QS. An-Nisa' [4]: 103, QS. Al-Isra' [17]: 78, dan hadits Jibril (HR. Muslim 612). Jika Anda ragu "
                    'karena berada di perbatasan waktu, masjid terdekat, atau perjalanan jauh, ikuti jadwal resmi '
                    '(Kemenag setempat) dan tanda-tanda alam/adzan yang terdengar.',
                    style: MdText.body,
                  ),
                  const SizedBox(height: 10),
                  _SubLabel('Kalender Hijriah'),
                  const SizedBox(height: 3),
                  const Text(
                    'Tanggal Masehi berganti tengah malam, sedangkan tanggal Hijriah yang ditampilkan aplikasi '
                    'berganti saat Maghrib (matahari terbenam): sesudah Maghrib label Hijriah sudah memakai '
                    'tanggal Islam berikutnya, dan penentu malam Ramadhan/Tarawih mengikuti tanggal Islam '
                    'pada malam itu. Angka harinya adalah kalender tabular (dapat berbeda ±1 hari dari '
                    'hisab/rukyat setempat); awal Ramadhan/Syawal/Dzulhijjah mengikuti keputusan pemerintah '
                    'melalui sidang isbat, bukan angka tabular aplikasi ini.',
                    style: MdText.body,
                  ),
                  const SizedBox(height: 10),
                  _SubLabel('Privasi'),
                  const SizedBox(height: 3),
                  const Text(
                    'Tidak ada akun dan tidak ada pelacakan. Koordinat dan nama wilayah hanya disimpan di perangkat; '
                    'internet hanya dipakai saat Anda menekan “Periksa pembaruan”, dan saat lokasi pertama '
                    'dibaca untuk menemukan negara/provinsi/kota Anda.',
                    style: MdText.small,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Text(
                'Pengingat Sholat v${AppInfo.version} • Dibangun dengan hisab matahari & dalil Al-Qur’an–Hadits sahih.\n'
                'Semoga bermanfaat — shalatlah tepat waktu berjamaah. 🤲',
                textAlign: TextAlign.center,
                style: MdText.small,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return MdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              MdIconBadge(icon: icon, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: MdText.subtitle.copyWith(color: MdColors.blue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _SubLabel extends StatelessWidget {
  const _SubLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: MdText.label.copyWith(color: MdColors.ink));
}

class _LocationSummary extends StatelessWidget {
  const _LocationSummary({required this.store});

  final SettingsStore store;

  @override
  Widget build(BuildContext context) {
    final flag = countryFlag(store.countryCode);
    final country = store.countryLabel();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MdColors.blueSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: MdColors.blue.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: Colors.white70,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: flag.isNotEmpty
                ? Text(flag, style: const TextStyle(fontSize: 22))
                : const Icon(Icons.location_on, color: MdColors.blue, size: 22),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  store.areaLine(includeDistrict: true),
                  style: MdText.subtitle,
                ),
                const SizedBox(height: 2),
                Text(
                  '${country.isNotEmpty ? '$country • ' : ''}'
                  '${store.timeZoneId.replaceAll('_', ' ')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MdText.small,
                ),
                Text(
                  '${store.latitude.toStringAsFixed(4)}, ${store.longitude.toStringAsFixed(4)}'
                  '${store.autoLocation ? ' • Otomatis' : ' • Manual'}',
                  style: MdText.tiny.copyWith(
                    color: MdColors.blue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (store.isGps)
            const MdTag(
              'GPS',
              container: Colors.white70,
              contentColor: MdColors.blue,
            ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? MdColors.blueSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? MdColors.blue.withValues(alpha: 0.38)
              : MdColors.line,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
          child: RadioGroup<bool>(
            groupValue: selected,
            onChanged: (_) => onTap(),
            child: Row(
              children: <Widget>[
                Radio<bool>(
                  value: true,
                  activeColor: MdColors.blue,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: MdText.subtitle),
                      Text(subtitle, style: MdText.small),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check, size: 19, color: MdColors.blue),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MdColors.surfaceVariant,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: MdColors.line, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: MdText.subtitle),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: MdText.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 20, color: MdColors.blue),
            ],
          ),
        ),
      ),
    );
  }
}

class _CityPickerDialog extends StatefulWidget {
  const _CityPickerDialog({required this.selectedName, required this.isGps});

  final String selectedName;
  final bool isGps;

  @override
  State<_CityPickerDialog> createState() => _CityPickerDialogState();
}

class _CityPickerDialogState extends State<_CityPickerDialog> {
  final TextEditingController _controller = TextEditingController();
  List<City> _filtered = Cities.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      title: Text('Pilih kota / wilayah', style: MdText.headline),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: _controller,
              onChanged: (value) =>
                  setState(() => _filtered = Cities.search(value)),
              style: MdText.body,
              decoration: InputDecoration(
                labelText: 'Cari kota, provinsi, negara, kode…',
                labelStyle: MdText.small,
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ketik “ID” untuk Indonesia, atau nama provinsi/negara. Di luar daftar ini, gunakan GPS agar wilayah Anda terbaca otomatis.',
              style: MdText.small,
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SizedBox(
                height: 320,
                child: _filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Kota tidak ditemukan. Gunakan GPS atau cari nama lain.',
                          style: MdText.small,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: _filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 7),
                        itemBuilder: (context, index) {
                          final city = _filtered[index];
                          final selected = !widget.isGps &&
                              city.name == widget.selectedName;
                          final flag = countryFlag(city.countryCode);
                          return Material(
                            color: selected
                                ? MdColors.blueSoft
                                : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: selected
                                    ? MdColors.blue.withValues(alpha: 0.35)
                                    : MdColors.line,
                                width: 1.5,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => Navigator.of(context).pop(city),
                              child: Padding(
                                padding: const EdgeInsets.all(11),
                                child: Row(
                                  children: <Widget>[
                                    SizedBox(
                                      width: 30,
                                      child: Text(
                                        flag.isEmpty ? '•' : flag,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 19),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(city.name,
                                              style: MdText.subtitle),
                                          Text(
                                            '${city.province} • ${city.countryName} (${city.countryCode})',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: MdText.small,
                                          ),
                                          Text(
                                            '${city.timeZoneId.replaceAll('_', ' ')} • '
                                            '${city.latitude.toStringAsFixed(2)}, ${city.longitude.toStringAsFixed(2)}',
                                            style: MdText.tiny,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (selected)
                                      const Icon(
                                        Icons.check,
                                        size: 20,
                                        color: MdColors.blue,
                                      ),
                                  ],
                                ),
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
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}

class _MethodDialog extends StatelessWidget {
  const _MethodDialog({required this.selected});

  final CalculationMethod selected;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      title: Text('Metode perhitungan', style: MdText.headline),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final method in CalculationMethod.values) ...<Widget>[
              _ChoiceRow(
                title: method.label,
                subtitle: method.description,
                selected: selected == method,
                onTap: () => Navigator.of(context).pop(method),
              ),
              const SizedBox(height: 7),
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
    );
  }
}

class _UpdateSectionCard extends StatefulWidget {
  const _UpdateSectionCard();

  @override
  State<_UpdateSectionCard> createState() => _UpdateSectionCardState();
}

class _UpdateSectionCardState extends State<_UpdateSectionCard> {
  bool _checking = false;
  AvailableUpdate? _available;
  String? _message;
  bool _upToDate = false;

  Future<void> _check() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _upToDate = false;
      _message = null;
    });
    final result = await Updater.checkForUpdate();
    if (!mounted) return;
    setState(() {
      _checking = false;
      switch (result) {
        case UpdateAvailable(:final update):
          _available = update;
        case UpdateUpToDate():
          _upToDate = true;
        case UpdateFailed(:final message):
          _message = message;
      }
    });
  }

  Future<void> _openRelease() async {
    final update = _available;
    if (update == null) return;
    final ok = await launchUrl(
      Uri.parse(update.releaseUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      setState(() => _message = 'Tidak dapat membuka browser.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = _available;
    return _SectionCard(
      title: 'Pembaruan aplikasi',
      icon: Icons.system_update,
      children: <Widget>[
        Text(
          'Versi terpasang ${AppInfo.version} (${AppInfo.versionCode}). '
          'Pemeriksaan hanya berjalan saat Anda menekan tombol. Aplikasi tidak mengunduh atau memasang APK sendiri; '
          'bila ada versi baru, halaman rilis resmi dibuka di browser.',
          style: MdText.small,
        ),
        const SizedBox(height: 8),
        if (_upToDate) ...<Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.check_circle, size: 18, color: MdColors.green),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Anda sudah memakai versi terbaru.',
                  style: MdText.body.copyWith(
                    color: MdColors.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (update != null) ...<Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MdColors.goldSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: MdColors.gold.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Versi ${update.versionName} tersedia',
                  style: MdText.subtitle,
                ),
                const SizedBox(height: 3),
                Text(
                  <String>[
                    if (update.sizeBytes > 0)
                      _formatMb(update.sizeBytes),
                    if (update.publishedAt.isNotEmpty)
                      update.publishedAt.split('T').first,
                  ].join(' • '),
                  style: MdText.small,
                ),
                if (update.notes.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    update.notes,
                    maxLines: 8,
                    overflow: TextOverflow.ellipsis,
                    style: MdText.small,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Unduh hanya dari halaman rilis resmi ini, lalu pasang lewat browser/pengelola berkas Anda.',
                  style: MdText.tiny,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (_message != null) ...<Widget>[
          MdInfoNote(_message!),
          const SizedBox(height: 8),
        ],
        if (update != null)
          MdButton(
            text: 'Buka halaman rilis & unduh',
            onTap: _openRelease,
            icon: Icons.open_in_new,
            color: MdColors.teal,
          )
        else
          MdButton(
            text: _checking ? 'Memeriksa…' : 'Periksa pembaruan',
            onTap: _check,
            icon: Icons.refresh,
            enabled: !_checking,
          ),
      ],
    );
  }

  static String _formatMb(int bytes) {
    final mb = bytes / 1000000.0;
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
}
