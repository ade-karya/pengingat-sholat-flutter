import 'dart:async';
import 'dart:math' as math;

import 'package:geomag/geomag.dart';
import 'package:sensors_plus/sensors_plus.dart';

class QiblaReading {
  const QiblaReading({
    this.trueAzimuth,
    this.pitchDeg = 0,
    this.rollDeg = 0,
    this.accuracy = 3,
    this.headingAccuracyDeg,
  });

  /// Arah hadap perangkat dalam derajat dari utara sejati, atau null bila
  /// sensor belum memberi data.
  final double? trueAzimuth;
  final double pitchDeg;
  final double rollDeg;

  /// 3 = baik, 1 = rendah (perlu kalibrasi), 0 = tidak dapat diandalkan.
  final int accuracy;
  final double? headingAccuracyDeg;
}

/// Sumber arah kompas untuk layar Kiblat.
///
/// Praktik terbaik Android diadaptasi dengan paket Flutter: gabungkan
/// accelerometer + magnetometer (low-pass), hitung matriks rotasi seperti
/// `SensorManager.getRotationMatrix`, haluskan heading dengan filter sudut
/// aman di batas 0°/360° (rata-rata vektor sin/cos), lalu koreksi deklination
/// magnetik (model WMM via paket `geomag`) menjadi utara sejati.
class QiblaService {
  QiblaService._();

  static double declinationAt(
    double latitude,
    double longitude, {
    DateTime? date,
  }) {
    try {
      return GeoMag().calculate(latitude, longitude, 0, date ?? DateTime.now()).dec;
    } catch (_) {
      return 0;
    }
  }

  static Stream<QiblaReading> readings({
    required double latitude,
    required double longitude,
  }) {
    final controller = StreamController<QiblaReading>.broadcast();
    final declination = declinationAt(latitude, longitude);

    StreamSubscription<AccelerometerEvent>? accelSub;
    StreamSubscription<MagnetometerEvent>? magnetSub;
    List<double>? gravity;
    List<double>? geomagnetic;

    var sinAcc = 0.0;
    var cosAcc = 1.0;
    var headingInit = false;
    var pitchSmooth = 0.0;
    var rollSmooth = 0.0;
    var attitudeInit = false;

    List<double> lowPass(List<double> input, List<double>? output) {
      if (output == null) return List<double>.from(input);
      for (var i = 0; i < 3; i++) {
        output[i] += 0.15 * (input[i] - output[i]);
      }
      return output;
    }

    void accept(List<double> g, List<double> m) {
      final ax = g[0], ay = g[1], az = g[2];
      final ex = m[0], ey = m[1], ez = m[2];

      // Android SensorManager.getRotationMatrix.
      var hx = ey * az - ez * ay;
      var hy = ez * ax - ex * az;
      var hz = ex * ay - ey * ax;
      final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
      if (normH < 0.1) return;
      hx /= normH;
      hy /= normH;
      hz /= normH;

      var mx = ay * hz - az * hy;
      var my = az * hx - ax * hz;
      var mz = ax * hy - ay * hx;
      final normM = math.sqrt(mx * mx + my * my + mz * mz);
      if (normM < 0.1) return;
      mx /= normM;
      my /= normM;
      mz /= normM;

      final normA = math.sqrt(ax * ax + ay * ay + az * az);
      if (normA < 0.1) return;
      final r = <double>[
        hx,
        hy,
        hz,
        mx,
        my,
        mz,
        ax / normA,
        ay / normA,
        az / normA,
      ];

      final rawRad = math.atan2(r[1], r[4]);
      final alpha = 0.22;
      final sinRaw = math.sin(rawRad);
      final cosRaw = math.cos(rawRad);
      if (!headingInit) {
        sinAcc = sinRaw;
        cosAcc = cosRaw;
        headingInit = true;
      } else {
        sinAcc += alpha * (sinRaw - sinAcc);
        cosAcc += alpha * (cosRaw - cosAcc);
      }
      final magnetic =
          (math.atan2(sinAcc, cosAcc) * 180 / math.pi + 360) % 360;
      final trueAzimuth = ((magnetic + declination) % 360 + 360) % 360;

      final pitch = math.asin((-r[7]).clamp(-1.0, 1.0)) * 180 / math.pi;
      final roll = math.atan2(-r[6], r[8]) * 180 / math.pi;
      if (!attitudeInit) {
        pitchSmooth = pitch;
        rollSmooth = roll;
        attitudeInit = true;
      } else {
        pitchSmooth += 0.2 * (pitch - pitchSmooth);
        rollSmooth += 0.2 * (roll - rollSmooth);
      }

      final field = math.sqrt(ex * ex + ey * ey + ez * ez);
      final accuracy = field >= 20 && field <= 70 ? 3 : 1;
      controller.add(
        QiblaReading(
          trueAzimuth: trueAzimuth,
          pitchDeg: pitchSmooth,
          rollDeg: rollSmooth,
          accuracy: accuracy,
        ),
      );
    }

    controller.onListen = () {
      try {
        accelSub = accelerometerEventStream().listen(
          (event) {
            gravity = lowPass(<double>[event.x, event.y, event.z], gravity);
            final m = geomagnetic;
            if (m != null) accept(gravity!, m);
          },
          onError: (Object error) => controller.addError(error),
        );
        magnetSub = magnetometerEventStream().listen(
          (event) {
            geomagnetic =
                lowPass(<double>[event.x, event.y, event.z], geomagnetic);
            final g = gravity;
            if (g != null) accept(g, geomagnetic!);
          },
          onError: (Object error) => controller.addError(error),
        );
      } catch (error) {
        controller.addError(error);
      }
    };
    controller.onCancel = () {
      accelSub?.cancel();
      magnetSub?.cancel();
    };
    return controller.stream;
  }
}
