# EVERHOSTILE — Panduan pembuatan game

**Godot 4 · Android sebagai platform utama · Windows · Kamera atas 2.5D · Solo offline dan co-op LAN 2–8 pemain**

Tujuan pemain hanya satu, bertahan selama mungkin. Pemain mulai di menu persiapan layar penuh, mencoba simulator 2D dan menekan **Siap**. Di Foundry, tim harus memilih kapan menahan posisi, memutar melewati mesin press atau membantu teman. Setiap jeda 20 detik memberi kesempatan membeli perlengkapan. Pertandingan berakhir saat tak ada pemain yang masih berdiri. Tidak ada cerita, misi, ekstraksi atau wave terakhir.

> [!tip] Perubahan terbaru — lobby layar penuh
> Baca [[01 Lobby dan Persiapan]] untuk rancangan, lalu gunakan **[[Prompt Eksekusi Claude - Lobby UI 2D]]** untuk mengubah proyek yang sudah ada. Berkas itu mandiri. Lihat [[16 Progres Pengembangan]] untuk status aktual. Pertahankan kamera atas 2.5D dan senjata otomatis.
>
> [[Prompt Lengkap Claude - EVERHOSTILE Godot 4]] dan bab produksi awal merupakan referensi pengembangan menyeluruh. Untuk pekerjaan lobby gunakan prompt khusus di atas.

## Alur pertandingan

~~~text
Lobby → Siap → Hitung mundur → Persiapan arena 10 detik
                                      ↓
                               Wave aktif ←──────────┐
                                │       │            │
                         Tim gugur     Bersih → Toko 20 detik
                                ↓
                       Hasil → Kembali ke lobby
~~~

## Buku kerja

| Catatan | Hal yang dibahas |
|---|---|
| [[00 Panduan Serah Terima AI]] | **Mulai di sini** untuk melanjutkan proyek: keadaan terkini, aturan desain, peta kode, tes |
| [[06 Prompt Claude - Godot]] | Spesifikasi mandiri, angka dasar, kontrol dan hasil yang diminta |
| [[07 Produksi Godot]] | Ruang lingkup, pengalaman awal dan tahapan M0–M6 |
| [[08 Arsitektur Godot]] | Struktur scene, InputMap, collision, data dan urutan simulasi |
| [[09 Pembangunan Level]] | Denah Foundry, koordinat, jarak, gerbang, AI dan rute pengujian |
| [[10 Pemain dan Pertarungan]] | Kamera, tembakan, perhitungan damage, animasi aksi dan revive |
| [[11 Wave dan Ekonomi]] | Fase, komposisi musuh, pembayaran, skenario pembelian dan balancing |
| [[12 LAN dan Penyimpanan]] | Sesi host, pesan jaringan, penonton, putus koneksi dan profil lokal |
| [[13 Antarmuka dan Aset]] | Tampilan layar, kontrol sentuh, aset 3D, suara dan aksesibilitas |
| [[14 Uji dan Rilis]] | Matriks tes, profil performa, playtest dan ekspor |
| [[15 Android dan Kontrol Sentuh]] | Dua jempol, area aman, tombol Kembali, performa dan 12 uji APK |

## Papan progres

- [x] Spesifikasi gameplay, desain level dan panduan produksi tertulis.
- [ ] M0 — APK debug mendukung gerak dan kamera dua jempol di HP, serta F5 di PC.
- [ ] M1 — Dashboard 2D, latihan, Siap dan transisi ke arena lolos LB01–LB15.
- [ ] M2 — Satu pertandingan solo lengkap dari Siap sampai hasil.
- [ ] M3 — Semua senjata, gerbang dan tipe musuh berfungsi.
- [ ] M4 — Satu tim LAN bisa bermain, menolong dan menerima hasil yang sama.
- [ ] M5 — Aset, audio, rekor dan kontrol sentuh diuji.
- [ ] M6 — Ekspor Windows dan Android lolos pemeriksaan.

## Checklist implementasi Godot

- [[01 Lobby dan Persiapan]]
- [[02 Arena Foundry]]
- [[03 Pertandingan dan Wave]]
- [[04 Combat dan Ekonomi]]
- [[05 Implementasi dan Pengujian]]

Untuk migrasi menu gunakan prompt eksekusi lobby saja. Berkas GDD v0.2 di folder induk merupakan versi sebelumnya.
