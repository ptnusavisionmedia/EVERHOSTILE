# 13 — Antarmuka, visual, animasi dan audio
[[Konsep Game|Indeks]] · [[12 LAN dan Penyimpanan|Sebelumnya]] · [[14 Uji dan Rilis|Berikutnya]]

## Prinsip tampilan

Pemain harus segera tahu arah ancaman, apakah senjata siap dan berapa lama sebelum fase berubah. Gunakan panel gelap seperlunya di tepi layar, sisakan ruang tengah untuk kepala zombie dan jalur kabur. Bentuk dasar visual adalah fasilitas industri aktif dengan marka keselamatan, logam bercat dan lampu kerja. Hindari menempelkan lore, logo atau karakter dari game referensi.

| Warna | Kode | Pemakaian |
|---|---|---|
| Arang | #101214 | Latar menu dan pelat teks |
| Baja | #292D32 | Kartu pasif, panel tim |
| Amber | #FF8A24 | Fokus, tombol utama, peringatan gerbang |
| Merah | #D93636 | Bahaya dekat disertai ikon arah dan bunyi |
| Putih | #E5E7E8 | Angka dan teks utama |
| Hijau muda | #A3D69C | Konfirmasi, centang siap dan revive berhasil |

Gunakan font sans-serif yang terbaca dengan angka berbeda jelas. Ukuran awal pada acuan 720p adalah 32 px untuk nomor wave, 24 px angka HP dan ammo, 18 px label, 16 px teks sekunder. Uji hasil pada perangkat nyata. Sediakan pengaturan skala UI dan kontras tinggi.

## Layar wajib dan prioritas

| Layar | Informasi utama | Aksi utama | Ketika gagal |
|---|---|---|---|
| Lobby | Mode, jumlah siap, waktu, identitas host | Siap, Batal Siap, panel LAN | Tampilkan alasan koneksi dan opsi kembali solo |
| Latihan | Senjata, damage terakhir, cadangan tak terbatas | Ganti senjata, kembali | Tutup simulator untuk kembali ke menu |
| Persiapan | Countdown 10 detik dan panah dua gerbang | Ambil posisi | Jika dunia belum siap, tunda mulai dengan status jelas |
| Wave | Wave, sisa musuh, ammo, HP, stamina, tim, waktu | Bertarung | Cadangan kosong memberi petunjuk pisau |
| Down | Sisa waktu, penolong, progres | Merangkak | Indikator progres kembali nol bila bantuan putus |
| Spectator | Nama pemain diikuti, wave dan status respawn | Ganti target | Pilih target lain otomatis |
| Shop | Saldo, harga, saldo sesudah beli, timer | Beli atau pasang | Alasan spesifik dan item tetap dipilih |
| Hasil | Wave selesai, waktu aktif, kill, assist dan rekor | Kembali ke Lobby | Bila gagal menyimpan, tawarkan coba lagi |
| Setelan | Audio, sensitivitas, FOV, aksesibilitas | Terapkan, kembalikan default | Validasi nilai sebelum tutup |

### HUD desktop

~~~text
┌───────────────────────────────────────────────────────────────┐
│ TIM    Lia 80     WAVE 10  •  24 TERSISA          03:24       │
│        Dani ↓18       CRUSHER ▰▰▰▰▱▱             840 CASH     │
│                                                               │
│                      ▲  GERBANG UTARA                         │
│                              +                                │
│                                                               │
│              [E] Tahan untuk menolong • 2.4 dtk               │
│ HP 72    ▰▰▰▰▰▰▰▱▱▱                          RIFLE  18 / 90   │
│ STAMINA  ▰▰▰▰▰▱▱▱▱▱                          [R] Isi ulang    │
└───────────────────────────────────────────────────────────────┘
~~~

Prioritas lapisan dari atas ke bawah adalah hasil, modal pengaturan, toko, status down, peringatan boss, HUD biasa dan efek kosmetik. Tutup modal otomatis ketika karakter tidak lagi berada pada fase yang mendukungnya. Jangan menutupi countdown dengan toast. Ringkas notifikasi kill beruntun menjadi total Cash dalam jendela satu detik.

### Toko 20 detik

Susun kategori di kiri, daftar di tengah dan perbandingan di kanan. Di HP pakai daftar dan lembar detail bergantian. Sorot item terakhir yang masih valid. Jangan menggeser posisi kartu saat pembelian selesai. Label tombol dapat berubah menjadi Beli, Pasang, Terpasang, Penuh atau Kurang 120. Hanya aktifkan konfirmasi kedua untuk reset pengaturan. Transaksi cepat memerlukan satu ketukan.

Peringatan “5 detik lagi” muncul tanpa memindahkan fokus. Tutup layar saat timer nol dan cegah klik terakhir diteruskan sebagai tembakan. Saat tidak membuka toko, pemain tetap bisa bergerak dan melihat arah gerbang.

## Kontrol sentuh

- Lanskap. Gunakan area aman layar sebagai batas. Joystick kiri sekitar 15% lebar dan 76% tinggi. Tembak sekitar 88% dan 68%. Bidik di atasnya. Letakkan aksi reload, pisau dan slot di sekitar jangkauan ibu jari kanan.
- Gunakan ID sentuhan terpisah untuk jalan, lihat dan tembak. Sentuhan yang dimulai di tombol tidak boleh berubah menjadi gerak kamera ketika jari bergeser.
- Tombol tahan revive memiliki ring progres di luar ibu jari. Sediakan opsi alternatif ketuk untuk mulai dan ketuk lagi untuk batal. Persyaratan jarak dan damage tetap sama.
- Sediakan tata letak kidal, sensitivitas terpisah untuk ADS, pengurangan kilatan, getaran nol dan indikator ancaman visual.
- Uji 16:9, 20:9 dan tablet 4:3. Gunakan target sentuh setara sekitar 48 dp atau lebih pada perangkat sasaran. Simpan posisi sebagai persentase area aman dan sediakan Reset Tata Letak.

## Daftar produksi aset

| Paket | Jumlah rancangan | Kebutuhan minimum |
|---|---:|---|
| Operator | 1 badan orang ketiga dan 1 pasang lengan FPS | Titik pegangan senjata, nama rekan dan pose down |
| Senjata | 4 jenis | Mesh FPS dan representasi ringan pada rekan, titik laras dan pegangan |
| Musuh | 4 siluet | Walker membungkuk, Runner ramping, Armored berpelat, Crusher berbadan lebar |
| Lobby | 1 tema UI 2D | Ilustrasi Foundry, ikon, roster, tombol utama, panel latihan |
| Foundry | 5 kelompok landmark dan 1 modul gerbang | Kontainer, tangki, bengkel, pipa, press dan nomor arah |
| UI | 1 tema dan ikon tindakan | Pisahkan ikon isi ulang, heal, down, assist, gerbang dan boss |
| VFX | Set peristiwa | Kilatan laras, hit logam, debu, peringatan area dan kematian |

Mulai dengan mesh primitif. Setelah collision lolos, gunakan sumber aset buatan sendiri atau berizin. Untuk model 3D gunakan GLB, pivot konsisten, satuan meter dan material bersama jika sesuai. Simpan catatan asal, pembuat, izin dan atribusi di docs/assets.md. Jangan mengganti collider permainan hanya karena bentuk mesh berubah.

### Animasi

Pemain membutuhkan idle, berjalan, sprint, bidik, tembak, angkat senjata, reload, tebas, down, revive dan bangun. NPC memerlukan idle, kejar, tanda serangan, pukulan, reaksi hit dan mati. Sinkronkan suara magasin dengan momen gerak tangan. Saat reload batal, posisi tangan kembali ke pose awal tanpa menggandakan peluru. Damage terjadi pada waktu simulasi yang disahkan host meskipun animasi client tertunda.

### Audio

| Bus | Sumber | Aturan |
|---|---|---|
| Master | Semua keluaran | Pengatur utama, cegah clipping dan lonjakan saat horde |
| Music | Lobby, wave, boss | Transisi pendek antar fase, volume turun saat peringatan |
| Effects | Senjata, langkah, benturan | Variasi pitch ringan dan batas bunyi serupa bersamaan |
| Threats | Runner, sirene, Crusher, rekan down | Utamakan ancaman terdekat, padankan dengan tanda visual |
| UI | Pilih, beli, ditolak, hitungan akhir | Umpan balik pendek dan berbeda |

Batasi suara tembakan latihan agar tidak terdengar di arena. Saat audio dimatikan, pemain masih bisa memahami gerbang baru, serangan area, revive dan waktu belanja. Uji dengan headphone, speaker HP dan mode senyap.

Lihat [[15 Android dan Kontrol Sentuh]] untuk persyaratan perangkat dan pengujian sejak M0.
