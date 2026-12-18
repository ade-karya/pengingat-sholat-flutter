import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/islamic_calendar.dart';
import '../data/settings_store.dart';
import '../services/qibla_service.dart';
import 'md_components.dart';

/// Kompas kiblat yang halus dan jujur soal akurasinya.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, required this.settings});

  final SettingsStore settings;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<QiblaReading>? _subscription;
  QiblaReading? _reading;
  Object? _sensorError;
  bool _wasAligned = false;
  double _dialTarget = 0;

  late final double _bearing =
      Qibla.bearingDegrees(widget.settings.latitude, widget.settings.longitude);
  late final double _distanceKm =
      Qibla.distanceKm(widget.settings.latitude, widget.settings.longitude);
  late final double _declination = QiblaService.declinationAt(
    widget.settings.latitude,
    widget.settings.longitude,
  );

  @override
  void initState() {
    super.initState();
    _dialTarget = _bearing;
    _listen();
  }

  void _listen() {
    try {
      _subscription = QiblaService.readings(
        latitude: widget.settings.latitude,
        longitude: widget.settings.longitude,
      ).listen(
        (reading) {
          if (!mounted) return;
          final raw = reading.trueAzimuth;
          if (raw != null) {
            var candidate = raw;
            while (candidate - _dialTarget > 180) {
              candidate -= 360;
            }
            while (_dialTarget - candidate > 180) {
              candidate += 360;
            }
            _dialTarget = candidate;
          }
          final relative =
              raw == null ? null : (_bearing - raw + 360) % 360;
          final diff =
              relative == null ? null : (relative > 180 ? relative - 360 : relative);
          final tilt = math.sqrt(
            reading.pitchDeg * reading.pitchDeg +
                reading.rollDeg * reading.rollDeg,
          );
          final aligned = diff != null && diff.abs() <= 5 && tilt < 15;
          if (aligned && !_wasAligned) HapticFeedback.heavyImpact();
          _wasAligned = aligned;
          setState(() => _reading = reading);
        },
        onError: (Object error) {
          if (mounted) setState(() => _sensorError = error);
        },
      );
    } catch (error) {
      _sensorError = error;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reading = _reading;
    final azimuth = reading?.trueAzimuth;
    final relative = azimuth == null ? null : (_bearing - azimuth + 360) % 360;
    final diff =
        relative == null ? null : (relative > 180 ? relative - 360 : relative);
    final pitch = reading?.pitchDeg ?? 0;
    final roll = reading?.rollDeg ?? 0;
    final tilt = math.sqrt(pitch * pitch + roll * roll);
    final flat = tilt < 15;
    final aligned = diff != null && diff.abs() <= 5;
    final accuracy = reading?.accuracy ?? 3;

    final instruction = aligned && flat
        ? 'Tepat menghadap kiblat. Allahu akbar.'
        : aligned
            ? 'Arah sudah tepat — ratakan ponsel agar bacaan stabil.'
            : diff != null && diff > 0
                ? 'Putar perangkat ${diff.round()}° ke kanan.'
                : diff != null
                    ? 'Putar perangkat ${(-diff).round()}° ke kiri.'
                    : '';

    return Scaffold(
      backgroundColor: MdColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(top: 4, bottom: 28),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Row(
                children: <Widget>[
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(Icons.arrow_back, size: 21),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Arah Kiblat',
                      style: MdText.label.copyWith(color: MdColors.blue),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Kompas Kiblat', style: MdText.display),
                  const SizedBox(height: 6),
                  Text(
                    'Dari ${widget.settings.areaLine(includeDistrict: true)} ke Ka\'bah (Makkah): '
                    '${_bearing.toStringAsFixed(1)}° dari utara sejauh ±${_distanceKm.round()} km. '
                    'Putar ponsel sampai panah emas sejajar penanda atas.',
                    style: MdText.body.copyWith(color: MdColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: MdCard(
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: SizedBox(
                    width: 300,
                    height: 300,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: _bearing, end: _dialTarget),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOut,
                      builder: (context, animatedAzimuth, _) => CustomPaint(
                        painter: _QiblaDialPainter(
                          azimuth: animatedAzimuth,
                          bearing: _bearing,
                          pitch: pitch,
                          roll: roll,
                          aligned: aligned,
                          flat: flat,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: reading == null
                  ? MdCard(
                      child: Row(
                        children: <Widget>[
                          const MdIconBadge(icon: Icons.explore, size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Kompas belum aktif. Pegang ponsel mendatar dan jauhkan dari magnet, lalu arahkan '
                              'ke ${_bearing.toStringAsFixed(1)}° dari utara.',
                              style: MdText.small,
                            ),
                          ),
                        ],
                      ),
                    )
                  : MdCard(
                      color: aligned && flat ? MdColors.greenSoft : MdColors.surfaceVariant,
                      border: Border.all(
                        color: aligned && flat
                            ? MdColors.green.withValues(alpha: 0.32)
                            : MdColors.line,
                        width: 1.5,
                      ),
                      child: Row(
                        children: <Widget>[
                          MdIconBadge(
                            icon: Icons.explore,
                            size: 42,
                            container: Colors.white70,
                            color: aligned && flat
                                ? MdColors.green
                                : MdColors.muted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: Text(
                                    instruction,
                                    key: ValueKey<String>(instruction),
                                    style: MdText.subtitle,
                                  ),
                                ),
                                Text(
                                  _detailLine(
                                    azimuth: azimuth,
                                    diff: diff,
                                    tilt: tilt,
                                    flat: flat,
                                  ),
                                  style: MdText.small,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            if (_sensorError != null)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: MdInfoNote(
                  'Sensor kompas tidak tersedia di perangkat ini. Arah kiblat tetap dapat dihitung '
                  'dari koordinat di atas.',
                ),
              ),
            if (accuracy <= 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: MdCard(
                  color: MdColors.goldSoft,
                  border: Border.all(
                    color: MdColors.gold.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Akurasi sensor sedang rendah — kalibrasi dulu',
                        style: MdText.subtitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Gerakkan ponsel membentuk angka 8 beberapa kali sambil memutarnya ke segala arah, '
                        'jauh dari logam, magnet, dan casing magnetik.'
                        '${reading?.headingAccuracyDeg != null ? ' Perkiraan galat arah sensor ±${reading!.headingAccuracyDeg!.round()}°.' : ''}',
                        style: MdText.small,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: MdStatCard(
                      label: 'Arah kiblat',
                      value: '${_bearing.toStringAsFixed(1)}°',
                      icon: Icons.explore,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MdStatCard(
                      label: "Jarak ke Ka'bah",
                      value: '±${_distanceKm.round()} km',
                      icon: Icons.location_on,
                      color: MdColors.green,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: MdInfoNote(
                'Pegang ponsel mendatar sejauh dari logam/magnet saat membaca arah. Heading dikoreksi dari '
                'magnetik ke utara sejati dengan deklination lokal (model medan magnet bumi). Kiblat adalah '
                'sudut awal great-circle ke Ka\'bah (21,4225° U, 39,8262° T) — metode standar penentuan arah '
                'kiblat. Bila ragu, cocokkan dengan mihrab masjid terdekat.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _detailLine({
    required double? azimuth,
    required double? diff,
    required double tilt,
    required bool flat,
  }) {
    final buffer = StringBuffer();
    if (azimuth != null) {
      buffer.write('Hadap perangkat ${azimuth.round()}° (utara sejati) • '
          'Kiblat ${_bearing.toStringAsFixed(1)}°');
    }
    if (_declination.abs() > 0.05) {
      final sign = _declination >= 0 ? '+' : '';
      buffer.write(' • deklination $sign${_declination.toStringAsFixed(1)}°');
    }
    if (!flat) buffer.write(' • ponsel belum datar (${tilt.round()}°)');
    return buffer.toString();
  }
}

class _QiblaDialPainter extends CustomPainter {
  _QiblaDialPainter({
    required this.azimuth,
    required this.bearing,
    required this.pitch,
    required this.roll,
    required this.aligned,
    required this.flat,
  });

  final double azimuth;
  final double bearing;
  final double pitch;
  final double roll;
  final bool aligned;
  final bool flat;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = math.min(size.width, size.height) / 2 - 12;
    final center = Offset(cx, cy);

    Offset pointAt(double deg, double r) {
      final angle = (deg - azimuth - 90) * math.pi / 180;
      return Offset(cx + r * math.cos(angle), cy + r * math.sin(angle));
    }

    final background = Paint()
      ..shader = const RadialGradient(
        colors: <Color>[Colors.white, MdColors.blueSoft],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, background);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = aligned && flat ? 6 : 3
      ..color = aligned && flat
          ? MdColors.blue
          : MdColors.blue.withValues(alpha: 0.28);
    canvas.drawCircle(center, radius, ring);

    canvas.drawCircle(
      center,
      radius - 20,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = MdColors.blue.withValues(alpha: 0.16),
    );

    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var deg = 0; deg < 360; deg += 5) {
      final cardinal = deg % 90 == 0;
      final major = deg % 45 == 0;
      final outer = radius - 6;
      final inner = radius - (cardinal ? 15 : (major ? 11 : 8));
      tick
        ..color = MdColors.blue.withValues(alpha: cardinal ? 0.75 : 0.28)
        ..strokeWidth = cardinal ? 4 : 2;
      canvas.drawLine(pointAt(deg.toDouble(), outer), pointAt(deg.toDouble(), inner), tick);
    }

    for (var deg = 0; deg < 360; deg += 30) {
      if (deg % 90 == 0) continue;
      final p = pointAt(deg.toDouble(), radius - 27);
      _drawText(
        canvas,
        '$deg',
        p,
        TextStyle(
          fontFamily: MdText.font,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          color: MdColors.muted,
        ),
      );
    }

    for (final (label, deg) in <(String, double)>[
      ('U', 0),
      ('T', 90),
      ('S', 180),
      ('B', 270),
    ]) {
      final p = pointAt(deg, radius - 44);
      _drawText(
        canvas,
        label,
        p,
        TextStyle(
          fontFamily: 'serif',
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: label == 'U' ? MdColors.blue : MdColors.ink,
        ),
      );
    }

    // Panah kiblat: garis tebal menuju bearing + kepala panah emas.
    final tip = pointAt(bearing, radius - 30);
    final tail = pointAt(bearing + 180, 24);
    canvas.drawLine(
      tail,
      tip,
      Paint()
        ..color = MdColors.blue.withValues(alpha: 0.35)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 7, Paint()..color = MdColors.gold);
    canvas.drawCircle(
      tip,
      3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white,
    );

    // Penanda hadap perangkat (tetap di atas).
    final marker = Path()
      ..moveTo(cx - 8, cy - radius + 1)
      ..lineTo(cx + 8, cy - radius + 1)
      ..lineTo(cx, cy - radius + 13)
      ..close();
    canvas.drawPath(marker, Paint()..color = MdColors.gold);

    // Pusat: target level + gelembung posisi datar.
    canvas.drawCircle(
      center,
      14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = MdColors.blue.withValues(alpha: 0.35),
    );
    const bubbleMax = 10.0;
    final bx = (cx + math.sin(roll * math.pi / 180) * bubbleMax)
        .clamp(cx - bubbleMax, cx + bubbleMax);
    final by = (cy + math.sin(pitch * math.pi / 180) * bubbleMax)
        .clamp(cy - bubbleMax, cy + bubbleMax);
    canvas.drawCircle(
      Offset(bx, by),
      5.5,
      Paint()..color = flat ? MdColors.blue : MdColors.orange,
    );
    canvas.drawCircle(center, 3, Paint()..color = MdColors.blue);
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_QiblaDialPainter old) =>
      old.azimuth != azimuth ||
      old.bearing != bearing ||
      old.pitch != pitch ||
      old.roll != roll ||
      old.aligned != aligned ||
      old.flat != flat;
}
