# 14 — Pengujian, optimasi dan rilis
[[Konsep Game|Indeks]] · [[13 Antarmuka dan Aset|Sebelumnya]] · [[07 Produksi Godot|Tahapan]]

> [!important] Status
> Ini rencana verifikasi. Semua kasus game berstatus **belum diuji** sampai ada build, alat, tanggal dan hasil aktual. Angka performa adalah target awal.

## Urutan pemeriksaan per build

1. Buka salinan bersih proyek pada versi Godot yang dicatat. Impor sumber, cek error parser, referensi rusak dan file yang hanya tersedia di komputer pembuat.
2. Jalankan tes logika tanpa tampilan untuk konfigurasi, wave, transaksi, damage, rekor dan reset. Buat test runner yang mengembalikan kode gagal jika ada assertion gagal. Simpan perintah aktual di README.
3. Jalankan F5 lalu uji solo sampai kalah dan kembali. Coba menu, mouse, kontrol perangkat sentuh, hitbox, rute NPC dan audio dalam build grafis.
4. Jalankan LAN dengan dua proses dan dua perangkat. Tingkatkan jumlah peserta menjadi empat dan delapan. Catat build host dan client. Gunakan profil tes terpisah.
5. Uji hasil ekspor di luar editor. Log masalah sesuai tingkat keparahan dan ulangi tes yang berhubungan setelah perbaikan.

## Matriks penerimaan

| ID | Skenario | Hasil yang harus diamati |
|---|---|---|
| F01 | Buka proyek tanpa profil dan cache | F5 menampilkan menu Solo tanpa avatar atau kamera dunia aktif, tidak ada error resource |
| L01 | Solo tekan Siap lalu batal sebelum nol | Tidak dipindah dan timer hilang |
| L02 | Tiga dari empat siap, satu latihan | Tiga masuk dengan 16 Walker. Pelatihan tetap terisolasi |
| L03 | Tekan Ready dari dua sumber pada frame berdekatan | Satu status dan satu timer |
| L04 | Countdown habis ketika menu terbuka | Menu tertutup, kontrol kembali dan karakter dapat bergerak |
| A01 | Uji 96 jalur catatan 09 | Semua tujuan dapat dicapai tanpa teleport ke depan pemain |
| A02 | Jaga semua gerbang | Peringatan muncul dan spawn sah tetap berjalan |
| A03 | Lalui kedua putaran tanpa sprint | Tidak ada collider tersangkut atau lantai bocor |
| W01 | Bandingkan W1, 5, 10, 20, 30 dengan catatan 11 | Komposisi dan batas hidup sesuai tabel |
| W02 | Bunuh semua NPC aktif selagi antrean masih ada | Wave tetap berjalan tanpa pembayaran bonus |
| W03 | Cegah satu NPC bergerak 8 detik | Diantrekan sekali dengan HP, kontribusi dan jumlah sisa sama |
| W04 | Bunuh musuh terakhir saat pemain terakhir tumbang | Kekalahan lebih dahulu, tanpa bonus wave |
| W05 | Selesaikan wave 9 lalu lawan Crusher | G4 aktif, indikator boss muncul, NPC reguler boleh habis lebih dahulu |
| C01 | Tembak dari balik press saat kamera melihat sisi musuh | Peluru tertahan jika laras tertutup |
| C02 | Ganti slot saat reload dan buka Esc saat menembak | Peluru tidak bertambah, input tahan berhenti |
| C03 | Pukul Armored di dada dan kepala | Armor hanya berlaku di torso, kontribusi dibatasi HP tersisa |
| C04 | Dua penolong, lalu penolong pertama terkena damage | Hanya satu progres, penolong kedua memulai ulang dari nol |
| C05 | Satu rekan down dan satu gugur ketika wave selesai | Rekan kembali dengan 40 dan 60 HP, masing-masing mendapat bonus |
| E01 | Solo tanpa belanja dengan kombinasi headshot dan pisau | Saldo 360, 780, 1260 setelah tiga wave |
| E02 | Beli dengan ID sama dua kali, saldo kurang atau toko tertutup | Tidak ada tagihan ganda atau saldo negatif |
| E03 | Semua serangan badan dengan pistol, isi amunisi setelah W2 | Bisa menyelesaikan W3 dan membeli rifle dengan sisa 10 |
| N01 | Client masuk pada wave 7 | Snapshot gerbang dan wave benar, status penonton tanpa hadiah |
| N02 | Client atau host keluar saat revive | Lock terlepas, kondisi sesuai tabel catatan 12 |
| N03 | Jalankan 4 pemain wave 10 | Total 66, maksimal 31 hidup, HP boss awal 3360 |
| N04 | Uji latensi simulasi dan perubahan urutan snapshot | Entitas mati tidak muncul kembali, saldo dan fase akhirnya sama |
| S01 | Kalah pada wave 12 dan mulai ulang aplikasi | Rekor kategori tepat 11, inventaris sesi kembali awal |
| S02 | Muat profil uji rusak atau versi lebih baru | Aplikasi berjalan, berkas lama terlindungi dan status terlihat |
| U01 | Gerakkan, lihat dan tembak dengan tiga jari | Tidak ada gerakan tersangkut ketika salah satu jari dilepas |
| U02 | Matikan audio, kurangi kilatan, uji layar sempit | Ancaman, timer dan harga masih terbaca |
| P01 | Ulangi 10 pertandingan | Jumlah timer, node sesi dan koneksi signal kembali ke dasar |
| P02 | Wave 30 dengan 8 peserta dan 48 NPC hidup | Catat frame time, AI, jaringan dan memori selama 5 menit |
| B01 | Buka ekspor Windows dan Android setelah pemasangan bersih | Dapat bermain offline, menyimpan rekor dan kembali ke lobby |

## Profil performa

Catat model perangkat, sistem operasi, resolusi, preset kualitas, peran host atau client, build serta seed. Uji kondisi yang sama tiga kali. Ukur waktu frame persentil ke-95 agar lonjakan sesekali terlihat. Sasaran desktop 60 FPS mendekati 16.7 ms per frame dan Android 30 FPS mendekati 33.3 ms. Tentukan kelas perangkat sasaran dari unit yang benar-benar tersedia.

| Jika lambat saat | Pisahkan penyebab dengan | Urutan perubahan |
|---|---|---|
| Banyak musuh | Bandingkan physics, navigasi, animasi dan render | Sebar pembaruan AI, sederhanakan collision, lalu kurangi animasi jarak jauh |
| Menoleh ke seluruh map | Bandingkan draw call, bayangan, transparansi dan lampu | Gunakan ulang material, kecilkan cakupan bayangan, batasi partikel |
| Semua pemain menembak | Ukur raycast, jumlah suara dan alokasi efek | Batasi efek aktif dan pakai ulang objek yang sering muncul |
| Menjadi host delapan orang | Catat ukuran snapshot, jumlah RPC dan lonjakan tick | Kirim perubahan relevan, kurangi data kosmetik lalu uji ulang |
| Setelah banyak reset | Bandingkan jumlah node dan memori sebelum dan sesudah sesi | Cari referensi tertahan, timer dan koneksi yang belum dilepas |

Perubahan preset grafis boleh mengurangi bayangan, detail partikel dan jarak efek. Pertahankan jumlah zombie, damage, collider serta tanda serangan pada semua perangkat.

## Protokol playtest

Amati sesi baru tanpa menjelaskan kontrol terlebih dahulu. Ukur detik sampai Siap, wave pertama membeli senjata utama, HP ketika belanja, jumlah revive, penyebab gugur, posisi saat gugur dan apakah pemain mengulang sesi. Jangan rekam data pribadi. Setelah sesi, tanyakan apa yang membunuh pemain, kapan ia merasa perlu pindah posisi dan apa yang ingin dibeli berikutnya.

| Build / seed | Perangkat | Jumlah pemain | Waktu Siap | Beli pertama | Wave selesai | Penyebab kalah | Usulan uji |
|---|---|---:|---|---|---|---|---|
| Belum diisi | — | — | — | — | — | — | — |

### Prioritas perbaikan

- **P0** — Crash, profil hilang, tidak bisa masuk arena atau sesi tidak bisa berakhir. Tahan rilis.
- **P1** — Duplikasi hadiah, desinkronisasi HP, spawn tanpa jalan keluar, kontrol utama gagal. Perbaiki dan uji ulang sebelum kandidat rilis.
- **P2** — Teks terpotong pada perangkat tertentu, feedback kurang jelas atau masalah keseimbangan. Catat pengaruh dan keputusan prioritas.
- **P3** — Perbedaan kosmetik kecil yang tidak memengaruhi keputusan pemain.

Untuk setiap masalah tulis ID, build, mode, fase, seed, langkah, harapan, hasil aktual, frekuensi, bukti, pemilik, perbaikan dan hasil tes ulang.

## Paket rilis

- [ ] Kunci versi engine dan gunakan export template yang sesuai. Simpan preset tanpa data penandatanganan pribadi.
- [ ] Siapkan ikon orisinal, nomor build, nama aplikasi, daftar lisensi dan README berbahasa Indonesia.
- [ ] Windows x86_64 — siapkan arsip yang menyertakan executable dan seluruh data pendamping hasil ekspor. Uji dari folder baru.
- [ ] Android — konfigurasikan lingkungan ekspor, landscape, izin jaringan LAN, kontrol sentuh dan penyimpanan. Uji APK internal pada perangkat fisik. Simpan kunci rilis di luar repositori.
- [ ] Pastikan alat debug, lompat wave, profil uji dan log sensitif tidak masuk paket rilis.
- [ ] Lakukan pemasangan baru dan pembaruan dari versi uji dengan profil berisi rekor. Validasi rekor tetap utuh.
- [ ] Lampirkan hasil tes, keterbatasan yang diketahui dan salinan build sebelumnya untuk pemulihan. Jangan menandai target Android atau LAN selesai jika belum diuji.
- [ ] Simpan paket siap distribusi secara lokal. Publikasi ke toko aplikasi merupakan langkah terpisah.

Lihat [[15 Android dan Kontrol Sentuh]] untuk persyaratan perangkat dan pengujian sejak M0.
