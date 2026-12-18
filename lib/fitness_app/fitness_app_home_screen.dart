import 'package:material_ui/material_ui.dart';

import '../sholat/data/progress_store.dart';
import '../sholat/data/settings_store.dart';
import '../sholat/services/app_permissions.dart';
import '../sholat/services/background_service.dart';
import '../sholat/services/location_service.dart';
import '../sholat/services/notification_service.dart';
import '../sholat/services/widget_service.dart';
import '../sholat/ui/dalil_screen.dart';
import '../sholat/ui/home_screen.dart';
import '../sholat/ui/qibla_screen.dart';
import '../sholat/ui/settings_screen.dart';
import '../sholat/ui/sunnah_screen.dart';
import 'bottom_navigation_view/bottom_bar_view.dart';
import 'fitness_app_theme.dart';
import 'models/tab_icon_data.dart';

/// Cangkang aplikasi bergaya My Diary: latar lembut, kartu putih, dan bar
/// navigasi empat tab dengan tombol tengah untuk Kiblat.
class FitnessAppHomeScreen extends StatefulWidget {
  const FitnessAppHomeScreen({
    super.key,
    required this.settings,
    required this.progress,
    required this.permissions,
  });

  final SettingsStore settings;
  final ProgressStore progress;
  final AppPermissions permissions;

  @override
  State<FitnessAppHomeScreen> createState() => _FitnessAppHomeScreenState();
}

class _FitnessAppHomeScreenState extends State<FitnessAppHomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int _index = 0;
  late final AnimationController _fadeController;
  late final List<Widget> _pages;

  @override
  void initState() {
    for (final tab in TabIconData.tabIconsList) {
      tab.isSelected = false;
    }
    TabIconData.tabIconsList[0].isSelected = true;

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      value: 1,
    );
    _pages = <Widget>[
      HomeScreen(
        settings: widget.settings,
        progress: widget.progress,
        permissions: widget.permissions,
        onOpenSunnah: () => _select(1),
        onOpenDalil: () => _select(2),
        onOpenSettings: () => _select(3),
        onOpenQibla: _openQibla,
      ),
      SunnahScreen(
        settings: widget.settings,
        onChanged: _reschedule,
      ),
      const DalilScreen(),
      SettingsScreen(
        settings: widget.settings,
        permissions: widget.permissions,
        onChanged: _reschedule,
        onOpenQibla: _openQibla,
      ),
    ];
    WidgetsBinding.instance.addObserver(this);
    super.initState();
    _bootstrap(requestNotification: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Segarkan jadwal & lokasi tiap aplikasi kembali terlihat (seperti onResume).
    if (state == AppLifecycleState.resumed) {
      _bootstrap(requestNotification: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap({bool requestNotification = false}) async {
    await widget.settings.reload();
    await widget.progress.reload();
    await widget.permissions.refresh();
    await LocationService.refreshIfNeeded(widget.settings);
    await _reschedule();
    if (requestNotification && !widget.permissions.notificationsGranted) {
      await widget.permissions.requestNotifications();
    }
  }

  Future<void> _reschedule() async {
    await NotificationService.scheduleAll(widget.settings);
    await WidgetService.update(widget.settings);
    await BackgroundService.scheduleMosqueChecksForUpcoming(widget.settings);
  }

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    _fadeController.forward(from: 0);
  }

  void _openQibla() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QiblaScreen(settings: widget.settings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: FitnessAppTheme.background,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: <Widget>[
            FadeTransition(
              opacity: CurvedAnimation(
                parent: _fadeController,
                curve: Curves.easeOutCubic,
              ),
              child: IndexedStack(index: _index, children: _pages),
            ),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() {
    return Column(
      children: <Widget>[
        const Expanded(child: SizedBox()),
        BottomBarView(
          tabIconsList: TabIconData.tabIconsList,
          centerIcon: Icons.explore,
          addClick: _openQibla,
          changeIndex: _select,
        ),
      ],
    );
  }
}
