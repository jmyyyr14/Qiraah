# Qiraah

Aplikasi Flutter untuk membaca dan menghafal Juz Amma, ayat pilihan, serta doa harian dengan dukungan audio ayat, penanda batas hafalan, pengingat harian, dan mode gelap maupun terang.

## Fitur Utama

- **Juz Amma (Surah 78 sampai 114)**: Daftar 37 surah pendek lengkap dengan pencarian nama/arti/nomor, teks Arab utuh, bacaan latin, terjemahan bahasa Indonesia, pemutar audio per ayat, penanda batas hafalan lokal, serta dukungan baca offline dari aset dan cache lokal.
- **Ayat Pilihan**: Kumpulan ayat penting (termasuk Ayat Kursi Al-Baqarah 255) dengan audio murattal, penanda ayat, dan cache offline otomatis setelah dibuka.
- **Doa Harian**: Daftar doa sehari-hari dengan teks Arab, bacaan latin, terjemahan, pencarian, serta fallback data offline dari aset lokal.
- **Pengingat Harian**: Notifikasi terjadwal harian yang waktunya dapat diatur dari halaman Pengaturan.
- **Mode Gelap & Terang**: Tampilan Midnight Navy & Warm Gold sebagai mode default dengan opsi mode terang yang tersimpan otomatis.

## Teknologi

- Flutter & Dart
- `google_fonts` (`Lora`, `Plus Jakarta Sans`, `Amiri`)
- `flutter_svg`
- `just_audio`
- `dio` & `http`
- `shared_preferences`
- `flutter_local_notifications` & `timezone`
- Data surah & ayat dari API `https://equran.id/api/v2/surat/{id}`

## Cara Menjalankan

```powershell
cd juz-amma-main
flutter pub get
flutter run
```

Untuk membuat APK debug:

```powershell
cd juz-amma-main
flutter build apk --debug
```

## Developer

- **jmyyyr14** (`jmyyyr14@gmail.com`)
