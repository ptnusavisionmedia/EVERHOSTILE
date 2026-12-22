# 07 — Rencana produksi EVERHOSTILE
[[Konsep Game|Indeks]] · [[06 Prompt Claude - Godot|Spesifikasi dasar]] · [[08 Arsitektur Godot|Berikutnya]]

## Keputusan desain versi 0.2

**Janji kepada pemain** — Buka menu persiapan bersama teman, coba senjata, lalu lihat berapa lama tim bisa bertahan saat arena semakin terbuka. Setelah kalah, pemain bisa membandingkan hasil dan langsung mencoba strategi baru.

| Pertanyaan pemain | Jawaban desain | Cara memeriksa |
|---|---|---|
| Bagaimana cara bermain? | Saat menu terbuka, aksi Siap langsung terlihat. Solo tidak perlu membuka menu jaringan | Amati pemain baru tanpa memberi arahan |
| Mengapa harus bergerak? | Mesin press memutus pandangan. Dua arah datang baru aktif ketika tim mulai nyaman | Catat posisi pemain sebelum dan sesudah wave 5 |
| Mengapa menghemat Cash? | Membeli perawatan menunda akses senjata utama. Pisau selalu tersedia ketika amunisi habis | Bandingkan riwayat belanja pemain agresif dan hati-hati |
| Bagaimana jika teman kalah? | Revive berisiko membuka pertahanan. Bertahan sampai jeda juga menyelamatkan rekan | Uji posisi ketika satu pemain tumbang dekat gerbang |
| Kenapa main lagi? | Rekor terpisah, rekap performa dan pilihan pembelian yang bisa diubah | Catat apakah pemain memulai sesi kedua secara sukarela |

**Batas versi pertama.** Satu Foundry, satu mode endless, empat senjata termasuk pisau, empat jenis musuh termasuk Crusher, satu arena aktif per host. Solo offline dan LAN 2–8 orang. Rekor lokal. Tidak ada cerita, misi sampingan, evakuasi, akun wajib, toko uang nyata atau keuntungan permanen. Matchmaking internet, papan global dan map lain menunggu evaluasi rilis pertama.

## Paket pekerjaan

Kerjakan sesuai urutan. Bila suatu tahap gagal, pertahankan versi terakhir yang bisa dimainkan dan tulis kasus reproduksi. Setiap tahap mencakup pemeriksaan ulang tahap sebelumnya.

| Tahap | Yang dibuat | Bukti sebelum lanjut |
|---|---|---|
| M0 Fondasi | Proyek Godot, input sentuh, kamera, lantai, karakter, area aman dan setelan | APK debug dapat dikendalikan di HP dan F5 dapat dijalankan di PC |
| M1 Antarmuka dan perpindahan | Lobby 2D, tombol Siap, hitung mundur, Foundry, delapan titik spawn, jalur kembali | Satu pemain bisa menuju arena dan kembali 3 kali dengan alat debug |
| M2 Solo lengkap | Walker, pistol, pisau, HP, wave, satu pembelian isi peluru, kalah dan reset | Main sungguhan sampai wave 2, kalah, hasil 1 wave, ulangi tanpa alat debug |
| M3 Semua variasi | Latihan, dua senjata utama, semua upgrade, tangki, gerbang tambahan, Runner, Armored, Crusher | Wave 5 dan 10 lolos lewat skenario uji dan satu sesi normal |
| M4 LAN | Host, join, sinkronisasi, spectator, revive, keluar di tengah sesi | Dua perangkat menyepakati hasil. Ulangi dengan 4 dan 8 peserta |
| M5 Presentasi | Model orisinal, animasi, efek, audio, pengaturan, rekor dan editor kontrol sentuh | Alur penuh tanpa keyboard di perangkat Android sasaran |
| M6 Kandidat rilis | Profil performa, perbaikan, ekspor Windows dan Android | Build di luar editor lolos [[14 Uji dan Rilis]] |

## Contoh perjalanan pemain pertama

| Momen | Peristiwa | Respons yang harus terlihat |
|---|---|---|
| Masuk | Dashboard Solo terbuka | Pemain melihat Foundry, rekor dan tombol Siap |
| Siap | Satu dari satu pemain siap | Hitungan 5 detik, tombol berubah menjadi Batal Siap |
| Arena | Pemain menghadap press | Kamera atas mengikuti pemain, pistol terangkat, status “Bersiap • 10” |
| Kontak pertama | Walker keluar G1 atau G2 | Tanda arah, bunyi gerbang, delapan target tersisa termasuk antrean |
| Kill pertama | Tiga tembakan badan tepat | Walker gugur, +25 muncul sekali, HUD menjadi 7 |
| Jeda pertama | Semua Walker mati | Ringkasan +200 kill dan +160 bonus, saldo 360, waktu belanja 20 |
| Jeda kedua | Tidak belanja hingga wave 2 selesai | Shotgun terbuka di saldo 780. Membeli menyisakan 30 |
| Kalah | HP mencapai nol ketika wave 3 | Tampilkan 2 wave selesai. Kembali ke lobby dan mulai dengan perlengkapan dasar |

## Bahan yang diserahkan setiap tahap

- Folder sumber yang bisa dibuka melalui project.godot, README singkat, versi engine yang dipakai dan cara menjalankan pengujian.
- Catatan perubahan, tes aktual beserta hasil, kendala yang belum ditutup dan screenshot dari build bila tersedia.
- Satu keputusan per perubahan balancing. Simpan nilai lama, alasan, hasil uji dan pilihan untuk mempertahankan atau mengembalikan perubahan.
- Pisahkan data uji dan profil pemain. Fitur lompat wave dan invulnerable hanya tersedia pada build debug.

## Cara memakai paket dengan Claude

Berikan berkas gabungan di folder proyek atau isi catatan 06–14. Minta Claude mengerjakan M0 sampai M6 secara bertahap. Gunakan nomor tahap saat melanjutkan pekerjaan. Contoh perintah lanjutan:

> Periksa hasil terakhir dan tes yang benar-benar sudah berjalan. Mulai dari tahap pertama yang bukti selesainya belum lengkap. Pertahankan fitur yang lolos. Laporkan file yang diubah, langkah reproduksi dan hasil pemeriksaan sebelum melanjutkan.

Lihat [[15 Android dan Kontrol Sentuh]] untuk persyaratan perangkat dan pengujian sejak M0.
