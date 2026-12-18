import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/main.dart';
import 'package:my_diary/sholat/data/progress_store.dart';
import 'package:my_diary/sholat/data/settings_store.dart';
import 'package:my_diary/sholat/services/app_permissions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  testWidgets('Halaman Pengingat Sholat tampil sebagai halaman utama',
      (WidgetTester tester) async {
    tzdata.initializeTimeZones();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final settings = await SettingsStore.create();
    final progress = await ProgressStore.create();
    await tester.pumpWidget(
      MyApp(
        settings: settings,
        progress: progress,
        permissions: AppPermissions(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Assalamu’alaikum'), findsOneWidget);
    expect(find.text('Misi hari ini'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Tata letak aman pada ukuran layar ponsel',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final settings = await SettingsStore.create();
    final progress = await ProgressStore.create();
    await tester.pumpWidget(
      MyApp(
        settings: settings,
        progress: progress,
        permissions: AppPermissions(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Assalamu’alaikum'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
