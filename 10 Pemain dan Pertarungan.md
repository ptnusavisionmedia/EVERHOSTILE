# 10 — Gerak, senjata, damage dan pertolongan
[[Konsep Game|Indeks]] · [[09 Pembangunan Level|Sebelumnya]] · [[11 Wave dan Ekonomi|Berikutnya]]

## Pengendali pemain

Gunakan satu mesin status kehidupan dan satu status senjata. Jangan menggabungkan semua kombinasi gerak, senjata dan UI menjadi puluhan keadaan.

| Kehidupan | Input yang diterima | Keluar ketika |
|---|---|---|
| Lobby | Navigasi UI, Siap dan panel sesi | Masuk pertandingan atau simulasi 2D |
| Training | Simulasi senjata di panel 2D | Tutup panel atau masuk arena |
| Active | Gerak, combat, revive sesuai fase | HP nol atau sesi selesai |
| Down | Merangkak 0.9 m/s dan melihat | Ditolong, jeda, 30 detik habis atau kalah |
| Spectator | Ganti target, setelan | Jeda berikutnya untuk peserta gugur atau kembali ke lobby |
| Results | Kembali, lihat statistik | Timer hasil selesai |

Gerak di bidang XZ mengikuti yaw. Batasi pitch awal ±85°. Normalkan input diagonal. Gunakan percepatan awal 24 m/s² dan perlambatan 30 m/s² sebagai nilai percobaan. Jangan gunakan root motion untuk menggantikan posisi simulasi. Untuk versi pertama, karakter tetap di lantai dan tidak melompati penghalang.

FOV dasar 75°, ADS pistol 62°, rifle 55°, shotgun 65°. Transisi bidik awal 0.16 detik. Saat ADS berakhir kembalikan FOV pilihan pemain. Sprint penuh berlangsung 5 detik untuk 30 m di garis lurus pada kecepatan puncak. Tunggu stamina mencapai 15 sebelum memulai sprint lagi setelah kosong. Batalkan sprint saat reload, membidik, menembak atau menolong.

## Urutan tembakan

1. Input lokal memilih slot dan arah bidik. Putar animasi senjata lokal segera. Hanya host yang boleh mengesahkan hit dan perubahan inventaris.
2. Periksa status aktif, fase WAVE, kecocokan slot, cooldown, ammo dan aksi yang sedang berlangsung. Latihan 2D memakai simulasi terpisah tanpa hit dunia.
3. Ambil titik tujuan dari tengah kamera. Lakukan pengecekan dari laras ke titik tersebut. Bila laras terhalang, tumbukan terjadi pada penghalang terdekat. Abaikan collider pemilik sendiri.
4. Kurangi satu peluru untuk satu tembakan sah. Shotgun menghasilkan delapan ray dengan seed tembakan sama. Gunakan sebaran dalam kerucut 5°, satu pelet berhenti pada hit pertama.
5. Hitung damage tiap pelet, gabungkan per target lalu bulatkan sekali. Kurangi HP, catat kontribusi efektif, dan kirim satu hasil. Target mati hanya boleh membayar hadiah sekali.
6. Bedakan efek tembakan, hit biasa, headshot dan kill. Jika tembakan ditolak, sinkronkan kembali angka peluru dari host tanpa menambahkan hitmarker palsu.

### Aturan senjata

| Aksi | Mulai | Pembatalan dan akhir |
|---|---|---|
| Equip | Pilih slot dimiliki. Usulan waktu angkat 0.25 dtk | Batalkan reload. Tidak bisa memotong cooldown dengan ganti slot |
| Semi | Satu tekan baru untuk pistol atau shotgun | Menahan tombol tidak mengulang tembakan |
| Auto | Rifle selama tombol ditekan dan interval 1/9 dtk terpenuhi | Berhenti saat tombol lepas, magasin kosong, UI aktif atau pemain tumbang |
| Reload | Bila magasin belum penuh dan cadangan positif | Transfer min(kapasitas − isi, cadangan) setelah animasi. Ganti slot atau down membatalkan |
| Melee | Satu ayunan tiap 0.65 dtk | Uji target terdekat dalam kerucut depan 1.5 m dan cek penghalang |
| Revive | Tahan 4 detik, jarak maksimal 1.8 m | Nonaktifkan tembak dan sprint. Lepas tombol, terkena hit, menjauh atau terhalang membatalkan |

### Rumus dan nilai pembanding

Damage = dasar × faktor upgrade × faktor jarak × faktor hitbox × faktor armor. Upgrade 1.0 / 1.2 / 1.4. Pistol dan rifle headshot 2×, shotgun 1.5×. Armor torso mengalikan 0.65. Kepala Armored tidak terkena reduksi. Jarak shotgun hingga 5.4 m memakai 1.0, turun linear ke 0.3 pada 18 m dan nol setelahnya. Pisau tanpa bonus kepala.

| Kasus | Hasil yang diharapkan |
|---|---|
| Walker wave 1, tiga hit badan pistol | HP 100 → 66 → 32 → 0. Kontribusi hit terakhir 32 |
| Walker wave 1, satu headshot lalu badan | 68 + 34 cukup untuk kill |
| Armored wave 10, pistol biasa ke dada | HP awal 339, damage 22 per tembakan |
| Shotgun dekat, semua pelet ke torso biasa | 128 damage, memakai satu shell |
| Rifle level II ke kepala tanpa armor | 27 × 1.4 × 2 = 75.6, dibulatkan 76 |
| Pistol berisi 5 dengan cadangan 3 saat reload | Akhir menjadi 8 dan 0. Jika batal tetap 5 dan 3 |

## Down, revive dan spectator

HP nol hanya menghasilkan Down bila ada rekan lain yang masih aktif. Batalkan reload, lepaskan tombol tahan dan tandai lokasi dengan ikon serta detik tersisa. Selama down, zombie mencari target aktif lain. Timer tetap berjalan saat pertolongan dimulai. Bila waktu pertolongan selesai tepat pada batas akhir, prioritaskan pertolongan sah yang telah mencapai 4 detik.

Kunci satu penolong per target. Jika penolong pertama gagal, penolong baru mulai dari nol. Revive memberi 40 HP dan 2 detik aman yang hilang saat menyerang. Ketika wave berakhir, pemain down pulih di tempat dengan 40 HP. Yang gugur kembali di marker kosong dengan 60 HP, magasin pistol penuh minimal dan inventaris lain dipertahankan. Peserta yang belum bergabung tidak ikut respawn.

Spectator mengikuti rekan aktif dengan kamera orang ketiga terbatas. Jangan tampilkan lawan lewat dinding kecuali penanda tiga musuh terakhir. Jika target keluar, pilih rekan berikutnya. Bila tak ada yang berdiri, segera tampilkan hasil. Tombol keluar dari spectator untuk pengunjung kembali ke lobby tanpa mengubah roster.

## Pemeriksaan rasa bermain

Uji sesi 10 menit dengan guncangan nol dan normal. Pastikan arah bidik kembali tepat setelah recoil, langkah tidak menggeser ray, efek muzzle tidak menutupi sasaran dan tombol tahan tidak tersangkut setelah Esc. Catat rasio tembakan mengenai sasaran, peluru terbuang saat reload dan durasi sebelum down pertama.

Lihat [[15 Android dan Kontrol Sentuh]] untuk persyaratan perangkat dan pengujian sejak M0.
