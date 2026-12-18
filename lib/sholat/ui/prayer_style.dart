import 'package:material_ui/material_ui.dart';

import '../data/prayer_models.dart';
import '../data/sunnah_data.dart';
import 'md_components.dart';

IconData prayerIcon(PrayerKind kind) => switch (kind) {
      PrayerKind.fajr => Icons.wb_twilight,
      PrayerKind.dhuhr => Icons.wb_sunny,
      PrayerKind.asr => Icons.light_mode,
      PrayerKind.maghrib => Icons.wb_twilight,
      PrayerKind.isha => Icons.nights_stay,
      _ => Icons.mosque,
    };

IconData wajibIcon(PrayerKind kind) => switch (kind) {
      PrayerKind.fajr => Icons.wb_twilight,
      PrayerKind.dhuhr => Icons.wb_sunny,
      PrayerKind.asr => Icons.light_mode,
      PrayerKind.maghrib => Icons.wb_twilight,
      PrayerKind.isha => Icons.nights_stay,
      _ => Icons.mosque,
    };

Color prayerAccent(PrayerKind kind) => switch (kind) {
      PrayerKind.fajr => MdColors.lavender,
      PrayerKind.dhuhr => const Color(0xFFB97A00),
      PrayerKind.asr => MdColors.coral,
      PrayerKind.maghrib => const Color(0xFFE86A33),
      PrayerKind.isha => MdColors.blue,
      _ => MdColors.green,
    };

String labelFor(PrayerKind kind, bool isFriday) =>
    kind == PrayerKind.dhuhr && isFriday ? 'Jumat' : kind.label;

int rakaatFor(PrayerKind kind, bool isFriday) =>
    kind == PrayerKind.dhuhr && isFriday ? 2 : kind.rakaat;

IconData sunnahIcon(SunnahInfo info) => switch (info.id) {
      'qabliyah_subuh' => Icons.wb_twilight,
      'qabliyah_dhuhr' || 'badiyah_dhuhr' || 'dhuha' => Icons.wb_sunny,
      'qabliyah_ashar' => Icons.light_mode,
      'qabliyah_maghrib' || 'badiyah_maghrib' => Icons.wb_twilight,
      'badiyah_isya' || 'witir' || 'tarawih' => Icons.nights_stay,
      'badiyah_jumat' => Icons.mosque,
      'tahajjud' => Icons.bedtime,
      _ => Icons.mosque,
    };

IconData categoryIcon(SunnahCategory category) => switch (category.id) {
      'rawatib' => Icons.mosque,
      'malam' => Icons.bedtime,
      'pagi' => Icons.wb_sunny,
      _ => Icons.auto_awesome,
    };

IconData dalilGroupIcon(String group) => switch (group) {
      'Subuh' => Icons.wb_twilight,
      'Dhuha' => Icons.wb_sunny,
      'Ashar' => Icons.light_mode,
      'Maghrib' => Icons.wb_twilight,
      'Isya' => Icons.nights_stay,
      'Malam' => Icons.bedtime,
      'Saat Dibutuhkan' => Icons.auto_awesome,
      'Dzuhur & Jumat' => Icons.mosque,
      _ => Icons.menu_book,
    };

String dalilGroupSubtitle(String group) => switch (group) {
      'Semua Shalat' => 'Fondasi waktu, bacaan umum, dan konsistensi',
      'Subuh' => 'Fajar, qabliyah Subuh, dan bacaan Subuh para shahabat',
      'Dhuha' => 'Selepas Syuruq hingga sebelum Dzuhur',
      'Dzuhur & Jumat' => 'Dzuhur, Jumat, qabliyah–badiyah Dzuhur dan Jumat',
      'Ashar' => 'Shalat wustha dan qabliyah Ashar',
      'Maghrib' => 'Permulaan malam dan qabliyah Maghrib',
      'Isya' => 'Isya, badiyahnya, dan atsar bacaan Isya',
      'Malam' => 'Tahajjud, Witir, dan Tarawih',
      'Saat Dibutuhkan' => 'Tanpa jadwal: masjid, istikharah, dan gerhana',
      _ => '',
    };
