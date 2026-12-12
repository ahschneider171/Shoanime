# Shoanime

Aplikasi streaming anime **Shoanime** untuk **Android 10+ (API 29+)** menggunakan **Flutter** dan **backend Node.js** berbasis scraper open-source `aniwatch` (HiAnime) lengkap dengan proxy HLS (`.m3u8`) dan subtitle WebVTT (`.vtt`).

## Struktur Project

```text
shoanime/
├── backend/                  # Server Express + aniwatch + HLS/VTT proxy
│   ├── package.json
│   ├── .env.example
│   └── src/server.js
└── mobile/                   # Aplikasi Flutter Android 10+ (minSdk 29)
    ├── pubspec.yaml
    ├── android/
    └── lib/
```

## Fitur Utama

- **Backend (`backend/`)**
  - Endpoint `/api/home`, `/api/search`, `/api/category/:category`, `/api/anime/:id`, `/api/anime/:id/episodes`, `/api/episode/servers`, `/api/episode/sources`
  - Endpoint `/api/proxy` untuk me-rewrite playlist `.m3u8` dan meneruskan header `Referer` / `Origin` agar video HLS & subtitle `.vtt` bisa diputar di Android ExoPlayer tanpa error 403/CORS
- **Aplikasi Android 10+ (`mobile/`)**
  - Beranda (Spotlight carousel, Sedang Tren, Episode Terbaru, Top 10, Filter Kategori)
  - Pencarian anime dengan debounce
  - Detail anime (sinopsis, genre, status, daftar episode, tombol lanjutkan episode terakhir)
  - Pemutar video HLS (`video_player` + `chewie`) dengan pilihan **SUB/DUB**, **Server**, **Subtitle WebVTT**, tombol **Skip Intro**, dan penyimpanan **Riwayat & Watchlist** lokal
  - Halaman **Pengaturan** untuk mengganti URL backend tanpa perlu rebuild APK

## Cara Menjalankan

### 1. Jalankan Backend

```bash
cd backend
cp .env.example .env
npm install
npm start
```

Backend berjalan di `http://0.0.0.0:4000` (cek `GET /health`).
Kamu juga bisa men-deploy folder `backend/` ke **Render**, **Railway**, atau **VPS**.

### 2. Jalankan / Build Aplikasi Android 10+

Pastikan Flutter SDK dan Android SDK (API 29–34) sudah terpasang:

```bash
cd mobile
flutter pub get
flutter run
```

Untuk membuat file APK release:

```bash
cd mobile
flutter build apk --release
```

### 3. Menghubungkan HP Android 10+ ke Backend

Buka tab **Pengaturan** di dalam aplikasi Shoanime lalu isi URL backend:
- **Android Emulator**: `http://10.0.2.2:4000` (default)
- **HP Android fisik (satu Wi-Fi dengan PC/server)**: `http://<IP-LAN-PC>:4000` (contoh `http://192.168.1.10:4000`)
- **Server online (Render/Railway/VPS)**: `https://domain-backend-kamu.com`

## Build APK & Deploy via GitHub

### Build APK otomatis di GitHub Actions
1. Upload/push folder `shoanime/` ke repository GitHub kamu.
2. Buka tab **Actions** di GitHub → pilih workflow **Build Shoanime Android APK** → klik **Run workflow** (atau otomatis jalan saat push ke `main`/`master`).
3. Setelah selesai, download artifact **`shoanime-android10-apk`** untuk mendapatkan `app-release.apk`.

### Deploy Backend dari GitHub ke Render
1. Buat akun di [Render](https://render.com) dan hubungkan dengan GitHub.
2. Pilih **New → Blueprint** lalu pilih repository `shoanime` (sudah tersedia file `render.yaml`).
3. Setelah deploy selesai, salin URL service Render kamu (misalnya `https://shoanime-backend.onrender.com`) lalu masukkan ke tab **Pengaturan** di aplikasi Shoanime.
