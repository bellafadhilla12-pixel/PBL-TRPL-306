# TRIM — PBL-TRPL-306

Aplikasi bank sampah untuk warga, pengurus, dan UBS.

- [Backend Laravel dan MySQL](trim-backend/README.md)
- [Frontend Flutter](trim-frontend/README.md)

## Aturan operasional terkini

- Pengajuan pencairan hanya pada tanggal pelaksanaan (hari H), minimum Rp1.000. Aturan H-2 tidak berlaku lagi. Warga mengajukan dari kartu jadwal di Beranda; Dompet menampilkan saldo dan riwayat.
- Pengurus baru bisa membayar mulai hari H. API menolak pengajuan atau pembayaran di luar aturan, meski dipanggil langsung. Aturan yang sama dijaga trigger `before_pencairan_insert`/`before_pencairan_update`; jalankan migrasi `2026_12_16_100000_align_pencairan_trigger_with_same_day_rule` pada database lama.
- Backend lokal standar memakai port `3000`. Cek `GET /api/health`; jika memakai `3333`, jalankan server pada port itu dan samakan `API_BASE_URL` di Flutter.
- Foto katalog membutuhkan `php artisan storage:link` di setiap mesin baru; tanpa symlink itu `/storage/...` akan 404.
- PHP runtime memakai `trim_app`; migrasi dan seed demo memakai `trim_admin`. Jangan seed atau reset database berisi data nyata.
