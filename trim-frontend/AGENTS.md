# Panduan kerja frontend TRIM

Gunakan `ApiClient` untuk REST API, `AppRoutes` untuk navigasi per peran, dan store bersama untuk data lintas layar. Ikuti [panduan setup](README.md), lalu jalankan `flutter test` dan `flutter analyze`. Untuk HP fisik, gunakan `API_BASE_URL` dengan alamat yang dapat dijangkau HP, bukan alamat emulator `10.0.2.2`.

## Aturan operasional terkini

- Pengajuan pencairan hanya pada tanggal pelaksanaan (hari H), minimum Rp1.000. Aturan H-2 tidak berlaku lagi. Warga mengajukan dari kartu jadwal di Beranda; Dompet menampilkan saldo dan riwayat.
- Pengurus baru bisa membayar mulai hari H. API menolak pengajuan atau pembayaran di luar aturan, meski dipanggil langsung.
- Backend lokal standar memakai port `3000`. Cek `GET /api/health`; jika memakai `3333`, jalankan server pada port itu dan samakan `API_BASE_URL` di Flutter.
- PHP runtime memakai `trim_app`; migrasi dan seed demo memakai `trim_admin`. Jangan seed atau reset database berisi data nyata.
