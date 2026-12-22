# Bangun EVERHOSTILE di Godot 4

> **Proyek yang sudah berjalan.** Untuk migrasi lobby saja gunakan berkas Prompt Eksekusi Claude - Lobby UI 2D.md. Dokumen ini merupakan spesifikasi umum. Pada proyek yang ada, aturan terbaru mengutamakan menu persiapan Control 2D, kamera arena atas 2.5D dan senjata otomatis dari Cfg.WEAPONS. Jangan memulihkan kamera FPS, headshot atau statistik senjata lama. Pertahankan kontrol, profil dan jaringan yang sudah berfungsi.


Kamu adalah programmer gameplay dan level designer Godot. Buat proyek game 3D **EVERHOSTILE** yang bisa langsung dijalankan dengan F5. Kerjakan implementasi lengkap, termasuk scene, script, input, UI, collision, navigasi, aset sederhana dan tes. Jangan berhenti setelah menulis rencana atau pseudocode.

## Cara bekerja

- Gunakan Godot 4.x stabil, GDScript bertipe dan renderer Compatibility. Jika Godot terpasang, cek versinya sebelum mulai dan sesuaikan API. Catat versi yang benar-benar diuji di README.
- Jika punya akses file, periksa folder kerja dulu. Untuk proyek baru buat folder **everhostile-godot/** dengan project.godot di akar folder itu. Bila proyek Godot EVERHOSTILE sudah ada, lanjutkan di sana. Jaga file pengguna dan catatan Obsidian tetap utuh. Kecualikan catatan pribadi, .obsidian, cache .godot dan proyek bersarang dari paket game. Jangan hapus file sumber pengguna.
- Jika hanya bisa menjawab lewat chat, berikan proyek sebagai ZIP bila tersedia. Jika tidak, keluarkan struktur folder dan isi lengkap setiap file dengan nama path. Bila ruang terbatas, selesaikan satu tahap yang bisa dijalankan sebelum beralih ke tahap selanjutnya. Sebutkan file yang masih kurang.
- Spesifikasi ini mandiri. Jika ada GDD lama yang bertentangan, prioritaskan prompt ini. Gunakan scene dan sistem native Godot. Hindari dependensi eksternal, aset berlisensi terbatas, plugin wajib, layanan berbayar, dan langkah perakitan manual di editor.

## Pengalaman yang harus terasa saat bermain

EVERHOSTILE adalah game zombie survival 2.5D tanpa batas untuk solo dan co-op 2–8 pemain. Pemain membuka menu persiapan, mencoba simulasi senjata 2D, menekan Siap, lalu bertahan selama mungkin di arena Foundry. Tujuan tunggal adalah memecahkan rekor wave selesai. Tanpa cerita, cutscene, objective, extraction, atau wave terakhir.

Prioritaskan Android lanskap sejak M0. Bangun seluruh alur untuk dua jempol, termasuk latihan, pertempuran, belanja dan LAN. Pertahankan keyboard dan mouse sebagai pilihan di Windows. Ketentuan Android di bab 15 berlaku di semua tahap. Gunakan bahasa Indonesia untuk teks antarmuka. Solo harus berjalan offline tanpa akun atau server eksternal.

## Arsitektur yang disarankan

- Main.tscn sebagai main scene. Root Node dengan pengendali pertandingan, dunia Node3D dan UI CanvasLayer. Gunakan scene terpisah untuk LobbyScreen berbasis Control, Foundry, Player, Enemy, HUD, Shop dan Results. Gunakan PackedScene untuk spawn. Pembuatan geometri lewat script diperbolehkan.
- Gunakan CharacterBody3D untuk pemain dan musuh, Camera3D untuk pandangan, StaticBody3D untuk bangunan, Area3D untuk interaksi serta hitbox, dan Control dengan anchor untuk UI. Gunakan NavigationRegion3D dan NavigationAgent3D atau grid AStarGrid2D pada bidang XZ. Siapkan data navigasi otomatis, termasuk saat proyek baru dibuka. Tunggu navigasi siap sebelum memulai spawn.
- Simpan konfigurasi senjata, harga, musuh, dan rumus wave terpusat. Pisahkan aturan pertandingan dari tampilan. Gunakan signal untuk memperbarui HUD. Pastikan koneksi signal, callback timer, dan musuh lama tidak terbawa ke sesi berikutnya.
- Daftarkan semua aksi di InputMap. WASD bergerak, mouse melihat, Shift sprint, klik kiri menyerang, klik kanan membidik, R reload, 1/2/3 pistol/utama/pisau, E interaksi dan revive, B toko, Esc buka atau tutup menu. Bebaskan kursor saat menu terbuka dan kembalikan kendali saat ditutup. Klik tombol UI tidak boleh memicu tembakan.
- Satu unit dunia = satu meter, Y ke atas, utara = −Z. Semua angka di bawah sudah dalam meter. Gunakan tinggi karakter 1.8 m, radius collider sekitar 0.35 m, tinggi mata 1.6 m. Buat layer collision terpisah untuk dunia, pemain, musuh, interaksi dan sasaran arena.

## Alur pertandingan

Gunakan satu pengendali fase dengan urutan LOBBY → COUNTDOWN → PREPARE → WAVE → SHOP → WAVE berulang. Ketika semua pemain aktif tumbang, beralih ke RESULTS → RESET → LOBBY.

1. Buka dashboard Solo layar penuh. Sediakan menu LAN untuk membuat atau bergabung ke sesi. Kamera atas 2.5D hanya dipakai untuk pertandingan atau menonton.
2. Peserta pertama yang Siap memicu timer 20 detik. Jika semua siap, pendekkan sisa waktu menjadi maksimal 5 detik, termasuk solo. Batal Siap terakhir menghentikan timer. Saat nol, kunci hanya pemain siap. Pemain lain tetap di lobby dan dapat menonton. Satu arena aktif per sesi.
3. Beri 10 detik persiapan aman di arena. Semua mulai dengan 100 HP, pistol, pisau dan 0 Cash. Jangan bawa perlengkapan latihan. Setelah persiapan, mulai wave 1.
4. Wave selesai hanya jika antrean kosong, tidak ada spawn dalam proses dan semua musuh mati. Bayar bonus sekali. Toko tersedia dari mana pun selama 20 detik. Saat timer habis tutup toko otomatis dan mulai wave berikutnya.
5. Bila semua tumbang, hentikan spawn dan damage segera. Jika musuh dan pemain terakhir mati bersamaan, kekalahan lebih dahulu. Hasil menampilkan wave selesai, waktu aktif, kill, assist, rekor terbaik dan tombol Kembali ke Lobby. Kembali otomatis setelah 12 detik. Reset Cash, upgrade, senjata, timer, gerbang, NPC dan status siap.
6. Hitung waktu hanya selama WAVE. Kalah saat wave 12 berarti 11 wave selesai. Bandingkan wave tertinggi lalu waktu aktif terlama. Simpan rekor Solo dan Co-op terpisah beserta pengaturan di user:// dengan ConfigFile atau JSON. Tangani file hilang atau rusak. Gunakan papan rekor lokal dan beri label jelas.

## Desain lobby

Gunakan layar Control 2D penuh di bawah HUD. Tampilkan mode Solo atau LAN, ilustrasi Foundry, tim, rekam hasil lokal, Senjata, Latihan 2D, Setelan dan satu tombol utama Siap, Batal Siap atau Tonton. Saat countdown, peserta tetap bisa membatalkan dari panel sekunder. Hanya daftar pemain yang bergulir. Menu tidak menggunakan geometri, kamera, avatar aktif atau posisi dunia. Gunakan simulasi senjata 2D tanpa hadiah. Biarkan simulasi host berjalan ketika host berada di menu.

## Desain Foundry

Bangun halaman pengecoran datar 60 × 48 m dengan dinding di X ±30 dan Z ±24. Pakai koordinat lokal arena. Tampilkan arena hanya saat bertanding atau menonton. Denah harus bisa dimainkan sejak tahap pertama dengan mesh primitif, material dan collider yang benar.

| Area | Posisi X,Z dalam meter | Bentuk dan fungsi |
|---|---|---|
| A Kargo | (−19.8, −13.2) dan (−12, −13.2) | Dua kontainer biru, masing-masing 4.2 × 8.4 × 3.6 m |
| B Tangki | (12, −13.2) dan (20.4, −13.2) | Tangki putih berpita merah, diameter 4.8 m, tinggi 4.8 m |
| C Bengkel | (−19.8, 13.2) dan (−12, 13.2) | Dua mesin hijau 4.2 × 7.2 × 2.7 m |
| D Pipa | (12, 13.2) dan (20.4, 13.2) | Bundel pipa kuning 4.2 × 7.8 × 3 m |
| E Press | (0, 0) | Mesin oranye 9.6 × 6 × 6 m memutus garis tembak |
| Spawn tim | X ±1.2 dan ±3.6 pada Z 9.6 dan 12 | Menghadap tengah |

Urutan ukuran objek adalah lebar X × kedalaman Z × tinggi Y. Jaga putaran luar di X ±25.8 dan Z ±20.4 serta putaran dalam di X ±7.2 dan Z ±6. Pastikan jalur utama bebas selebar minimal 3.6 m. Tidak ada posisi aman permanen. Tambahkan nomor gerbang, marka bahaya, rangka logam, lampu dan bayangan untuk memperjelas rute.

- G1 (0, −24) dan G2 (0, 24) aktif dari wave 1. G3 (30, 6) terbuka pada wave 5. G4 (−30, −6) terbuka pada wave 10. Beri lampu berkedip dan peringatan HUD lima detik sebelumnya.
- Setiap gerbang lebarnya 5.4 m dengan lorong terlindung sepanjang 7.2 m. Pemain tidak dapat masuk ke lorong. Spawn musuh di balik sekat, minimal 7.2 m dari pemain, dan pastikan ada rute keluar. Pilih gerbang lain jika mulut dijaga. Jika semua dijaga, beri peringatan dua detik sebelum memakai lorong terjauh yang valid.

## Wave dan AI

W = nomor wave, P = peserta terhubung saat wave dimulai. Jangan hitung penonton. Gunakan titik sebagai pemisah desimal dalam kode. Rumus berikut memakai notasi matematika.

- Jumlah reguler = ceil((6 + 2 × W) × (1 + 0.50 × (P − 1))).
- Batas hidup termasuk boss = min(12 + 4 × P + floor(W / 3), 48).
- Interval spawn = max(0.22, (1.2 − 0.025 × (W − 1)) / (1 + 0.25 × (P − 1))) detik.
- HP reguler = round(HP dasar × (1 + 0.06 × (W − 1))). Pertahankan kecepatan per jenis.
- Wave 1–4 semuanya Walker. Mulai wave 5 gunakan 20% Runner. Mulai wave 10 gunakan 20% Runner dan 10% Armored. Mulai wave 20 gunakan 25% dan 15%. Mulai wave 30 gunakan 30% dan 20%. Bulatkan masing-masing ke bawah, sisanya Walker.
- Tambah satu Crusher setiap kelipatan 10 setelah sepertiga musuh reguler keluar. HP = 1200 × (1 + 0.60 × (P − 1)) × W / 10. Jangan batasi jumlah wave.

| Musuh | HP dasar | Kecepatan m/s | Pola |
|---|---:|---:|---|
| Walker | 100 | 2.4 | 15 damage tiap 1.6 detik |
| Runner | 65 | 5.1 | 10 tiap 1.2 detik, suara peringatan |
| Armored | 220 | 2.1 | 25 tiap 2 detik, pelat dada mengurangi damage badan 35% |
| Crusher | Rumus boss | 2.7 | 40 tiap 4 detik, telegraph lingkaran radius 3 m selama 1.5 detik |

Musuh mengejar pemain aktif terdekat yang terjangkau. Hindari perhitungan rute semua NPC di frame yang sama. Cek ulang jarak serang biasa 1.2 m dan garis pandang saat hit. Jika macet saat mengejar selama 3 detik, hitung ulang rute. Setelah 8 detik, kembalikan musuh ke antrean dengan HP tersisa tanpa hadiah atau duplikasi. Tandai arah tiga musuh terakhir.

## Combat, toko dan co-op

Jalan 4.2 m/s, sprint 6 m/s dan membidik 3 m/s. Stamina 100, sprint menghabiskan 20/detik, pulih 15/detik setelah jeda satu detik. Serangan musuh memberi perlindungan 0.4 detik setelah hit. Tanpa regenerasi HP pasif atau friendly fire.

| Senjata | Damage | Laju | Magasin + cadangan | Reload | Harga |
|---|---|---|---|---|---|
| Pisau | 45 | 1 per 0.65 detik | Tanpa batas | — | Awal |
| Pistol | 34 | 4/detik semi | 12 + 72 | 1.5 detik | Awal |
| Shotgun | 8 pelet × 16 | 1/detik | 6 + 36 | 2.6 detik | 750 |
| Rifle | 27 | 9/detik otomatis | 30 + 150 | 2.1 detik | 1200 |

Gunakan hitscan dari kamera dengan pengecekan penghalang dekat laras. Jarak pistol dan rifle 75 m, headshot 2×. Shotgun menyebar 5° dari sumbu, headshot 1.5×, damage penuh hingga 5.4 m dan melemah sampai 18 m. Pisau berjarak 1.5 m. Buat model senjata orang pertama sederhana, recoil, muzzle flash, hitmarker, animasi reload dan suara sintetis orisinal. Memindahkan senjata saat reload membatalkan transfer peluru.

- Kill Walker / Runner / Armored / Crusher memberi 25 / 35 / 50 / 250 Cash. Assist minimal 20% HP target memberi 40% nilai kill dibulatkan ke bawah. Pembunuh tidak mendapat assist yang sama.
- Bonus per pemain setiap wave selesai = min(150 + 10 × W, 400). Boss memberi tambahan 150 untuk semua peserta.
- Toko menjual isi cadangan pistol 50, shotgun 100, rifle 150, heal 40 HP seharga 100, serta upgrade damage senjata api +20% seharga 600 dan total +40% seharga 1200 setelah level pertama. Cegah pembelian dobel, HP di atas 100 dan saldo negatif. Satu slot utama, ganti senjata yang sudah dimiliki saat jeda tanpa menggandakan amunisi.
- HUD menampilkan HP, stamina, ammo, Cash, tim, crosshair, wave, sisa musuh termasuk antrean, timer aktif dan timer toko. Gunakan latar arang, aksen amber dan teks putih dengan ikon. Pastikan UI terbaca pada 1280 × 720 dan layar sentuh.
- Co-op menggunakan ENet host/client LAN. Host berwenang atas fase, roster, spawn, hit, damage, Cash, pembelian dan revive. Validasi pengirim RPC, fase, jarak, kepemilikan dan laju serangan. Sinkronkan snapshot untuk penonton yang baru masuk. Jika host keluar, kembalikan client ke lobby lokal dengan pesan yang jelas.
- HP nol ketika rekan masih aktif memicu down 30 detik. Tahan E selama 4 detik dalam jarak 1.8 m untuk revive. Putus jika penolong terkena damage atau menjauh. Bangun dengan 40 HP dan perlindungan 2 detik. Saat wave selesai, yang down bangun dengan 40 HP dan yang gugur respawn dengan 60 HP. Jika tidak ada pemain berdiri, langsung game over.

## Urutan pengerjaan dan bukti selesai

1. Selesaikan versi solo yang bisa dimainkan dari lobby → arena → lawan Walker → belanja → wave kedua → kalah → kembali ke lobby. Pastikan F5 bekerja sebelum menambah fitur lain.
2. Lengkapi senjata, latihan, tipe zombie, boss, progres gerbang, rekor dan detail visual.
3. Tambahkan co-op LAN. Uji Android sebagai host dan client, lalu ulangi alur solo dua jempol. Kontrol sentuh wajib sudah berfungsi sejak M0.
4. Buat tes otomatis untuk rumus dan transisi fase. Jalankan pemeriksaan impor, parsing dan tes headless bila Godot tersedia. Jalankan game untuk memeriksa kamera, UI, navigasi dan input jika lingkungan mendukung. Perbaiki error yang ditemukan. Jangan mengklaim pengujian yang tidak dijalankan.

Kriteria penerimaan minimum:

- Solo wave 1 menghasilkan 8 Walker. Jika semua dibunuh sendiri tanpa belanja, saldo setelah wave 1, 2 dan 3 masing-masing 360, 780 dan 1260.
- Wave 10 berempat menghasilkan 46 Walker, 13 Runner, 6 Armored dan 1 Crusher dengan 3360 HP. Maksimal 31 musuh hidup sekaligus.
- Membatalkan Siap, keluar latihan, menutup toko dan mengulang pertandingan tidak meninggalkan kursor, senjata, timer atau NPC lama.
- Uji dua pertandingan berurutan, perubahan gerbang wave 5 dan 10, revive terputus, penonton masuk di tengah sesi, serta simpan dan muat rekor.

Sertakan README berisi versi engine, cara membuka project.godot, menjalankan F5, kontrol, cara uji LAN, perintah tes, struktur folder dan batasan yang masih ada. Akhiri dengan lokasi proyek, fitur yang benar-benar berfungsi, hasil tes aktual dan pekerjaan tersisa. Ikuti juga persyaratan Android di bawah sebelum memulai.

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
