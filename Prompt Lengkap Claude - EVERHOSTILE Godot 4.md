# Claude, bangun EVERHOSTILE di Godot 4

> **Proyek yang sudah berjalan.** Untuk migrasi lobby saja gunakan berkas Prompt Eksekusi Claude - Lobby UI 2D.md. Dokumen ini merupakan spesifikasi umum. Pada proyek yang ada, aturan terbaru mengutamakan menu persiapan Control 2D, kamera arena atas 2.5D dan senjata otomatis dari Cfg.WEAPONS. Jangan memulihkan kamera FPS, headshot atau statistik senjata lama. Pertahankan kontrol, profil dan jaringan yang sudah berfungsi.


Bangun Android sebagai platform utama sejak M0. Targetkan APK yang bisa dimainkan sepenuhnya dengan dua jempol. Pertahankan Windows sebagai platform kedua. Baca seluruh instruksi ini sebagai satu tugas implementasi. Kamu bertanggung jawab atas pemrograman gameplay, desain level, aset, antarmuka dan pengujian. Hasil utama yang kuminta adalah **proyek 3D yang bisa dimainkan melalui F5**, lengkap dengan project.godot, scene, script, resource dan tes. Kerjakan langsung di ruang kerja yang tersedia. Jangan berhenti setelah memberi saran, contoh kode atau daftar pekerjaan.

## Pengalaman yang harus kamu bangun

Tujuan pemain hanya satu, bertahan selama mungkin. Pemain mulai di menu persiapan layar penuh, mencoba simulator 2D dan menekan **Siap**. Di Foundry, tim harus memilih kapan menahan posisi, memutar melewati mesin press atau membantu teman. Setiap jeda 20 detik memberi kesempatan membeli perlengkapan. Pertandingan berakhir saat tak ada pemain yang masih berdiri. Tidak ada cerita, misi, ekstraksi atau wave terakhir.

~~~text
Lobby → Siap → Hitung mundur → Persiapan arena 10 detik
                                      ↓
                               Wave aktif ←──────────┐
                                │       │            │
                         Tim gugur     Bersih → Toko 20 detik
                                ↓
                       Hasil → Kembali ke lobby
~~~

## Cara memakai spesifikasi ini

Semua informasi yang diperlukan ada di berkas ini. Nomor bab mengikuti catatan desain asal. Baca menurut urutan berikut.

1. Bab 06 menentukan perilaku permainan, spesifikasi angka dan cakupan hasil.
2. Bab 07 menjabarkan urutan produksi M0–M6. Bab 08–13 menjelaskan implementasi terperinci. Baca bab 15 sebelum membuat M0 dan terapkan aturan Android pada setiap tahap.
3. Bab 14 adalah rencana pengujian. Lampiran 01–05 menyediakan checklist untuk mengecek pekerjaan tanpa membuka dokumen lain.
4. Ketentuan integrasi di bawah menyelesaikan perbedaan antarbagian. Untuk detail yang belum ditetapkan, pilih solusi paling sederhana yang menjaga gameplay dan jelaskan pilihanmu di README.

## Ketentuan integrasi

- Gunakan satu proyek, satu Main.tscn dan satu sumber konfigurasi. Ambil keputusan permainan melalui simulasi yang sama untuk solo dan host LAN. Jangan buat mode kedua yang menduplikasi aturan.
- Kerjakan per tahap dari M0 sampai M6. Selesaikan alur solo lebih dulu, kemudian lanjutkan tahap berikutnya tanpa menunggu persetujuan rutin. Jika proyek sudah ada, periksa dan pertahankan fitur yang benar-benar berfungsi.
- Cari project.godot EVERHOSTILE terlebih dahulu, termasuk di dalam vault. Lanjutkan proyek yang ada. Jika belum ada, buat proyek sebagai folder saudara di lokasi yang diizinkan. Jika akses terbatas, gunakan folder proyek baru di ruang kerja yang tersedia. Jangan mengubah catatan desain atau menimpa proyek lain.
- Buat semua input, scene, koneksi signal, collision, resource dan data navigasi melalui file proyek atau kode inisialisasi. Pemain cukup membuka project.godot dan menjalankan F5. Jangan mengandalkan node yang harus dipasang pengguna, berkas eksternal yang hilang, atau jalur absolut komputer pembuat.
- Mulai dengan grid AStarGrid2D untuk lantai datar Foundry. Bila proyek yang ada sudah memakai navmesh dengan benar, pertahankan. Ukuran 7.2 m di lorong gerbang adalah jarak minimum titik spawn dari batas pemain. Perpanjang lorong seperlunya untuk sekat dan ruang collider.
- Saat solo atau semua penghuni lobby siap, hitung mundur maksimal 5 detik. Jika masih ada yang belum siap, mulai dengan 20 detik. Hanya pemain yang siap saat timer habis ikut bermain. Pemain yang gugur dalam pertandingan tetap tercatat sebagai peserta. Pengunjung yang menonton dari lobby tidak dihitung.
- Host memproses setiap transisi, hadiah dan pembelian sekali. Gunakan waktu simulasi aktif untuk rekor. Pisahkan profil permanen dari state pertandingan. Gunakan JSON sesuai bab 12.
- Simulasi harga, statistik, angka performa dan contoh tes adalah target desain. Jangan menganggapnya sebagai bukti bahwa aplikasi sudah berjalan. Jangan mengubah aturan atau melemahkan tes agar hasil terlihat lolos.
- Bila engine atau perangkat uji tidak tersedia, lanjutkan implementasi, periksa konsistensi berkas dan siapkan pengujian yang dapat dijalankan kemudian. Bedakan fitur yang sudah ditulis, berhasil diuji, gagal diuji dan belum dapat diuji.

# 06 — Spesifikasi game dan aturan dasar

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

### Kriteria penerimaan minimum

- Solo wave 1 menghasilkan 8 Walker. Jika semua dibunuh sendiri tanpa belanja, saldo setelah wave 1, 2 dan 3 masing-masing 360, 780 dan 1260.
- Wave 10 berempat menghasilkan 46 Walker, 13 Runner, 6 Armored dan 1 Crusher dengan 3360 HP. Maksimal 31 musuh hidup sekaligus.
- Membatalkan Siap, keluar latihan, menutup toko dan mengulang pertandingan tidak meninggalkan kursor, senjata, timer atau NPC lama.
- Uji dua pertandingan berurutan, perubahan gerbang wave 5 dan 10, revive terputus, penonton masuk di tengah sesi, serta simpan dan muat rekor.

Sertakan README berisi versi engine, cara membuka project.godot, menjalankan F5, kontrol, cara uji LAN, perintah tes, struktur folder dan batasan yang masih ada. Akhiri dengan lokasi proyek, fitur yang benar-benar berfungsi, hasil tes aktual dan pekerjaan tersisa.

# 07 — Rencana produksi EVERHOSTILE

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
| M6 Kandidat rilis | Profil performa, perbaikan, ekspor Windows dan Android | Build di luar editor lolos bab 14 Uji dan Rilis |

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

# 08 — Proyek, scene dan data runtime

## Membuka proyek dari nol

1. Gunakan project.godot EVERHOSTILE yang sudah tersedia tanpa mengubah catatan. Jika belum tersedia, buat everhostile-godot di samping folder vault. Gunakan satu versi stabil Godot 4.x untuk semua pengembang, catat nomor tepatnya di README. Pilih GDScript dan renderer Compatibility.
2. Gunakan layar acuan 1280 × 720, orientasi landscape dan UI yang menyesuaikan rasio layar. Mulai dengan physics 60 tick per detik. Simpan nilai waktu dalam detik, gunakan delta untuk gerak kontinu.
3. Buat Main.tscn berikut dan tetapkan sebagai main scene. Pasang kamera sementara dan lantai lebih dahulu. Cek F5 setelah tiap sistem ditambahkan.
4. Buat direktori scenes, scripts, data, art, audio, ui, tests dan docs. Versikan project.godot, scene, resource, sumber aset dan berkas UID yang diperlukan. Abaikan cache .godot, build, profil pribadi serta kunci ekspor.

~~~text
Main (Node)
├── Session (Node)                 pemilik roster, mode dan match_id
│   ├── MatchDirector             fase, deadline, hasil
│   ├── WaveDirector              antrean dan titik masuk
│   ├── CombatResolver            damage, ammo, revive
│   └── WalletService             hadiah dan transaksi
├── World (Node3D)
│   ├── Foundry (Node3D)
│   ├── Players (Node3D)
│   ├── Enemies (Node3D)
│   └── Effects (Node3D)
├── LocalPresentation (Node)
│   ├── AudioDirector
│   └── CameraDirector
└── Interface (CanvasLayer)
    ├── LobbyScreen (Control di SafeArea)
    ├── MatchHUD
    ├── ShopPanel
    ├── ResultsPanel
    └── SettingsPanel
~~~

Simpan profil lokal dan preferensi di ProfileStore yang bertahan saat reset. Jangan simpan HP atau daftar musuh di dalam profil. Satu root aktif sepanjang sesi memudahkan penggantian mode tanpa memutus koneksi LAN.

## Kontrak scene

| Scene | Anak wajib | Pemeriksaan saat masuk |
|---|---|---|
| Player.tscn | CharacterBody3D, CollisionShape3D, VisualRoot, HeadPivot, Camera3D, SpringArm3D, WeaponPivot, InteractRay | Hanya avatar lokal yang menerima input dan mengaktifkan kamera. Sembunyikan kepala sendiri saat FPS |
| Enemy.tscn | CharacterBody3D, collider, VisualRoot, HeadHitbox, TorsoHitbox, AttackOrigin, NavAgent bila memakai navmesh | HP dan ID diisi sebelum tick pertama. Satu pemilik keputusan AI |
| Gate.tscn | Node3D, DoorVisual, Barrier, WarningLight, AudioStreamPlayer3D, tiga Marker3D | ID unik G1–G4, jalur dan penanda valid |
| Foundry.tscn | Geometry, Navigation, Gates, PlayerSpawns, Bounds, Lighting | Delapan spawn berbeda dan empat gerbang lengkap |
| ShopPanel.tscn | Control, ItemList, DetailPanel, BalanceLabel, TimerLabel, BuyButton | Harga berasal dari data yang sama dengan host |

## Aksi InputMap

| Aksi | Default | Konteks |
|---|---|---|
| move_forward / back / left / right | W / S / A / D | Buat empat aksi berawalan move_. Normalisasi diagonal |
| fire / aim / reload / sprint | Mouse kiri / kanan / R / Shift | Hanya ketika senjata aktif |
| slot_pistol / slot_primary / slot_knife | 1 / 2 / 3 | Tolak slot kosong, tampilkan alasannya |
| interact / ready_toggle / shop | E / F / B | E untuk interaksi terdekat atau tahan revive. F khusus lobby pada PC. Di Android sediakan tombol layar untuk semua aksi |
| menu / spectate_next / spectate_prev | Esc / panah kanan / kiri | Menu teratas ditutup dahulu |

Kontrol sentuh memanggil aksi yang sama. Saat menu dibuka atau fokus aplikasi hilang, kosongkan input tahan termasuk tembakan otomatis. Saat kembali, tunggu penekanan baru. Solo dijeda saat aplikasi masuk latar belakang atau menu jeda dibuka. Di LAN menu lokal tidak menghentikan simulasi.

## Layer fisika

Nomor berikut adalah nomor layer di inspector, bukan nilai bitmask. Bentuk hitbox berbeda dari collider penggerak agar satu tembakan tidak dihitung dua kali.

| Layer | Isi | Interaksi utama |
|---|---|---|
| 1 | Dunia dan penghalang peluru | Menghentikan karakter dan tembakan |
| 2 | Badan pemain | Gerak bertabrakan dengan 1, 3 dan 7. Rekan dapat saling lewat |
| 3 | Badan musuh | Gerak bertabrakan dengan 1 dan 2. Pisahkan sesama NPC dengan steering |
| 4 | Area hit kepala dan torso | Ray senjata memeriksa 1, 4 dan 7, aktifkan deteksi Area3D |
| 5 | Interaksi arena dan rekan down | Ray interaksi memeriksa 1 dan 5 agar tidak menembus tembok |
| 6 | Cadangan | Latihan 2D tidak memakai collision dunia |
| 7 | Pembatas lorong khusus | Pemain dan peluru terhalang. NPC bisa keluar |

## Kontrak data

| Data | Kolom | Umur |
|---|---|---|
| WeaponDef | id, damage, pellets, range_m, shots_per_s, reload_s, magazine, reserve, price | Resource konfigurasi dibaca saja |
| EnemyDef | id, base_hp, move_speed, damage, windup_s, cooldown_s, attack_radius | Resource konfigurasi dibaca saja |
| PlayerRun | participant_id, life, hp, stamina, loadout, ammo_by_weapon, cash, kills, assists | Satu pertandingan |
| MatchRun | match_id, phase_seq, wave, completed, active_ms, seed, roster, deadline | Satu pertandingan |
| EnemyRun | enemy_id, type_id, hp, state, target_id, contributions, last_progress | Satu musuh sampai mati |
| LocalProfile | version, best_solo, best_coop, settings | Antar peluncuran |

Jangan ubah Resource senjata bersama saat reload. Dua pistol milik dua pemain memiliki data statis yang sama dan sisa peluru terpisah.

## Urutan satu langkah simulasi

1. Ambil input yang sah untuk fase dan peserta sekarang. Proses perpindahan, cooldown dan permintaan tembak.
2. Kumpulkan hit yang sudah sah, selesaikan damage dan perubahan kondisi. Catat kematian tiap target sekali. Hit sesi lama diabaikan.
3. Periksa kekalahan sebelum memberikan bonus wave. Jika belum kalah, lanjutkan antrean spawn dan cek penyelesaian wave.
4. Publikasikan perubahan status ke HUD dan client. Pisahkan efek visual dari perubahan saldo atau HP.

| Signal yang diusulkan | Pengirim → penerima | Isi |
|---|---|---|
| phase_changed | MatchDirector → UI, audio, input | match_id, phase_seq, phase, deadline |
| enemy_count_changed | WaveDirector → HUD | queued, spawning, alive |
| life_changed | CombatResolver → HUD, kamera | participant_id, state, hp, expiry |
| wallet_changed | WalletService → pemilik | cash, delta, reason, transaction_id |
| results_ready | MatchDirector → profil dan hasil | category, completed, active_ms, personal_stats |

**Tes integrasi pertama.** Masuk lobby tanpa jaringan. Tekan F lalu batalkan. Tekan lagi dan biarkan timer habis. Pastikan tepat satu kamera aktif, satu avatar lokal dan satu timer persiapan. Reset tiga kali dan cek jumlah node per kategori kembali ke nilai awal.

# 09 — Transisi menu dan pembangunan Foundry

## Langkah awal

Gunakan meter dengan +Y ke atas dan −Z ke utara. Pertahankan ARENA_ORIGIN di (180, 0, 0). Gunakan transform global Marker3D tujuan sekali saja.

Buat modul lantai dan blok dengan MeshInstance3D serta StaticBody3D. Untuk objek ukuran lebar × kedalaman × tinggi di bab 06, isi ukuran BoxMesh Godot dalam urutan X, Y, Z yaitu lebar, tinggi, kedalaman. Misalnya Press memakai ukuran (9.6, 6, 6) dan pusat (0, 3, 0). Lantai tebal 0.4 m dipusatkan pada Y −0.2 agar permukaan persis Y 0.

## Batas antarmuka dan arena

Lobby adalah layar Control terpisah. Delapan marker di bawah hanya untuk peserta pertandingan di Foundry. Pengunjung tetap menggunakan dashboard atau menonton. Jangan buat geometri lobby atau marker pemain tambahan.

## Foundry 60 × 48 m

~~~text
                       G1 (0, −24)
         ┌────────────────┬─────────────────┐
         │   A   ▉ ▉      ↓       ◉ ◉   B   │
         │                                  │
G4 ──────┤═══════ jalur Z −6 ═══════════════│
(−30,−6) │          ┌──────────┐            │
         │          │ E  PRESS │            │
         │          └──────────┘            │
         │═══════ jalur Z +6 ═══════════════├── G3 (30,6)
         │   C   ▣ ▣     • • • •    ▰ ▰  D  │
         │               • • • •            │
         └────────────────┴─────────────────┘
                       G2 (0, 24)
~~~

Bangun dalam tiga putaran. Pertama gunakan blok polos sesuai tabel koordinat bab 06. Kedua uji jalur dan pertempuran. Ketiga tambahkan model dan efek selama siluet collision tidak berubah.

| Area | Keuntungan posisi | Risiko | Detail visual |
|---|---|---|---|
| A | Celah 3.6 m di antara kontainer untuk reload | Jalur keluar barat diserang saat G4 aktif | Sudut biru, nomor putih A1 dan A2 |
| B | Jalur melingkar memberi kesempatan berbelok | Tangki melindungi Runner dari pandangan | Pita diagonal merah dan pipa atas |
| C | Dua penutup saat menolong rekan | Musuh dari G2 dapat memotong jalur selatan | Mesin hijau, simbol kunci pas |
| D | Koridor ke timur dan jalur selatan | G3 memotong jalur sejak wave 5 | Pipa kuning dengan penanda D |
| E | Putaran pendek, pemecah garis pandang | Pemain tidak bisa mengawasi G1 dan G2 sekaligus | Press jingga dengan panah arah |

### Rangkaian pengukuran

- Putaran dalam melalui X ±7.2, Z ±6 panjang garis tengah 52.8 m. Pada 4.2 m/s tanpa sprint dan tanpa hambatan, target waktu sekitar 12.6 detik.
- Putaran luar melalui X ±25.8, Z ±20.4 panjang 184.8 m. Waktu jalan teoritis 44 detik. Gunakan selisih besar untuk menemukan collider yang tidak terlihat.
- Jalur X ±7.2 di dekat press memiliki ruang ke tepi press 2.4 m. Tepi mesin di X ±4.8. Pastikan model dekoratif tidak mempersempit jalur di sudut.
- Titik spawn paling selatan berjarak 12 m dari G2. Saat persiapan tampilkan ikon G2 di belakang pemain supaya arah serangan kedua tidak mengejutkan tanpa peringatan.

## Gerbang modular dan navigasi

Gunakan koordinat lokal gerbang dengan +Z menghadap ke dalam arena. Rotasikan modul di empat sisi. Buat gap dinding selebar 5.4 m. Pasang tiga marker pada X −1.5, 0, 1.5. Tempatkan marker minimal 7.2 m di belakang batas gerak pemain. Tambahkan ruang di belakang marker untuk radius badan NPC. Belokan di tengah lorong memutus pandangan. Panjang efektif lorong boleh bertambah agar aturan jarak dan sekat terpenuhi.

Pisahkan penutup visual, blocker pemain dan status spawn. Saat gerbang belum aktif, AI tidak boleh memilih tujuan di dalam lorong. Bangun navigasi dari lantai dan penghalang permanen, kecualikan pintu animasi. Beri NPC tujuan awal di bibir gerbang sebelum mengejar pemain. Setelah keluar, jangan gunakan lorong sebagai jalan pintas.

Untuk prototipe satu lantai, pilihan sederhana adalah grid dengan sel 0.5 m. Tandai sel tertutup sesuai radius NPC terbesar ditambah toleransi 0.1 m. Cegah pemotongan diagonal di sudut. Gunakan titik jalan di kedua sisi sekat. Jika memakai navmesh, periksa konektivitas setelah sinkronisasi dan sebelum countdown berakhir.

**Kasus gagal.** Bila pintu dijaga semua pemain, pilih titik terlindung valid terjauh, beri peringatan, lalu spawn. Jika seluruh titik benar-benar tidak valid, jangan mengurangi jumlah target. Coba titik cadangan terlindung, catat ID gerbang dan tampilkan diagnostik pada build debug. Jika selama 15 detik semua rute rusak, akhiri sesi sebagai gangguan teknis dan kembalikan tim ke lobby tanpa menghapus rekor sebelumnya.

## Pemeriksaan level

- [ ] Semua 8 spawn bebas, termasuk ketika delapan avatar muncul pada tick yang sama.
- [ ] Dari tiap gerbang, uji rute menuju 8 spawn dan 4 sudut untuk Walker dan Crusher. Total 96 kombinasi.
- [ ] Tidak ada peluru menembus press atau pembatas lorong.
- [ ] Uji saat pemain menekan Siap di menu dan saat karakter di arena melewati sudut dinding.
- [ ] Matikan warna sementara. Area tetap terbaca lewat siluet, ikon dan huruf.

# 10 — Gerak, senjata, damage dan pertolongan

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

# 11 — Pengatur wave, AI dan ekonomi

## Kendali pertandingan

Gunakan satu jam simulasi host. Simpan batas waktu absolut per fase. UI menghitung sisa waktu dari batas itu dan tidak berwenang memulai fase. Setiap kali fase berubah, naikkan phase_seq. Sebelum callback timer mengubah data, cocokkan match_id dan phase_seq.

| Fase | Saat masuk | Saat berakhir |
|---|---|---|
| Lobby | Tampilkan dashboard 2D, bersihkan status siap | Satu pemain siap memulai hitung mundur |
| Countdown | Deadline 20 detik, pendekkan ke maksimum 5 detik bila semua siap | Nol siap membatalkan. Waktu habis mengunci roster |
| Prepare | Reset run, beri pistol dan pisau, pindahkan pemain, cek navigasi | Setelah 10 detik, mulai wave 1 |
| Wave | Bekukan P, isi antrean, aktifkan gerbang, hidupkan timer aktif | Kalah diproses dahulu. Bila bersih bayar bonus sekali |
| Shop | Pulihkan rekan, tampilkan saldo, umumkan gerbang baru dan sisa waktu | 20 detik atau deadline tercapai, kunci transaksi lalu naikkan W |
| Results | Matikan damage, hitung rekor, simpan hasil, bekukan waktu | Kembali per pemain atau otomatis setelah 12 detik |
| Reset | Kosongkan dunia, callback dan transaksi sementara | Pastikan seluruh pemain kembali ke lobby |

### Algoritme pembentukan wave

~~~text
P = peserta terhubung pada awal wave
N = ceil((6 + 2W) × (1 + 0.5 × (P − 1)))
R = floor(N × proporsi_runner)
A = floor(N × proporsi_armored)
B = 1 bila W habis dibagi 10, selain itu 0
daftar = acak(N − R − A Walker, R Runner, A Armored)
jika B = 1, sisipkan Crusher setelah ceil(N / 3) reguler
sisa = antrean + sedang_spawn + hidup
selesai hanya ketika sisa = 0 dan pemain aktif > 0
~~~

Ambil proporsi dan rumus HP dari bab 06. Simpan seed untuk mengulang masalah urutan spawn. Gunakan nomor urut per musuh sepanjang pertandingan. HUD harus selalu memenuhi jumlah awal = sisa + kematian sah, kecuali sesi dibatalkan.

| W | P | Walker | Runner | Armored | Crusher | Total | Batas hidup |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 8 | 0 | 0 | 0 | 8 | 16 |
| 5 | 1 | 13 | 3 | 0 | 0 | 16 | 17 |
| 10 | 4 | 46 | 13 | 6 | 1 | 66 | 31 |
| 20 | 4 | 70 | 28 | 17 | 1 | 116 | 34 |
| 30 | 8 | 149 | 89 | 59 | 1 | 298 | 48 |

**Contoh perubahan hitungan.** Wave 1 baru dimulai dengan (8, 0, 0). Saat satu slot dipesan menjadi (7, 1, 0), setelah NPC valid menjadi (7, 0, 1). Jika gagal dibuat, pulihkan ke (8, 0, 0). Saat NPC mati, sisa turun hanya satu kali. Pesan slot sebelum menjalankan operasi asinkron agar batas hidup mencakup slot yang sedang diproses.

## Ritme dan AI

- Ambil gerbang dari daftar aktif yang lolos validasi jarak dan jalur. Utamakan gerbang yang paling lama tidak dipakai dan hindari tiga kali beruntun dari satu sisi bila tersedia alternatif.
- Untuk boss, beri sirene tiga detik. Simpan slot dan status sedang_spawn selama sirene. Jangan izinkan wave selesai ketika ikon boss masih menunggu.
- Ketika batas hidup tercapai, jeda interval. Setelah satu tempat tersedia, keluarkan satu NPC dan lanjutkan interval normal. Jangan memunculkan seluruh antrean susulan sekaligus.
- Pilih target aktif terdekat yang bisa dicapai. Periksa tiap 0.5 detik dengan offset antar-NPC. Ganti bila target hilang atau target lain minimal 25% lebih dekat. Perbarui jalur saat arah terhalang atau target berpindah cukup jauh.
- AI bergerak melalui fase Keluar → Kejar → Persiapan serangan → Hit → Pemulihan. Walker memberi tanda 0.5 detik, Runner 0.35, Armored 0.7 dan Crusher 1.5. Cooldown dihitung sejak awal serangan. Hindari hit jika sasaran sudah di luar jangkauan.
- Crusher mengunci pusat lingkaran saat tanda muncul. Pemain yang keluar dari radius 3 m atau terlindung penghalang tidak terkena. Gunakan garis lantai dan bunyi rendah bersamaan.
- Jika macet, pertahankan enemy_id, HP dan kontribusi saat mengantre ulang. NPC yang menunggu cooldown tidak dianggap macet. Ketika antrean kosong dan tersisa maksimal tiga NPC, beri indikator arah.

## Ekonomi per pemain

Seluruh harga dan hadiah dasar tercantum pada bab 06. Gunakan bilangan bulat untuk Cash. Tidak ada transfer saldo antarpemain. Keputusan utama setiap jeda adalah menambah daya tembak, membeli amunisi atau memperbaiki HP.

| Jalur solo | Setelah W1 | Setelah W2 | Setelah W3 |
|---|---:|---:|---:|
| Tidak belanja | 360 | 780 | 1260 |
| Beli shotgun saat W2 selesai | 360 | 30 | 510 |
| Heal 100 saat W1, beli shotgun setelah W3 | 260 | 680 | 410 |
| Menabung rifle sampai W3 | 360 | 780 | 60 |

Asumsi semua musuh dibunuh sendiri, tidak ada pembelian lain dan pemain cukup terluka untuk membeli heal. Wave 3 memberi 12 × 25 + 180 = 480.

**Uji amunisi.** Pistol awal memiliki 84 peluru termasuk magasin. Semua tembakan badan ke Walker memerlukan 24 peluru pada wave 1, 40 pada wave 2 dan 48 pada wave 3. Total 112. Penghematan sampai rifle pada wave 3 memerlukan headshot, pisau atau pembelian amunisi. Jika membeli isi cadangan 50 setelah wave 2, saldo akhir wave 3 menjadi 1210 dan rifle masih bisa dibeli. Jadikan situasi ini petunjuk kontekstual pertama ketika cadangan menipis.

**Contoh assist.** Walker wave 1 menerima 34 damage dari A, 34 dari B dan 32 efektif dari C. A dan B masing-masing menerima 10, C menerima 25. Pemain yang hanya memberi 19 damage tidak lolos ambang 20%. Berikan bonus wave kepada peserta terhubung, termasuk yang sedang menunggu respawn.

### Transaksi belanja

1. Client mengirim item_id, weapon_id bila relevan, request_id, match_id dan phase_seq. Host memeriksa sesi, status peserta, waktu, kepemilikan dan saldo.
2. Cek syarat item. Tolak isi ulang jika cadangan penuh, heal jika HP penuh, senjata sudah dimiliki jika mencoba membeli ulang, serta upgrade II sebelum I. Pemasangan senjata yang sudah dibeli gratis dan menjaga amunisi.
3. Terapkan barang dan potongan saldo dalam satu perubahan tanpa jeda asinkron. Simpan hasil untuk request_id yang sama. Jangan menagih ulang bila pesan diulang.
4. Tampilkan alasan seperti “Kurang 40 Cash”, “Cadangan penuh” atau “Waktu belanja habis”. Jika permintaan diterima tepat pada deadline, tolak. Setelah toko tutup, tampilkan ringkasan singkat saldo final.

## Tanda perlu penyesuaian

| Gejala | Data yang diperiksa | Percobaan pertama |
|---|---|---|
| Pemain baru kehabisan peluru sebelum memahami toko | Rasio hit, jumlah reload dan penggunaan isi ulang | Perjelas kartu isi ulang saat cadangan rendah |
| Pemain dengan kill rendah terus tertinggal | Selisih waktu mendapat senjata pertama | Naikkan bagian bonus bersama dalam build uji |
| Musuh terasa terlalu tebal | Waktu bunuh dan jumlah peluru per musuh menurut wave | Uji koefisien pertumbuhan HP lebih rendah |
| Tim menyisakan satu Walker untuk menaikkan waktu | Durasi tiga musuh terakhir | Tetap utamakan wave selesai, evaluasi aturan seri sebelum papan kompetitif |

Jangan mengubah nilai dasar saat menguji lebih dari satu hipotesis sekaligus. Dokumentasikan hasil di bab 14.

# 12 — Multiplayer LAN dan penyimpanan

## Tiga cara masuk

**Solo** memakai simulasi lokal tanpa membuka port. **Buat Sesi LAN** membuat host yang juga bisa bermain. **Gabung LAN** meminta alamat IP lokal host dan port yang bisa diubah, usulan awal UDP 24580. Batasi tujuh client ditambah host. Tampilkan status Menghubungkan, Terhubung, Penuh, Versi Berbeda, Waktu Habis atau Host Keluar.

Hanya izinkan mengganti mode melalui lobby saat tidak sedang siap. Jika gagal bergabung setelah target waktu 10 detik, lepaskan peer sementara dan kembalikan kontrol ke lobby lokal. Jangan hapus pengaturan atau rekor. Tidak perlu akun, relay atau konfigurasi internet untuk target awal.

## Urutan sinkronisasi

1. Host memeriksa versi protokol, build, kapasitas, nama tampilan dan kesiapan scene. Tetapkan ID dari koneksi. Nama hanya label tampilan, bukan identitas permanen.
2. Kirim snapshot awal mencakup sesi, nomor fase, jam host, roster, status siap, wave, gerbang dan pemain aktif. Sertakan musuh hidup untuk penonton dan inventaris pribadi untuk pemilik.
3. Client menyiapkan map, menghapus entitas lama, membuat entitas snapshot menurut ID lalu mengonfirmasi siap. Terapkan pembaruan yang lebih baru saja. Tunda kontrol sampai kamera, map dan data pemain tersedia.
4. Host memproses input dan mengirim keadaan berkala. Awali uji dengan simulasi 60 Hz, pengiriman input gerak 30 Hz dan snapshot gerak 15 Hz. Ini anggaran percobaan, sesuaikan setelah profiling. Interpolasi avatar lain, koreksi avatar lokal bila melenceng.
5. Akhir sesi memakai hasil otoritatif yang sama untuk semua peserta. Statistik pribadi dihitung dari ID masing-masing. Penonton murni tidak menerima rekor.

| Pesan konseptual | Arah dan pengiriman | Isi dan pemeriksaan |
|---|---|---|
| request_ready | Client → host, reliable | Nilai siap yang diinginkan. Cek fase dan koneksi |
| move_input | Client → host, unreliable ordered | seq, arah, yaw, pitch, sprint. Tolak urutan lama dan normalisasi input |
| weapon_action | Client → host, reliable | ID aksi, slot, arah dan nomor tembakan. Host memutuskan peluru, cadence, asal dan hit |
| revive_action | Client → host, reliable | Mulai atau batal, ID target. Host mengukur waktu dan jarak terus-menerus |
| buy_item | Client → host, reliable | ID transaksi dan barang. Harga diambil dari konfigurasi host |
| world_delta | Host → client, unreliable ordered | Tick dan transform entitas relevan. Jangan membuat NPC dari paket gerak terlambat |
| entity_event | Host → client, reliable | Spawn, mati, respawn, perubahan HP dan gerbang, dengan ID sesi |
| phase_snapshot | Host → client, reliable | Deadline, wave, hasil dan nomor fase |
| purchase_result | Host → pemilik, reliable | ID transaksi, berhasil atau alasan gagal, saldo dan inventaris terbaru |

Gunakan node pengirim RPC dengan jalur yang konsisten pada semua peer. Pisahkan aliran pesan kritis dan gerak. Host lokal menjalankan fungsi validasi yang sama dengan client. Jangan mengirim ulang seluruh daftar konfigurasi atau mesh setiap tick.

## Keputusan untuk kondisi tidak biasa

| Kejadian | Respons |
|---|---|
| Pemain keluar sebelum kunci | Hapus status siap. Jika daftar kosong, batalkan countdown |
| Pemain aktif keluar saat wave | Hapus avatar dan lock revive, pilih ulang target AI. Jumlah musuh wave ini tetap |
| Pemain terakhir yang berdiri keluar | Jika masih ada peserta down atau gugur, game over. Jika tidak ada peserta, reset langsung |
| Koneksi kembali saat sesi berjalan | Masuk sebagai pengunjung, jangan menggandakan avatar atau mewarisi inventaris lewat nama |
| Pengunjung menonton | Ganti kamera tanpa memberi input gameplay. Kembali ke lobby dengan satu tombol |
| Penghuni lobby menjadi host tanpa ikut wave | Simulasi tetap berjalan untuk peserta lain selama host terhubung |
| Host terputus | Hapus koneksi, tunjukkan alasan, kembalikan client ke solo. Tidak ada migrasi host pada versi awal |
| Dua pemain mencoba revive bersamaan | Terima permintaan valid pertama. Kembalikan status sedang ditolong pada lainnya |
| Client masuk terlambat ke fase toko | Gunakan deadline host, jangan memberi 20 detik baru |

## Profil lokal

Simpan data contoh berikut sebagai JSON di user://profile.json. Waktu disimpan dalam milidetik agar perbandingan tidak bergantung pada pembulatan HUD.

~~~json
{
  "version": 1,
  "best_solo": {"completed": 0, "active_ms": 0},
  "best_coop": {"completed": 0, "active_ms": 0},
  "settings": {
    "look_sensitivity": 1.0,
    "fov": 75,
    "master": 0.8,
    "music": 0.4,
    "effects": 0.8,
    "camera_shake": 0.5,
    "reduce_flashes": false,
    "touch_layout": {}
  }
}
~~~

- Muat profil sebelum menampilkan papan. Jika belum ada berkas, gunakan nilai awal. Bila rusak, simpan salinan untuk pemulihan dan cari cadangan terakhir yang valid. Jangan langsung menimpa data yang gagal dimuat.
- Validasi tipe, versi dan batas pengaturan. Jika versi lebih baru dari build, buka dengan nilai aman tanpa menimpa berkas lebih baru. Simpan versi lama sebelum migrasi.
- Bandingkan pasangan completed dan active_ms dari run yang sama. Urutkan berdasarkan completed dahulu, lalu waktu lebih lama. Kategori Solo atau Co-op ditetapkan dari jumlah peserta wave 1 dan tidak berubah meski pemain lain keluar.
- Tulis checkpoint setelah akhir wave dan hasil akhir. Simpan sementara, baca ulang, pastikan valid, lalu ganti profil sambil menjaga cadangan. Bila gagal tampilkan “Rekor belum tersimpan” dan sediakan coba lagi. Hindari penulisan tiap frame.
- Profil lokal tidak menyimpan alamat IP, identitas jaringan, inventaris pertandingan atau Cash. Host hanya mengirim hasil peserta. Masing-masing perangkat menjaga rekor sendiri.

## Uji dua perangkat

Jalankan host dan satu client dengan profil uji berbeda. Bergabung, siap bersamaan, lalu catat jumlah musuh awal wave 1 yang harus sama-sama 12. Selesaikan wave, beli dua barang berbeda, putuskan client di wave berikutnya dan cek host tetap dapat bermain. Ulangi dengan host yang keluar, kemudian pastikan client bisa memulai solo tanpa membuka ulang aplikasi.

# 13 — Antarmuka, visual, animasi dan audio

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

# 14 — Pengujian, optimasi dan rilis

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
| A01 | Uji 96 jalur bab 09 | Semua tujuan dapat dicapai tanpa teleport ke depan pemain |
| A02 | Jaga semua gerbang | Peringatan muncul dan spawn sah tetap berjalan |
| A03 | Lalui kedua putaran tanpa sprint | Tidak ada collider tersangkut atau lantai bocor |
| W01 | Bandingkan W1, 5, 10, 20, 30 dengan bab 11 | Komposisi dan batas hidup sesuai tabel |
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
| N02 | Client atau host keluar saat revive | Lock terlepas, kondisi sesuai tabel bab 12 |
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

# Lampiran — Checklist implementasi 01–05

# 01 — Lobby persiapan layar penuh


**EVERHOSTILE · Spesifikasi antarmuka v0.3 · Android lanskap dan Windows**  
Status rancangan untuk implementasi. Arena tetap menggunakan kamera atas 2.5D yang sudah berjalan. Lobby sepenuhnya berupa antarmuka 2D. Tidak ada ruangan, avatar untuk digerakkan, kamera dunia, jalur jalan, pintu, titik spawn lobby atau interaksi berdasarkan jarak.

## 1. Tujuan dan batas fitur

Saat game dibuka, pemain langsung melihat peta yang akan dimainkan, siapa yang ikut dan satu tombol utama untuk bersiap. Solo menjadi pilihan awal dan berfungsi tanpa jaringan. Pemain yang sudah tahu caranya cukup mengetuk **Siap** satu kali lalu menunggu lima detik. Tidak ada layar “ketuk untuk masuk” tambahan.

- Pertahankan Foundry, senjata otomatis, mode Solo dan LAN, rekor lokal, pengaturan, latihan, penonton serta hasil pertandingan.
- Persiapan tidak memberi Cash atau perlengkapan tambahan. Pistol dan pisau menjadi perlengkapan awal semua peserta. Senjata utama dibeli saat jeda pertandingan.
- Foundry adalah satu-satunya arena. Tampilkan nama dan karakteristiknya secara langsung. Jangan menampilkan tombol pemilihan peta, toko permanen, hadiah, akun atau slot undangan jika fiturnya belum tersedia.
- Bedakan **lobby** untuk mengambil keputusan sebelum bertanding dan **persiapan arena** selama 10 detik untuk mengambil posisi setelah daftar peserta terkunci.

## 2. Komposisi layar

Gunakan satu bidang utama bergaya poster industri dengan ilustrasi asli Foundry di kiri dan satu panel tim yang lebih terang di kanan. Hindari deretan kartu kecil dengan bobot visual sama. Aksi utama selalu menempel di bawah panel tim. Semua teks berikut adalah contoh tampilan, bukan data yang ditanam tetap.

~~~text
┌──────────────────────────────────────────────────────────────────────┐
│ EVERHOSTILE            [ Solo ] [ LAN ]              [⚙ Setelan]    │
├──────────────────────────────────────────┬───────────────────────────┤
│                                          │ TIM                 3 / 8 │
│      ilustrasi 2D mesin press            │ 2 siap                     │
│      dengan siluet crane dan pipa        │ ✓ Nara     Host    Siap    │
│                                          │ ✓ Dika     Kamu    Siap    │
│  ENDLESS SURVIVAL                        │ ○ Salma            Menunggu│
│  FOUNDRY                                 │                           │
│  Bertahan selama mungkin.                │ Mulai dalam 00:14          │
│  Perlengkapan awal   Pistol · Pisau      │ [      BATAL SIAP       ] │
├──────────────────────────────────────────┴───────────────────────────┤
│ [Senjata]      [Latihan]      [Rekor]             LAN · Terhubung    │
└──────────────────────────────────────────────────────────────────────┘
~~~

**Tampilan Solo.** Sorot Solo. Panel kanan berjudul “Bermain sendiri”, memuat nama lokal atau “Kamu”, status “Offline”, rekor Solo dan keterangan “Mulai 5 detik setelah siap”. Tampilkan **Siap**. Hilangkan tujuh slot kosong, alamat IP, indikator jaringan LAN dan tombol Tonton. Jika belum ada rekor, tulis “Belum ada pertandingan” hanya bila profil memang mencatat belum pernah bermain. Jika tidak tersedia riwayat, gunakan “Rekor 0 wave”.

**Tampilan LAN.** Panel kanan menampilkan jumlah koneksi dari kapasitas sesi, jumlah siap, nama, penanda Kamu dan Host, serta status per baris. Angka 3/8 berarti tiga koneksi dari delapan slot, sedangkan 2 siap berarti dua peserta siap. Setelah penguncian, ubah penamaan menjadi “Bermain” dan “Menonton” sesuai peran yang diketahui. Pengunjung yang belum menonton ditandai “Di lobby”. Jangan menebak status jaringan atau menampilkan ping palsu.

### Ukuran acuan dan adaptasi

| Bagian | Acuan 1280 × 720 | Perilaku |
|---|---|---|
| Area isi | Margin kiri kanan 40, atas bawah 24 | Di dalam batas aman. Padding dapat turun hingga 12 unit pada tampilan ringkas |
| Header | Tinggi 72 | Logo teks kiri, pilihan mode tengah, Setelan kanan |
| Isi | Tinggi 504, dua kolom lebar 728 dan 448, sela 24 | Pakai rasio kira-kira 62/38 dari ruang setelah sela |
| Footer | Tinggi 64 | Senjata, Latihan, Rekor dan status sesi |
| Jarak vertikal | 16 antara header, isi dan footer | Total 24 + 72 + 16 + 504 + 16 + 64 + 24 = 720 |
| Panel tim | Padding 24, baris pemain 52, tombol utama 64 | Hanya daftar pemain bergulir. Judul, waktu dan aksi utama tetap terlihat |

Ukuran adalah unit desain, bukan piksel fisik wajib. Gunakan Container dan minimum size. Hitung ruang setelah safe area serta skala teks. Target sentuh setara minimal 48 dp. Jika ruang sempit, kurangi dekorasi, ringkas keterangan dan pindahkan aksi sekunder ke menu **Lainnya**. Jika dua kolom tetap tidak muat, gunakan banner Foundry pendek di atas panel tim. Prioritaskan status, waktu dan tombol di layar pertama. Jangan mengecilkan seluruh UI sampai teks sulit dibaca.

Pada layar 20:9 perluas ilustrasi dengan crop proporsional. Pada tablet 4:3 batasi lebar isi dan biarkan daftar memakai tinggi tambahan. Untuk ukuran sangat pendek, sembunyikan ilustrasi dan pertahankan judul Foundry. Uji juga skala teks 125%, nama panjang dan delapan pemain. Nama memakai elipsis dan bisa dibaca penuh saat diketuk. Tag Host/Kamu tetap terlihat.

## 3. Arah seni dan umpan balik

- Dasar #101418, panel #1C242B, garis pemisah #39444D, teks utama #F4F5F1, teks sekunder #BCC7CF. Gunakan amber #FFAE38 untuk aksi utama dengan teks gelap #15191D. Status siap memakai centang dan teks hijau #9EDCAF. Kesalahan memakai ikon serta teks #FF9898.
- Ilustrasi memakai siluet press, tangki dan jalur berpipa dengan cahaya jingga dari sisi kiri. Gelapkan area di belakang judul. Buat menggunakan SVG lokal, TextureRect atau gambar bentuk melalui Control._draw(). Jika gambar gagal dimuat, tampilkan bidang warna, pola garis dan nama peta. Hindari render dunia 3D untuk dekorasi.
- Judul Foundry 56 unit tebal, judul panel 26, aksi utama 22 tebal, teks 18 dan label pendukung 16 pada acuan. Gunakan font lokal yang memuat seluruh karakter. Ikon harus punya label atau nama aksesibel dan tetap terbaca tanpa emoji.
- Tombol mempunyai keadaan normal, fokus keyboard, ditekan, menunggu, nonaktif dan gagal. Beri garis fokus jelas, perubahan warna saat ditekan dan alasan dekat tombol yang tidak aktif. Batal Siap memakai bidang gelap dengan garis amber, bukan tombol merah destruktif.
- Transisi panel 140–180 ms. Kurangi atau matikan animasi jika pengguna memilihnya. Bunyi ketuk sekali per aksi dan bunyi hitung sekali per detik untuk lima detik terakhir. Jangan menduplikasi bunyi yang sudah dijalankan game.gd. Informasi kritis tetap terbaca saat suara mati.

## 4. Fungsi panel

| Aksi | Isi dan perilaku | Saat ditutup |
|---|---|---|
| Solo | Mode lokal default. Jika sedang terhubung, jelaskan konsekuensi sebelum keluar dari LAN | Kembali ke dashboard lokal hanya setelah koneksi dilepas |
| LAN | Pilihan Buat Sesi dan Gabung. Tampilkan port bawaan dari Cfg.PORT, alamat host bila valid, input IP, port dan tombol Batal | Jika dibatalkan saat menghubungkan, hentikan percobaan lama dan abaikan hasil terlambat |
| Senjata | Bandingkan pistol, pisau, shotgun dan rifle melalui Cfg.WEAPONS. Tampilkan damage per pelet, magasin, cadangan, reload, harga dan penanda Awal atau Beli saat jeda | Tidak memberi barang, tidak mengubah loadout awal |
| Latihan | Simulator sasaran 2D dalam panel layar penuh dengan pilihan senjata, target, tombol tembak, isi ulang, damage terakhir dan reset | Hapus status latihan serta input tahan. Kembali ke fokus sebelumnya |
| Rekor | Baca best_solo dan best_coop dari profil lokal. Tampilkan wave selesai serta waktu aktif dari rekor yang sama | Catatan tetap tersimpan. Beri pesan bila profil gagal dibaca |
| Setelan | Gunakan panel yang ada untuk audio, grafis, kamera atas dan kontrol sentuh. Sediakan Terapkan dan Kembali | Jangan tinggalkan joystick aktif setelah keluar dari pratinjau tata letak |
| Tonton | Muncul untuk pengunjung saat PREPARE, WAVE atau SHOP dengan target valid | Tombol Kembali membuka dashboard tanpa menambah peserta |
| Keluar sesi | Client meninggalkan LAN. Host diberi peringatan jika tindakannya memutus semua pemain | Batal mempertahankan sesi, konfirmasi memulihkan Solo |

**Latihan 2D.** Gunakan target grafis dengan opsi jarak simulasi 3.6, 7.2 dan 10.8 m untuk senjata api. Sediakan target dekat 1 m untuk pisau. Modelkan damage badan saja, laju tembak, jumlah pelet dan waktu isi ulang menurut konfigurasi aktif. Beri label “Simulasi • tanpa hadiah”. Cadangan tak terbatas, tetapi magasin berkurang. Jika sebaran atau fisika tidak disimulasikan, tulis “Damage maksimum pada sasaran” untuk total pelet ideal. Tidak ada ray ke dunia, pemanggilan RPC serangan, kill, Cash atau perubahan profil. Jika peserta siap hendak masuk, tutup latihan sebelum memberi kontrol arena.

**Navigasi.** Sentuh atau klik untuk memilih. Tab dan Shift+Tab berpindah fokus, Enter atau Spasi mengaktifkan tombol, F memicu aksi Siap hanya dari dashboard aktif. Jangan proses F saat mengetik, mengedit kontrol atau membuka modal. Esc dan Kembali Android menutup keyboard virtual, lalu panel teratas, lalu konfirmasi keluar sesuai mode, satu langkah per input. Kembalikan fokus ke tombol asal setelah panel ditutup.

## 5. Sistem kesiapan dan koneksi

Pisahkan fase pertandingan milik host, mode jaringan, dan panel lokal. Membuka Setelan tidak mengubah fase. Waktu pada layar berasal dari snapshot host. Animasi, callback UI dan pergantian tab tidak pernah memulai pertandingan sendiri.

| Kondisi | Aksi utama | Respons |
|---|---|---|
| Solo, belum siap | Siap | Satu permintaan siap. Setelah diterima, tampilkan 00:05 dan Batal Siap |
| LAN belum terhubung | Buat Sesi atau Gabung | Jangan aktifkan Siap sampai identitas dan snapshot awal tersedia |
| Permintaan sedang diproses | Menghubungkan… atau Memperbarui… | Cegah kirim ganda. Sediakan batal untuk sambungan baru |
| Sebagian siap | Siap atau Batal Siap menurut pemain lokal | Host memulai 20 detik saat peserta pertama siap |
| Semua siap | Batal Siap | Pangkas sisa menjadi min(sisa, 5 detik). Jangan menambah waktu yang sudah lebih pendek |
| Ada yang batal atau keluar | Sesuai daftar terbaru | Jika tersisa peserta siap, waktu tidak diperpanjang. Jika nol, hapus timer dan kembali LOBBY |
| Timer mencapai nol | Memuat Foundry… bagi peserta yang dikunci | Host mengunci daftar sekali. Tampilkan status memuat tanpa persentase palsu |
| Pengunjung saat arena dipakai | Tonton atau Menunggu pemain aktif | Tampilkan fase dan wave bila tersedia. Jangan tampilkan “Wave 0” saat persiapan |
| RESULTS | Kembali ke Lobby untuk peserta | Setelah kembali lebih awal tampilkan “Menunggu sesi selesai” hingga reset global. Pengunjung tidak menerima hasil pribadi |
| Koneksi terputus | Kembali ke Solo atau Coba Lagi | Tampilkan alasan, hapus status menunggu serta timer lama, pertahankan profil |

- Gunakan ready_count dari peers sebelum penguncian. Setelah _lock_roster(), peers.ready sudah direset. Tentukan siapa yang masuk dari daftar peserta pertandingan, bukan centang sebelumnya.
- Satu tekanan mengirim nilai tujuan eksplisit. Blokir ketuk ganda, pengulangan tombol dan event emulasi mouse. Lepaskan status pending jika snapshot mengonfirmasi, permintaan ditolak, fase berubah, atau koneksi hilang. Bila tidak ada konfirmasi dalam 3 detik, tampilkan “Status belum terkonfirmasi” dan baca ulang keadaan terbaru sebelum mencoba lagi. Jangan memaksa sukses.
- Jika pemain menekan batal tepat saat waktu habis, keputusan host yang berlaku. Selama countdown, tampilkan waktu dan akses Batal Siap di atas panel sekunder bagi peserta siap. Jangan menutupi tombol dengan pesan singkat. Jangan berpindah mode ketika COUNTDOWN atau saat permintaan siap tertunda.
- Jika host tidak ikut bermain, dashboard tetap aktif sementara host menyimulasikan arena untuk peserta lain. Jangan menjeda SceneTree, jaringan, pengatur wave atau AI secara global karena menu seseorang terbuka.

## 6. Susunan scene yang disarankan

~~~text
Interface (HUD yang sudah ada)
└── SafeArea
    ├── LobbyScreen (Control, Full Rect)
    │   ├── Background (TextureRect atau Control)
    │   └── MarginContainer
    │       └── VBoxContainer
    │           ├── Header (logo, mode, Setelan)
    │           ├── Content (banner Foundry, panel sesi)
    │           │   └── SessionPanel
    │           │       ├── Status
    │           │       ├── ScrollContainer > RosterRows
    │           │       ├── Countdown
    │           │       └── PrimaryButton
    │           └── Footer (Senjata, Latihan, Rekor)
    ├── ModalLayer (LAN, setelan, statistik, latihan)
    └── CountdownOverlay (waktu dan batal saat modal terbuka)
~~~

Satu pengendali menerjemahkan snapshot menjadi tampilan. Hubungkan signal satu kali. Perbarui perbedaan data per ID pemain, bukan membangun ulang semua tombol setiap frame. Pertahankan posisi gulir dan fokus ketika nama, jumlah siap atau waktu berubah. Matikan penerimaan input pada dekorasi, blokir sentuhan yang menembus modal, dan cegah fokus pada kontrol tersembunyi.

Saat dashboard tampil, sembunyikan gamepad virtual, garis bidik, HUD tempur, indikator dunia dan reticle. Input mouse bebas. Hentikan input gerak dan tembak lokal, tetapi biarkan pesan jaringan, UI, dan simulasi host berjalan. Saat masuk Foundry, kosongkan input lama dan aktifkan kontrol permainan hanya setelah avatar serta kamera valid. Saat kembali, bersihkan target spectator, latihan, status pending dan efek sesi. Jangan ubah posisi arena atau mekanik combat.

## 7. Kriteria penerimaan

| ID | Tindakan | Hasil wajib |
|---|---|---|
| LB01 | Buka game offline dari profil baru | Dashboard Solo tampil langsung, tidak ada objek lobby fisik atau input gerak |
| LB02 | Tekan Siap lalu batal sebelum habis | Satu timer 5 detik, kembali idle tanpa masuk arena |
| LB03 | Tekan F dan ketuk Siap hampir bersamaan | Satu permintaan, satu perubahan status dan satu bunyi |
| LB04 | Empat koneksi LAN, tiga siap, satu melihat Senjata | Tiga masuk, wave 1 berisi 16 Walker, pengunjung bisa menonton |
| LB05 | Semua siap lalu satu batal | Sisa tidak naik, batal terakhir menghapus timer |
| LB06 | Masuk saat wave 7 lalu keluar dari spectator | Kembali ke menu, tidak mendapat Cash atau mengubah jumlah musuh |
| LB07 | Berlatih dengan rifle, tutup sambil menahan tembak | Tidak ada tembakan liar, hadiah atau senjata latihan di arena |
| LB08 | Tekan Siap, buka Setelan hingga waktu habis | Waktu tetap terlihat. Hanya peserta terkunci masuk arena dengan kontrol bersih |
| LB09 | IP salah, sesi penuh, host putus atau percobaan dibatalkan | Tidak ada status menggantung. Solo bisa dimainkan tanpa memulai ulang |
| LB10 | Host tetap di menu dan dua client bermain | Wave berjalan untuk dua peserta. Host bisa menonton lalu kembali |
| LB11 | Delapan nama panjang, 125% teks, cek 16:9, 20:9 dan 4:3 | Tidak ada elemen bertumpuk. Daftar bisa digulir, waktu dan aksi utama tetap terlihat |
| LB12 | Ketik IP lalu tekan Kembali Android berulang | Keyboard lalu modal tertutup secara berurutan. Tidak ada aksi ganda |
| LB13 | Kalah, kembali lebih awal, mainkan tiga sesi | Profil bertahan, tombol aktif kembali setelah reset, tidak ada duplikasi node atau signal |
| LB14 | Pulihkan aplikasi setelah kehilangan fokus saat countdown | Solo mengikuti aturan jeda, LAN mengikuti snapshot terbaru. Tidak ada ketukan sisa |
| LB15 | Periksa kamera dan senjata dalam Foundry sesudah migrasi | Kamera atas, tembakan otomatis, kontrol sentuh, toko dan revive tetap bekerja |

Bukti minimal berupa screenshot Solo, LAN penuh, countdown, pengunjung dan tampilan sempit. Sertakan hasil tes aktual, perangkat dan keterbatasan. Semua skenario di atas masih berupa target sampai implementasi dijalankan.

## 02 — Arena Foundry di Godot 4


### Checklist Foundry.tscn

- [ ] Siapkan lantai 60 × 48 m dengan pusat permukaan lokal (0, 0, 0). Gunakan StaticBody3D dan CollisionShape3D untuk penghalang.
- [ ] Tempatkan kontainer di barat laut, tangki di timur laut, bengkel di barat daya, pipa di tenggara dan mesin press di tengah.
- [ ] Pasang delapan Marker3D untuk peserta. Pisahkan dari marker zombie di lorong gerbang.
- [ ] Gunakan empat instance Gate.tscn. Pasang penutup visual, lampu, audio peringatan dan pembatas pemain.
- [ ] Uji jalur dalam dan luar menggunakan AStarGrid2D atau NavigationRegion3D sebelum memasang dekorasi.

| Gerbang | Posisi lokal (X, Z) dalam meter | Wave mulai aktif |
|---|---|---:|
| G1 utara | (0, −24) | 1 |
| G2 selatan | (0, 24) | 1 |
| G3 timur | (30, 6) | 5 |
| G4 barat | (−30, −6) | 10 |

**Uji penerimaan.** Walker dan Crusher dapat mencapai delapan titik pemain serta empat sudut dari setiap gerbang. Setelah reset, G3 dan G4 tertutup kembali.

## 03 — Pertandingan dan wave di Godot 4


### Checklist MatchDirector dan WaveDirector

- [ ] Jadikan host sebagai pemilik fase. Gunakan simulasi lokal yang sama saat solo.
- [ ] Terapkan urutan Lobby → Countdown → Prepare → Wave → Shop → Wave. Saat semua pemain tumbang, pindah ke Results → Reset → Lobby.
- [ ] Tetapkan jumlah peserta pada awal setiap wave. Abaikan pengunjung dan penonton lobby.
- [ ] Hitung sisa zombie dari antrean, slot yang sedang diproses, dan musuh hidup. Masukkan Crusher setiap kelipatan 10.
- [ ] Cek kekalahan sebelum membayar bonus. Jika tim masih bertahan dan sisa musuh nol, bayar sekali dan buka toko 20 detik.
- [ ] Simpan wave yang selesai dan waktu aktif saja. Tampilkan hasil selama maksimal 12 detik.
- [ ] Bersihkan timer, NPC, transaksi dan status siap. Tolak callback dari sesi sebelumnya.

**Uji penerimaan.** Saat empat pemain mencapai wave 10, HUD menampilkan 66 musuh termasuk satu Crusher. Maksimal 31 hidup bersamaan. Jika kalah di wave ini, catat 9 wave selesai.

## 04 — Pertarungan dan ekonomi di Godot 4


### Checklist Player.tscn

- [ ] Gunakan CharacterBody3D, Camera3D, WeaponPivot dan InputMap. Mulai dengan 100 HP, pistol, pisau dan 0 Cash.
- [ ] Uji arah tembak dari kamera dan cek kembali penghalang dari laras. Hitbox kepala dan torso memakai Area3D terpisah.
- [ ] Simpan peluru dan upgrade per pemain. Ganti senjata saat reload harus membatalkan transfer peluru.
- [ ] Terapkan batas waktu down 30 detik. Revive memerlukan 4 detik dalam jarak 1.8 m. Saat semua tumbang, segera akhiri pertandingan.
- [ ] Hubungkan ShopPanel ke WalletService. Periksa saldo, kepemilikan, deadline dan ID transaksi sebelum mengubah inventaris.

| Pilihan | Harga dalam Cash |
|---|---:|
| Isi cadangan pistol / shotgun / rifle | 50 / 100 / 150 |
| Pulihkan 40 HP | 100 |
| Shotgun / rifle | 750 / 1200 |
| Upgrade I / II | 600 / 1200 |

**Uji penerimaan.** Solo tanpa belanja menghasilkan 360, 780 dan 1260 Cash setelah tiga wave pertama. Gunakan headshot atau pisau agar cadangan pistol cukup.

## 05 — Implementasi dan pengujian Godot 4


### Pemeriksaan sebelum menyerahkan build

- [ ] Buka project.godot dari salinan bersih dan jalankan Main.tscn dengan F5.
- [ ] Selesaikan satu wave solo, belanja, kalah, lalu mulai ulang. Pastikan hanya satu kamera aktif.
- [ ] Uji perubahan gerbang dan boss pada wave 5 dan 10. Bandingkan jumlah zombie dengan bab 11 Wave dan Ekonomi.
- [ ] Jalankan host dan client LAN. Cek revive, penonton, transaksi dan pemutusan koneksi sesuai bab 12 LAN dan Penyimpanan.
- [ ] Muat ulang profil lokal dan pastikan rekor Solo dan Co-op terpisah.
- [ ] Periksa keterbacaan HUD dan input sentuh sesuai bab 13 Antarmuka dan Aset.
- [ ] Uji hasil ekspor Windows dan Android di luar editor. Catat versi engine, perangkat, hasil aktual dan masalah tersisa.

Semua item di atas adalah rencana pengujian. Centang setelah ada bukti dari build yang dijalankan.

## Penyerahan proyek dan tindakan pertama

Siapkan hasil berikut di direktori proyek.

| Hasil | Isi yang harus tersedia |
|---|---|
| project.godot dan sumber game | Main scene terdaftar, semua resource dapat dimuat melalui res://, kontrol dan dunia langsung aktif |
| README.md | Versi Godot, cara F5, kontrol, LAN, lokasi profil, ekspor dan kendala nyata |
| tests/ | Pengujian logika deterministik dan skenario integrasi yang bisa dijalankan ulang |
| docs/TESTS.md | Untuk setiap ID di bab 14 dan 15 catat status, langkah, hasil aktual dan bukti yang tersedia |
| docs/PROGRESS.md | Status M0–M6, file yang berubah, hasil validasi terakhir dan langkah berikut jika ada kendala |
| docs/assets.md | Asal mesh, material, ikon, animasi dan audio beserta izin penggunaan |

Sebelum menyerahkan hasil, coba buka proyek dari salinan bersih. Jalankan tes yang tersedia dan perbaiki kesalahan yang dapat direproduksi. Uji alur siap → arena → kill → toko → wave berikutnya → kalah → lobby → mulai ulang. Periksa bahwa proyek masih bisa dimainkan offline setelah LAN ditambahkan. Jangan menerbitkan game atau menyertakan profil pribadi dan kunci ekspor.

Jawab dalam bahasa Indonesia. Berikan lokasi APK jika ekspor berhasil, hasil uji HP fisik, lokasi project.godot atau arsip proyek yang tersedia, cara menjalankannya, fitur yang sudah berfungsi, tes yang benar-benar dijalankan dan batasan yang tersisa. Jika sesi terputus, gunakan docs/PROGRESS.md untuk melanjutkan dari tahap terakhir yang terverifikasi.

**Mulai sekarang.** Periksa folder kerja dan versi Godot yang tersedia. Lanjutkan dengan membuat atau melengkapi fondasi proyek, lalu implementasikan tahap demi tahap sampai seluruh bagian yang dapat dikerjakan selesai.
