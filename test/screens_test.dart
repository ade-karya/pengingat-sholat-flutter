import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/sholat/data/progress_store.dart';
import 'package:my_diary/sholat/data/settings_store.dart';
import 'package:my_diary/sholat/services/app_permissions.dart';
import 'package:my_diary/sholat/ui/dalil_screen.dart';
import 'package:my_diary/sholat/ui/qibla_screen.dart';
import 'package:my_diary/sholat/ui/settings_screen.dart';
import 'package:my_diary/sholat/ui/sunnah_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

Future<(SettingsStore, ProgressStore)> _stores() async {
  tzdata.initializeTimeZones();
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return (await SettingsStore.create(), await ProgressStore.create());
}

void main() {
  testWidgets('Layar Sunnah menampilkan kategori dan dapat mengubah pengingat',
      (tester) async {
    final (settings, _) = await _stores();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SunnahScreen(settings: settings)),
      ),
    );
    await tester.pump();

    expect(find.text('Shalat Sunnah'), findsOneWidget);
    expect(find.text('Rawatib harian'), findsOneWidget);

    final firstSwitch = find.byType(Switch).first;
    await tester.scrollUntilVisible(
      firstSwitch,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final before = settings.isSunnahEnabled('qabliyah_subuh');
    await tester.tap(firstSwitch);
    await tester.pump(const Duration(milliseconds: 250));
    expect(settings.isSunnahEnabled('qabliyah_subuh'), !before);
  });

  testWidgets('Kartu dalil dapat diperluas', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: DalilScreen())),
    );
    await tester.pump();

    const title = 'Shalat adalah kewajiban yang ditentukan waktunya';
    expect(find.text(title), findsOneWidget);
    expect(find.textContaining('Dasar bahwa lima waktu'), findsNothing);

    await tester.tap(find.text(title));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Dasar bahwa lima waktu'), findsOneWidget);
  });

  testWidgets('Pengaturan: memilih kota manual memperbarui lokasi',
      (tester) async {
    final (settings, _) = await _stores();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsScreen(
            settings: settings,
            permissions: AppPermissions(),
          ),
        ),
      ),
    );
    await tester.pump();

    final cityRow = find.text('Pilih kota / wilayah manual');
    await tester.scrollUntilVisible(
      cityRow,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(cityRow);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Pilih kota / wilayah'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Bandung');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Bandung').last);
    await tester.pump(const Duration(milliseconds: 250));

    expect(settings.cityName, 'Bandung');
    expect(settings.province, 'Jawa Barat');
    expect(settings.autoLocation, isFalse);
  });

  testWidgets('Layar Kiblat tampil tanpa sensor', (tester) async {
    final (settings, _) = await _stores();
    await tester.pumpWidget(
      MaterialApp(home: QiblaScreen(settings: settings)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Kompas Kiblat'), findsOneWidget);
    expect(find.text('Arah kiblat'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
