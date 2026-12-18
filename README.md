# My Diary

Aplikasi Flutter yang mempertahankan **desain visual My Diary** (kartu putih, latar lembut,
bar navigasi empat tab dengan tombol tengah) dengan **isi fitur Pengingat Sholat**:
hisab waktu shalat, jadwal wajib & sunnah, jurnal/XP/rangkaian, kiblat, dalil, pencarian
masjid, widget, dan pembaruan aplikasi.

## Isi

- `lib/main.dart` — entry point; menginisialisasi zona waktu, notifikasi, tugas latar,
  widget, lalu membuka `FitnessAppHomeScreen`.
- `lib/fitness_app/` — cangkang bergaya My Diary:
  - `fitness_app_home_screen.dart` — empat tab: Beranda, Sunnah, Dalil, Atur; tombol
    tengah membuka Kiblat.
  - `bottom_navigation_view/`, `models/tab_icon_data.dart`, `fitness_app_theme.dart` —
    bar navigasi & tema My Diary.
- `lib/sholat/` — porting dari aplikasi Pengingat Sholat:
  - `data/` — `prayer_calculator.dart` (hisab matahari), `islamic_calendar.dart`
    (Hijriah tabular + arah kiblat), `schedule.dart` (pengingat, qabliyah, tahajjud),
    `settings_store.dart`, `progress_store.dart` (XP/level/rangkaian), `cities.dart`,
    `dalil_data.dart`, `sunnah_data.dart`, `location_details.dart`.
  - `services/` — notifikasi lokal, lokasi GPS + geocoding wilayah, pencarian masjid
    (OpenStreetMap), deteksi masjid, kompas kiblat, widget, tugas latar, pembaruan.
  - `ui/` — layar Beranda, Sunnah, Dalil, Kiblat, Pengaturan, dan komponen bergaya
    My Diary.
- `assets/fitness_app/` — ikon tab & gambar pendukung.
- `assets/fonts/` — font Roboto.

## Menjalankan

Pastikan Flutter SDK `3.50.3` (stable, Dart `^3.14.3`) atau lebih baru sudah terpasang.

```bash
flutter pub get
flutter run
```

## Konfigurasi platform

- **Android** (`android/app/`): `compileSdk 37`, `minSdk 24`, core library desugaring,
  izin notifikasi/lokasi/alarm, penerima notifikasi terjadwal, dan widget
  `PrayerWidgetProvider` (`res/layout/widget_prayer.xml`).
- **iOS** (`ios/Runner/Info.plist`): deskripsi izin lokasi dan mode latar belakang.
  Widget ekstensi iOS dan registrasi tugas latar perlu ditambahkan lewat Xcode
  (lihat dokumentasi `home_widget` dan `workmanager`). Untuk izin lokasi di iOS,
  aktifkan makro `permission_handler` yang sesuai di Podfile saat pertama kali
  membangun (`PERMISSION_LOCATION=1`).

## Catatan porting

- Hisab waktu shalat, kalender Hijriah, jadwal/pengingat, aturan XP–level–streak,
  deteksi masjid, pencarian masjid, komparasi versi, dan pembaruan adalah porting
  murni Dart dari logika aplikasi Pengingat Sholat (diuji tanpa platform).
- Notifikasi memakai `flutter_local_notifications` (alarm tepat waktu bila izin
  diberikan), sedangkan penyegaran jadwal berkala dan pemeriksaan masjid di latar
  belakang memakai `workmanager` yang bersifat best-effort (dapat tertunda oleh
  pembatasan baterai sistem). Di perangkat asli, aktifkan “Tanpa batasan” untuk
  aplikasi ini bila pengingat terasa terlambat.
- Pembaruan aplikasi hanya membuka halaman rilis resmi di browser; aplikasi tidak
  memasang APK sendiri.

## Merilis (Android & iPhone)

Alur otomatis ada di `tool/ci/release-mobile.yml` (salin ke
`.github/workflows/release-mobile.yml`; push berkas workflow membutuhkan token
GitHub dengan scope `workflow`):

1. Push repo ke GitHub, lalu buat tag versi:

   ```bash
   git tag v1.0.0
   git push origin main --tags
   ```

2. Workflow **Release Mobile** membangun:
   - Android: `app-release.apk` + `app-release.aab`
   - iOS: IPA (bertanda tangan bila sertifikat tersedia; jika tidak, IPA tanpa tanda tangan)
3. Saat tag, berkas-berkas itu dilampirkan ke GitHub Release.

### Tanda tangan Android (Play Store)

Buat keystore, lalu isi Secrets repo: `ANDROID_KEYSTORE_BASE64` (base64 dari
berkas `.jks`), `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`,
`ANDROID_STORE_PASSWORD`. Tanpa secrets, APK ditandatangani kunci debug (tetap
bisa dipasang untuk uji coba, tidak untuk Play Store).

### Tanda tangan iOS

Isi Secrets `IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD`, dan
`IOS_PROVISIONING_PROFILE_BASE64` dari akun Apple Developer. Tanpa itu workflow
hanya menghasilkan IPA tanpa tanda tangan yang perlu di-sign ulang untuk dipasang.

### Catatan

- Ganti Application ID `com.example.my_diary` (Android) dan bundle identifier
  iOS sebelum unggah ke Play Store / App Store.
- Widget ekstensi iOS dan registrasi background task tetap perlu dilakukan
  sekali lewat Xcode (lihat dokumentasi `home_widget` dan `workmanager`).
- Halaman rilis GitHub hanya berisi APK/AAB/IPA; publikasi ke Play Store/App
  Store dilakukan lewat konsol masing-masing (atau tambahkan `fastlane` bila
  ingin otomatis).

## Test

```bash
flutter test
```
