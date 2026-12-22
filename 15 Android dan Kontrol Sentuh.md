# 15 — Android sebagai platform utama

Bangun EVERHOSTILE agar satu pemain dapat membuka aplikasi, menyiapkan sesi, memainkan seluruh pertandingan, melihat rekor dan mengulang permainan **dengan dua jempol dan tanpa periferal**. Dukungan Windows tetap tersedia. Target rilis mobile pertama adalah Android lanskap. Jangan mengeklaim dukungan iOS tanpa build dan pengujian tersendiri.

## Urutan pengerjaan wajib

| Tahap | Hasil untuk Android | Bukti yang dicari |
|---|---|---|
| M0 | Tampilan lanskap, area aman, kendali sentuh, kamera, menu dan tombol Kembali | Build debug berjalan di HP. Pemain bisa bergerak, melihat, menekan tombol dan menutup menu |
| M1 | Dashboard Solo/LAN, latihan 2D, Siap, Batal dan transisi ke arena | Gunakan seluruh fasilitas tanpa tombol keyboard |
| M2 | Tembak sambil bergerak dan membidik dengan dua jempol, beli amunisi, kalah dan ulangi | Rekam satu putaran dari lobby hingga lobby di perangkat asli |
| M3 | Semua senjata, gerbang dan boss | Tanda serangan tetap terbaca saat kedua jempol menutupi bagian bawah layar |
| M4 | Host dan gabung melalui LAN, revive, spectator dan putus koneksi | Uji Android sebagai host dan client pada dua perangkat |
| M5 | Preset grafis, pengaturan tangan dominan, UI adaptif, aksesibilitas dan audio | Periksa perangkat kecil, tablet dan layar dengan kamera berlubang |
| M6 | APK uji, uji beban dan instalasi ulang | Catat hasil matriks AND di bawah bersama hasil bab 14 |

Jika perangkat, SDK atau export template belum tersedia, lanjutkan fitur yang dapat dikerjakan dan tandai pemeriksaan perangkat sebagai tertunda. Preview ukuran layar pada PC hanya memeriksa layout. Jangan menganggapnya sebagai tes sentuhan fisik, panas atau kinerja Android.

## Kendali dua jempol

Gunakan satu sumber aksi untuk HUD sentuh, keyboard dan mouse. Pisahkan pembacaan perangkat dari logika karakter. Tambahkan MobileHUD.tscn pada CanvasLayer, pengatur sentuhan TouchRouter dan wadah SafeArea. Tampilkan otomatis di Android dan sediakan simulasi debug di desktop.

| Kontrol | Sentuhan | Aturan |
|---|---|---|
| Bergerak | Seret joystick kiri | Zona mati awal 12%, kecepatan proporsional, lepas untuk berhenti. Opsi joystick tetap atau mengikuti sentuhan |
| Sprint | Dorong stik ke depan melewati 90% selama 0.2 detik | Berhenti di bawah 75% atau saat ADS, menyerang, reload atau stamina habis. Sediakan tombol alternatif |
| Lihat | Geser ruang kosong kanan | Gunakan perubahan posisi relatif terhadap ukuran layar. Jangan kalikan perpindahan drag dengan delta waktu |
| Tembak sambil membidik | Tekan tombol tembak kanan, lalu geser jari yang sama | Mulai menembak saat ditekan. Perubahan posisi jari itu juga menggerakkan bidikan sampai jari diangkat, termasuk saat keluar dari lingkaran tombol |
| Pistol, shotgun dan pisau | Satu tekan per serangan | Menyeret tombol setelah tekan tetap menggerakkan kamera tanpa menambah serangan. Opsi tembak kiri untuk pemain tiga jari |
| Rifle | Tahan tembak | Lepas jari, buka panel, berganti fase atau kehilangan fokus langsung menghentikan input otomatis |
| ADS | Ketuk ikon bidik untuk aktif atau nonaktif | Simpan sensitivitas ADS terpisah. Tahan untuk ADS hanya opsi |
| Reload dan slot | Ketuk ikon magasin atau slot | Isi otomatis saat magasin kosong jika ada cadangan dan opsi aktif. Jangan isi otomatis ketika sedang mengganti senjata |
| Interaksi | Ketuk tombol berlabel objek terdekat | Prioritaskan rekan down dalam jangkauan saat wave. Untuk revive, tahan atau aktifkan mode ketuk sesuai bab 13 |
| Toko dan hasil | Ketuk Belanja, kartu barang, Beli atau Kembali | Semua item dapat dijangkau dengan gulir. Tombol Beli dan waktu tersisa tidak ikut hilang saat daftar digulir |
| Penonton | Ketuk Sebelumnya, Berikutnya atau Kembali | Pengunjung boleh kembali ke lobby. Peserta gugur menunggu jeda atau mengonfirmasi keluar dari sesi |

**Kasus utama.** Jempol kiri menggerakkan pemain mengitari press. Jempol kanan mengetuk ADS sekali, lalu menahan dan menggeser tombol rifle untuk mengikuti Runner. Pemain tidak perlu melepas joystick atau memakai jari ketiga. Saat jempol kanan terangkat, tembakan berhenti dan gerakan kiri tetap berjalan.

## Kepemilikan sentuhan

1. Catat ID setiap jari saat menyentuh layar. Beri satu peran sampai lepas atau batal, yaitu UI, joystick, lihat, tembak sambil lihat, atau aksi lain. Tombol tembak kanan memiliki peran gabungan khusus. Jangan biarkan dua komponen memproses gerakan kamera yang sama.
2. Utamakan modal, tombol dan joystick sebelum area lihat. Jari yang memulai geser di daftar toko tak boleh berubah menjadi tembakan. Jika area lihat sedang aktif dan tombol tembak kiri dipakai, arah kamera tetap dikendalikan jari yang melihat.
3. Gunakan event sentuhan dan drag Godot dengan index masing-masing. Tangani pelepasan di luar tombol, sentuhan batal dan ID yang digunakan kembali. Hindari pemrosesan ganda dari mouse emulasi. Satu ketukan menghasilkan satu aksi, termasuk panel Godot yang memakai Button biasa.
4. Saat modal, perpindahan scene, perubahan ukuran layar, kehilangan fokus, down atau akhir wave, lepaskan seluruh aksi tahan dan kosongkan vektor gerak. Abaikan sisa gesture lama sampai jari diangkat. Saat toko kedaluwarsa, wajib ada sentuhan baru untuk menembak.
5. Simpan status aksi per sumber. Melepas tembak kiri tidak mengakhiri tembak kanan yang masih ditahan. Pemrosesan aksi selalu tunduk pada cooldown, status pemain dan otorisasi host.

## HUD lanskap dan area aman

~~~text
┌──────────────────────────────────────────────────────────┐
│ Tim • status         WAVE 08   12 tersisa       Cash  ☰  │
│                     peringatan arah                       │
│                                       ruang geser   ADS  │
│   status sprint               +                          │
│                                     Interaksi    TEMBAK  │
│    JOYSTICK          HP dan stamina              ↕ geser  │
│                  pisau  pistol  rifle         18/90  ↻   │
└──────────────────────────────────────────────────────────┘
~~~

- Gunakan dasar 1280 × 720 dan layout responsif. Ukur persegi area aman perangkat dalam koordinat layar, lalu transformasikan ke koordinat viewport dan CanvasLayer. Jangan memakai koordinat fisik mentah sebagai posisi Control. Hitung ulang ketika resolusi, inset atau sisi lanskap berubah.
- Tempatkan semua target sentuh di dalam area aman dengan margin untuk navigasi gestur. Acuan awal joystick di (15%, 76%), tembak di (88%, 68%), ADS di (88%, 43%). Persentase relatif terhadap area aman. Koreksi bila bertabrakan. Target umum minimal setara 48 dp, tembak 72 dp dan joystick sekitar 112 dp. Ukur ukuran fisik pada HP nyata.
- Gunakan anchor dan Container. Jika ruang sempit, ringkas nama tim, pindahkan detail ke panel dan buat daftar bergulir sebelum mengecilkan tombol. Pertahankan crosshair di pusat render kamera. Tanda serangan tidak boleh tertutup kontrol.
- Editor kontrol menyediakan seret untuk memindahkan, skala, transparansi, tangan kiri, pratinjau dan reset. Cegah tombol kritis tersembunyi, bertumpuk atau keluar layar. Simpan posisi ternormalisasi dalam profil. Tombol reset selalu bisa dijangkau dari setelan.
- Tampilkan ikon dan teks aksi sesuai konteks. Jangan tampilkan petunjuk E, F, B, Esc atau klik kanan pada layar sentuh. Sediakan tombol Siap dan Batal, menu, pengaturan, pindah target dan keluar di setiap layar yang membutuhkannya.

## Siklus aplikasi dan LAN

- Tombol Kembali Android menutup keyboard virtual, lalu panel teratas, lalu membuka menu jeda. Satu penekanan hanya melakukan satu langkah. Dari lobby, minta konfirmasi sebelum keluar. Di LAN, menu lokal tidak menghentikan dunia.
- Saat aplikasi solo masuk latar belakang, simpan checkpoint sah dan pengaturan, hentikan audio, input, waktu aktif serta simulasi. Ketika kembali, tampilkan Lanjutkan. Jangan menembakkan peluru atau mengejar waktu yang berlalu. Jika proses ditutup sistem, pulihkan profil dan buka lobby tanpa menghidupkan kembali sesi lama.
- Di LAN, jangan mengandalkan host tetap berjalan di latar belakang. Kosongkan input client, tampilkan status koneksi dan hentikan gerak ketika pembaruan input kedaluwarsa. Jika host hilang, kembalikan client ke lobby lokal sesuai bab 12. Saat kembali, sinkronkan ulang hanya jika sesi masih sah.
- Sediakan input IP dan port dengan keyboard virtual yang memungkinkan titik pada IPv4. Pastikan tombol Gabung tetap terlihat saat keyboard muncul. Sediakan tempel, validasi alamat, batal dan coba lagi. Jelaskan jika izin jaringan yang dibutuhkan ditolak. Solo tetap dapat dibuka dalam mode pesawat.

## Anggaran render dan baterai

| Preset | Sasaran awal | Perubahan visual |
|---|---|---|
| Hemat | 30 FPS, skala 3D awal 0.70 | Bayangan dinamis mati, partikel minimal, lampu dekoratif sederhana |
| Seimbang | 30 FPS, skala 3D awal 0.85 | Bayangan jarak dekat terbatas, efek standar |
| Lancar | 60 FPS bila stabil, skala 3D awal 0.85 | Prioritaskan waktu frame dan batasi efek berat |

Mulai dari Seimbang, izinkan pengguna memilih. Render HUD pada resolusi antarmuka penuh. Jangan menurunkan frekuensi simulasi, jumlah zombie, akurasi hit, suara peringatan atau visibilitas tanda bahaya untuk mengejar FPS. Profilkan AI dan physics saat menjadi host. Gunakan material bersama, variasi mesh ringan dan batas efek sementara. Jika CPU menjadi hambatan, ukur biaya navigasi serta sinkronisasi sebelum menurunkan resolusi.

## Paket dan tes Android

Siapkan preset ekspor Android sesuai versi Godot proyek, orientasi lanskap, ikon, nomor versi dan identitas aplikasi yang dikonfirmasi untuk rilis. Gunakan APK debug untuk pengujian internal. Simpan rahasia penandatanganan di luar proyek. Dokumentasikan dependensi lokal, perangkat dan cara membuat ulang APK. Jangan mengklaim APK tersedia jika ekspor belum berhasil.

| ID | Langkah uji nyata | Syarat lulus |
|---|---|---|
| AND01 | Instal bersih dalam mode pesawat, solo hingga kalah, ulangi | Seluruh alur bisa dimainkan tanpa keyboard, akun atau jaringan |
| AND02 | Dengan magasin penuh, jalan, ADS, tahan tembak rifle dan geser 2 detik dengan dua jempol. Ulangi sampai magasin kosong | Arah dan gerak independen. Tembakan berhenti saat lepas atau ammo habis |
| AND03 | Tembak satu kali dengan pistol, geser keluar tombol dan lepas | Satu peluru berkurang tanpa input ganda |
| AND04 | Gunakan tiga jari lalu angkat dalam urutan berbeda | Peran jari lain tidak berpindah atau tersangkut |
| AND05 | Biarkan toko berakhir saat jari masih menekan Beli | Tidak ada tembakan atau transaksi ganda |
| AND06 | Coba layar 16:9, 20:9 dengan cutout dan tablet 4:3, ubah sisi lanskap | Semua tombol, penghitung dan harga terlihat serta dapat diketuk |
| AND07 | Ubah tata letak kidal, simpan, buka ulang, reset | Profil pulih, tombol penting dan reset tetap tersedia |
| AND08 | Tekan Home saat sprint dan menembak lalu kembali setelah 30 detik | Solo menunggu Lanjutkan, waktu aktif tidak melonjak dan input bersih |
| AND09 | Masuk LAN lewat keyboard virtual, uji putus Wi-Fi dan host keluar | Ada umpan balik serta jalan kembali ke solo tanpa restart |
| AND10 | Bantu rekan dengan satu tombol lalu terima hit | Revive batal dan ring progres hilang tanpa tembakan liar |
| AND11 | Main 20 menit dengan sesi beban wave 30 minimal 5 menit | Catat p95 waktu frame, memori, suhu jika tersedia dan perubahan baterai. Target preset Hemat p95 ≤33.3 ms pada perangkat sasaran |
| AND12 | Android menjadi host lalu client, uji beban hingga 8 peserta | Catat jumlah perangkat nyata dan simulasi secara terpisah. Periksa sinkronisasi HP, wave dan pembayaran |

Untuk setiap ID simpan model perangkat, versi Android, resolusi, preset, peran jaringan, hasil aktual, bukti dan kendala. Tandai tes tanpa perangkat sebagai belum diuji. Jika target gagal, jelaskan batas perangkat yang benar-benar dicapai.
