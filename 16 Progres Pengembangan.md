# 16 — Progres pengembangan EVERHOSTILE

> [!info] Ringkasan per 27 Desember 2026
> Game **bisa dimainkan di PC** (F5 dan build Windows) dan **di HP Android** (APK 0.3.0 dibuat ulang 26 Desember, terpasang di Galaxy A53 5G, 60 FPS di setelan bawaan; belum memuat first person baru 27 Desember). Solo lengkap dan co-op LAN lulus tes otomatis di PC. Belum ada playtest manusia yang dicatat.

Versi: 0.3.0 • Godot 4.8 stable • GDScript • renderer Compatibility
Acuan: [[Prompt Lengkap Claude - EVERHOSTILE Godot 4]] • Peta: [[17 Peta Pemakaman]]

![[66_ui_beranda.png]]

## 0. Sekilas keadaan sekarang

| Bagian | Keadaan |
|---|---|
| Jenis game | Survival melawan zombie tanpa akhir, kamera atas 2.5D atau first person, bisa diganti saat bermain |
| Platform | Windows bisa dimainkan; APK Android jadi dan jalan di Galaxy A53 5G |
| Mode | Solo (offline) dan co-op LAN 2–8 pemain |
| Peta | 2 peta yang bisa dipilih: pemakaman malam ([[17 Peta Pemakaman]]) dan Neraka ([[19 Peta Neraka]]) |
| Senjata | 16 senjata tembak: Klasik, Laut, Undead, dan Iblis, masing-masing 4 tahap; tidak ada senjata jarak dekat |
| Musuh | 4 jenis zombie: Zombie Warga, Zombie Pelari, Zombie Ksatria, Raja Zombie |
| Skill | tiap senjata tahap 4 punya skill otomatis: Hujan Roket, Amukan Kraken, Kebangkitan Raja Kubur, Tatapan Gerhana |
| Mata uang | koin untuk upgrade di dalam pertandingan; token zombie untuk senjata Undead; token iblis (dari peta Neraka) untuk senjata Iblis |
| Bahasa | Indonesia dan Inggris, bisa diganti kapan saja |
| Peluru | model Blender sendiri untuk tiap senjata tembak; mengejar zombie di depan pemain, menembus zombie, berhenti di tembok |
| Karakter | prajurit berkostum TNI, dibuat di Blender |
| Tampilan | kartun berwarna cerah dengan garis tinta; UI kayu peti mati, batu, dan kuningan, huruf Oswald (dirombak 26 Des 2026) |
| Lobby | 4 halaman, masing-masing dengan ruang 3D sendiri, panel tipis yang mengikuti isinya, dan tab berikon; senjata bisa diputar 360° |

![[55_toon_atas.png]]

## 1. Status tahap M0–M6

| Tahap | Isi | Status | Yang masih kurang |
|---|---|---|---|
| M0 Fondasi | proyek, kamera, karakter, input sentuh, setelan | Teruji di PC, terbuka di HP | sentuhan jari sungguhan |
| M1 Lobby | lobby 3D satu layar | Teruji di PC, FPS diukur di HP | - |
| M2 Solo lengkap | zombie, senjata, wave, kalah, reset | Teruji otomatis | playtest manusia |
| M3 Variasi | latihan, 5 senjata, upgrade, gerbang, 4 jenis zombie | Selesai ditulis | kelima senjata sudah ditembakkan dan difoto di arena; belum dimainkan manusia |
| M4 LAN | host, join, sinkronisasi, revive, penonton, putus | Teruji 2–4 proses di 1 komputer | 2 perangkat, 8 pemain sungguhan |
| M5 Presentasi | model, peta, audio, setelan, rekor, editor sentuh | Versi dasar | animasi lebih halus, ikon, getaran |
| M6 Kandidat rilis | profil performa, ekspor | Ekspor Windows dan APK jadi | waktu buka di HP, HP lain |

## 2. Fitur yang sudah ada

### Alur pertandingan
- [x] Lobby → Siap → hitung mundur (20 dtk, 5 dtk bila semua siap) → persiapan 10 dtk
- [x] Wave → toko 20 dtk → wave berikutnya; upgrade senjata kapan saja, tanpa batas
- [x] **Skip Wave** (tombol G / SKIP): wave berikutnya langsung datang, iblis datang terus tanpa jeda sampai dimatikan; bonus dan rekor wave tetap dihitung; pemain gugur hidup lagi tiap satu wave lewat; di LAN berlaku untuk seluruh tim
- [x] Kalah → hasil (otomatis kembali 12 dtk) → lobby
- [x] Rekor Solo dan Co-op terpisah
- [x] Pengunjung bisa menonton dan kembali ke menu

### Cara bermain, urut dari awal
1. Buka game: tampil lobby 3D. Pilih senjata untuk tiap tahap di halaman **Senjata** (tombol **Pakai**), pilih **Solo** atau **LAN**, lalu tekan **Siap**.
2. Hitung mundur, lalu 10 detik persiapan di tengah pemakaman.
3. Zombie bangkit dari kubur di sisi utara dan selatan. Kubur timur aktif di wave 5, barat di wave 10.
4. Semua pemain mulai dengan senjata tahap 1. Hadapkan pemain ke iblis, lalu tahan **TEMBAK**, klik kiri, atau Spasi; pelurunya mengejar sendiri. **V** / **KAMERA** mengganti kamera. Tembak iblis untuk mendapat koin. Tekan **Q** / **UPGRADE** bila koin cukup untuk senjata berikutnya. Senjata lama tetap bisa dipakai lagi.
5. Wave habis: bonus koin, lalu jeda 5 detik sebelum wave berikutnya. Pemain yang gugur hidup lagi.
6. Ingin lebih menantang: **Skip Wave** (G / SKIP).
7. HP habis: down 30 detik, bisa di-revive rekan. Semua tumbang = kalah.
8. Layar hasil, rekor disimpan, kembali ke lobby.

![[13_arena_sentuh.png]]

### Layar saat bermain (HUD)
![[73_hud_rapi.png]]

- Atas tengah: satu panel tipis berisi nomor wave, sisa zombie, dan garis kemajuannya
- Kanan atas: satu baris waktu, koin, dan token; tombol skip wave kecil di bawahnya, menyala emas saat aktif
- Kiri atas (co-op): nama, HP, dan status tiap rekan
- Kiri bawah: HP (dengan jejak HP yang baru hilang) dan stamina; di layar sentuh di tengah bawah
- Kanan bawah: satu kartu berisi nama senjata, pengisi skill, dan rak empat tahap; tahap berikutnya menampilkan harga. Di layar sentuh kartunya di bawah koin, dan tiap senjata punya tombol sendiri
- Bawah tengah: tombol upgrade, hanya muncul saat koin cukup
- Di bawah panel wave: pesan singkat
- Panah ancaman, penanda kena, dan cincin revive
- Tepi layar memerah saat terluka dan saat HP 30 ke bawah

### Lobby 3D
- [x] Tiap halaman punya ruang sendiri; rincian di [[#Ruang lobby per halaman (25 Des 2026)]]
- [x] Hiasan, token, dan isi halaman terbaru: [[#Senjata Undead, token, dan hiasan lobby (26 Des 2026)]]
- [x] Beranda: pemakaman malam, prajurit di panggung bercahaya (bisa diseret untuk memutar), rekan tim berdiri di sampingnya sampai 8 orang
- [x] Atas: logo, tab Beranda, Senjata, Latihan, Rekor, lalu nama dan rekor, bahasa, dan pengaturan
- [x] Kanan bawah: pilihan Solo/LAN dan tombol Siap; panel tim hanya muncul saat LAN atau ada pesan error
- [x] Tata letak terbaru dan putaran senjata: [[#Halaman lobby dirapikan dan senjata laut baru (26 Des 2026)]]
- [x] Senjata: kripta senjata satu layar penuh; tata letaknya di [[#Gudang senjata baru dan grafik lebih tajam (25 Des 2026)]]
- [x] Karakter memegang senjata pilihan pemainnya, termasuk rekan LAN
- [x] Latihan: lorong tembak bawah tanah tanpa hadiah untuk semua senjata, termasuk yang belum dibeli
- [x] Rekor: aula marmer dengan piala Solo dan Co-op

![[67_ui_senjata.png]]
![[05_lan_penuh.png]]

### Peta pemakaman
Rincian lengkap di [[17 Peta Pemakaman]]: kapel, 2 mausoleum, 2 kubah makam, 2 petak keluarga, 2 teras makam, 38 nisan berdiri, 22 kubur tempat zombie bangkit, 4 gerbang terkunci, pohon mati, lentera. Bangunan tembus pandang saat menutupi pemain.

### Kamera dan kontrol
- [x] Kamera atas 2.5D (miring 62°, jarak bisa diatur) dan first person (sudut pandang 60–100°)
- [x] PC: WASD gerak, mouse untuk arah, tahan klik kiri atau Spasi untuk menembak, V ganti kamera, Shift lari, 1–4 senjata, E revive, B toko, G skip wave, Esc menu
- [x] Sentuh: joystick, tombol TEMBAK ditahan, KAMERA, lari, slot, aksi, belanja, skip, menu
- [x] Tata letak kidal, tombol bisa dipindah, transparansi, skala UI, kontras tinggi

| Aksi | PC | HP |
|---|---|---|
| Gerak | WASD | joystick kiri |
| Ganti kamera | V | KAMERA |
| Arah hadap | kamera atas: kursor; first person: gerakkan mouse | arah jalan atau geser sisi kanan; first person: geser sisi kanan |
| Tembak | tahan klik kiri atau Spasi | tahan TEMBAK |
| Membidik dekat (first person) | tahan klik kanan | BIDIK |
| Lari | Shift | LARI |
| Ganti senjata | 1–4 senjata tahap 1–4, atau roda mouse | satu tombol per senjata |
| Upgrade senjata | Q | NAIK |
| Revive | tahan E | tahan REVIVE |
| Toko (saat jeda) | B | BELANJA |
| Skip wave | G | SKIP |
| Layar penuh / jendela | F11 | - |
| Menu / jeda | Esc | MENU |

Kecepatan pemain: jalan 4,2 • lari 6,0 • merangkak saat down 0,9 (m/dtk).

### Setelan yang bisa diubah
Bahasa (Indonesia, English), nama pemain, jenis kamera, sensitivitas, sudut pandang, jarak kamera (14–28), volume utama/musik/efek, guncangan kamera, kurangi kilatan, preset grafis (Hemat, Lancar, Seimbang, Tinggi), skala UI (80–140%), transparansi tombol sentuh, tata letak kidal, kontras tinggi, dan beberapa pilihan kontrol sentuh.

### Karakter dan senjata
- [x] Prajurit TNI: loreng hijau sage, baret hijau, rompi, sarung tangan, sepatu lars; pita lengan berwarna berbeda tiap pemain (rincian di bagian First person dan prajurit TNI)
- [x] Tiga keluarga senjata, masing-masing 4 tahap: Klasik, Laut, dan Undead

### Efek tembakan
![[18_efek_tembakan.png]]
![[19_efek_dekat.png]]

| Efek | Isi |
|---|---|
| Semburan laras | air menyembur bercabang, pendar, dan cahaya biru sesaat di sekitar; warnanya berbeda tiap senjata |
| Panah air | inti putih, tepi halus, ekor memudar, meninggalkan gelembung yang naik |
| Tetesan | jatuh dari laras; sebagian membuat riak saat menyentuh tanah |
| Kabut air | kepulan tipis di mulut laras; Kerang Badai juga membuat cincin tekanan |
| Kena batu atau besi | cipratan, kabut, dan kadang noda basah yang mengering |
| Kena iblis | semburan darah, air, dan uap karena iblisnya membara |
| Iblis mati | bara padam jadi uap dan gelembung, meninggalkan bekas yang memudar |
| Hantaman Raja Iblis | cincin debu dan puing |
| Senjata | badan terdorong mundur, kamera berguncang sesuai senjata |

- Senjata operator kini diarahkan lurus ke depan saat bermain, searah peluru
- Garis bidik dibuat tipis dan hilang saat menembak
- Opsi **kurangi kilatan** mematikan kilatan dan cahaya; preset **Hemat** mengurangi partikel

### Senjata laut (24 Des 2026)
![[04_weapons.png]]

Semua senjata diganti satu tema: benda sihir dari dasar laut, berbahan perunggu tua, karang, tulang, mutiara, dan air bercahaya. **Damage, kecepatan, jangkauan, dan harga tidak berubah.**

| Senjata lama | Nama (Inggris) | Bentuk | Suara |
|---|---|---|---|
| Pistol | Duri Karang (Coral Spine) | perunggu, karang merah, duri di laras, gagang mutiara | semprotan pendek dan tetes jernih |
| Shotgun | Kerang Badai (Storm Conch) | corong kerang besar, rumah nautilus | meriam dan ledakan air, lalu ombak pecah |
| Rifle | Tombak Leviathan (Leviathan Lance) | tulang rusuk naga laut, sisik, ekor ikan, ujung tombak | sentakan rapat dengan denting logam |
| Minigun | Pusaran Kraken (Kraken Maelstrom) | laras berputar dililit tentakel | denyut basah yang rapat |
| Pisau | Belati Hiu (Shark Fang) | bilah bergerigi gigi hiu | ayunan membelah air |

- Nama, siluet di HUD, dan tombol sentuh ikut berganti dalam dua bahasa
- Suara dari rekaman CC0; asalnya di `docs/assets.md`
- Model dibuat lewat kode di `scripts/ui/sea_weapons.gd`; efek di `scripts/effects.gd`; panah air di `shaders/water_bolt.gdshader`

**Supaya ringan**
- Tiap senjata digabung jadi satu permukaan dan satu bahan (sebelumnya 4–6 di lobby)
- Ada dua versi: detail untuk lobby (3.700–15.900 segitiga) dan ringkas untuk arena (430–2.000)
- Panah air satu bidang per tembakan. Percobaan pertama memakai tiga balok dan membuat tempur turun ±2 FPS, jadi diganti
- Efek punya anggaran per frame: saat sangat ramai, hiasan menipis sendiri

| Layar penuh, preset Seimbang, diukur bergantian | Sebelum | Sesudah |
|---|---:|---:|
| Lobby | 67 FPS | 68 FPS |
| Arena kosong | 77 FPS | 76 FPS |
| Tempur 56 iblis, 8 pemain | 71–72 FPS | 74–75 FPS |

### Pengerjaan senjata laut (24 Des 2026)
![[18_efek_tembakan.png]]

**Bahan dan model**

| Senjata | Segitiga di lobby | Segitiga di arena |
|---|---:|---:|
| Duri Karang | 7.132 | 428 |
| Kerang Badai | 8.062 | 2.014 |
| Tombak Leviathan | 9.678 | 1.206 |
| Pusaran Kraken | 15.904 | 1.876 |
| Belati Hiu | 3.668 | 458 |

- Bahan punya tiga jenis: polos, logam berkarat hijau, dan mutiara; bagian air menyala sendiri
- Di lobby senjata terkena cahaya sungguhan. Di arena cahayanya memakai gambar cahaya peta, jadi lebih murah
- Muncul di lobby, halaman Senjata, Latihan, tangan operator, dan HUD

**Warna dan ciri efek**

| Senjata | Warna air | Ciri |
|---|---|---|
| Duri Karang | biru laut | satu panah, sedikit gelembung |
| Kerang Badai | biru muda | semburan terbesar, beberapa panah menyebar, cincin tekanan |
| Tombak Leviathan | hijau toska | panah terpanjang, gelembung terbanyak |
| Pusaran Kraken | biru tua | panah terlebar, sangat rapat |
| Belati Hiu | biru laut dan buih | sabit air di depan pemain |

**Suara**: 3–4 variasi untuk tiap senjata supaya tidak terdengar berulang, ditambah gema saat berhenti menembak (kecuali Belati Hiu). Bunyi baru: air mengenai tembok. Ganti senjata, beli, dan tetes setelah tembakan ikut diganti. Panjang satu tembakan 0,17–0,55 detik.

**Masalah yang ditemukan dan diperbaiki**
- Duri dan tentakel tampak berlubang karena sisi permukaannya terbalik
- Warna air pudar di batu terang karena memakai campuran cahaya; diganti campuran biasa
- Satu variasi suara Pusaran Kraken jauh lebih nge-bas dari yang lain; dicampur ulang
- Nama senjata panjang bisa menabrak gambar di HUD; hurufnya kini mengecil sendiri
- Tempur sempat turun ke 69–70 FPS. Penyebabnya tiga balok transparan per tembakan; setelah diganti satu bidang naik ke 74–75

**Batas efek** ada di `scripts/effects.gd`: `BUDGET` 6 efek penuh per frame dan `CROWDED` 180 partikel. Lewat dari itu, efek berikutnya memakai versi ringkas. Warna dan kekuatan tiap senjata ada di `SEA`.

**Mengubah suara**: campurannya di `guns()` dalam `tools/make_sounds.py`. Rekaman mentahnya tidak disimpan di proyek; unduh lagi dari sumber di `docs/assets.md`.

**Yang perlu dicek saat bermain**
- [ ] Suara tiap senjata cocok, tidak terlalu keras, dan tidak melelahkan saat tombol ditahan lama
- [ ] Panah air dan iblis tetap mudah dilihat saat ramai
- [ ] Nama senjata mudah diingat, dan urutan tahapnya terasa makin kuat
- [ ] Lancar di HP setelah APK dibuat

Tersimpan di GitHub: commit `ba5ab3c` (24 Des 2026).

Belum diukur di HP. Suara diperiksa lewat angka (keras, kecepatan serang, spektrum), **belum dinilai telinga manusia**.

### Optimasi

> Tabel ukuran di bagian ini dari 22 Des di jendela 1280 × 720. Angka terbaru ada di Optimasi layar penuh.

| Yang dikerjakan | Alasan |
|---|---|
| Efek memakai MultiMesh berkapasitas tetap, tanpa membuat objek saat menembak | minigun menembak ±22 kali per detik |
| Iblis digambar dari mesh bersama dengan warna di vertex | jauh lebih sedikit draw call |
| Material polos pada model digabung | sama |
| Bayangan karakter diganti bulatan bayangan | bayangan asli tiap iblis mahal |
| Bayangan bulan dan cahaya lentera dihitung sekali di awal, disimpan sebagai gambar (sejak 23 Des) | tidak ada lagi bayangan waktu nyata |
| Badan operator dipisah dari lengan dan senjata | upgrade senjata tidak lagi tersendat ±40–75 ms |
| Model dan shader disiapkan saat persiapan | tidak tersendat di tembakan atau iblis pertama |
| Alamat IP host disimpan sementara | sebelumnya dicari setiap frame |
| Kamera orang pertama lama yang tidak terpakai dibuang | sisa kode |

**Hasil ukur** (PC uji Intel HD 4600, 1280 × 720, 8 pemain, 48 iblis, minigun menembak terus, vsync mati):

| Keadaan | FPS rata-rata | Draw call |
|---|---:|---:|
| Sebelum optimasi | 34 | 1.941 |
| Sesudah, preset Seimbang | 46–50 | ±500 |
| Sesudah, preset Lancar (tanpa bayangan bangunan) | 54 | ±500 |

Itu keadaan 22 Desember; hasil terbaru sudah di atas 60 FPS (lihat Optimasi layar penuh). Belum diukur di HP.

### Perombakan tampilan (23 Des 2026)

| Bagian | Isi |
|---|---|
| Tanah | satu bidang: rumput, tanah berkerikil, batu jalan, genangan, menyatu di tepinya |
| Cahaya | bayangan bulan, cahaya lentera dan jendela, serta gelap di sudut dihitung lebih dulu oleh `tools/bake_arena.gd` |
| Bahan | 9 tekstur beserta relief dan kilapnya, dibuat oleh `tools/make_textures.py` |
| Iblis | satu kelompok gambar per jenis; gerak kaki, tangan, dan sayap dihitung GPU |
| Pemain | tepi badan lebih terang dan cincin biru di tanah supaya mudah ditemukan |
| HUD | panel baru: wave, HP, stamina, tim, koin, senjata; tombol sentuh digambar ulang |
| Model pemain di arena | badan 15.984 → 7.808 segitiga, lengan 10.600 → 3.296 |

**Hasil ukur** (PC uji Intel HD 4600, 1280 × 720, 8 pemain, 56 iblis, minigun, vsync mati):

| Keadaan | FPS rata-rata | Draw call |
|---|---:|---:|
| Sebelum, Seimbang / Lancar | 50 / 54 | 545–571 |
| Sesudah, Seimbang | 54 | 264 |
| Sesudah, Lancar | 62 | 264 |
| Sesudah, Hemat | 69 | 253 |

- Sentakan masih ada: frame terburuk 34–37 ms di ketiga preset
- Waktu muat 4,1 → 3,1 detik (satu kali ukur)
- Bangunan tembus pandang: frame terburuk 29 ms, tidak membeku lagi
- MSAA dicoba lalu tidak dipakai: preset Lancar turun dari 59 ke 46 FPS
- **HP belum diukur.** Angka di atas hanya dari PC
- Yang masih kurang: model tetap buatan kode, jadi iblis dari dekat masih terlihat agak plastik; genangan masih tampak datar

#### Yang dikerjakan, langkah demi langkah

| No | Pekerjaan | Rincian |
|---|---|---|
| 1 | Tekstur baru | rumput, tanah, batu jalan, bata, batu, batu gelap, marmer, sirap, kulit kayu; ditambah satu tekstur detail untuk kulit iblis, kabut, dan retakan. Total aset 12 MB |
| 2 | Tanah disatukan | sebelumnya beberapa lapis; sekarang satu bidang dengan peta jalan dan tanah (`assets/arena_mask.png`) |
| 3 | Cahaya dihitung lebih dulu | `assets/arena_light.png`, 768 × 672, 8 titik per meter: cahaya hangat, bayangan bulan, dan gelap di sudut |
| 4 | Bayangan waktu nyata dan lampu lentera dilepas | kilatan senjata dan cahaya gerbang tetap ada; sejak optimasi malamnya tidak lagi memakai lampu |
| 5 | Iblis digambar berkelompok | satu perintah gambar besar per jenis, bukan per iblis; saat mati tubuhnya terbakar habis |
| 6 | Bangunan tembus pandang disesuaikan | memakai bahan baru, tetap disiapkan sebelum wave |
| 7 | HUD baru | panel bersudut potong, HP beruas dengan jejak HP hilang, HP berkedip di bawah 30, batang HP Raja Iblis, panel tiap rekan, gambar senjata sesuai tahap |
| 8 | Tombol sentuh baru | TEMBAK merah dan paling menonjol; panel wave dan senjata digeser supaya tidak menutupi tombol |
| 9 | Pinggir layar digelapkan tipis | mati di preset Hemat |
| 10 | Model diringankan | segitiga di layar pada uji terberat 420 ribu → 291 ribu |

#### Beda tiap preset grafis

| Preset | Isi |
|---|---|
| Seimbang | semua hiasan, bayangan karakter di lobby, gambar 3D 720 baris |
| Lancar | semua hiasan, gambar 3D 600 baris |
| Hemat | tanpa rumpun rumput, semak, daun, dan gelap pinggir layar; partikel dikurangi; gambar 3D 480 baris |

Di HP, preset Hemat dan Seimbang dibatasi 30 FPS dan Lancar 60 FPS. Aturan ini sudah ditulis tetapi belum pernah dicoba di HP.

#### Masalah yang ditemukan selama pengerjaan

| Masalah | Penyelesaian |
|---|---|
| Iblis tampil hitam | warna per iblis belum diaktifkan pada kelompok gambar |
| Rumpun rumput tampil hitam | cahayanya sekarang dihitung sendiri di shader rumput |
| Genangan putih menyilaukan | kilap basah diturunkan |
| Pemain sulit dilihat di kerumunan | tepi badan diterangkan, ditambah cincin biru |
| Panel menutupi SKIP, UPGRADE, dan MENU di layar sentuh | panel dipersempit dan digeser |

> Bila letak bangunan, lentera, atau arah bulan diubah, jalankan ulang `tools/bake_arena.gd`. Kalau tidak, bayangan tidak cocok.

### Optimasi layar penuh (23 Des 2026, malam)

> **Koreksi:** semua angka FPS di atas diukur pada jendela 1280 × 720. Di layar penuh 1920 × 1080 versi itu hanya 34 FPS saat bertempur dan sekitar 30 FPS di lobby. Tabel di bawah diukur di layar penuh.

| Keadaan (PC uji Intel HD 4600, 1920 × 1080, vsync mati) | Sebelum | Sesudah |
|---|---:|---:|
| Lobby, Seimbang | 29–30 FPS | 65 FPS |
| Arena tanpa iblis, 8 pemain, Seimbang | 36 FPS | 75 FPS |
| Tempur 56 iblis, 8 pemain, minigun, Seimbang | 34 FPS | 75 FPS |
| Tempur yang sama, Lancar / Hemat | tidak diukur | 79 / 84 FPS |
| Segitiga di layar saat tempur | 288 ribu | 147 ribu |
| Hitungan permainan per langkah (p50 / p95) | 4,0 / 7,3 ms | 3,2 / 5,9 ms |

| Penyebab berat | Perbaikan |
|---|---|
| 3D digambar penuh sebesar layar | gambar 3D dibatasi 720 / 600 / 480 baris (Seimbang / Lancar / Hemat) lalu dibesarkan; teks dan tombol tetap tajam (`scripts/render_view.gd`) |
| Resolusi tetap walau perangkat lemah | turun otomatis bila frame terlambat, sampai 60%; berhenti turun bila tidak menolong |
| Lampu dihitung per piksel | bulan, lentera, dan kilatan dihitung per titik sudut; relief tanah sudah ada di tekstur `*_lit` |
| Pendar layar penuh | dihapus; pendar lentera dan gerbang memakai gambar kecil |
| Lampu kilatan dan lampu gerbang | diganti dua nilai global di shader dan satu bidang cahaya di tanah |
| Segitiga karakter terlalu rapat | disederhanakan otomatis: badan 7.808 → 2.270, iblis sekitar separuhnya |
| Banyak permukaan per pemain | warna polos digabung menjadi satu |
| Arena tetap digambar saat di lobby | dimatikan |
| Tiga gradasi selebar layar di lobby | hanya menutupi bagian tepi |
| Tiap iblis memeriksa semua iblis lain tiap langkah | bergiliran, 15 kali per detik |

- Skala 3D bawaan Godot ternyata memperlambat di PC ini (29 → 70 ms per frame), padahal sebelumnya dipakai untuk HP. Sekarang tidak dipakai lagi
- Yang dikorbankan: di layar 1080p tepi benda di arena sedikit kurang tajam, dan tepi benda di lobby sedikit bergerigi karena penghalusnya dimatikan
- Sentakan terburuk saat tempur sekitar 28 ms, sebelumnya sekitar 41 ms
- **HP tetap belum diukur**

#### Cara mencari sumber beratnya

Tiap bagian dimatikan satu per satu di layar penuh, lalu waktu per frame dibandingkan. Angka ini dari versi sebelum optimasi, saat tempur (29 ms per frame):

| Bagian | Biaya per frame |
|---|---:|
| Arena (tanah, bangunan, rumput) | ±10 ms |
| Pendar layar penuh | 4,7 ms |
| Iblis | ±3 ms |
| Efek tembakan | ±2 ms |
| Gelap di pinggir layar | 1,6 ms |
| Pemain | ±1 ms |
| Tanpa 3D sama sekali (HUD, hitungan, jendela) | 5,4 ms |

Di lobby, penghalus tepi memakan sekitar 5,6 ms, tiga gradasi layar 3,7 ms, dan pendar 3 ms.

#### Kemajuan tiap tahap (preset Seimbang, layar penuh)

| Tahap | Tempur | Lobby |
|---|---:|---:|
| Awal | 34 FPS | 29 FPS |
| Shader baru, resolusi 3D dibatasi, tanpa pendar di arena | 58 FPS | 39 FPS |
| Segitiga dikurangi, AI bergiliran, lobby tanpa penghalus tepi dan pendar | 74 FPS | 55–60 FPS |
| Gradasi lobby dikecilkan | 75 FPS | 65 FPS |

#### Cara kerja resolusi otomatis

1. Rata-rata waktu frame dihitung tiap 1,5 detik; 2 detik pertama di arena diabaikan
2. Bila lebih lambat 12% dari target, resolusi 3D turun 13%, paling rendah sampai 60%
3. Bila setelah turun tidak lebih cepat minimal 4%, resolusi dikembalikan dan penurunan dihentikan
4. Mengganti ke preset lain memulai ulang dari resolusi penuh preset itu

Resolusi yang sudah turun tidak naik lagi sendiri selama preset tidak diganti.

#### Yang dicoba tetapi tidak dipakai

| Percobaan | Hasil |
|---|---|
| Penghalus tepi (MSAA 2x) di arena | 74 → 54 FPS |
| Gambar 3D 900 baris | 74 → 65 FPS |
| Gambar 3D 1080 baris | 74 → 59 FPS |
| Skala 3D bawaan Godot | 34 → 14 FPS |

#### Masalah yang muncul dan diperbaiki

- Pemain tampak terlalu terang di dekat tembakan: kekuatan kilatan dan cahaya tepi diturunkan
- Petak makam berpagar menjadi terlalu gelap: cahaya di tempat teduh disamakan lagi dengan versi lama
- Rumput menjadi lebih gelap: relief tekstur diatur ulang supaya terang rata-ratanya tetap

#### Hasil uji setelah optimasi

- Aturan 100/100, alur 40/40, lobby 35/35, LAN 2 proses dan lobby LAN 4 proses lulus
- Uji tahan 6 pertandingan tanpa error
- Bangunan tembus pandang: terburuk 42 ms satu kali pada kemunculan pertama, selebihnya 12–22 ms
- Build Windows berjalan 300 frame tanpa error

#### Bila nanti mengubah sesuatu

- Mengubah arah atau warna bulan: samakan di `scripts/cemetery.gd` dan `shaders/arena.gdshaderinc`, jalankan ulang `tools/make_textures.py` dan `tools/bake_arena.gd`, lalu impor ulang
- Lampu Godot biasa **tidak berpengaruh** pada arena, iblis, dan pemain. Cahaya baru harus lewat panggangan, shader, atau bidang pendar
- Mengukur FPS harus di layar penuh, bukan jendela kecil

### Suara (23 Des 2026, malam)

Suara sintetis lama diganti rekaman berlisensi CC0 (bebas dipakai, juga komersial). Asal tiap berkas ada di `docs/assets.md`.

| Bagian | Suara |
|---|---|
| Senjata | diganti suara laut pada 24 Des (lihat Senjata laut) |
| Berhenti menembak | ombak, buih, atau gelembung memudar, lalu tetes air |
| Peluru kena | daging; kepala dan kematian ditambah tulang retak |
| Imp | geraman pendek, serangan, dan jeritan mati |
| Anjing Neraka | geraman anjing asli dan sentakan gigitan |
| Ksatria Neraka | geraman rendah, logam jatuh saat mati |
| Raja Iblis | raungan saat datang, peringatan sebelum menghantam, dentuman |
| Pemain | kesakitan, tumbang, bangkit, detak jantung saat HP 30 ke bawah |
| Langkah | berbeda di rumput dan jalan batu |
| Wave | lonceng tua dua kali saat mulai, sekali saat bersih |
| Lingkungan | angin malam, jangkrik, sesekali gagak, dahan berderit, lolongan jauh |
| Musik | tema kuburan di lobby, gemuruh gelap saat wave |

- Suara iblis, gerbang, dan rekan datang dari arah dan jaraknya
- Di LAN semua pemain mendengar iblis dan gerbang; sebelumnya hanya host
- Jumlah suara dibatasi (44 pemutar tetap), jadi saat ramai tidak menumpuk atau pecah
- Volume musik dan efek di Setelan tetap berlaku; suara lingkungan mengikuti volume efek
- Pengaruh ke FPS: tidak ada yang terukur (tempur 74 FPS, sebelumnya 75)
- Diperiksa dengan merekam keluaran game lalu mengukur keras, arah, dan puncaknya. **Belum dinilai dengan telinga manusia**, jadi rasa dan keseimbangannya perlu dicoba

### Dua bahasa (23 Des 2026, malam)

Pemain bisa memilih **Indonesia** atau **English**. Bawaannya Indonesia.

- **Cara mengganti:** tombol `ID` / `EN` di kanan atas lobby, atau baris pertama di Pengaturan. Semua layar berganti saat itu juga, tanpa memulai ulang, dan pilihannya tersimpan.
- **Kalimat ditulis ulang**, termasuk yang Indonesia, supaya luwes dan tidak kaku. Contoh: "Host keluar. Kembali ke lobby lokal." menjadi "Host mengakhiri sesi. Kamu kembali ke lobby."
- Kata yang sudah lazim di kalangan pemain dibiarkan: wave, damage, upgrade, skip wave, host, lobby.
- **LAN:** host mengirim kode pesan, bukan kalimat jadi. Host berbahasa Indonesia dan teman berbahasa Inggris membaca pesan yang sama dalam bahasanya masing-masing. Karena bentuk pesannya berubah, nomor protokol naik dari 2 ke 3: semua pemain harus memakai versi game yang sama.
- **Tombol sentuh:** teks panjang mengecil sendiri agar tetap di dalam lingkaran.
- "Kembalikan ke Pengaturan Awal" tidak mengubah bahasa.

**Menambah atau mengubah teks:** semua ada di `scripts/txt.gd`, satu baris per kalimat: `"kunci": ["Indonesia", "English"]`. Dipanggil dengan `Txt.t("kunci", [isi])`. Tes `tests/language_test.gd` gagal bila ada kalimat yang belum lengkap, isian yang berbeda, kunci yang tidak dipakai, teks yang belum diterjemahkan, atau teks yang keluar layar.

### UI baru (23 Des 2026, malam)

Semua layar memakai satu sistem desain di `scripts/ui/ui_kit.gd`: warna, huruf, panel, tombol, dan ikon.

- **Bahan:** panel dan tombol logam gelap berserat halus dengan sudut terpotong dan tepi yang menangkap cahaya. Teksturnya dibuat `tools/make_ui.py`.
- **Huruf:** judul, angka, dan tombol memakai Oswald (lisensi OFL, disertakan di `assets/fonts`).
- **Lobby:** menu pindah menjadi tab di atas sehingga karakter dan senjata lebih lega.
- **HUD:** angka lebih besar, garis kemajuan wave, siluet senjata, dan tepi layar merah saat HP kritis.
- **Tombol sentuh:** memakai ikon dengan label kecil. UPGRADE menyala bila koin cukup.
- **Pengaturan:** dibagi menjadi Umum, Suara, Tampilan, dan Kontrol.
- **Toko dan hasil:** toko berupa baris berikon dengan harga; hasil menampilkan tiga angka utama.
- **Beban** (PC uji, layar penuh, Seimbang, versi lama → baru): lobby 67 → 65 FPS, arena kosong 75 → 75, tempur 75 → 72. Sempat turun ke 66 karena titik bidikan dibangun ulang tiap frame; sudah diperbaiki. Belum diukur di HP.

![[23_toko.png]]
![[24_hasil.png]]

### Bug yang diperbaiki
- Pemain LAN yang bergabung tidak melihat peluru, percikan, atau kilatan sama sekali
- Pemain lain tidak menunjukkan hentakan senjata
- Sentakan saat upgrade atau ganti senjata
- Game membeku saat bangunan menjadi tembus pandang (rincian di bawah)

### Perbaikan bangunan tembus pandang (23 Des 2026)

| Hal | Isi |
|---|---|
| Gejala | game membeku sebentar tiap kali pemain tertutup bangunan |
| Ukuran sebelum | 350–600 ms, terjadi setiap kali, bukan hanya pertama |
| Penyebab | material transparan dibuat baru lalu dibuang saat bangunan normal lagi; shader ikut terhapus dan dikompilasi ulang |
| Perbaikan | material transparan dibuat sekali dan disimpan; disiapkan saat persiapan wave (`scripts/occluder.gd`, `scripts/game.gd`) |
| Ukuran sesudah | 23–47 ms (frame biasa di PC uji ±23 ms) |
| Cakupan uji | 5 bangunan, masing-masing dua kali masuk-keluar, diulang dua kali; vsync mati. Belum diukur di HP |
- Protokol LAN naik ke versi 2: semua perangkat harus memakai build yang sama

### Zombie
![[54_toon_zombie.png]]

| Jenis | Wujud | HP dasar | Kecepatan | Damage / jeda serang | Koin | Token undead |
|---|---|---:|---:|---|---:|---|
| Zombie Warga | hijau, baju oranye, tangan ke depan | 30 | 3,2 (maks 5,0) | 15 / 1,3 dtk | 6 | 15%, 1 token |
| Zombie Pelari | kulit toska, rompi merah muda, rambut oranye | 24 | 5,4 (maks 7,5) | 10 / 1 dtk | 8 | 18%, 1 token |
| Zombie Ksatria | berzirah biru, bersenjata gada (dada tahan 35%) | 80 | 2,8 (maks 4,4) | 25 / 1,7 dtk | 12 | 30%, 1 token |
| Raja Zombie | raksasa ungu bermahkota emas, berjubah merah | 480 × wave ÷ 10 | 3,0 (maks 4,6) | 40 / 3,2 dtk, area 3 m | 100 | pasti, 15 token |

- Jumlah zombie biasa per wave: (30 + 15 × (wave − 1) + (wave − 1)² ÷ 2) × (1 + 0,5 × (pemain − 1)); pembagian dibulatkan ke bawah, hasil akhir ke atas
- Hidup bersamaan: 30 + 4 × (pemain − 1) + 5 × (wave − 1), paling banyak 64
- Keluar sekaligus: 3 di wave 1–2, tambah 1 tiap 2 wave, paling banyak 8 (mulai wave 11)
- Kecepatan naik 3% per wave sampai batasnya; ancang-ancang serangan 3% lebih singkat per wave, paling cepat separuh
- Zombie Pelari mulai wave 2, Ksatria mulai wave 6, Raja Zombie tiap kelipatan 10
- HP naik 2,5% per wave (Raja Zombie mengikuti nomor wave, dan bertambah 60% per pemain tambahan)
- Bonus selesai wave: 150 + 10 × wave, paling banyak 400 koin
- Jeda muncul: 0,3 dtk di wave 1, turun 14% tiap wave (solo), paling cepat 0,05 dtk

| Wave (solo) | 1 | 5 | 10 | 15 | 20 | 30 |
|---|---:|---:|---:|---:|---:|---:|
| Zombie biasa | 30 | 98 | 205 | 338 | 495 | 885 |
| Jeda muncul (dtk) | 0,30 | 0,16 | 0,08 | 0,05 | 0,05 | 0,05 |
| Keluar sekaligus | 3 | 5 | 7 | 8 | 8 | 8 |
| Hidup bersamaan | 30 | 50 | 64 | 64 | 64 | 64 |
- Saat mati, zombie pecah jadi cipratan lendir hijau dan kepulan ungu, lalu meninggalkan genangan lendir
- Model dibuat lewat kode (`scripts/zombie_models.gd`): 2.500–4.800 segitiga dari dekat, 1.400–2.300 bila lebih dari 5,5 m dari kamera, sudah termasuk garis tinta. Kotak kena tidak berubah

### Pengerjaan iblis (23 Des 2026)

**Permintaan:** hanya musuhnya yang diganti; peta, senjata, harga, dan cara main tetap.

**Yang berubah**

| Bagian | Perubahan |
|---|---|
| Model | empat model baru di `scripts/demon_models.gd`, menggantikan bentuk balok |
| Animasi | Imp dan Raja Iblis mengepakkan sayap (lebih cepat saat bersiap menyerang); Anjing Neraka berderap dengan empat kaki, mendongak lalu menerkam; lengan terangkat sebelum memukul |
| Nama | Walker → Imp, Runner → Anjing Neraka, Armored → Ksatria Neraka, Crusher → Raja Iblis (nama internal di kode tidak diubah) |
| Teks | "zombie" di pesan game diganti "iblis"; "Cash" diganti "koin" |
| Suara | geraman lebih rendah dan berat |
| Efek mati | terbakar jadi bara dan asap, kilat jingga, bekas hangus di tanah |

**Masalah saat pengerjaan dan perbaikannya**

| Masalah | Perbaikan | Hasil |
|---|---|---|
| Model awal terlalu berat: 25.000–38.000 segitiga | bentuk dibuat dengan sisi lebih sedikit | 1.400–2.600 segitiga |
| Banyak permukaan per iblis (6–13) | warna digabung jadi satu material badan dan satu material bara | 6–8 |
| Ksatria dan Raja terlalu gelap di malam hari | warna dicerahkan | terbaca di pemakaman |
| Teks "+25 Cash" tersisa | disamakan jadi "koin" | selesai |

**Uji:** 95 aturan, 40 alur, 35 lobby, LAN 2 proses, dan uji tahan 6 pertandingan lulus; build Windows jalan tanpa error skrip.

**Git:** commit `805fb00`, sudah di-push ke `main`.

### Isi wave dan koin (solo)
Hitungan dari rumus game, bila semua iblis dibunuh sendiri.

| Wave | Imp | Anjing | Ksatria | Raja | Koin wave ini | Total koin |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 30 | 0 | 0 | 0 | 340 | 340 |
| 2 | 43 | 2 | 0 | 0 | 444 | 784 |
| 3 | 55 | 7 | 0 | 0 | 566 | 1.350 |
| 4 | 65 | 14 | 0 | 0 | 692 | 2.042 |
| 5 | 75 | 23 | 0 | 0 | 834 | 2.876 |
| 6 | 80 | 35 | 2 | 0 | 994 | 3.870 |
| 7 | 84 | 49 | 5 | 0 | 1.176 | 5.046 |
| 8 | 84 | 66 | 9 | 0 | 1.370 | 6.416 |
| 9 | 87 | 81 | 14 | 0 | 1.578 | 7.994 |
| 10 | 93 | 92 | 20 | 1 | 1.884 | 9.878 |
| 15 | 119 | 152 | 67 | 0 | 3.034 | 22.404 |
| 20 | 174 | 222 | 99 | 1 | 4.458 | 41.560 |

**Perkiraan kapan senjata terbeli** (solo, tanpa belanja lain): Kerang Badai di wave 2, Tombak Leviathan di wave 4, Pusaran Kraken di wave 7. Jika membeli upgrade damage atau HP, mundur beberapa wave.

### Musuh lebih tipis, wave lebih deras (23 Des 2026, sore)

> [!note] Angka terbaru ada di [[#Iblis lebih banyak dan lebih cepat (25 Des 2026)]]

**Permintaan:** musuh jangan terlalu tebal, tapi jumlah dan kecepatan munculnya ditingkatkan lagi. Angka di bagian ini menggantikan angka "Sesudah" di bagian berikutnya.

| Hal | Sebelum | Sesudah |
|---|---|---|
| HP Imp / Anjing / Ksatria | 100 / 65 / 220 | 60 / 40 / 130 |
| HP Raja Iblis (wave 10, solo) | 1.200 | 800 |
| Kenaikan HP per wave | 6% | 2,5% |
| Peluru pistol untuk satu Imp (wave 1) | 3 | 2 |
| Iblis biasa solo wave 1 / 5 / 10 / 20 / 30 | 8 / 25 / 52 / 120 / 208 | 12 / 38 / 79 / 186 / 326 |
| Jeda muncul solo wave 1 / 10 / 20 | 1,1 / 0,43 / 0,15 dtk | 0,80 / 0,23 / 0,09 dtk |
| Keluar sekaligus | 1 sampai 4 | 2 sampai 6 |
| Maksimal di layar | 48 | 56 |
| Total koin solo sampai wave 10 | 9.975 | 13.995 |

**Tidak berubah:** kecepatan dan damage iblis, koin per iblis, harga senjata.

**Uji:** 96 aturan, 40 alur, 35 lobby, LAN 2 proses, lobby LAN 4 proses, uji tahan 6 pertandingan lulus; build Windows jalan tanpa error skrip.

**Performa dengan 56 iblis di PC uji:** 50 FPS (Seimbang), 54 FPS (Lancar). Waktu hitung per langkah p95 4,5 ms (48 iblis: sekitar 4 ms), sesekali satu lonjakan 14–16 ms. Angka p95 dari `tests/load_test.gd` naik turun (7,7 sampai 33 ms) karena metrik Godot itu hanya diperbarui sekali per detik; ukuran langsung per langkah lebih bisa dipercaya.

**Perlu dicek saat bermain**
- [ ] Wave 1 kini 12 iblis: masih nyaman dengan Duri Karang atau tidak
- [ ] Pusaran Kraken terbeli di wave 6: terlalu cepat atau tidak
- [ ] Co-op 8 pemain, wave 30: 1.467 iblis, kemungkinan terlalu panjang

### Pengerjaan wave makin ramai (23 Des 2026)

**Permintaan:** semakin lama wave-nya, musuh semakin banyak dan semakin cepat muncul.

| Hal | Sebelum | Sesudah |
|---|---|---|
| Iblis biasa (solo) wave 1 / 5 / 10 / 20 / 30 | 8 / 16 / 26 / 46 / 66 | 8 / 25 / 52 / 120 / 208 |
| Jeda muncul (solo) wave 1 / 10 / 20 | 1,2 / 0,98 / 0,73 dtk | 1,1 / 0,43 / 0,15 dtk |
| Jeda paling cepat | 0,22 dtk | 0,12 dtk |
| Keluar sekaligus | selalu 1 | 1, naik tiap 5 wave sampai 4 |
| Hidup bersamaan (solo) wave 1 / 10 / 30 | 16 / 19 / 26 | 16 / 34 / 48 |
| Total koin solo sampai wave 10 | 6.830 | 9.975 |

**Berkas yang diubah**
- `scripts/config.gd`: rumus jumlah, batas hidup, jeda, dan fungsi baru `spawn_batch`
- `scripts/match_sim.gd`: satu giliran muncul bisa mengeluarkan beberapa iblis, tetap dibatasi sisa tempat dan antrean
- `tests/run_tests.gd`: angka harapan disesuaikan; tambah pemeriksaan bahwa tiap wave 1–40 lebih ramai dan tidak lebih lambat

**Yang tidak berubah:** wave 1, HP dan damage iblis, harga senjata, bonus wave, batas 48 di layar.

**Uji:** 96 aturan, 40 alur, 35 lobby, LAN 2 proses, uji tahan 6 pertandingan lulus; build Windows jalan tanpa error skrip. Uji berat 48 iblis: 50 FPS di PC uji (preset Seimbang). Angka ini beda dari uji sebelumnya (43 FPS) walau model tidak diubah, jadi anggap variasi ukur, bukan peningkatan.

**Perlu dicek saat bermain**
- [ ] Wave 10 ke atas solo masih bisa dimenangkan atau terlalu berat
- [ ] Lama satu wave di wave 20 ke atas (120+ iblis) masih nyaman

### Senjata 4 tahap dan toko
Semua senjata **otomatis selama tombol ditahan**, peluru **tak terbatas**. Koin didapat dari membunuh iblis (dan bonus wave). Upgrade bisa dilakukan **kapan saja saat bermain** (tombol Q / UPGRADE, di HP tombol NAIK), berurutan:

| Tahap | Senjata | Damage | Jeda tembak | Jangkauan | Harga |
|---:|---|---|---|---|---:|
| 1 | Duri Karang | 34 | 0,115 dtk | 75 m | awal |
| 2 | Kerang Badai | 8 × 16 | 0,33 dtk | 18 m | 400 |
| 3 | Tombak Leviathan | 27 | 0,065 dtk | 75 m | 1200 |
| 4 | Pusaran Kraken | 32 | 0,045 dtk | 75 m | 3000 |

Tabel ini berlaku juga untuk senjata Klasik; angka Undead ada di [[#Senjata Undead, token, dan hiasan lobby (26 Des 2026)]]. Senjata jarak dekat sudah dihapus sejak 26 Des 2026.

**Pilih senjata di lobby (24 Des 2026).** Di halaman Senjata, pilih satu senjata untuk tiap tahap lalu tekan **Pakai**.
- Sejak 25 Des 2026 pertandingan **selalu mulai dari tahap 1**. Senjata pilihan untuk tahap 2, 3, dan 4 baru terbuka lewat upgrade satu per satu
- Pilihan tersimpan, dan karakter di lobby memegang senjata yang dipilih. Di LAN, pilihan tiap pemain terlihat oleh semua
- Senjata Laut dan Klasik bisa dipilih gratis; Undead dibeli dengan token undead. Membeli senjata di lobby tidak melewati upgrade di pertandingan
- Mengubah pilihan saat pertandingan berjalan berlaku mulai pertandingan berikutnya

**Ganti senjata saat bermain.** Senjata lama tidak hilang setelah upgrade. Di PC ada rak kecil di kanan bawah berisi nomor tombol; senjata yang belum dimiliki tampil redup. Senjata terkunci ditolak dengan pesan.

> Versi LAN sekarang 11, jadi semua pemain harus memakai build terbaru.

Toko saat jeda: pulihkan 40 HP 100, upgrade damage I (+20%) 600, II (+40%) 1200.

**Peluru pencari (25 Des 2026).** Tembakan yang nyaris kena berbelok sedikit ke iblis di dekat garis tembak. Lihat [[#Peluru pencari dan semburan minigun (25 Des 2026)]]. Diperkuat di [[#Peluru pengejar dan tembakan jauh (25 Des 2026)]].

**Peluru tembus (23 Des 2026).** Peluru semua senjata tembak menembus iblis dan hanya berhenti di tembok atau gerbang. Iblis pertama kena damage penuh; tiap iblis berikutnya 15% lebih sedikit, paling rendah separuh, sampai 12 iblis per peluru. Contoh Duri Karang pada enam Imp sebaris: 34, 29, 25, 21, 18, 17. Angkanya ada di `scripts/config.gd` (`PIERCE_KEEP`, `PIERCE_LOWEST`, `PIERCE_MAX`). Permainan jadi lebih mudah dan koin lebih cepat terkumpul; belum diseimbangkan lewat playtest.

### Pengerjaan pilih senjata (24 Des 2026)
> [!note] Sebagian sudah berubah
> Sejak 25 Des 2026 pilihan di lobby tidak lagi menentukan senjata awal. Lihat [[#Skill searah tembakan dan upgrade bertahap (25 Des 2026)]].

![[25_pilih_senjata.png]]
![[26_rak_senjata.png]]

**Permintaan:** semua senjata bisa dipilih di lobby, dan senjata sebelumnya bisa dipakai lagi saat bermain.

| Bagian | Sebelum | Sesudah |
|---|---|---|
| Halaman Senjata | hanya melihat model dan angka | tombol Pakai, tanda DIPAKAI di kartu |
| Senjata awal | selalu Duri Karang | sesuai pilihan, tersimpan di profil |
| Karakter di lobby | selalu memegang Tombak Leviathan | memegang senjata pilihan |
| Setelah upgrade | hanya senjata pertama dan terakhir | semua senjata yang dimiliki |
| Tombol PC | 1, 2, 3 | 1–4 senjata, 5 Belati Hiu, roda mouse |
| Tombol sentuh | Belati, Karang, Utama | satu tombol per senjata yang dimiliki |

**Senjata yang dibawa**

| Pilihan di lobby | Yang tersedia sejak awal | Upgrade berikutnya |
|---|---|---|
| Duri Karang | Duri Karang | Kerang Badai, 400 koin |
| Kerang Badai | + Duri Karang | Tombak Leviathan, 1200 koin |
| Tombak Leviathan | + Duri Karang, Kerang Badai | Pusaran Kraken, 3000 koin |
| Pusaran Kraken | keempatnya | sudah tahap tertinggi |

Belati Hiu selalu ada dan tidak perlu dipilih.

**Cara kerjanya**
- Aturan ada di `scripts/match_sim.gd` (`set_loadout`, `_new_player`, `switch_slot`), dipakai sama oleh solo dan host
- Di LAN, client mengirim pilihannya dan host yang memeriksa. Nama senjata yang tidak sah diabaikan
- Pilihan disimpan sebagai `loadout` di profil. Mengatur ulang Setelan tidak menghapusnya
- `PROTOCOL` naik dari 3 ke 4, jadi versi lama ditolak dengan pesan

**Masalah yang ditemukan dan diperbaiki**
- Menekan Pakai tersendat ±75 ms karena seluruh badan karakter dibuat ulang; sekarang hanya lengan yang dibuat, ±22 ms
- Nama Pusaran Kraken menabrak gambarnya di layar sentuh
- Tombol senjata menutupi panel HP di layar 4:3

**Pengujian**
- 13 pemeriksaan aturan baru: pilihan sah dan tidak sah, senjata bawaan, senjata terkunci, upgrade, dan kembali ke senjata lama
- Tes LAN ditambah: ganti ke senjata lama, senjata terkunci ditolak host, pilihan sampai ke host
- Tombol 1–5, roda mouse, dan tombol sentuh dicoba lewat input buatan di game yang berjalan
- FPS layar penuh: lobby 69, arena kosong 77, tempur 73

**Yang perlu dicek saat bermain**
- [ ] Letak tombol 1–5 terasa nyaman (Belati Hiu pindah dari 3 ke 5)
- [ ] Lima tombol senjata di HP tidak terlalu rapat dan tidak salah tekan
- [x] Awal permainan dengan Pusaran Kraken terlalu mudah: diganti, semua mulai dari tahap 1

### Ruang lobby per halaman (25 Des 2026)
![[04_weapons.png]]
![[04_training.png]]
![[04_records.png]]

**Permintaan:** tiap halaman lobby punya ruang yang cocok, tidak lagi berbagi satu peta.

| Halaman | Sebelum | Sesudah |
|---|---|---|
| Beranda | pemakaman | tetap pemakaman, karena halaman ini menampilkan peta; kapel kini pas di tengah belakang karakter |
| Senjata | pojok lain dari pemakaman | gudang senjata laut |
| Latihan | jendela kecil berisi jalan polos dan papan putih | lorong tembak bawah tanah satu layar penuh |
| Rekor | pojok lain dari pemakaman | aula kejayaan |
| Pindah halaman | kamera meluncur melewati pemakaman | gelap sebentar, lalu kamera meluncur masuk ke ruang baru |

**Isi tiap ruang**

| Ruang | Bangunan | Perabot | Cahaya dan gerak |
|---|---|---|---|
| Gudang senjata laut | dinding dan langit-langit lengkung batu, rusuk kapal dari kayu berikat perunggu, jendela bundar perunggu bermur | 2 papan pajangan berisi 6 senjata, jangkar, peti harta, koin, 3 tong, 3 peti kayu, 5 kelompok karang, rantai | pemandangan laut dengan berkas cahaya, rumput laut, batu, dan ikan; riak cahaya air; kolam bercahaya di bawah senjata; 2 lentera |
| Lorong latihan | lorong lengkung dengan 5 rusuk batu, relung makam di kiri dan kanan, jalur papan berbingkai kuningan | rak tengkorak dan lilin, papan jarak 3,6 / 7,2 / 10,8 m, karung pasir, tong, peti, 2 boneka cadangan | 8 obor menyala, bara melayang |
| Aula rekor | lantai marmer dua warna bergaris emas, 6 tiang marmer berkepala emas, panggung 3 tingkat | 3 jendela kaca patri bergambar trisula, karpet merah, 4 panji, 2 patung malaikat, lampu gantung, tumpukan koin | 2 anglo menyala, berkas cahaya jendela, pantulan kaca patri di lantai |

**Benda baru**
- Piala Solo: emas dengan permata biru dan puncak trisula. Piala Co-op: perak bertatah emas dengan permata jingga. Keduanya menggantikan piala polos
- Sasaran latihan: boneka iblis kayu bertanduk dengan lingkaran sasaran di dada, menggantikan papan putih

**Halaman Latihan**
- Panel kontrol dibagi dua, atas dan bawah; di tengahnya lorong terlihat langsung
- Senjata terlihat di depan dan tersentak saat menembak. Panah air dan percikan muncul di sasaran, dan boneka terdorong
- Sasaran bergeser di jalurnya saat jarak diganti. Belati Hiu memakai jarak 1 m tanpa panah air
- Angka damage, jeda tembak, dan aturan tanpa hadiah tidak berubah

**Cara kerjanya**
- `scripts/ui/rooms.gd` membangun ketiga ruang lewat kode. `tools/bake_rooms.gd` menyimpannya sebagai scene jadi di `assets/rooms` (total 2,4 MB), jadi game tinggal memuat. Tanpa langkah ini, tiap ruang butuh 0,3–0,6 detik untuk dibuat
- Ruang dimuat di latar belakang setelah lobby tampil. Bila halaman dibuka sebelum selesai, game menunggu ruang itu dulu
- Hanya satu ruang yang digambar. Bagian diamnya digabung menjadi satu mesh per ruang
- Cahaya dihitung di `shaders/room.gdshader`: sampai 8 lampu per ruang, dihitung per titik sudut agar ringan
- Kamera menggeser gambar di bidang lensa, bukan berpindah ke samping, supaya ruang tetap simetris di belakang objeknya
- Tekstur baru: papan kayu, ubin marmer, lantai batu, dan kaca patri

> [!warning] Setelah mengubah `rooms.gd`
> Jalankan `godot --headless --path . -s tools/bake_rooms.gd`. Tanpa itu game tetap memakai ruang versi lama.

**Ukuran ruang**

| Ruang | Segitiga | Berkas |
|---|---|---|
| Gudang senjata | 117.694 | 1,1 MB |
| Lorong latihan | 55.642 | 0,6 MB |
| Aula rekor | 73.225 | 0,7 MB |

**FPS layar penuh, preset Seimbang, PC uji**

| Halaman | Sebelum | Sesudah |
|---|---|---|
| Beranda | 69 | 70 |
| Senjata | 51 | 60 |
| Latihan | 47 | 60 |
| Rekor | 68 | 59 |

Rekor turun karena ruangnya jauh lebih detail. FPS tempur 74 dan arena kosong 78, tidak terpengaruh.

**Masalah yang ditemukan dan diperbaiki**
- Halaman Senjata hanya 47 FPS: lima gambar kartu senjata digambar ulang tiap frame padahal diam. Sekarang digambar sekali, dan diulang hanya saat ukuran atau halamannya berubah
- Membuka Latihan dulu tersendat sampai ±400 ms; sekarang paling lama ±67 ms
- Poros jendela bundar terlalu terang di belakang senjata, jadi dihapus
- Lorong latihan terlalu jingga; ditambah cahaya netral dari depan
- Patung malaikat tertutup piala, jadi digeser ke samping
- Angka di papan jarak tertutup tiangnya

**Pengujian**
- Semua tes pada bagian 3 dijalankan ulang
- 14 pemeriksaan khusus: pindah sebelum ruang selesai dimuat, sasaran di jarak yang benar, menembak, ganti halaman cepat, dan mode "Kurangi kilatan dan animasi"
- Difoto di 16:9, 20:9, 4:3, 1:1, dan 960 × 540, dalam dua bahasa
- Tes alur penuh pernah gagal 1 dari 55 saat tiga tes berjalan bersamaan. Diulang tiga kali sesudahnya: selalu 55/55. Dugaan: jeda tetap 0,3 detik di tes itu terlalu pendek saat PC penuh

**Yang perlu dicek**
- [ ] FPS dan panas di HP pada tiap halaman
- [ ] Gelap sesaat saat pindah halaman terasa enak atau mengganggu
- [ ] Tulisan tetap mudah dibaca di atas ruang yang ramai, terutama judul Rekor

### Tiga keluarga senjata dan tabungan koin (25 Des 2026)
> [!note] Sudah diganti
> Keluarga Arkana, senjata cadangan, dan tabungan koin di bagian ini diganti pada 26 Des 2026. Lihat [[#Senjata Undead, token, dan hiasan lobby (26 Des 2026)]].

![[04_weapons.png]]
![[27_senjata_arkana.png]]
![[28_senjata_klasik.png]]
![[29_naga_api_main.png]]

**Permintaan:** senjata sebelum tema laut jangan hilang, semua senjata bisa dipilih, dan ada senjata fantasy lain yang dibeli dengan mata uang game.

Sekarang ada 15 senjata: tiga keluarga, masing-masing lima kelas.

| Kelas | Klasik (gratis) | Laut (gratis) | Arkana (dibeli) |
|---|---|---|---|
| Tahap 1 | Pistol | Duri Karang | Tongkat Petir |
| Tahap 2 | Shotgun | Kerang Badai | Naga Api |
| Tahap 3 | Rifle | Tombak Leviathan | Busur Silang Es |
| Tahap 4 | Minigun | Pusaran Kraken | Meriam Arwah |
| Cadangan | Pisau Tempur | Belati Hiu | Pedang Bulan |

Klasik memakai angka yang sama dengan laut. Arkana lebih kuat:

| Senjata (Inggris) | Harga tabungan | Damage | Jeda | Jangkauan | Damage per detik dibanding laut |
|---|---:|---|---|---|---|
| Pedang Bulan (Moonblade) | 4.000 | 65 | 0,42 dtk | 2 m | +55% |
| Tongkat Petir (Thunder Wand) | 6.000 | 42 | 0,115 dtk | 75 m | +24% |
| Naga Api (Dragonfire) | 12.000 | 9 × 18 | 0,33 dtk | 20 m | +27% |
| Busur Silang Es (Frost Crossbow) | 20.000 | 34 | 0,065 dtk | 75 m | +26% |
| Meriam Arwah (Soul Cannon) | 30.000 | 40 | 0,045 dtk | 75 m | +25% |

**Tabungan koin**
- Tiap koin yang didapat di pertandingan (kill, assist, bonus wave) juga masuk tabungan. Belanja di pertandingan tidak mengurangi tabungan
- Tabungan disimpan saat wave selesai, saat pertandingan berakhir, dan saat aplikasi dijeda. Layar hasil menampilkan jumlah yang masuk
- Solo sampai wave 10 menghasilkan sekitar 9.900 koin (hitungan dari tabel wave)
- Membeli perlu dua tekanan: **Beli**, lalu **Tekan Lagi untuk Beli**. Pindah senjata membatalkannya. Bila profil gagal disimpan, koin kembali
- Senjata yang belum dibeli tetap bisa dicoba di Latihan

**Memilih senjata**
- Tab KLASIK, LAUT, ARKANA di kiri halaman Senjata; lima kartu di bawahnya menampilkan harga, atau DIPAKAI (satu senjata per kelas)
- Tiap kelas menyimpan satu pilihan, dan ketiga keluarga boleh dicampur. Upgrade di pertandingan memberi senjata yang dipilih untuk kelas itu. Contoh: mulai dengan Pistol, lalu naik ke Naga Api
- Harga upgrade di pertandingan sama untuk semua keluarga: 400, 1200, 3000
- Memakai pisau hanya mengganti senjata cadangan, bukan senjata awal

**Efek dan suara**

| Unsur | Senjata | Ciri |
|---|---|---|
| Timah | semua Klasik | kilatan jingga, garis peluru tipis, selongsong terlempar |
| Air | semua Laut | tidak berubah |
| Petir | Tongkat Petir | kilat patah-patah yang langsung sampai ke sasaran |
| Api | Naga Api | semburan api melebar, bara, asap gelap |
| Es | Busur Silang Es | pecahan es memantul, kabut dingin |
| Arwah | Meriam Arwah, Pedang Bulan | cahaya ungu dan hijau |

- Suara klasik adalah rekaman senjata api yang dipakai sebelum tema laut. Suara arkana dicampur dari rekaman CC0 (`docs/assets.md`)
- Tiap senjata tetap satu permukaan dan satu bahan. Naga Api paling rinci: 17.498 segitiga di lobby, 1.754 di arena

**Teknis**
- Id: laut `rifle`, klasik `classic_rifle`, arkana `arcane_rifle`. `Cfg.kind()` memberi kelasnya, `Cfg.family()` keluarganya
- Aturan pertandingan tetap memakai nama kelas; `arsenal` memetakan kelas ke senjata pilihan
- `PROTOCOL` naik dari 4 ke 5: semua pemain LAN harus memakai build terbaru
- Profil lama tetap terbaca. Isi profil yang rusak, atau senjata yang belum dibeli, kembali ke senjata laut
- Di LAN host tidak memeriksa kepemilikan senjata arkana, hanya memeriksa bahwa nama dan kelasnya sah

**FPS tempur** (layar penuh, Seimbang, sekitar 53 iblis): laut 69–71, klasik 70–72, arkana 69–73. Halaman Senjata 59–60; membuka satu keluarga pertama kali tersendat sekitar 63 ms.

**Yang perlu dicek**
- [ ] Harga arkana terasa pantas, tidak terlalu lama atau terlalu cepat terbeli
- [ ] Kekuatan arkana tidak membuat game terlalu mudah, terutama bila dipakai sejak awal
- [ ] Suara dan efek tiap senjata cocok saat didengar dan dilihat langsung
- [ ] Tab, kartu, dan tombol beli nyaman ditekan di HP

### Skill senjata tahap 4 dan suara lengkap (25 Des 2026)
> [!note] Panen Arwah sudah diganti Kebangkitan Raja Kubur pada 26 Des 2026.

![[30_hujan_roket.png]]
![[31_amukan_kraken.png]]
![[32_panen_arwah.png]]

**Permintaan:** semua senjata tahap 4 punya skill yang sesuai modelnya dan muncul setelah sekian tembakan atau kill, ditambah suara yang cocok dan akurat untuk seluruh game.

| Senjata | Pengisi | Skill (Inggris) | Yang muncul |
|---|---|---|---|
| Minigun | 150 tembakan | Hujan Roket (Rocket Barrage) | peluncur enam tabung keluar di punggung; 6 roket mengejar kerumunan. 110 damage, radius 2,6 m per roket |
| Pusaran Kraken | 18 kill | Amukan Kraken (Kraken's Wrath) | pusaran air radius 4,5 m dan 6 tentakel, sekitar 3 detik. 28 damage tiap 0,4 detik, lalu hantaman 130 |
| Meriam Arwah | 15 kill | Panen Arwah (Soul Harvest) | 8 tengkorak arwah menyembur dari laras lalu memburu iblis. 130 damage, radius 1,7 m per arwah |

**Aturan**
- Keluar otomatis saat pengisi penuh dan ada iblis yang terlihat di arah tembakan, dalam 17 m. Bila iblisnya kurang dari 3, skill menunggu paling lama 3 detik supaya tidak terbuang
- Pengisi hanya bertambah saat senjata itu di tangan. Kill dari skill memberi koin, tetapi tidak mengisi skill berikutnya
- Damage berkurang sampai 60% di tepi radius, dan tembok menahan ledakan. Raja Iblis hanya terseret seperempat kekuatan pusaran
- Skill tidak keluar saat pemain tumbang atau di luar wave
- Kill dengan Meriam Arwah menerbangkan cahaya arwah ke senjatanya

**Tampilan**
- Batang pengisi dengan nama skill: di PC di atas rak senjata, di layar sentuh di bawah gambar senjata. Berdenyut dan bertulis SIAP saat penuh
- Nama skill muncul besar sekitar 1,5 detik saat skill keluar
- Halaman Senjata menjelaskan skill dan syaratnya, dalam dua bahasa

**Suara baru**
- Skill: peluncur mengunci, desis roket, ledakan, kraken muncul, gemuruh pusaran, hantaman, arwah keluar, terbang, dan pecah
- Senjata: laras mulai berputar, ganti senjata berbeda tiap keluarga, benturan peluru di tembok sesuai unsurnya (batu berdenting, petir, api, arwah)
- Tubuh: langkah Raja Iblis, iblis terbakar menjadi abu, napas saat stamina habis
- Menu dan pertandingan: pindah halaman, siap, hitung mundur 3 detik terakhir, mulai, naik tahap, membeli senjata, kalah, rekor baru
- Musik, tembakan, dan suara iblis mengecil sebentar saat skill berbunyi
- Semua dari paket CC0 yang sudah ada; sumbernya di `docs/assets.md`. Keras dan bersihnya diukur, **belum didengar manusia**

**Teknis**
- Angka skill ada di `SKILLS` pada `scripts/config.gd`. Host memilih sasaran dan memberi damage; client memutar kejadian yang sama dari satu pesan
- `PROTOCOL` naik dari 5 ke 6: semua pemain LAN harus memakai build terbaru
- Benda skill digambar massal: paling banyak satu perintah gambar per jenis benda

**Masalah yang ditemukan dan diperbaiki**
- Tentakel tampak hitam: gambar massal dengan data khusus kehilangan warna titik model
- Nama skill menggambar ulang seluruh HUD terus-menerus. Dipisah menjadi elemen sendiri: Panen Arwah naik dari 33 ke 63–66 FPS, Amukan Kraken dari 48 ke 67

**FPS** (layar penuh, Seimbang, sekitar 53 iblis, PC Intel HD 4600): 63–70 saat skill keluar, sekitar 70 tanpa skill.

**Yang perlu dicek**
- [ ] Skill terasa pas, tidak terlalu sering atau terlalu kuat
- [ ] Suara baru cocok saat didengar langsung
- [ ] Skill tetap lancar di HP

### Skill searah tembakan dan upgrade bertahap (25 Des 2026)
**Permintaan:** skill keluar di arah tembakan, dan pemain tidak boleh langsung memakai senjata tahap 4; harus upgrade bertahap.

**Skill searah tembakan**

| Skill | Sebelum | Sekarang |
|---|---|---|
| Hujan Roket | mengejar kerumunan paling ramai di sekitar pemain | hanya mengejar iblis di arah tembakan |
| Amukan Kraken | muncul di kerumunan, bisa di belakang pemain | muncul di depan pemain, sekitar 4,5 m atau lebih; lebih dekat bila terhalang tembok |
| Panen Arwah | arwah mengitari pemain dulu | arwah menyembur dari laras seperti kipas ke arah tembakan |

- Arahnya diambil dari tembakan terakhir, dengan lebar sekitar 37 derajat ke tiap sisi (`SKILL_CONE` di `scripts/config.gd`)
- Skill penuh menunggu sampai pemain menembak ke arah iblis. Tanpa menembak, skill tidak keluar
- Bila sasaran mati lebih dulu, roket dan arwah hanya pindah ke iblis lain di arah yang sama

**Upgrade bertahap**
- Semua pemain mulai dengan senjata tahap 1. Tahap 2, 3, dan 4 dibuka berurutan: 400, 1200, lalu 3000 koin
- Lobby memilih senjata untuk tiap tahap. Contoh: Meriam Arwah yang dibeli baru bisa dipakai setelah naik ke tahap 4
- Senjata tahap sebelumnya tetap bisa dipakai lagi
- Kartu yang dipilih bertanda DIPAKAI, satu per kelas. Keterangan harga menjadi "TAHAP 4 • UPGRADE 3000 KOIN"

**Teknis**
- `_new_player` di `scripts/match_sim.gd` selalu memulai dari tahap 1. `loadout` kini hanya senjata yang dipegang karakter di lobby
- Pesan skill membawa arah tembakan, jadi `PROTOCOL` naik dari 6 ke 7

**Yang perlu dicek**
- [ ] Lebar arah skill terasa pas saat membidik dengan sentuhan
- [ ] Kecepatan mendapat koin sampai tahap 4 terasa pas

### Peluru pencari dan semburan minigun (25 Des 2026)
> Angka belokan di bagian ini sudah diganti. Yang berlaku: [[#Peluru pengejar dan tembakan jauh (25 Des 2026)]].

![[33_peluru_pencari.png]]
*Diambil dalam gerak lambat. Atas ke bawah: Pusaran Kraken, Minigun, Tongkat Petir.*

**Permintaan:** peluru semua senjata sedikit mengejar musuh seperti heat seeker, pemain tetap harus membidik, tembakan minigun tahap 4 lebih menyebar, dan tetap ringan.

**Peluru pencari**
- Berlaku untuk semua senjata tembak Klasik, Laut, dan Arkana. Pisau tidak berubah
- Peluru yang meleset melengkung ke iblis terdekat dari garis tembak, lalu lurus lagi sampai 6 m dan tetap tembus
- Tembakan yang sudah kena tidak dibelokkan
- Belokan hanya kena badan. Headshot harus dibidik sendiri
- Iblis di belakang pemain atau di balik tembok tidak dikejar

| Jarak iblis | Bantuan paling jauh dari garis tembak ke tengah badan |
|---:|---:|
| 3 m | 0,8 m |
| 5 m | 1,05 m |
| 8 m | 1,4 m |
| 10,5 m sampai 20 m | 1,7 m |
| di atas 20 m | tidak ada |

Kekuatannya diatur di `scripts/config.gd`: `SEEK_EDGE` (0,45), `SEEK_SLOPE` (0,12), `SEEK_MAX` (1,7), `SEEK_RANGE` (20), `SEEK_TAIL` (6).

**Semburan minigun**
- Tiap tembakan disertai sampai enam peluru tipis yang menyebar 1–9 derajat. Ini hanya tampilan, tanpa damage. Saat ramai atau di preset Hemat hanya dua
- Peluru asli menyebar paling jauh 3,5 derajat (`MINIGUN_SPREAD`), dan lidah api laras ikut bergoyang
- Uji 60 tembakan pada jarak 8 m: iblis di garis tembak kena 60, iblis 1,1 m di samping kena 46–53, iblis 2,6 m di samping kena 0

**Optimasi**
- Peluru kini berupa pita yang gerak dan belokannya dihitung GPU (`shaders/water_bolt.gdshader`, kelas `Ribbons` di `scripts/effects.gd`). CPU hanya menulis data saat menembak
- Pemeriksaan tabrakan peluru memakai satu objek berulang
- FPS layar penuh, Seimbang, sekitar 50 iblis, diukur bergantian pada hari yang sama: versi lama 67–72, versi baru 65–71
- Biaya satu tembakan minigun naik dari sekitar 0,3 ke 0,4 ms. Frame di atas 22 ms pada saat paling ramai: 15–16 di versi lama, 16–20 di versi baru, dari sekitar 360 frame

**Teknis:** host menghitung belokan, client hanya menggambar dari pesan tembakan. `PROTOCOL` naik dari 7 ke 8.

**Yang perlu dicek**
- [ ] Kekuatan bantuan terasa pas dengan mouse dan sentuhan, tidak terlalu mudah
- [ ] FPS minigun di HP

### Auto aim dan tombol tembak ON/OFF (25 Des 2026)

> Catatan lama. Auto aim dihapus; lihat bagian First person dan prajurit TNI.
![[34_auto_tembak_pc.png]]
![[35_auto_tembak_sentuh.png]]

**Permintaan:** pemain hanya menggerakkan joystick dan menekan tombol tembak yang bisa ON dan OFF. Bidikan otomatis dan pintar supaya tidak merugikan pemain.

**Tombol tembak**
- Satu ketukan menyalakan, satu ketukan mematikan. Tombol kuning = ON, merah = OFF. Di PC tandanya ada di atas panel HP
- Tiap pertandingan mulai dari OFF dan petunjuk muncul saat persiapan. Setelah itu statusnya bertahan di wave berikutnya, saat membuka panel, dan setelah hidup lagi
- Tombol BIDIK disembunyikan selama auto aim menyala

**Cara memilih sasaran** (`scripts/auto_aim.gd`, dinilai ulang 10 kali per detik)

| Aturan | Tujuan |
|---|---|
| Yang dekat dan cepat didahulukan | Hellhound tidak sempat menyergap |
| Iblis dalam 3,5 m dan yang sedang menyerang dinaikkan | bahaya langsung ditangani dulu |
| Arah yang berisi barisan iblis mendapat nilai tambah | peluru tembus mengenai lebih banyak |
| Sasaran lama mendapat sedikit nilai tambah | bidikan tidak meloncat-loncat |
| Di luar jangkauan senjata atau masih di gerbang dilewati; di balik tembok ditembak dengan jalur memutar | tidak menembak sia-sia |

**Supaya tidak merugikan pemain**
- Tanpa sasaran, tembakan berhenti dulu dan pemain bisa berlari; lanjut sendiri saat ada sasaran
- Menahan LARI atau Shift menghentikan tembakan supaya bisa kabur, lalu menembak lagi setelah dilepas
- Mendorong joystick penuh saat menembak tidak menghentikan tembakan
- Pisau hanya diayunkan bila iblis terjangkau
- Lingkaran merah menandai iblis yang dibidik
- Bidikan manual tetap ada. Auto aim bisa dimatikan di Pengaturan → Kontrol, dan cara lama kembali

**Teknis:** sasaran dipilih di perangkat tiap pemain, dan host tetap yang mengesahkan tembakan. Pesan LAN tidak berubah, jadi `PROTOCOL` tetap 8. Memilih sasaran memakan sekitar 0,05 ms dengan enam iblis.

**Hasil ukur**
- FPS layar penuh, Seimbang, sekitar 50 iblis: pistol 69, minigun 65. Tanpa auto aim pada hari yang sama: 71 dan 68. Minigun kadang tersendat saat ramai (p95 29 ms)
- Percobaan keseimbangan: pemain diam di tempat dengan Duri Karang menghabiskan 38 iblis di wave 5 tanpa kehilangan HP

> [!warning] Permainan jadi jauh lebih mudah
> Sudah ditindaklanjuti di [[#Iblis lebih banyak dan lebih cepat (25 Des 2026)]].

**Muncul sekali lalu hilang saat diulang, penyebab belum pasti**
- Tes Latihan (`LB07`) mencatat 3 tembakan, seharusnya lebih dari 3. Saat diulang 7
- Tes skill mencetak satu galat `PackedVector3Array` bernilai kosong ketika enam tes berjalan bersamaan. Penyebabnya kemudian ditemukan dan diperbaiki, lihat bagian berikutnya

**Yang perlu dicek**
- [ ] Pilihan sasaran terasa masuk akal saat dimainkan
- [ ] Tombol ON/OFF nyaman di HP
- [ ] Tingkat kesulitan setelah auto aim

### Iblis lebih banyak dan lebih cepat (25 Des 2026)
> Kecepatan di bagian ini sudah diganti. Yang berlaku: [[#Iblis lebih pelan dan HP lebih kecil (25 Des 2026)]].

![[36_iblis_ramai.png]]

**Permintaan:** tambah jumlah dan kecepatan iblis karena game masih terlalu gampang setelah auto aim. Angka di bagian ini menggantikan angka di bagian 23 Desember.

| Solo | Sebelum | Sesudah |
|---|---|---|
| Iblis biasa wave 1 / 5 / 10 / 20 / 30 | 12 / 38 / 79 / 186 / 326 | 30 / 98 / 205 / 495 / 885 |
| Hidup bersamaan | 20, naik sampai 56 | 30, naik sampai 64 |
| Keluar sekaligus | 2 sampai 6 | 3 sampai 8 |
| Jeda muncul wave 1 / 10 / 20 | 0,80 / 0,23 / 0,09 dtk | 0,30 / 0,08 / 0,05 dtk |
| Kecepatan | tetap | naik 5,5% per wave sampai batasnya |
| Imp (m/dtk) | 2,4 | 4,6 sampai 7,5 |
| Anjing Neraka | 5,1 | 8,0 sampai 11,5 |
| Ksatria Neraka | 2,1 | 4,0 sampai 6,5 |
| Raja Iblis | 2,7 | 4,2 sampai 6,5 |
| Anjing / Ksatria mulai muncul | wave 5 / 10 | wave 2 / 6 |
| Ancang-ancang serangan Imp | 0,5 dtk tetap | 0,3 dtk, makin singkat sampai 0,15 |
| Koin Imp / Anjing / Ksatria / Raja | 25 / 35 / 50 / 250 | 6 / 8 / 12 / 100 |
| Total koin sampai wave 10 | 13.995 | 9.878 |

Pemain berjalan 4,2 dan berlari 6 m/dtk. Imp bisa ditinggal lari sampai sekitar wave 6, Anjing Neraka tidak bisa.

**Tidak berubah:** HP dan damage iblis, harga senjata, bonus wave.

**Kenapa koin per iblis turun:** tanpa itu, iblis yang lebih banyak justru membuat senjata tahap 4 terbuka terlalu cepat dan game tetap gampang. Akibatnya tabungan untuk senjata Arkana juga terkumpul lebih lambat, sekitar 30% sampai wave 10.

**Cara mengukur:** pemain otomatis dengan auto aim menjalani pertandingan solo dari wave 1 sambil membeli upgrade

| | Hasil |
|---|---|
| Sebelum | 3 percobaan tanpa kehilangan HP sampai wave 14, termasuk yang diam di tempat |
| Sesudah | 4 dari 9 percobaan tumbang di wave 6–8. Lima lainnya mencapai wave 15–16 |
| Titik terberat | wave 8: yang lolos biasanya kehilangan 55–90 HP |
| Titik ringan | wave 10–14, setelah senjata tahap 4 terbuka |
| Tekanan naik lagi | sekitar wave 18–21 |

Enam dari sembilan percobaan dijalankan saat batasnya masih 72 iblis; tiga dengan batas akhir 64 (satu tumbang di wave 6). Pemain otomatis hanya menghindar sederhana, jadi hasil manusia bisa berbeda.

**Performa** (layar penuh, Seimbang, wave 12, auto aim)

| | Pistol | Minigun |
|---|---|---|
| Sebelum, sekitar 50 iblis | 68 FPS, p95 21 ms | 66 FPS, p95 29 ms |
| Dicoba, batas 72 | 61 FPS, p95 33 ms | 57 FPS, p95 36 ms |
| Dipakai, batas 64 | 62–65 FPS, p95 29–30 ms | 59–60 FPS, p95 34–36 ms |

Batas 72 dibatalkan karena lebih tersendat. Ini tetap sedikit lebih berat daripada sebelumnya dan belum diukur di HP.

**Galat `PackedVector3Array` yang dulu acak: ketemu.** Ruang lobby dimuat di thread lain bersamaan dengan penggabungan mesh. Server grafis tiruan pada mode tanpa layar tidak aman untuk itu. Sekarang mode tanpa layar memuat ruang saat dibuka (`scripts/ui/rooms.gd`). Setelah itu tidak muncul lagi di semua tes.

**Yang perlu dicek**
- [ ] Wave 1–3 tidak terlalu berat untuk pemain baru
- [ ] Lonjakan di wave 8 dan bagian ringan di wave 10–14
- [ ] FPS di HP dengan 64 iblis
- [ ] Co-op 8 pemain, wave 30: hampir 4.000 iblis, kemungkinan terlalu panjang

### Pindah ke Godot 4.8 (25 Des 2026)

**Permintaan:** pakai Godot terbaru dan buat game mendukungnya. Sebelumnya 4.7.2.

- Kode, scene, dan shader tidak perlu diubah
- `project.godot` ditandai 4.8, dan Godot menambah tiga setelan bawaan baru di 46 berkas `.import`
- Semua tes di bagian 3 dijalankan ulang di 4.8 dan lulus, kecuali uji tahan, LAN 3 proses, dan build Windows
- Lobby, arena, ketiga skill, toko, pengaturan, dan layar hasil dilihat lewat gambar; tidak ditemukan perbedaan
- Tes yang ditutup saat suara masih diputar mencetak peringatan `resources still in use at exit`. Isinya hanya berkas suara dan musik

| Layar penuh, Seimbang, wave 12 | 4.7.2 | 4.8 |
|---|---|---|
| Pistol | 62–65 FPS, p95 29–30 ms | 62 FPS, p95 29 ms |
| Minigun | 59–60 FPS, p95 34–36 ms | 61 FPS, p95 31 ms |

Angka 4.8 dari satu kali jalan.

- [x] Pasang export template 4.8, lalu buat ulang build Windows

### Gudang senjata baru dan grafik lebih tajam (25 Des 2026)
![[37_gudang_senjata.png]]
![[38_grafik_tajam.png]]

**Permintaan:** cara melihat dan memilih senjata seperti Free Fire, dan grafik yang lebih bagus serta tidak buram. Susunan layarnya mengikuti gaya itu; gambar, ikon, nama, dan model tetap buatan sendiri.

**Halaman Senjata**

| Bagian | Isi |
|---|---|
| Kiri | saldo tabungan dan lima kelas, masing-masing dengan siluet dan nama senjata yang dipakai |
| Tengah | model besar di panggung bercahaya; seret untuk memutar |
| Bawah | pilihan Klasik (biru), Laut (ungu), Arkana (emas) dengan harga atau tanda DIPAKAI |
| Kanan | nama, damage, laju tembak, jangkauan, damage per detik, skill, tombol Pakai atau Beli. Angka hijau atau merah = selisih dengan senjata yang dipakai |

- Panel tim dan tombol Siap disembunyikan di halaman ini; hitung mundur tetap tampil di atas
- Gudang senjata laut yang lama tidak dimuat lagi. Kodenya masih ada di `rooms.gd` dan berkasnya di `assets/rooms/armory.scn`
- Angka senjata, harga, dan aturan main tidak berubah

**Grafik**
- Penyebab buram: arena digambar 720 baris, bisa turun sampai 432, lalu dibesarkan tanpa penghalus tepi
- Preset Seimbang kini 1080 baris dan paling rendah sekitar 940. Lancar 720, Hemat 540
- `shaders/finish.gdshader`: tepi dihaluskan, detail dipertajam, warna dan kontras diperkaya. Dipakai di arena dan lobby
- Kulit iblis lebih gelap dan bertekstur; darah dan air berbentuk bulir, bukan kotak
- Preset baru **Tinggi**: resolusi layar penuh, MSAA 4x, dan pendar. Untuk PC dengan kartu grafis yang lebih kuat

| Layar penuh, wave 12, sekitar 60 iblis, Intel HD 4600 | FPS |
|---|---|
| Sebelum, 720 baris | 62 |
| Seimbang baru, 1080 baris | 46 |
| Seimbang baru setelah turun otomatis ke 940 baris | 50 |
| Lancar, 720 baris dengan penghalus tepi | 56 |
| Hemat, 540 baris | 68 |
| Tinggi, 1080 baris dengan MSAA dan pendar | 26 |

- [ ] Belum dicoba di HP. Seimbang adalah bawaan dan bisa terlalu berat di sana

### Peluru pengejar dan tembakan jauh (25 Des 2026)

> Catatan lama. Peluru kini hanya mengejar iblis di depan pemain sampai 38 m dan tidak memutari bangunan; lihat bagian First person dan prajurit TNI.
![[39_peluru_memutar.png]]
*Satu tembakan dibekukan: peluru membelok di sudut bangunan dan kena iblis di sampingnya.*

**Permintaan:** peluru berbelok mengejar iblis supaya lebih mudah, dan bisa menembak dari jauh walaupun iblisnya tidak terlihat.

| | Sebelum | Sesudah |
|---|---|---|
| Jangkauan auto aim | 22 m dan harus tampak di layar | sejauh senjatanya: 75 m, shotgun 18–20 m |
| Iblis di balik tembok | dilewati | peluru memutar lewat celah, paling banyak 6 belokan |
| Mulai menembak | laras sudah lurus | selisih 34 derajat sudah boleh, peluru berbelok sendiri |
| Bidikan manual | belokan paling jauh 1,7 m, sampai 20 m | sampai sekitar 25 derajat, paling jauh 9 m, sampai 75 m |

- Yang dekat dan yang terlihat langsung tetap didahulukan
- Peluru tidak menembus tembok. Iblis yang belum keluar gerbang tetap kebal
- Peluru yang mengunci iblis tampak menikung; damage tidak berubah
- Skill tetap keluar ke arah iblis yang dibidik

**Teknis:** `scripts/homing.gd` mencari jalur, `scripts/auto_aim.gd` memilih sasaran, host yang memutuskan kena atau tidak. Pesan tembakan memuat sasaran dan jalur, jadi `PROTOCOL` naik dari 8 ke 9: semua pemain LAN harus memakai versi yang sama.

**Hasil ukur**
- 60 pasang titik acak di peta: 60 kena, 29 di antaranya memutar, 0 jalur menembus tembok. Mencari jalur rata-rata 0,25 ms, terlama 1,5 ms
- FPS layar penuh, Seimbang, wave 12, sekitar 60 iblis: pistol 52, minigun 45
- Pemain diam dengan Duri Karang: wave 1 dan 5 selesai tanpa kehilangan HP, wave 10 tetap kalah

**Bug yang ditemukan dan diperbaiki saat pengerjaan**
- Jalur memutar yang lama dipakai lagi setelah iblisnya pindah
- Peluru terkunci tertahan iblis lain yang kebetulan di depan laras

**Yang perlu dicek**
- [ ] Tingkat kesulitan wave 1–9 terasa pas; bila terlalu mudah, naikkan jumlah atau HP iblis
- [ ] Dicoba di HP

### Iblis lebih pelan dan HP lebih kecil (25 Des 2026)
**Permintaan:** kecepatan musuh dipelankan dan HP-nya dikecilkan.

| | HP dasar | Kecepatan wave 1 (m/dtk) | Kecepatan paling tinggi |
|---|---|---|---|
| Imp | 60 → 30 | 4,6 → 3,2 | 7,5 → 5,0 |
| Anjing Neraka | 40 → 24 | 8,0 → 5,4 | 11,5 → 7,5 |
| Ksatria Neraka | 130 → 80 | 4,0 → 2,8 | 6,5 → 4,4 |
| Raja Iblis (wave 10, solo) | 800 → 480 | 4,2 → 3,0 | 6,5 → 4,6 |

- Kecepatan naik 3% per wave, sebelumnya 5,5%
- Pemain berjalan 4,2 dan berlari 6: Imp kalah cepat dari pemain yang berjalan sampai wave 11, dan selalu bisa ditinggal lari
- Jumlah iblis, damage, koin, dan ancang-ancang serangan tidak berubah
- Diatur di `ENEMIES` dan `enemy_speed` di `scripts/config.gd`

**Hasil ukur** (satu percobaan tiap wave; pemain diam, Duri Karang, auto aim): wave 1, 5, dan 10 tanpa kehilangan HP; wave 15 lolos dengan sisa 20 HP; wave 20 dan 25 kalah. Sebelumnya sudah kalah di wave 10.

### Semua model senjata dibuat ulang di Blender (25 Des 2026)

Atas permintaan, 15 senjata dibuat ulang dari nol lewat skrip Blender 4.5 LTS.

- [x] **Klasik lebih realistis**: slide berventilasi, rel bergerigi, pelindung laras berlubang, tulisan timbul, gagang bertekstur, sabuk peluru, tepi logam yang aus.
- [x] **Laut dan Arkana lebih fantasi**: naga dan leviathan bersisik dengan mulut menganga, kraken dengan tentakel berpengisap, sayap, tengkorak, kristal, dan aksara menyala.
- [x] **Dua versi per senjata**: rinci untuk lobby (12–35 ribu segitiga) dan ringan untuk arena (750–1.800 segitiga). Satu senjata tetap satu bahan.
- [x] Bayangan celah dipanggang ke warna titik. Bahan lobby mendapat pantulan lampu studio.
- [x] Pola kotak-kotak pada logam dan mutiara hilang: `assets/tex/detail.png` tidak lagi memakai kompresi blok.
- [x] Titik genggam dan tinggi laras tetap, jadi pose tangan dan arah tembak tidak berubah. Damage dan laju tembak juga tidak berubah.

Berkas model di `assets/weapons` berukuran 6,5 MB. Perakit lama (`classic_weapons.gd`, `arcane_weapons.gd`, dan isi senjata di `sea_weapons.gd`) dihapus.

| Ukuran, layar penuh, sekitar 60 iblis | Sebelum | Sesudah |
|---|---|---|
| FPS dengan pistol | 52 | 49 dan 50 |
| FPS dengan minigun | 46 | 47 dan 47 |
| FPS halaman Senjata | tidak diukur | 68–70 |

Cara membuat ulang model (Blender 4.5, lalu Godot):

```
blender -b --factory-startup -P tools/blender/build_weapons.py -- <folder keluaran> [id ...]
godot --headless --path . -s tools/import_weapons.gd -- <folder keluaran>
```

Batasan: belum dicoba di HP. Bentuk Laut dan Arkana di bagian ini sudah diganti oleh bagian berikutnya.

Gambar: `docs/screenshots/40_model_senjata_blender.png`, `41_gudang_model_baru.png`.

### Desain baru 10 senjata fantasi (25 Des 2026)

Atas permintaan, semua senjata Laut dan Arkana didesain ulang dari nol dan tidak mengikuti bentuk lama. Nama, skill, damage, dan laju tembak tetap.

| Senjata | Desain baru |
|---|---|
| Duri Karang | kuda laut naga: moncong jadi laras, ekor jadi gagang |
| Kerang Badai | kelomang raksasa dengan capit yang menggigit bola badai |
| Tombak Leviathan | dua ular laut melilit satu tombak |
| Pusaran Kraken | tentakel jadi laras, pusaran air di tengah, mata raksasa, jangkar |
| Belati Hiu | tulang punggung dan gigi hiu |
| Tongkat Petir | inti badai melayang dalam cincin pecah, bilah berbentuk kilat, gagang terputus-putus |
| Naga Api | hydra magma berkepala tiga |
| Busur Silang Es | tengkorak rusa iblis, tanduk esnya jadi busur |
| Meriam Arwah | orgel katedral gotik dengan arwah, menara, dan lonceng retak |
| Pedang Bulan | bilah gerhana pecah yang melayang, dengan bulan berkawah |

- [x] Versi lobby maksimal 42 ribu segitiga, versi arena maksimal 1.600.
- [x] Siluet di HUD, tombol sentuh, dan daftar senjata kini dibuat dari model 3D, termasuk senjata jarak dekat.
- [x] Model yang tinggi otomatis dikecilkan di halaman Senjata supaya tidak terpotong.

| Ukuran, layar penuh, sekitar 60 iblis | Model sebelumnya | Desain baru |
|---|---|---|
| FPS dengan pistol | 49 dan 50 | 49 dan 54 |
| FPS dengan minigun | 47 dan 47 | 46 dan 52 |
| FPS halaman Senjata | 68–70 | 60–68 |

Setelah membuat ulang model, buat ulang siluetnya: `python tools/make_silhouettes.py <folder keluaran>`.

Berkas model kini 8,6 MB. Sudah tampil benar di HP.

Gambar: `docs/screenshots/40_model_senjata_blender.png`, `41_gudang_model_baru.png`.

### Optimasi dan APK untuk HP (25 Des 2026)

Atas permintaan, game dioptimasi untuk HP lalu dipasang di Galaxy A53 5G (Android 16, Mali-G68). Ini pertama kalinya game diukur di HP.

| Penyebab lag | Perbaikan |
|---|---|
| Preset Hemat dan Seimbang dikunci 30 FPS di HP | semua preset sampai 60 FPS |
| Tombol sentuh digambar ulang dari nol tiap frame | hanya digambar ulang bila isinya berubah; kenop stik tinggal digeser |
| Gerak iblis ikut mencari lantai | mode gerak melayang, karena lantainya datar |
| Bayangan lobby menggambar ruang dua kali | di HP hanya untuk preset Tinggi |

| Ukuran di HP, preset Seimbang | Sebelum | Sesudah |
|---|---|---|
| 64 iblis, tanpa batas FPS, 1080 garis | 45 (build debug) | 87 (build rilis) |
| Arena kosong, keduanya build rilis | 44 (940 garis) | 91 (1080 garis) |
| Menembak sekitar 70 detik, batas 60 FPS | - | 57–60 |
| Halaman lobby, tanpa batas FPS | - | 73–98 |

- Tinggi gambar 3D di HP: Hemat 540, Lancar 720, Seimbang 900, Tinggi 1080. Resolusi turun sendiri bila HP kewalahan.
- Strip abu-abu di samping lubang kamera hilang, dan gambar senjata di kartu tidak terpotong lagi.
- Tes baru memastikan tombol sentuh yang diam tidak digambar ulang.

Masih kurang:
- [ ] Waktu buka lama: 9 detik setelah dibuka masih di logo Godot. Penyebabnya belum dicari
- [ ] Belum dimainkan dengan jari sungguhan, dan LAN antar-HP belum dicoba
- [ ] Baru diukur di satu HP. Suhu baterai naik dari 36 ke 40 °C selama rangkaian pengukuran
- [ ] APK memakai kunci debug: cukup untuk dipasang langsung, tidak untuk Play Store

APK: `../build/android/EVERHOSTILE.apk` (78 MB). Gambar: `docs/screenshots/42_senjata_di_hp.png`.

### Godot 4.8, Blender CLI, dan build Windows di PC uji (25 Des 2026)

**Permintaan:** pull versi terbaru, pakai Blender lewat baris perintah di PC ini, dan buat ulang build Windows.

**PC uji:** Intel i5-4460 (4 inti), RAM 16 GB, Intel HD Graphics 4600, Windows 11.

| Program | Letak | Keterangan |
|---|---|---|
| Godot 4.8 | `C:\MAGANG SMKN 10\Godot_v4.8-stable_win64.exe\` | portable, dari GitHub resmi Godot |
| Export template 4.8 | `%APPDATA%\Godot\export_templates\4.8.stable\` | 2 GB, semua platform |
| Blender 4.5.18 LTS | `C:\MAGANG SMKN 10\blender-4.5.18-windows-x64\` | portable, dari blender.org |

Checksum ketiganya cocok dengan yang diumumkan pembuatnya. Godot 4.7.2 tidak dihapus.

**Blender CLI di Intel HD 4600**

| Pemakaian | Hasil |
|---|---|
| Membuat 15 senjata lewat `tools/blender/build_weapons.py` | berhasil, sekitar 4 menit (bersamaan dengan pekerjaan lain) |
| Hasilnya diubah lagi ke mesh Godot | 30 berkas, sama persis dengan `assets/weapons` di repositori |
| Render Cycles dengan CPU (640 × 360, 32 sampel) | berhasil, 3,2 detik |
| Render EEVEE | crash: `Out of resource error`, lalu `EXCEPTION_ACCESS_VIOLATION` |
| Render Workbench | crash dengan pesan yang sama |
| Jendela Blender biasa | belum dicoba, kemungkinan ikut crash |

Jadi di PC ini Blender dipakai dengan `-b`, dan render hanya dengan Cycles CPU.

**Build Windows:** dibuat ulang dengan Godot 4.8 dari commit `cbfa890`. Terbuka normal dan merespons, tetapi belum dimainkan.

**FPS** (layar penuh, Seimbang, wave 12, sekitar 60 iblis): pistol 51, minigun 51, p95 sekitar 24 ms. Sejalan dengan ukuran setelah desain senjata baru.

> [!warning] Jangan buka proyek ini dengan Godot 4.7.2
> Editor 4.7.2 yang masih terbuka menghapus setelan khusus 4.8 dari 46 berkas `.import`. Berkasnya sudah dikembalikan dan diimpor ulang dengan 4.8.

- [ ] Coba jendela Blender biasa di PC ini
- [ ] Mainkan build Windows yang baru

### Senjata fantasy bergerak (25 Des 2026)

Permintaan: semua senjata fantasy dianimasikan supaya tidak kaku. Kesepuluh senjata Laut dan Arkana kini bergerak di lobby dan di arena. Senjata Klasik tetap diam.

| Senjata | Gerak |
|---|---|
| Duri Karang | sirip punggung berombak, sirip pipi mengepak, kumis melambai, gulungan ekor mengencang |
| Kerang Badai | capit menggigit, tangkai mata, antena, anemon, dan kaki bergoyang, cincin bola badai berputar |
| Tombak Leviathan | badan dua ular bergelombang, rahang dan kerah sirip membuka, ekor mengibas |
| Pusaran Kraken | tentakel menggeliat, pusaran air dan roda kemudi berputar, mantel bernapas, jangkar berayun |
| Belati Hiu | bilah meliuk seperti ikan berenang, rahang pelindung dan ekor bergerak |
| Tongkat Petir | inti dan cincin berputar, bilah membuka menutup, kilat bergetar |
| Naga Api | dua kepala samping mengayun, tiga rahang membuka, sayap mengepak, api menjilat, ekor mengibas |
| Busur Silang Es | tanduk melentur bersama tali busur, rahang bergerak, kepingan salju berputar, kristal mengambang |
| Meriam Arwah | arwah mengitari laras, pipa orgel naik turun, gelang batu berputar, lonceng berayun |
| Pedang Bulan | enam potong bilah melayang sendiri-sendiri, bulan, cincin, dan korona berputar |

![[43_senjata_bergerak.png]]

Kiri: diam. Kanan: saat menembak.

#### Cara kerjanya
1. Di skrip Blender, bagian model diberi tanda gerak (`tools/blender/alive.py`): goyangan, engsel, atau putaran.
2. Tiap titik model menyimpan arah goyang, titik engsel, dan sumbu putarnya sendiri (CUSTOM0–2, 20 byte per titik).
3. `shaders/relic_motion.gdshaderinc` menggerakkannya di kartu grafis. Satu senjata tetap satu mesh, satu bahan, satu perintah gambar.
4. Saat menembak, `player.gd` mengirim besar hentakan: rahang dan capit membuka lebih lebar, putaran makin cepat. Di lobby, reaksi yang sama muncul saat senjata diganti dan di halaman Latihan.
5. Setelan "Kurangi kilatan dan animasi" membuat semuanya diam.

Pose tangan, arah tembak, damage, dan laju tembak tidak berubah. Data LAN juga tidak berubah, jadi `PROTOCOL` tetap 9.

#### Masalah yang ditemukan dan diperbaiki
- Rahang bawah naga, ular, dan rusa menutup saat menembak; arah engselnya dibalik.
- Gulungan ekor Duri Karang sobek saat bergerak karena titiknya mengikuti ruas yang salah; diganti satu engsel.
- Kilat di gagang Tongkat Petir bergetar terlalu lebar; dikecilkan.

#### Hasil ukur di PC uji (Intel HD 4600)
| Keadaan | Sebelum | Sesudah |
|---|---|---|
| Arena wave 12, layar penuh, Seimbang, sekitar 60 iblis: pistol | 48–49 FPS | 51 FPS |
| Sama, minigun | 47–48 FPS | 51–52 FPS |
| Lobby 1280 × 720, Naga Api | 66 FPS | 67 FPS |
| Lobby 1280 × 720, Pusaran Kraken | 75 FPS | 68 FPS |

Angka arena diukur bergantian, dua kali tiap versi; selisih kecilnya wajar naik turun, jadi artinya tidak bertambah berat. Angka lobby hanya diukur sekali. FPS di HP belum diukur.

Bila mengubah gerak: ubah tanda di `sea.py`, `arcane.py`, atau `beasts.py`, lalu buat ulang dan impor senjatanya seperti di bagian model Blender.

### First person dan prajurit TNI (25 Des 2026)

![[44_prajurit_tni_lobby.png]]
![[45_prajurit_tni.png]]
![[46_first_person.png]]

**Permintaan:** kamera first person dengan senjata dan tangan yang jelas, tanpa auto aim, tembakan ditahan, peluru mengejar sendiri tetapi tidak menyebar, serta karakter baru berkostum TNI dengan animasi yang halus.

**Kamera**
- V atau tombol KAMERA berpindah antara kamera atas dan first person dalam 0,3 detik. Pilihannya tersimpan
- Kursor mouse dikunci hanya saat bermain di first person; panel, jeda, dan pindah jendela melepasnya
- Penonton dan pemain yang gugur selalu memakai kamera atas
- Langit malam dengan bulan, bintang, dan awan hanya digambar saat first person

**Tembakan**

| | Sebelum | Sekarang |
|---|---|---|
| Menembak | tombol ON/OFF | ditahan |
| Arah pemain | diputar otomatis ke iblis | hanya digerakkan pemain |
| Yang dikejar peluru | iblis mana pun sejauh senjatanya, sampai 75 m, juga lewat jalan memutar | iblis yang terlihat di depan (sekitar 63° tiap sisi; di first person harus tampak di layar), paling jauh 38 m |
| Sebaran minigun | 3,5° | 1,2° |

- Iblis di belakang, di balik bangunan, dan di dalam gerbang tidak dikejar
- Menahan tembak didahulukan dari lari
- Host yang memutuskan kena atau tidak. `PROTOCOL` naik dari 9 ke 10, jadi semua pemain LAN harus memakai versi yang sama

**Prajurit**
- Loreng digital hijau sage, baret hijau berlambang, headset, rompi bertulisan TNI AD, kantong magasin, radio, ransel, pelindung lutut dan siku, sarung tangan, sepatu lars, bendera merah putih di lengan kanan
- Acuannya foto prajurit dan berita seragam baru TNI Oktober 2025. Pola loreng dan lambang buatan sendiri yang mirip, bukan salinan resmi; aturan resmi letak atribut tidak ditemukan
- Tiga ukuran: rinci untuk lobby (59.615 segitiga), ringan untuk arena (6.237), dan lengan saja untuk first person (12.804, atau 2.904 di preset Hemat)
- Rangka 51 tulang. Langkah mengikuti jarak tempuh dan 8 arah; ada lari, berputar di tempat, bernapas, hentakan senjata, dan pose tumbang. Tangan selalu dihitung ke pegangan senjata

**Masalah yang ditemukan dan diperbaiki**
- Rangka bawaan Godot memakan 2,6 ms per frame di Intel HD 4600. Tulang kini dihitung di shader sendiri (`shaders/soldier.gdshaderinc`) dan biayanya hampir hilang
- Percikan iblis yang mati tepat di depan mata menutupi layar: partikel dekat kamera kini memudar
- Iblis yang kena tembak dari dekat menjadi putih seluruhnya: kilatannya dilemahkan pada jarak dekat
- Rumput lebih dari 30 m tidak digambar di first person

**Hasil ukur** (PC uji, layar penuh, Seimbang, wave 12, sekitar 60 iblis, Duri Karang)

| Kamera | FPS |
|---|---|
| Atas | 51 (versi sebelumnya 53, diukur bergantian) |
| First person | 44 |

**Belum diuji**
- [ ] Dimainkan manusia, baik di PC maupun HP
- [x] FPS first person di HP: 61–65 saat menembak, Seimbang (26 Des)
- [ ] Tingkat kesulitan tanpa auto aim

Dari jarak sangat dekat, model iblis masih tampak kasar.

### Peluru dan skill dari Blender (25 Des 2026)

Permintaan: tembakan tidak menutupi pandangan, dan peluru serta skill dibuat ulang di Blender supaya jelas, detail, dan bertema fantasy.

![[48_peluru_first_person.png]]

#### Pandangan di first person

- Senjata dan tangan dikecilkan menjadi 68% dan mengerut ke sudut kanan bawah (`SIZE` dan `CORNER` di `scripts/viewmodel.gd`). Saat membidik, senjata tetap di garis bidik.
- Tembakan sendiri tidak mengeluarkan asap, dan semburan larasnya kecil.
- Percikan, asap, dan cahaya memudar mulai 3,6 m dan hilang di 1,3 m dari mata.
- Lebar ledakan dibatasi menurut jarak ke kamera, jadi ledakan di depan mata tidak memenuhi layar.

#### Model peluru

| Tahap | Laut | Klasik | Arkana |
|---|---|---|---|
| Pistol | tombak karang berkait | peluru tembaga berekor api | kristal petir bercincin emas |
| Shotgun | keong berduri | empat butir logam membara | kepala naga api |
| Rifle | trisula dengan dua ular laut | peluru lancip berujung hijau | panah es |
| Minigun | cumi berlengan delapan | peluru besar berujung merah | tengkorak arwah |

Tiap unsur (air, logam, petir, api, es, arwah) juga punya satu model ledakan untuk semburan laras, peluru yang kena, dan ledakan skill. Senjata tangan memakai efek sabetan lama.

#### Skill

![[47_skill_atas.png]]

- **Hujan Roket**: roket bersirip dan peluncur enam tabung baru, ledakan api dan logam.
- **Amukan Kraken**: tentakel berpengisap baru, ditambah mulut Kraken bergigi tiga lingkar di tengah pusaran.
- **Panen Arwah**: tengkorak bertanduk dengan tangan dan ekor arwah. Arwah naik lebih tinggi sebelum memburu supaya tidak menutup bidikan.

![[49_skill_first_person.png]]

#### Cara kerjanya

- Model dibuat `tools/blender/vfx.py`, diubah ke mesh Godot oleh `tools/import_weapons.gd` dengan tujuan `vfx`, hasilnya di `assets/vfx`. Perintahnya ada di README.
- Tiap peluru hanya satu instance. `shaders/vfx_bolt.gdshader` menggerakkan dan menekuk modelnya mengikuti jalur, dan mengecilkannya di dekat mata.
- Peluru di layar terbang 75 m/detik (dulu 120) supaya modelnya terbaca. Damage tetap langsung; hanya efek kena tembok yang menunggu pelurunya sampai.

#### Masalah yang ditemukan dan diperbaiki

- Peluru yang sudah sampai masih ikut digambar saat menembak terus, dan modelnya terlalu padat. Minigun Arkana turun ke 38–41 FPS. Tempat kosong kini dipakai ulang dan model dirampingkan menjadi 330–1.150 segitiga.

#### Hasil ukur di PC uji (layar penuh, Seimbang, wave 12, bergantian dengan versi lama)

| Kamera | Versi lama | Sekarang |
|---|---|---|
| Atas | 47–51 FPS | 46–51 FPS |
| First person | 42–44 FPS | 43–44 FPS |

Belum dimainkan manusia dan belum dicoba di HP. Iblis yang menempel ke pemain masih bisa menutupi layar di first person.

### Tampilan kartun dan zombie (26 Des 2026)

Permintaan: seluruh tampilan game dibuat kartun yang detail dan berwarna, tidak realistis lagi, dan iblis diganti menjadi zombie.

![[50_toon_lobby.png]]

#### Yang berubah

| Bagian | Sekarang |
|---|---|
| Cahaya | tiga tingkat terang yang tegas, garis tinta di tepi benda, tanpa relief dan tanpa kurva film |
| Peta | batu ungu, rumput hijau kebiruan, tanah warna plum, jalan ungu dan persik, langit ungu ke merah muda, labu, pohon berdaun |
| Zombie | Zombie Warga, Pelari, Ksatria, dan Raja; berjalan sempoyongan dengan tangan ke depan |
| Efek | tembakan yang kena dan kematian zombie memakai lendir hijau dan kepulan ungu |
| Suara | erangan manusia yang diperlambat untuk warga dan pelari, dari rekaman CC0 yang sudah ada |
| Prajurit TNI | loreng lebih cerah dan lebih besar, kepala 1,24 kali di lobby dan kamera atas |
| Senjata | bahan kartun untuk ketiga keluarga, bergaris tinta |
| Lobby | keempat ruang diwarnai ulang; halaman Senjata berlatar sinar komik |
| UI | panel ungu, tombol utama kuning, tombol bahaya merah muda, sudut membulat (warnanya sudah diganti, lihat [[#Warna UI baru (26 Des 2026)]]) |
| Teks | semua teks Indonesia dan Inggris memakai zombie |

Aturan main, angka senjata, HP, jumlah musuh, dan `PROTOCOL` (10) tidak berubah.

![[51_toon_senjata.png]]
![[52_toon_latihan.png]]
![[53_toon_rekor.png]]
![[55_toon_atas.png]]
![[56_toon_first_person.png]]
![[57_toon_sentuh.png]]
![[58_toon_hasil.png]]

#### Cara kerjanya

- Tekstur dibuat `tools/make_textures.py`, panel UI `tools/make_ui.py`, loreng `tools/make_camo.py`, suara zombie `tools/make_sounds.py`.
- Garis tinta adalah selubung tipis di belakang benda (`shaders/ink`, `relic_ink`, `soldier_ink`). Pada zombie, selubungnya sudah menyatu di model. Di first person, garis senjata dan tangan dihitung di shadernya.
- Setelah bentuk ruang lobby diubah, jalankan `tools/bake_rooms.gd`; setelah tata letak arena diubah, `tools/bake_arena.gd`.

#### Masalah yang ditemukan dan diperbaiki

- Versi pertama turun ke 35–37 FPS (atas) dan 27–31 FPS (first person) karena jumlah segitiga naik lebih dari tiga kali. Model dirampingkan, zombie jauh memakai model ringkas, dan selubung tinta di first person dihapus.
- Lobby masih menghitung lampu dan bayangan yang tidak terpakai lagi. Setelah dihapus, Beranda lebih cepat dari versi lama.
- Garis tinta zombie jauh menembus ke depan badan. Sekarang garis dan badan memakai bentuk yang sama.

#### Hasil ukur di PC uji (layar penuh, Seimbang, bergantian dengan versi lama)

| Tampilan | Versi lama | Sekarang |
|---|---|---|
| Beranda lobby | 40 FPS | 46–48 FPS |
| Kamera atas, wave 12 | 46–50 FPS | 45–46 FPS |
| First person, wave 12 | 38–41 FPS | 34–36 FPS |

First person sedikit lebih berat dari sebelumnya. Belum dimainkan manusia, belum dicoba di HP, dan suara zombie belum didengar manusia. Zombie yang menempel ke pemain masih bisa menutupi layar di first person.

### Senjata Undead, token, dan hiasan lobby (26 Des 2026)

Permintaan: hapus senjata jarak dekat, ganti semua senjata Arkana dengan keluarga bertema undead (tahap 1–4) lengkap dengan suara dan skill tahap 4, beli senjatanya dengan token undead yang jatuh dari zombie, dan hias halaman lobby supaya tidak polos.

![[59_undead_beranda.png]]
![[65_undead_senjata_semua.png]]

#### Senjata Undead

| Tahap | Senjata | Wujud | Damage | Jeda tembak | Jangkauan | Harga lobby |
|---:|---|---|---|---|---|---:|
| 1 | Jari Lich | telunjuk tulang dengan mata hidup | 42 | 0,115 dtk | 75 m | 200 token |
| 2 | Rahang Kubur | rahang monster, badan rusuk, popor peti mati | 9 × 18 | 0,33 dtk | 20 m | 450 token |
| 3 | Gagak Penuai | tengkorak gagak dengan dua sabit | 34 | 0,065 dtk | 75 m | 800 token |
| 4 | Raja Kubur | enam laras tulang, tengkorak bermahkota, jubah | 40 | 0,045 dtk | 75 m | 1.500 token |

- Upgrade di dalam pertandingan tetap memakai koin dengan harga yang sama seperti keluarga lain: 400, 1200, 3000.
- Tiap senjata punya model Blender, gerak, peluru, efek kena, dan suara sendiri: derak tulang, rahang mengatup, kepak dan kaok gagak, api kubur, dan geraman.
- Suara dicampur dari rekaman CC0 yang sudah ada. Tidak ada berkas baru yang diunduh. Sumbernya dicatat di `docs/assets.md`.

#### Skill Raja Kubur: Kebangkitan Raja Kubur

Keluar otomatis tiap 16 kill, ke arah tembakan: tanah merekah, 8 tangan tulang mencengkeram zombie (24 damage tiap denyut cengkeraman), lalu Raja Kubur bangkit dan menebas dua kali dengan sabit (110 damage tiap tebasan, radius 4,6 m).

![[63_undead_skill_atas.png]]
![[64_undead_skill_first_person.png]]

#### Token undead

| Zombie | Peluang | Jumlah |
|---|---:|---:|
| Warga | 15% | 1 |
| Pelari | 18% | 1 |
| Ksatria | 30% | 1 |
| Raja Zombie | pasti | 15 |

Token langsung masuk tabungan, dan jumlahnya tampil di HUD serta layar hasil. Hitungan rancangan untuk solo, bukan hasil bermain:

| Bertahan sampai | Rata-rata token |
|---|---:|
| Wave 8 | ±117 |
| Wave 10 | ±200 |
| Wave 20 | ±900 |

Senjata pertama terbeli setelah sekitar 2 permainan sampai wave 8; keempatnya (2.950 token) butuh sekitar 25 permainan sejenis.

**Profil lama dipindahkan otomatis:** 30 koin tabungan menjadi 1 token, senjata Arkana yang sudah dibeli menjadi Undead di tahap yang sama, dan Pedang Bulan diganti 130 token.

#### Senjata jarak dekat dihapus

Pisau Tempur, Belati Hiu, dan Pedang Bulan hilang beserta tombol 5, tombol sentuh, model, suara, dan aturannya. `PROTOCOL` naik ke 11, jadi semua pemain LAN harus memakai build yang sama.

#### Halaman lobby

| Halaman | Ruang 3D | Isi baru di layar |
|---|---|---|
| Beranda | gerbang batu bertengkorak raja, makam terbuka, kuali hijau, peti harta, panji, kristal | jumlah token, target senjata berikutnya, senjata bawaan |
| Senjata | kripta baru dengan gerbang tulang dan panji tengkorak | harga token, kemajuan tabungan, angka tahap, ikon statistik |
| Latihan | umbul-umbul, kurungan gantung, sasaran besar, meja mesiu | jumlah tembakan untuk mengalahkan tiap jenis zombie |
| Rekor | lilin melayang, pajangan kepala zombie, tiang kristal | lencana wave 5, 10, 15, 20, 30 dan target berikutnya |

Panel utama berbingkai ukiran dengan permata dan lambang, dan tab halaman berikon.

![[60_undead_senjata.png]]
![[61_undead_latihan.png]]
![[62_undead_rekor.png]]

#### Masalah yang ditemukan dan diperbaiki

- Ukiran panel yang digambar garis demi garis menaikkan beban lobby ke 518–582 draw call. Setelah disimpan sebagai tekstur, turun ke 237–294.
- Rak senjata di Beranda menutupi rekan LAN dan judul saat teks 125%. Sekarang rak disembunyikan bila tim lebih dari satu orang atau layarnya pendek.

#### Hasil ukur di PC uji (layar penuh, Seimbang)

| Tampilan | Sebelumnya | Sekarang |
|---|---|---|
| Kamera atas, wave 12 | 45–46 FPS | 44–45 FPS |
| First person, wave 12 | 34–36 FPS | 33–35 FPS |
| Saat skill Raja Kubur keluar | - | 43–45 FPS |
| Beranda | 46–48 FPS | 43–44 FPS |
| Senjata | sekitar 60 FPS | 52 FPS |
| Latihan | belum diukur | 45 FPS |
| Rekor | sekitar 58 FPS | 60 FPS |

Belum dimainkan manusia, belum dicoba di HP, dan suara barunya belum didengar manusia.

### Warna UI baru (26 Des 2026)

Permintaan: warna ungu polos di seluruh UI diganti karena terlihat seperti buatan AI, dengan yang cocok dan profesional.

![[66_ui_beranda.png]]
![[67_ui_senjata.png]]

| Bagian | Sebelumnya | Sekarang |
|---|---|---|
| Panel besar | ungu bergradasi | papan peti mati gelap, bingkai besi |
| Panel kecil dan HUD | ungu bening | batu hitam kecokelatan |
| Tombol dan kartu | ungu mengilap | batu abu tua |
| Yang dipilih | merah muda | perunggu bertepi emas |
| Tombol utama | kuning mainan | kuningan |
| Batal siap, TEMBAK di layar sentuh | merah muda | merah tua |
| Teks | putih dan ungu muda | putih gading dan warna tulang |
| Warna keluarga | biru, ungu, hijau | Klasik perak, Laut hijau toska, Undead hijau racun |
| Bentuk | sudut membulat, gradasi, kilap | sudut dipotong, warna rata, serat bahan |

- Berlaku di lobby, LAN, HUD, toko, pengaturan, hasil, latihan, dan tombol sentuh. Dunia 3D tidak diubah.
- Tekstur dibuat `tools/make_ui.py`. Bagian tengahnya berulang tanpa sambungan, jadi serat kayu dan batu tidak melar di panel lebar. Warna teks dan aksen ada di `scripts/ui/ui_kit.gd`.
- Batal siap kini punya tekstur sendiri (`btn_danger`), terpisah dari warna pilihan.
- Bercak batu pada percobaan pertama terlalu ramai, lalu dihaluskan.

![[68_ui_latihan.png]]
![[69_ui_rekor.png]]
![[70_ui_arena.png]]
![[71_ui_sentuh.png]]
![[72_ui_pengaturan.png]]

**Uji:** tes aturan 188, lobby 186, bahasa sekitar 4.100, kamera 68, skill 148, dan alur penuh 55, semuanya 0 gagal. Tes LAN tidak diulang karena aturan main tidak berubah.

**FPS di PC uji** (layar penuh, Seimbang, diukur bergantian dengan versi lama):

| Tampilan | Versi lama | Sekarang |
|---|---|---|
| Beranda | 43–44 | 42–43 |
| Rekor | 60 | 59–60 |
| Kamera atas, wave 12 | 44 | 44 |

Belum dicoba di HP.

### HUD dirapikan (26 Des 2026)

Permintaan: UI saat bermain berantakan dan mengganggu pandangan.

| Bagian | Sebelumnya | Sekarang |
|---|---|---|
| Tengah atas | panel wave, tulisan skip wave, pesan, dan tombol bertumpuk | satu panel tipis |
| Skip wave | tombol besar di tengah | tombol kecil di bawah koin |
| Kanan atas | kotak tiga baris | satu baris |
| Kanan bawah | tiga kotak terpisah | satu kartu |
| Tengah bawah | tombol upgrade atau "senjata maksimal" selalu tampil | tombol hanya saat koin cukup |
| Kiri bawah | HP besar, petunjuk tombol terus tampil | HP kecil, petunjuk hanya saat bersiap |
| Tepi merah saat HP rendah | melebar ke tengah | tipis di pinggir |

- Pesan "Wave dimulai" dan "Wave datang" dihapus karena nomornya sudah tampil. Suaranya tetap ada. Pesan lain lebih kecil dan lebih cepat hilang.
- Di layar sentuh waktu bermain tidak ditampilkan. Kotak koin turun sendiri bila bertabrakan dengan tombol MENU, misalnya saat skala UI 140%.
- Kodenya di `scripts/ui/combat_panel.gd`, `hud.gd`, dan `reticle.gd`.

![[74_hud_upgrade.png]]
![[75_hud_sentuh.png]]

**Uji:** aturan 188, lobby 186, bahasa sekitar 4.100, kamera 68, skill 148, alur penuh 55, dan LAN dua proses, semuanya 0 gagal. Satu pemeriksaan LAN disesuaikan karena menunggu pesan wave yang sudah dihapus. FPS tempur tetap sekitar 44 di PC uji. Belum dicoba di HP.

### Halaman lobby dirapikan dan senjata laut baru (26 Des 2026)

Permintaan: semua halaman dibuat rapi, tidak sempit, dan tidak menutupi layar; senjata bisa diputar 360 derajat; keempat senjata laut dibuat ulang dengan gaya kartun yang sama.

![[76_halaman_rapi.png]]

#### Halaman

| Halaman | Yang berubah |
|---|---|
| Beranda | tabungan token jadi kotak kecil di kiri atas; nama peta dan empat senjata bawaan di kiri bawah; panel "Main Sendiri" dihapus |
| Senjata | daftar tahap ramping di kiri, statistik setinggi isinya di kanan, pilihan keluarga kecil di tengah bawah |
| Latihan | pilihan senjata satu baris di atas, statistik di kiri, tombol tembak dan jarak satu baris di bawah |
| Rekor | judul dan lencana lebih kecil, kartu rekor tepat di bawah pialanya |
| LAN | panel tim setinggi jumlah pemain; "Host" dan "Kamu" pindah ke bawah nama supaya nama tidak terdesak |
| Pengaturan, LAN, toko, hasil | jarak, judul, dan kotak dirapikan |

Bingkai ukiran diganti dua siku tipis di sudut.

#### Putar senjata 360°
- Geser ke samping: berputar tanpa batas. Geser ke atas atau bawah: menengok sampai sekitar 75 derajat.
- Setelah dilepas, senjata masih berputar sebentar. Ketuk dua kali untuk kembali ke sisi depan.
- Senjata berputar di titik tengahnya dan ukurannya dibatasi, jadi tidak masuk ke bawah panel.

![[78_putar_360.png]]

#### Senjata laut baru

Nama, damage, harga, dan skill tidak berubah. Ini menggantikan bentuk laut di [[#Desain baru 10 senjata fantasi (25 Des 2026)]].

| Senjata | Model | Yang bergerak |
|---|---|---|
| Duri Karang | ikan pemancing palung bertaring jarum, lampu umpan, sirip ikan singa, laras karang berpilin | rahang, lampu umpan, sirip, bunga karang di moncong, gelembung |
| Kerang Badai | cangkang nautilus belang bermata dan bertentakel, dua laras tanduk narwhal, kerang raksasa berisi mutiara badai, popor ekor lobster | kerang moncong, mutiara dan cincinnya, petir, tentakel, ekor |
| Tombak Leviathan | naga laut bersisik melilit trisula emas; ekornya jadi popor | badan bergelombang, kepala, kerah sirip, sungut, ekor |
| Pusaran Kraken | kraken bermahkota memeluk enam meriam kapal karam; roda kemudi, pusaran air, dan peti harta sebagai kotak peluru | meriam dan roda berputar, pusaran, tentakel, mantel bernapas, peti berayun |

![[77_senjata_laut_baru.png]]

| Senjata | Segitiga di lobby dan first person | Segitiga di arena |
|---|---|---|
| Duri Karang | 41.354 | 1.566 |
| Kerang Badai | 41.474 | 1.568 |
| Tombak Leviathan | 41.574 | 1.562 |
| Pusaran Kraken | 41.359 | 1.600 |

Modelnya dibuat oleh `tools/blender/sea.py`. Di `kit.py`, `core()` menandai bagian kecil yang tidak boleh hilang dari versi arena, misalnya lampu umpan dan ekor lobster.

#### Masalah yang ditemukan dan diperbaiki
- Senjata sebelumnya tidak bisa diputar karena lapisan halaman menelan geserannya.
- Saat tata letak baru dicoba dengan 8 pemain LAN, panel tim mendorong tombol Siap keluar layar. Tinggi daftar kini dibatasi ruang yang tersisa dan sisanya digulir. Tes baru menjaganya, dan terbukti gagal bila perbaikannya dilepas.
- Nama pemain sendiri terpotong habis di daftar tim.
- "Damage per detik" dan target token terpotong di layar kecil; teksnya dipendekkan.

#### Hasil ukur di PC uji (layar penuh, Seimbang)

| Keadaan | FPS |
|---|---|
| Kamera atas, wave 12, senjata laut | 44–45, setara sebelumnya |
| First person, wave 12, senjata laut | 31–38 |
| First person, rifle lama dan baru bergantian (dua kali) | 35 dan 36 |
| Lobby: Beranda / Senjata / Latihan / Rekor | 44 / 55 / 48 / 60 |

**Uji:** aturan 188, lobby 195, bahasa sekitar 3.550, kamera 68, skill 148, peluru 39, alur penuh 55, LAN dua proses, serta lobby LAN 3 dan 4 proses, semuanya 0 gagal. Build Windows dibuat ulang dan jalan 300 frame tanpa error. Belum dimainkan manusia dan belum dicoba di HP.

### FPS versi terbaru di HP (26 Des 2026)

**Permintaan:** build APK dari versi terbaru, pasang di HP, lalu ukur FPS-nya. Kode game tidak diubah.

![[79_tempur_di_hp.png]]

Galaxy A53 5G (Android 16, Mali-G68), build rilis, wave 12 dengan 51–64 zombie. Diukur otomatis dua putaran, tanpa batas FPS dan tanpa penurunan resolusi, 4 detik per kondisi:

| Kondisi | Seimbang | Hemat |
|---|---|---|
| Kamera atas, tidak menembak | 88–97 | 117–118 |
| Kamera atas, menembak minigun | 69–72 | 74–80 |
| First person, tidak menembak | 82 | 102–103 |
| First person, menembak minigun | 61–65 | 83 |

| Ukuran lain | Hasil |
|---|---|
| Setelan bawaan (Seimbang, batas 60), menembak | 60 FPS di kedua kamera; hanya 8 detik dengan 13–43 zombie |
| Arena kosong, Seimbang | 109–116 FPS |
| Beranda / Senjata / Latihan / Rekor | 77–86 / 88–98 / 95–98 / 115 FPS |
| Waktu buka, pertama kali setelah dipasang | sekitar 8 detik |
| Waktu buka berikutnya | sekitar 4 detik, 3,4 detik di antaranya memuat isi game |
| Suhu baterai | sekitar 38 °C |

- First person sambil menembak paling berat dan hampir tanpa sisa di atas 60. Frame lambatnya (p95) 20–22 ms, jadi bisa turun sesaat ke 45–50 FPS.
- Senjata yang diukur pistol dan minigun Laut. Senjata Undead dan skill belum diukur di HP.
- Zombie yang mengerubungi pemain memenuhi layar di first person. Terlihat saat pemain dibuat kebal dan diam di tempat.

APK: `../build/android/EVERHOSTILE.apk` (79 MB), nomor versinya masih 0.3.0. Beranda di HP: `docs/screenshots/80_beranda_di_hp.png`.

### UI adaptif, pegangan senjata, dan optimasi HP (26 Des 2026)

**Permintaan:** UI rapi dan pas di perangkat apa pun terutama HP, tidak mengganggu pandangan, lebih besar di HP; karakter memegang senjata dengan benar untuk senjata apa pun; game lebih ringan di HP.

![[81_hud_baru_di_hp.jpg]]

#### UI
- Ukuran UI mengikuti ukuran fisik layar (`scripts/ui/fit.gd`): sekitar 1 dp per satuan di HP, sama dengan ukuran tulisan baku Android. Di Galaxy A53 semua tulisan dan tombol sekitar 1,8 kali lebih besar. Di PC UI hanya membesar bila jendelanya kecil. Pilihan "Ukuran tampilan" tetap berlaku di atasnya.
- Tombol sentuh menempel ke sudut dalam dp, jadi jaraknya ke jempol sama di HP pendek, HP panjang, dan tablet. Tata letak yang sudah diatur pemain tetap dipakai.
- Kotak senjata berjajar di tengah bawah, HP dan pengisi skill tepat di atasnya. Tombol upgrade baru muncul saat koin cukup.
- Toko, hasil, dan pengaturan memakai hampir seluruh tinggi layar HP.

![[83_ui_banyak_layar.jpg]]

#### Pegangan senjata
- Letak gagang dan pegangan depan diukur dari bentuk modelnya (`Models3D.hold_of()`), bukan satu angka per kelas. Senjata baru tidak perlu diatur sendiri.
- Popor menempel di bahu, laras setinggi mata, tangan kiri memegang pegangan depan yang sebenarnya, dan jari menyesuaikan tebalnya. Pistol dipegang dua tangan.
- Senjata panjang dikecilkan sedikit di tangan prajurit supaya kedua pegangan terjangkau.

![[82_pegangan_senjata.jpg]]

#### Optimasi
- HUD dilukis sekali ke tekstur lalu ditempel (`scripts/ui/baked.gd`): perintah gambar kamera atas 255 → 85, first person 355 → 172.
- Zombie yang jauh dihitung bergiliran, dan pandangannya diperiksa 15 kali per detik.
- Di first person zombie yang menempel digambar sedikit lebih jauh supaya tidak menutup layar. Kotak kenanya tidak berubah.

Galaxy A53, wave 12, Seimbang 900 garis, tanpa batas FPS, irama layar dimatikan. Versi lama dan baru dijalankan bergantian; angka rata-rata dua putaran:

| Kondisi | Lama | Baru |
|---|---|---|
| Kamera atas, tidak menembak | 86 | 88 |
| Kamera atas, menembak rifle | 70 | 72 |
| First person, tidak menembak | 73 | 71 |
| First person, menembak rifle | 64 | 59 |

- FPS pada resolusi yang sama setara dengan versi lama; selisihnya sebesar ayunan antar putaran.
- Suhu sangat berpengaruh: versi yang sama turun dari 97 ke 71 FPS setelah beberapa menit (baterai 40–41 °C, HP sambil diisi daya).
- Resolusi 780 garis sempat dicoba (FPS naik sekitar 10%) lalu dibatalkan karena gambarnya burik di HP.

#### Gambar burik di HP (26 Des, sesudahnya)
- Sebab: tampilan 3D di lobby digambar dalam satuan UI, jadi makin besar UI makin rendah resolusinya. Ditambah resolusi arena yang baru diturunkan.
- Lobby dan gambar senjata sekarang digambar pada piksel asli layar (`scripts/ui/sharp3d.gd`): 2400×1080 di Galaxy A53. Batas tinggi di HP: Hemat 720, Lancar 900, Seimbang 1080, Tinggi asli.
- Resolusi arena otomatis di HP tidak turun lagi di bawah 85% (sebelumnya sampai 60%).
- Diukur di Galaxy A53: lobby 60–92 FPS; preset Tinggi saat menembak di wave 12: 57 FPS kamera atas, 54 FPS first person; preset Seimbang dengan batas 60: 58 dan 60 FPS.

### Kontrol HP (26 Des 2026)

**Permintaan:** ada tombol yang tidak bisa dipencet, kontrol kurang enak, tombol tembak cukup sekali pencet, pemain susah lari.

- Sebab tombol macet: area sentuh memakai koordinat layar, tombolnya digambar di area aman yang tergeser lubang kamera (88 piksel di Galaxy A53). Sekarang posisi jari diubah ke koordinat area aman.
- Tembak: sekali ketuk menyala (tombol emas), ketuk lagi berhenti. Menggeser jari dari tombol hanya membidik. Mati sendiri saat gugur atau membuka panel.
- Lari: dorong joystick sampai tepi langsung lari, atau ketuk tombol lari (menyala sampai diketuk lagi).
- **Aturan berubah di layar sentuh:** bisa lari sambil menembak. Di PC menembak tetap menahan lari.
- Joystick mengikuti jari menjadi bawaan: sentuh di mana saja di sisi kiri. Setelannya bisa dimatikan di Pengaturan → Kontrol.
- Diuji di Galaxy A53 dengan ketukan otomatis: tembak, lari, pistol, lewati, kamera merespons, geseran joystick membuat prajurit lari. Belum dicoba dengan jari.

### UI dari Blender, upgrade HP, dan suara fantasi (26 Des 2026)

**Permintaan:** semua UI dibuat ulang di Blender, tombol upgrade HP di kiri layar, sistem toko dihapus, suara fantasi yang bebas hak cipta.

- Semua gambar antarmuka (panel, tombol, medali tombol sentuh, joystick, ikon, koin, token, saklar) dimodelkan dan dirender oleh `tools/blender/ui.py`, lalu disiapkan `tools/make_ui.py`. Gambarnya tiga kali ukuran logika supaya tajam di HP.
- Toko dihapus. Gantinya upgrade HP: tombol hati di kiri layar (PC: tombol H). Maks HP 100, naik 25 tiap tingkat sampai 225, harga 150 / 300 / 500 / 800 / 1200 koin, dan HP langsung penuh. Upgrade damage toko ikut hilang.
- Tombol tembak kedua untuk jempol kiri digeser sedikit ke tengah supaya tidak menumpuk tombol HP.
- Suara menu, hadiah, upgrade, ganti senjata, dan sebagian geraman diganti rekaman CC0 baru lewat `tools/make_fantasy_sounds.py`. Musik tidak diganti.
- Diukur di Galaxy A53, preset Tinggi, wave 12 sambil menembak, dibandingkan versi sebelumnya dengan skrip yang sama: kamera atas 40 FPS keduanya, first person 37 keduanya, lobby 41 keduanya; draw call kamera atas turun dari 147 ke 86. HP sedang hangat (41 °C), jadi angkanya lebih rendah daripada catatan sebelumnya.
- APK terpasang di Galaxy A53; tombol-tombol baru belum dicoba dengan jari.

### Font baru dan tata letak tulisan (26 Des 2026)

**Permintaan:** tulisan diberi posisi yang pas dan tidak aneh, dengan font yang lebih profesional.

- Judul memakai Cinzel, teks dan angka memakai Barlow Semi Condensed (menggantikan Oswald dan huruf bawaan).
- Judul peta di Beranda diperkecil; petunjuk putar senjata dan label Dipakai diberi alas; judul Rekor bergaris tepi; nama senjata di Latihan tidak terpotong di layar sempit; garis papan di panel dibuang.

### Koin zombie, logo, dan layar loading (26 Des 2026)

**Permintaan:** model koin zombie yang detail, logo aplikasi, layar loading, dan tulisan yang tidak pas di kotaknya.

- Koin zombie baru dimodelkan di Blender (kepala zombie dengan otak, jahitan, gigi, bergelang emas). Dipakai untuk koin yang lepas di arena, ikon token, logo, dan layar pembuka.
- Ikon aplikasi (termasuk ikon adaptif Android) menggantikan ikon bawaan Godot.
- Layar pembuka dan loading dengan batang kemajuan (`scenes/Loading.tscn`, menjadi scene utama).
- Tulisan tombol dan kotak dua baris dinaikkan ke tengah muka kotak (bibir bawah tidak dihitung).

### Kontrol, zombie baru, dan logo makhluk (26 Des 2026)

**Permintaan:** joystick diam, lari otomatis tanpa stamina, healthbar lurus, halaman senjata bisa digeser, latar senjata digambar, zombie beragam dan beranimasi, logo dan loading bukan zombie saja, bendera bahasa, tombol ikon.

- Joystick diam di tempat; didorong mentok = lari. Tombol lari, stamina, dan setelan "joystick mengikuti jari" dihapus. Protokol LAN naik ke 12.
- Panel HP, panel wave, dan kotak senjata di tengah layar, bukan tengah area aman.
- Halaman Senjata: statistik bisa digeser, tombol beli/pakai selalu kelihatan. Latarnya dinding gudang senjata (`tools/blender/armory.py`).
- 9 rupa zombie dimodelkan di Blender (`tools/blender/zombies.py`): lutut, siku, kepala, dan rahang bergerak.
- Logo dan layar pembuka berisi raja iblis, naga, manusia serigala, malaikat maut, gurita, dan zombie.
- Bahasa dipilih lewat bendera; tab lobby, Solo/LAN, tab pengaturan, tembak dan ulang di Latihan memakai ikon.
- FPS di Galaxy A53 (preset Tinggi, 64 zombie): top view 40, first person 35 (sebelumnya 37).

### Perabot dan wajah prajurit dari Blender (26 Des 2026)

**Permintaan:** semua aset selain peta dan senjata dimodelkan ulang di Blender dengan gaya yang sama, tanpa lag di HP.

- Perabot lobby dan ruangannya (tong, peti, tengkorak, koin, peti harta, lentera, obor, guci, kristal, boneka latihan, kepala pajangan, panji, kuali, tangan zombie, piala) dari `tools/blender/props.py`, dipasang lewat `scripts/ui/props.gd`.
- Prajurit: mata, alis, bibir, dan rambut bervolume (`tools/blender/soldier.py`).
- Tengkorak rak memakai versi hemat; segitiga ruang latihan 135k → 129k, aula rekor 112k → 103k.
- FPS di Galaxy A53 (preset Tinggi, HP 39°C): lobby 60, top view 58, first person 50 dengan 64 zombie.

### First person bergaya Call of Duty (27 Des 2026)

![[84_first_person_12_senjata.jpg]]

**Permintaan:** first person dibuat seperti Call of Duty: senjata terlihat jelas, tidak menutupi layar, dan profesional. Letak di tengah bawah sempat dicoba atas permintaan, lalu dibatalkan. Yang ditiru hanya letak dan rasa geraknya; model senjata tetap milik game ini.

**Letak**
- Senjata lebih besar di kanan bawah, larasnya hampir sejajar pandangan dan menuju titik bidik. Berlaku untuk ke-12 senjata.
- Tiap model diturunkan otomatis sampai bagian tertingginya berada di bawah titik bidik, saat biasa maupun membidik. Kraken dan Raja Kubur yang besar juga ikut aturan ini.
- Senjata punya sudut pandang sendiri (50° biasa, 44° membidik), jadi setelan FOV pemain tidak mengubah ukuran atau letaknya di layar.
- Lengan kiri di minigun datang dari bawah supaya ujung larasnya tetap terlihat.

**Gerak**

| Keadaan | Gerak senjata |
|---|---|
| Diam | napas pelan |
| Jalan | ayunan berbentuk angka delapan, miring saat ke samping |
| Memutar kamera | senjata sedikit tertinggal lalu menyusul |
| Lari | turun dan miring menyilang badan |
| Membidik | pindah ke tengah dan lebih tenang |
| Menembak | terhentak ke belakang, arahnya sedikit berbeda tiap tembakan |
| Ganti senjata | senjata baru naik dari bawah layar, 0,34 detik |

![[85_first_person_di_hp.jpg]]

**Teknis**
- Semua letak ada di `POSES`, `LENS`, dan `AIM_CEILING` dalam `scripts/viewmodel.gd`; lengan di `follow_gun()` dalam `scripts/soldier_rig.gd`.
- Letak akhir tiap senjata dihitung sekali (0,4–2,6 ms) saat layar muat, jadi ganti senjata tidak tersendat.
- Arah peluru, damage, dan LAN tidak berubah.

**Hasil ukur** (PC uji, layar penuh, Seimbang, wave 12 sambil menembak, versi lama dan baru bergantian dua putaran)

| Senjata | Lama | Baru |
|---|---|---|
| Rifle Klasik | 38–39 FPS | 38 FPS |
| Pusaran Kraken | 33–34 FPS | 34 FPS |
| Raja Kubur | 32–33 FPS | 32–34 FPS |

- Layar HP 20:9 dengan tombol sentuh diperiksa di PC. APK belum dibuat ulang, jadi belum dicoba di HP.

### Garis warna di UI dihapus (27 Des 2026)

![[86_ui_tanpa_garis.jpg]]

**Permintaan:** garis warna di bawah kartu senjata, dan garis sejenis di tempat lain, dihapus.

- Kartu senjata lobby, kotak senjata Beranda, dan pengisi skill saat bermain (persen dan tulisan SIAP tetap).
- Batang di bawah statistik senjata dan batang tabungan token (angkanya tetap).
- Garis emas di bawah bilah atas, garis bawah tab (tab aktif ditandai ikon emas), garis di samping EVERHOSTILE dan tombol Siap, siku sudut panel.
- Garis pembatas layar hasil, penghubung lencana Rekor, garis kemajuan wave, dan garis di samping nama skill.
- Warna latar kartu senjata dimasukkan lebih ke dalam supaya tidak menyembul di tepi bawah.

**Sengaja dibiarkan:** batang HP pemain dan tim, batang layar loading, dan bingkai emas penanda senjata yang sedang dipakai.

**Uji:** aturan 196, lobby 195, skill 147, kamera 97, UI adaptif 3.191, dua bahasa 2.569, dan alur penuh 54, semuanya 0 gagal. Build Windows dibuat ulang; APK belum.

### Senjata dipaskan di kotaknya (27 Des 2026)

![[87_kartu_senjata_pas.jpg]]

**Permintaan:** senjata di dalam kotak belum pas; buat lebih pas.

- Kartu senjata lobby: kamera tiap kartu dihitung dari ukuran modelnya (`_frame()` di `scripts/ui/pages.gd`), jadi senjata berada di tengah dan tidak terpotong. Kartu sedikit lebih tinggi (92/112) dengan baris khusus untuk label "DIPAKAI" atau harga.
- Siluet di Beranda, Latihan, kotak senjata saat bermain, dan tombol sentuh memakai satu fungsi `UI.gun_in()` yang selalu muat di kotaknya.
- Sempat muncul baris Pistol gelap saat halaman pertama dibuka; diperbaiki dengan menggambar ulang kartu sesaat setelah susunan layar selesai.

**Uji:** aturan 196, lobby 195, skill 147, kamera 97, UI adaptif 3.191, dua bahasa 2.569, dan alur penuh 54, semuanya 0 gagal. Build Windows dibuat ulang; APK belum.

### Zombie bangkit dari kubur dan peta lebih detail (27 Des 2026)

![[89_zombie_bangkit.jpg]]
![[90_kubur_utara.jpg]]

**Permintaan:** perbaiki peta perang agar lebih detail dengan gaya yang sama; zombie muncul dari kuburan; next wave jangan terlalu lama, cukup 5 detik (skip wave tidak diubah).

- Gerbang spawn dan lorongnya dihapus. Zombie bangkit dari 22 kubur terbuka di dalam arena (`scripts/grave_zone.gd`); rinciannya di [[17 Peta Pemakaman]].
- Selama bangkit (1,1–2,6 dtk) zombie diam dan kebal, termasuk terhadap skill.
- Peta ditambah: gerbang besi terkunci, patung malaikat, nisan di luar tembok, tanaman rambat.
- Jeda antar wave 20 → 5 detik. Upgrade tetap bisa dibeli saat wave berjalan. Persiapan sebelum wave 1 tetap 10 detik.
- Protokol LAN 12 → 13: semua pemain harus memakai build baru.
- FPS saat bertempur turun sekitar 10–15% di PC uji karena zombie muncul lebih dekat; peta kosong tetap 60.

**Uji:** aturan 199, lobby 195, skill 147, kamera 97, peluru 39, UI adaptif 3.191, dua bahasa 2.569, alur penuh 61, dan LAN 2 proses, semuanya 0 gagal. Build Windows dibuat ulang; APK belum. Belum dimainkan manusia.

### Senjata Iblis dan Tatapan Gerhana (27 Des 2026)

![[91_senjata_iblis.jpg]]
![[92_tatapan_gerhana.jpg]]
![[93_toko_iblis.jpg]]

**Permintaan:** senjata baru bertema iblis, detail dan fantasy liar, ultimate tahap 4 yang berbeda, suara bebas hak cipta, VFX yang cocok, gaya sama. Rancangan pertama (kepala iblis dan naga) ditolak karena konsepnya sama dengan Undead; yang dipakai rancangan kedua: relik tempaan neraka (bilah obsidian, segel pentagram, gerbang portal, pecahan melayang, matahari gerhana), tanpa tulang, tengkorak, atau kepala makhluk.

| Tahap | Senjata | Harga (token zombie) | Wujud |
|---|---|---|---|
| 1 | Pakta Darah | 350 | dua bilah cakar mengapit inti lahar yang melayang di gelang giroskop |
| 2 | Gerbang Neraka | 700 | gerbang gotik berpusaran portal, cakar arwah, pipa organ bernyala |
| 3 | Trisula Belial | 1.200 | bilah panjang atas-bawah, petir merah, bola darah, jam pasir, sayap bilah |
| 4 | Gerhana Abaddon | 2.200 | enam tombak melayang berputar, segel raksasa, matahari hitam |

Harga sengaja di atas Undead. Upgrade di dalam pertandingan sama seperti keluarga lain (400, 1.200, 3.000 koin).

**Tatapan Gerhana** (tiap 18 kill): segel pentagram terbuka di kerumunan ke arah tembakan, matahari hitam terbit di atasnya, dua sinar neraka menyapu berputar dari tepi ke tengah (30 damage tiap 0,14 detik di titik jatuhnya) sambil menyeret zombie pelan, lalu matahari jatuh dan meledak (170 damage, radius 4,8 m).

- Model di `tools/blender/demon.py`; peluru, semburan, dan matahari hitam di `tools/blender/vfx.py`; segel dan sinar di `shaders/eclipse_seal.gdshader` dan `shaders/hell_beam.gdshader`.
- Suara dibuat `tools/make_demon_sounds.py` hanya dari rekaman CC0 yang sudah dipakai proyek; tidak ada unduhan baru.
- Teks "token undead" menjadi "token zombie" karena sekarang membeli dua keluarga.
- Protokol LAN 13 → 14: semua pemain harus memakai build baru.
- Di Intel HD 4600, mengubah `VERTEX` di shader sinar membuat sinarnya tidak tergambar tanpa pesan galat; bentuk melebarnya ditanam di model.
- FPS di PC uji setara Undead: menembak 45–47, saat skill 44–45.

**Uji:** aturan 215, lobby 251, skill 178, kamera 109, peluru 39, UI adaptif 3.220, dua bahasa 2.626, alur penuh 61, dan LAN 2 proses, semuanya 0 gagal. Build Windows dibuat ulang; APK belum. Belum dimainkan manusia, dan bunyinya belum didengar manusia.

### Peta Neraka (27 Des 2026)

- Tombol pilih peta di Beranda; host menentukan untuk tim. Protokol LAN 15.
- Peta Neraka dengan denah, landmark, dan hiasan sendiri, lima model iblis, dan token iblis: lihat [[19 Peta Neraka]].
- Versi pertama Neraka memakai denah pemakaman; dirombak total sesuai [[18 Aturan Desain Map dan Senjata Baru]].

### Lobby Neraka dan Pusaran Kraken baru (27 Des 2026)

- Ruang lobby mengikuti peta yang dipilih (lihat [[19 Peta Neraka]]).
- Minigun Pusaran Kraken dirancang ulang, hanya berhiasan laut: paruh cumi menganga, enam laras bertaring kaca, mata kuning, tanduk karang, sirip layar, tentakel berpengisap, cincin duri, jangkar dengan bulu babi, kerang raksasa bermutiara. Damage, laju tembak, dan skill tetap.
- Permintaan desain: hiasan harus sesuai tema senjatanya; versi pertama yang memakai tulang ditolak.
- Model: 42.786 segitiga di lobby, 1.558 di arena.

![[99_kraken_baru.jpg]]

### Senjata Iblis baru, perbaikan Neraka, suara (27 Des 2026)

- Empat senjata Iblis dirancang ulang menjadi makhluk neraka: rahang bertaring, mata celah, tanduk, sayap selaput, ekor berkait, rantai. Tanpa tulang dan tengkorak (itu tema Undead). Nama, damage, laju tembak, harga, dan skill tetap.
- Pakta Darah (tahap 1) sengaja minimalis setelah dua kali revisi: kepala obsidian ramping, mata celah, dua tanduk, mulut bertaring. Pelajaran: senjata tahap 1 harus sederhana; kerumitan naik bersama tahap.
- Segitiga (lobby / arena): pistol 3.436 / 656, shotgun 28.278 / 1.542, rifle 24.112 / 1.518, minigun 28.966 / 1.550.
- Suara tembakan Iblis ditambah geraman makhluk.
- Bagian peta Neraka yang aneh diperbaiki dan Neraka mendapat suara latar sendiri: lihat [[19 Peta Neraka]].
- Pemasangan di HP ditunda atas permintaan.

![[106_senjata_iblis.jpg]]

### Pindah peta cepat dan senjata Laut Coming Soon (27 Des 2026)

- Pindah peta di lobby: 1,1–3,1 detik menjadi 20–35 ms di PC uji. Arena dan ruang lobby kedua peta dibangun sekali selagi layar loading, lalu disimpan.
- Senjata Laut ditutup: tampil sebagai siluet hitam berlabel COMING SOON tanpa nama, tidak bisa dibeli, dipakai, atau dicoba. Senjata awal sekarang Klasik.
- Semua senjata berbayar di profil PC dikunci lagi (cadangan `profile.json.sebelum-kunci`).
- APK 0.4.0 (debug, ±100 MB) dibuat setelah Android SDK Platform 36 diunduh atas izin. Terpasang di Galaxy A53 5G lewat adb; versi 0.3.0 lama dihapus atas izin karena beda kunci tanda tangan.
- Diukur di Galaxy A53: lobby kedua peta sekitar 60 FPS (rata-rata 62,5), pindah peta berkali-kali tanpa frame jatuh (selang frame terburuk 50 ms). Pertandingan Neraka mulai normal; FPS saat bertempur belum diukur.
- APK juga disalin ke folder Download Infinix HOT 60 Pro, belum dipasang di sana.
- Saldo token zombie dan iblis di profil PC direset ke 0 (cadangan `profile.json.sebelum-reset-token`).
- Tes: aturan 232, lobby 255, skill 181, kamera 109, peluru 39, alur penuh 61, dua bahasa 2.910, UI adaptif 3.220, LAN 2 proses; semua 0 gagal.

### Lobby minimalis (27 Des 2026)

- Atas permintaan: semua elemen lobby dipindah ke tepi, tengah layar kosong. HUD tempur tidak diubah.
- Token jadi chip kecil di kiri atas; mode dan tombol Siap satu baris di kanan bawah; slogan dan tulisan target tabungan di Beranda dibuang.
- Senjata: kelas jadi tombol ikon, statistik jadi panel tipis, empat kartu keluarga sejajar. Tombol Pakai tidak lagi tertimpa (lebar kartu dulu dihitung untuk tiga keluarga).
- Latihan: pilihan senjata dan angka hasil jadi baris ringkas; tombol Coming Soon disembunyikan.
- Dicek di ukuran 760×390, 948×427, dan 1280×720: tidak ada tombol atau panel yang bertumpuk. Tes: aturan 232, lobby 255, alur penuh 61, dua bahasa 2.688, UI adaptif 3.220; semua 0 gagal.
- Belum dipasang di HP, atas permintaan.
- `tests/ui_overlap.gd` memotret keempat halaman seukuran HP dan melaporkan tombol yang bertumpuk.
- Panduan untuk melanjutkan proyek: [[00 Panduan Serah Terima AI]].

### Stik arah tembak (28 Des 2026)

- Kamera atas di layar sentuh: stik bidik di kanan bawah, cermin stik gerak. Stik hanya mengubah arah, tidak menembak. Di first person disembunyikan (membidik lewat geseran).
- Tombol TEMBAK pindah ke atas stik bidik; UPGRADE dan AKSI ditata ulang di atasnya; BIDIK (first person) menempati tempat stik.
- Tes: aturan 232, lobby 255, alur penuh 61, kamera 113, UI adaptif 3.508; semua 0 gagal.
- Dipasang di Galaxy A53 (hapus lalu pasang ulang karena beda kunci debug; profil dikembalikan utuh). Stik belum dicoba dengan jari.

### Skip Wave tiap 5 detik (28 Des 2026)

- Selama Skip Wave menyala, wave naik dan musuhnya masuk antrean tiap 5 detik (`Cfg.RUSH_INTERVAL`), tanpa menunggu kill. Jika musuh habis lebih cepat, wave berikutnya langsung datang.
- Koin, rekor wave, dan hidup kembali tetap dihitung dari musuh yang dibunuh.
- Sudah dipasang di Galaxy A53 (timpa, data tetap).

### Pakta Darah dimodelkan ulang (28 Des 2026)

- Permintaan: pistol Iblis tahap 1 lebih seram dan sangar (menggantikan aturan lama "tahap 1 sengaja minimalis").
- Kepala iblis berparuh kait: taring pedang, rahang bawah mengatup, lidah lava bercabang, empat tanduk, duri punggung dan dagu, ekor berkait, gagang bercakar mencengkeram bara. 9.166 segitiga (lobby), 1.542 (arena).
- Ikon siluet dibuat ulang. Sudah dipasang di Galaxy A53.

### Pistol satu tangan, bidik tanpa melambat (28 Des 2026)

- Semua pistol (tahap 1) dipegang satu tangan: lengan kanan lurus ke depan, bahu kanan maju; tangan kiri bebas dan berayun. Di lobby moncong terangkat di sisi badan; first person hanya tangan kanan.
- Membidik tidak lagi memperlambat (`ADS_SPEED` dihapus) dan bisa sambil lari; bidikan tetap menyala.
- Sudah dipasang di Galaxy A53.

### Animasi lobby dibuat di Blender (28 Des 2026)

- Loop 10 detik per kelas senjata: `tools/blender/lobby_anim.py` (kaki IK, badan dan kepala keyframe) lalu `tools/import_lobby.gd` menjadi `assets/soldier/lobby_*.res`.
- Tangan yang memegang senjata dihitung di game dari bentuk tiap senjata, jadi genggaman menempel di 12 senjata.
- Menggantikan gerak lobby lama yang dihitung dengan rumus (ditolak: kaku dan aneh).
- Urutan loop: santai, berat badan pindah kaki, ancang-ancang, senjata diangkat (sedikit kebablasan), dipamerkan, turun. Kepala melirik kiri, menengok senjata, menatap kamera, melirik kanan. Pistol: di sisi paha lalu tegak dekat bahu. Rifle: siap rendah lalu diangkat miring. Shotgun: port arms rendah lalu diturunkan dan dikokang. Minigun: dijinjing di pinggang lalu diayun naik.
- Tangan kiri di shotgun meleset sampai sekitar 3 cm. Penilaian pemilik atas versi terakhir di HP belum ada.
- Alat baru `tests/lobby_poses.gd` memotret pose lewat kamera lobby asli. Cara mengubah animasi ada di [[00 Panduan Serah Terima AI]] bagian 3.4.
- Kaki diperbaiki (lutut hampir lurus, searah ujung sepatu). Sudah dipasang di Galaxy A53 bersama pistol satu tangan dan bidik tanpa melambat. Sesudahnya minigun, shotgun, dan rifle diputar lebih menyamping dan diturunkan supaya tidak menunjuk kamera atau menutupi muka (dicek lewat kamera lobby asli), lalu dipasang ulang.

### Co-op LAN
- [x] UDP 24580, host + 7 client, host berwenang atas damage dan koin
- [x] Down 30 dtk, revive tahan 4 dtk dalam 1,8 m
- [x] Assist: minimal 20% HP target mendapat 40% nilai kill
- [x] Cek versi, sesi penuh, host keluar → kembali ke solo

## 3. Hasil pengujian terakhir (28 Des 2026)

Aturan 236, alur penuh 61, lobby 255, dua bahasa 2.688, UI adaptif 3.508, kamera 115, peluru 39, skill 181, dan LAN 2 proses: semuanya 0 gagal. Uji beban (headless, 64 NPC hidup): physics p50 2,82 ms, p95 5,94 ms, memori 213 MB. Lobby LAN 3–4 proses dan uji tahan tidak diulang.

Hasil sebelumnya (27 Des 2026):

Setelah senjata Iblis baru dan perbaikan Neraka: aturan 231, lobby 254, skill 181, kamera 109, peluru 39, alur penuh 61, dua bahasa 2.897, UI adaptif 3.220, dan LAN 2 proses, semuanya 0 gagal. Build Windows berjalan tanpa error. Lobby LAN, beban 8 peserta, dan uji tahan tidak diulang. Suara baru belum didengar langsung; APK belum dipasang di HP.

Setelah senjata Iblis: aturan 215, lobby 251, skill 178, kamera 109, peluru 39, alur penuh 61, dua bahasa 2.626, UI adaptif 3.220, dan LAN 2 proses, semuanya 0 gagal. Lobby LAN, beban 8 peserta, dan uji tahan tidak diulang.

Setelah zombie bangkit dari kubur: aturan 199, lobby 195, skill 147, kamera 97, peluru 39, alur penuh 61, dua bahasa 2.569, UI adaptif 3.191, dan LAN 2 proses, semuanya 0 gagal. Lobby LAN, beban 8 peserta, dan uji tahan tidak diulang.

Setelah first person baru, 27 Desember dijalankan ulang: aturan 196, lobby 195, skill 147, kamera 97, peluru 39, alur penuh 54, dua bahasa 2.569, UI adaptif 3.191, dan LAN 2 proses. Semuanya 0 gagal. Lobby LAN, beban 8 peserta, dan uji tahan tidak diulang; angka di bawah untuk ketiganya dari sebelumnya.

Sebelumnya, dijalankan ulang 26 Desember di Godot 4.8 setelah UI dari Blender dan upgrade HP, kecuali build Windows dan uji tahan yang tidak diulang; uji tahan masih dari 4.7.2.

| Tes | Hasil |
|---|---|
| Aturan (`tests/run_tests.gd`) | 196 / 196 lulus, termasuk kecepatan zombie per wave, mulai dari tahap 1, upgrade bertahap, keluarga senjata, peluang dan harga token, pembelian, dan pemindahan profil lama |
| Dua bahasa (`tests/language_test.gd`) | 2.569 pemeriksaan, 0 gagal |
| Kamera, tembakan, dan rangka (`tests/view_test.gd`) | 97 / 97 lulus: ke-12 senjata terlihat jelas dan di bawah titik bidik, FOV tidak menggeser senjata, model peluru, ganti kamera, tembakan ditahan, pemain tidak diputar, tangan di senjata, kaki tidak meluncur, sentuh, kursor |
| Peluru (`tests/pierce_test.gd`) | 39 / 39 lulus: posisi dan arah acak di seluruh peta, tembus zombie, berhenti di tembok |
| LAN beda bahasa (`tests/lan_test.gd`) | host Indonesia, client Inggris: lulus di satu komputer |
| Alur penuh (`tests/integration.gd`) | 54 / 54 lulus |
| Skill (`tests/skill_test.gd`) | 147 / 147 lulus: pengisian, pemicu, arah tembakan, kill untuk pemilik, tidak beruntun, dan semua berkas suara ada |
| UI adaptif dan pegangan (`tests/fit_test.gd`) | 3.191 / 3.191 lulus: 12 ukuran layar, tangan kanan dan kidal, kedua tangan menempel di 12 senjata |
| Lobby (`tests/lobby_test.gd`) | 195 / 195 lulus, termasuk senjata diputar lebih dari satu putaran, tombol Siap tetap terlihat saat tim penuh, gerak senjata fantasy, beli dan pakai senjata, model, siluet, dan tombol sentuh |
| LAN 2 proses | host dan client lulus, termasuk pembelian senjata Undead dan token yang masuk tabungan masing-masing. Client juga melihat skill host |
| Lobby LAN 3 dan 4 proses | lulus |
| Uji tahan 6 pertandingan berturut-turut (sebelum senjata baru dan skill) | tanpa error; jumlah node kembali sama di lobby, tanpa node yatim, memori tetap |
| Beban 8 peserta, wave 30, 64 zombie | p50 7,8–8,9 ms, p95 14–38 ms (tiga kali jalan); versi sebelumnya di komputer yang sama p50 8,7–9,7 ms, p95 18–20 ms, jadi setara. Angka lama 2,3 / 7,8 ms tidak terulang di kedua versi |
| Build Windows (Godot 4.8) | dibuat ulang 27 Desember setelah first person baru; jalan 300 frame tanpa error, belum dimainkan |

Tidak ada tes yang bisa menjamin bebas bug sepenuhnya; playtest manusia tetap diperlukan. Status per ID skenario: `docs/TESTS.md`.

## 4. Perbedaan dari catatan desain (atas permintaan)

| Desain awal | Sekarang |
|---|---|
| Sudut pandang orang pertama | kamera atas 2.5D dan first person, bisa diganti |
| Magasin, cadangan, isi ulang | peluru tak terbatas |
| Lobby 2D tanpa render 3D | lobby 3D satu layar |
| Arena bengkel Foundry | peta pemakaman |
| Tidak ada skip wave | ada |
| Tampilan realistis | tampilan kartun berwarna |
| 5 senjata api modern | 12 senjata tembak: klasik, laut fantasy, dan undead |
| Ada senjata jarak dekat | dihapus |
| Toko saat jeda (heal, armor, damage) | dihapus; diganti upgrade HP kapan saja |
| Koin hanya untuk satu pertandingan | tetap begitu; senjata Undead dibeli dengan token undead yang ditabung |

## 5. Keputusan teknis
- Aturan pertandingan di `scripts/match_sim.gd`, dipakai sama oleh solo dan host
- Angka balancing di `scripts/config.gd`
- Semua model dan tekstur dibuat lewat kode; suara dan musik dari rekaman CC0
- Client memprediksi geraknya sendiri, host mengoreksi

## 6. Susunan berkas proyek

| Berkas | Tugas |
|---|---|
| `scripts/config.gd` | angka senjata, zombie, harga, rumus wave |
| `scripts/match_sim.gd` | aturan pertandingan, koin, upgrade, skip wave |
| `scripts/game.gd` | dunia 3D, input, tembakan, AI, sinkronisasi |
| `scripts/player.gd` | pemain dan gerak |
| `scripts/enemy.gd`, `zombie_models.gd` | zombie: perilaku, animasi, dan model |
| `scripts/net.gd` | jaringan LAN |
| `scripts/cemetery.gd`, `cemetery_kit.gd` | peta dan model bangunan |
| `scripts/grave_zone.gd`, `occluder.gd` | kubur bangkit dan bangunan tembus pandang |
| `scripts/topdown.gd` | kamera atas |
| `scripts/viewmodel.gd` | senjata dan tangan di first person |
| `scripts/seeker.gd`, `homing.gd` | memilih zombie yang dikejar peluru dan batasnya |
| `scripts/soldier_rig.gd`, `shaders/soldier*` | rangka, animasi, dan bahan prajurit |
| `tools/blender/soldier.py`, `tools/import_soldier.gd`, `tools/make_camo.py`, `assets/soldier/` | pembuat model prajurit dan loreng, beserta hasilnya |
| `scripts/build.gd`, `audio.gd` | bentuk dasar; pemutar suara dan aturan volumenya |
| `tools/make_sounds.py` | mengolah rekaman menjadi `assets/sfx` dan `assets/music` |
| `scripts/look.gd`, `shaders/` | bahan dan shader arena, zombie, pemain |
| `scripts/render_view.gd` | gambar 3D beresolusi terbatas dan otomatis |
| `scripts/crowd.gd` | menggambar semua zombie sekaligus |
| `scripts/ui/combat_panel.gd` | panel HUD saat bertempur |
| `tools/`, `assets/` | pembuat tekstur dan cahaya, beserta hasilnya |
| `scripts/effects.gd` | semua efek tempur dan bayangan karakter |
| `scripts/profile_store.gd` | rekor, tabungan token, senjata yang dibeli, dan setelan (JSON dengan cadangan) |
| `scripts/txt.gd` | semua teks game dalam dua bahasa |
| `scripts/ui/hud.gd`, `reticle.gd` | layar saat bermain dan panel |
| `scripts/ui/touch.gd` | kontrol sentuh |
| `scripts/ui/fit.gd`, `baked.gd`, `sharp3d.gd` | ukuran UI per layar, HUD yang dilukis sekali, 3D menu pada piksel asli |
| `scripts/ui/shop_panel.gd`, `results_panel.gd` | toko dan hasil |
| `scripts/ui/lobby_screen.gd`, `pages.gd` | tampilan menu |
| `scripts/ui/ui_kit.gd`, `glyph.gd` | sistem desain UI dan ikon |
| `tools/make_ui.py` | membuat tekstur panel dan tombol di `assets/ui` |
| `scripts/ui/stage3d.gd`, `view3d.gd` | kamera, perpindahan ruang, dan isi bergerak di lobby; gambar kecil senjata |
| `scripts/ui/rooms.gd`, `assets/rooms/` | pembuat ruang lobby dan hasil jadinya |
| `tools/bake_rooms.gd` | menyimpan ruang lobby sebagai scene jadi |
| `shaders/room.gdshader`, `sea_window`, `pool`, `range_bolt` | bahan ruang, laut di jendela, kolam, panah air latihan |
| `scripts/ui/models3d.gd`, `model_kit.gd` | pemuat model senjata dan prajurit, alat pembentuk mesh |
| `scripts/ui/sea_weapons.gd`, `shaders/relic*` | bahan senjata |
| `scripts/skills.gd`, `shaders/grave*.gdshader` | skill senjata tahap 4 |
| `scripts/tokens.gd` | token undead yang jatuh dari zombie |
| `assets/vfx/`, `tools/blender/vfx.py`, `shaders/vfx_bolt.gdshader`, `vfx_burst.gdshader` | model peluru, ledakan, dan skill, skrip pembuatnya, dan shadernya |
| `shaders/relic_motion.gdshaderinc`, `tools/blender/alive.py` | gerak senjata fantasy: shader dan penandanya |
| `shaders/tentacle.gdshader`, `maelstrom.gdshader` | tentakel dan pusaran air |
| `assets/weapons/`, `tools/blender/`, `tools/import_weapons.gd` | model 12 senjata, skrip pembuatnya, dan pengubahnya ke mesh Godot |
| `shaders/water_bolt.gdshader` | jejak cahaya di belakang peluru |
| `scripts/ui/training_panel.gd` | latihan |
| `tests/` | tes aturan, alur, lobby, LAN, beban, screenshot |

### Cara menjalankan tes
Dari folder proyek, dengan `godot` berupa Godot 4.8 versi console:

```powershell
godot --headless --path . -s tests/run_tests.gd
```

## 7. Batasan yang diketahui
- [ ] APK baru dicoba di satu HP dan memakai kunci debug; multi-sentuh asli belum dites
- [ ] Belum playtest manusia yang dicatat; tanpa isi ulang dan dengan peluru tembus game menjadi lebih mudah dan perlu diseimbangkan
- [ ] LAN belum diuji antar perangkat; skip wave dari client belum diuji khusus
- [ ] Tampilan kartun dan zombie belum dimainkan manusia
- [ ] Suara erangan zombie belum didengar manusia
- [ ] First person 32–38 FPS di wave 12 di PC uji, setara versi sebelumnya
- [ ] First person bergaya Call of Duty belum dimainkan manusia dan belum ada di APK
- [ ] Peluru dan skill dari Blender belum dimainkan manusia; skill belum diukur di HP
- [ ] First person dan prajurit TNI belum dimainkan manusia; di HP yang panas first person sambil menembak 52–66 FPS
- [ ] Senjata Undead dan token belum dicoba di HP
- [ ] Beranda 44 dan Senjata 55 FPS di PC uji, sedikit lebih berat daripada sebelum dihias
- [ ] Halaman baru, putaran 360°, dan model laut baru belum dimainkan manusia dan belum dicoba dengan jari di HP
- [ ] Tata letak tombol dan ukuran UI baru belum dicoba dengan jari; tablet dan layar lipat baru ditiru di PC
- [ ] Teks Inggris belum dibaca penutur asli
- [ ] Suara senjata laut dan undead belum didengar dan dinilai manusia
- [ ] Dari dekat, tekstur logam dan mutiara senjata masih terlihat agak bercak
- [ ] Model zombie buatan kode, bukan model seniman; tanpa animasi serang khusus per senjata Ksatria
- [ ] Uji berat di PC uji (layar penuh 1080p): Seimbang 73 FPS saat tempur setelah ada rak senjata (74–75 sebelumnya); Lancar 79 dan Hemat 84 diukur sebelum UI baru dan senjata laut
- [ ] Kotak kena tidak mengikuti bentuk baru (mahkota, helm, dan gada tidak bisa ditembak)
- [ ] Muat awal game sekitar 3 detik di PC uji (membuat model); di HP buka game 4–8 detik
- [ ] Editor sentuh belum bisa mengubah ukuran per tombol; belum ada getaran
- [ ] Halaman Rekor 68 → 59 FPS di PC uji
- [ ] Suara skill dan suara tambahan 25 Desember belum didengar manusia
- [ ] Kekuatan dan seringnya skill tahap 4 belum diseimbangkan lewat playtest
- [ ] Peluang token, harga, dan kekuatan senjata Undead belum diseimbangkan lewat playtest
- [ ] Ikon bawaan Godot; nama paket Android masih contoh `id.contoh.everhostile`

## 8. Langkah berikutnya
1. Playtest di PC, catat yang janggal
2. Nilai peluru tembus: terlalu mudah atau pas, koin terlalu cepat atau tidak
3. Nilai tingkat kesulitan baru: wave awal, lonjakan di wave 8, dan bagian ringan di wave 10–14. Nilai juga kecepatan naik tahap, peluang token, dan harga Undead: terlalu lama, terlalu cepat, atau pas
4. Playtest tampilan baru: zombie mudah dibedakan atau tidak, HUD terbaca atau tidak, lalu dengarkan suaranya, terutama senjata laut dan undead: ada yang terlalu keras, pelan, atau tidak cocok
5. Uji LAN dengan dua komputer
6. Mainkan APK dengan jari sungguhan dan jalankan uji [[15 Android dan Kontrol Sentuh]]
7. Seimbangkan angka dari hasil playtest ([[14 Uji dan Rilis]])

## 9. Letak berkas
- Repositori: https://github.com/ptnusavisionmedia/EVERHOSTILE
- Proyek: folder vault ini (`project.godot`)
- Build Windows: `..\build\windows\EVERHOSTILE.exe`
- Cara menjalankan, kontrol, LAN, tes: `README.md`

## Perubahan berikutnya — lobby UI 2D

> Catatan lama. Menu 2D ini sudah digantikan lobby 3D; lihat Riwayat.

- [x] Rancangan dan [[Prompt Eksekusi Claude - Lobby UI 2D]] tersedia.
- [x] Migrasikan lobby ke antarmuka Control dan latihan 2D. Kamera arena atas serta senjata otomatis dipertahankan.
- [ ] Uji LB01–LB15: sebagian besar lulus di PC, LB06, LB09, LB11, LB12, LB15 sebagian, LB14 belum. Rincian di `docs/TESTS.md`.

## Riwayat
- **27 Des 2026** — Atas permintaan, lobby dibuat minimalis (elemen di tepi, tidak bertumpuk) dan ditambah panduan serah terima [[00 Panduan Serah Terima AI]]. Belum dipasang di HP
- **27 Des 2026** — Atas permintaan, zombie bangkit dari kubur, peta diberi detail tambahan, dan jeda antar wave menjadi 5 detik. Build Windows dibuat ulang; APK belum
- **27 Des 2026** — Atas permintaan, senjata dipaskan di dalam kotaknya di lobby, Beranda, Latihan, dan saat bermain. Build Windows dibuat ulang; APK belum
- **27 Des 2026** — Atas permintaan, semua garis warna hiasan di UI dihapus, termasuk garis di bawah kartu senjata. Build Windows dibuat ulang; APK belum
- **27 Des 2026** — Atas permintaan, first person dibuat bergaya Call of Duty: senjata lebih besar di kanan bawah, tidak menutupi titik bidik, dengan gerak napas, langkah, lari, membidik, dan hentakan baru. FPS tetap. Build Windows dibuat ulang; APK belum
- **26 Des 2026** — Atas permintaan, perabot lobby dan wajah prajurit dimodelkan ulang di Blender
- **26 Des 2026** — Atas permintaan, joystick dibuat diam dengan lari otomatis, zombie dimodelkan ulang menjadi 9 rupa, logo dan loading memperlihatkan banyak makhluk, dan beberapa tombol memakai ikon
- **26 Des 2026** — Atas permintaan, koin zombie, logo aplikasi, dan layar loading dibuat di Blender, dan tulisan yang tidak pas di kotak dibetulkan
- **26 Des 2026** — Atas permintaan, font diganti (Cinzel dan Barlow) dan posisi tulisan dirapikan
- **26 Des 2026** — Atas permintaan, semua UI dibuat ulang di Blender, toko diganti tombol upgrade HP di kiri layar, dan suara menu serta hadiah diganti rekaman fantasi CC0. APK baru terpasang di Galaxy A53, FPS setara versi lama
- **26 Des 2026** — Kontrol HP: tombol yang meleset diperbaiki, tembak sekali ketuk, lari lebih mudah, joystick mengikuti jari
- **26 Des 2026** — Atas laporan gambar burik di HP, lobby digambar pada piksel asli layar dan resolusi arena dikembalikan ke 900 garis. APK baru terpasang
- **26 Des 2026** — Atas permintaan, UI menyesuaikan ukuran fisik layar dan lebih besar di HP, tombol sentuh ditata ulang di sudut, prajurit memegang tiap senjata sesuai bentuknya, dan HUD dibuat lebih hemat perintah gambar (FPS setara versi lama). APK baru terpasang di Galaxy A53. Belum dimainkan dengan jari
- **26 Des 2026** — Atas permintaan, APK dibuat ulang dari versi terbaru, dipasang di Galaxy A53 5G, dan FPS-nya diukur. Setelan bawaan 60 FPS; tanpa batas, yang terberat first person sambil menembak 61–65. Kode game tidak diubah. Belum dimainkan dengan jari
- **26 Des 2026** — Atas permintaan, semua halaman lobby dibuat lebih lega, senjata di lobby bisa diputar 360 derajat, dan empat senjata laut dibangun ulang di Blender. Nama, damage, dan skill tetap. FPS tempur setara. Belum dimainkan manusia dan belum dicoba di HP
- **26 Des 2026** — Atas permintaan, HUD saat bermain dirapikan: panel digabung dan dikecilkan, menempel di tepi, dan yang tidak perlu dihilangkan. FPS tetap. Belum dicoba di HP
- **26 Des 2026** — Atas permintaan, warna ungu di seluruh UI diganti bahan bertema pemakaman: papan peti mati, batu, perunggu, dan kuningan, dengan sudut dipotong dan tanpa gradasi. FPS tetap. Belum dicoba di HP
- **26 Des 2026** — Atas permintaan, senjata jarak dekat dihapus, keluarga Arkana diganti empat senjata Undead dengan suara dan skill Kebangkitan Raja Kubur, dan token undead yang jatuh dari zombie menjadi alat belinya. Semua halaman lobby dihias ulang. `PROTOCOL` naik ke 11. FPS tempur hampir sama, Beranda dan Senjata sedikit turun. Belum dimainkan manusia dan belum dicoba di HP
- **26 Des 2026** — Atas permintaan, seluruh tampilan game diganti menjadi kartun berwarna dengan garis tinta, dan iblis diganti menjadi zombie: model, teks, suara, dan efek. FPS lobby naik, kamera atas hampir sama, first person turun sekitar 4 FPS di PC uji. Belum dimainkan manusia dan belum dicoba di HP
- **25 Des 2026** — Atas permintaan, senjata first person dikecilkan ke sudut kanan bawah, dan peluru 12 senjata, ledakan, serta tiga skill dibuat ulang di Blender. FPS setara versi sebelumnya. Belum dimainkan manusia
- **25 Des 2026** — Atas permintaan, game terbuka layar penuh saat dites dari editor dan di build Windows; F11 berpindah ke jendela
- **25 Des 2026** — Atas permintaan, ditambah kamera first person dengan senjata dan tangan, auto aim dihapus, tembakan ditahan, dan peluru hanya mengejar iblis di depan pemain. Karakter diganti prajurit berkostum TNI dari Blender dengan animasi baru. `PROTOCOL` naik ke 10. Kamera atas 51 FPS, first person 44 FPS di PC uji. Belum dimainkan manusia
- **25 Des 2026** — Atas permintaan, 10 senjata fantasy dianimasikan di lobby dan arena, dan bereaksi saat menembak. FPS arena tidak turun; di lobby Pusaran Kraken 75 → 68 FPS. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, Godot 4.8, export template, dan Blender 4.5.18 LTS dipasang di PC uji. Skrip senjata Blender menghasilkan berkas yang sama persis dengan repositori. Build Windows dibuat ulang di 4.8. EEVEE dan Workbench crash di Intel HD 4600; Cycles CPU bisa
- **25 Des 2026** — Atas permintaan, game dioptimasi untuk HP dan APK 0.3.0 dipasang di Galaxy A53 5G. Penyebab lag utama: kunci 30 FPS dan tombol sentuh yang digambar ulang tiap frame. Tempur kini 57–60 FPS. Waktu buka masih lama
- **25 Des 2026** — Atas permintaan, 10 senjata fantasi didesain ulang dari nol dengan bentuk yang jauh lebih liar. Siluet senjata di HUD kini dibuat dari model 3D. FPS tempur tidak turun, halaman Senjata sedikit lebih berat (60–68 FPS). Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, 15 model senjata dibuat ulang di Blender: Klasik lebih realistis, Laut dan Arkana lebih fantasi, masing-masing dengan versi ringan untuk arena. FPS tempur hampir sama. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, iblis dipelankan sekitar 30% dan HP-nya dikecilkan 40–50%
- **25 Des 2026** — Atas permintaan, peluru kini berbelok mengejar iblis dan auto aim menembak sampai 75 m, juga ke iblis di luar layar dan di balik bangunan lewat jalur memutar. `PROTOCOL` naik ke 9. Wave awal jadi lebih mudah
- **25 Des 2026** — Atas permintaan, halaman Senjata dirombak menjadi gudang satu layar penuh bergaya Free Fire, dan grafik dipertajam. FPS tempur preset Seimbang turun dari 62 ke sekitar 50 di PC uji; preset Lancar tersedia bila ingin lebih mulus. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, proyek dipindah dari Godot 4.7.2 ke 4.8. Kode game tidak berubah dan semua tes yang diulang lulus. Build Windows belum dibuat ulang di 4.8
- **25 Des 2026** — Atas permintaan, iblis diperbanyak dan dipercepat (wave 1: 12 → 30, wave 10: 79 → 205), kecepatannya naik tiap wave, dan koin per iblis diturunkan. Pemain otomatis yang dulu tidak tersentuh sampai wave 14 kini tumbang di wave 6–8 pada 4 dari 9 percobaan. Galat acak pada tes tanpa layar diperbaiki
- **25 Des 2026** — Atas permintaan, bidikan menjadi otomatis dan tombol tembak menjadi ON/OFF. Permainan jadi jauh lebih mudah dan belum diseimbangkan. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, peluru semua senjata tembak sedikit mengejar iblis di dekat garis tembak, dan tembakan minigun tampil lebih menyebar. Versi LAN naik ke 8. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, skill tahap 4 keluar searah tembakan, dan semua pemain mulai dari senjata tahap 1 lalu upgrade bertahap. Versi LAN naik ke 7. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, tiap senjata tahap 4 punya skill otomatis: Hujan Roket, Amukan Kraken, dan Panen Arwah. Suara game dilengkapi, termasuk suara skill, benturan peluru, dan menu. Versi LAN naik ke 6. Belum dicoba di HP, dan suara baru belum didengar manusia
- **25 Des 2026** — Atas permintaan, senjata sebelum tema laut dikembalikan sebagai keluarga Klasik, dan lima senjata Arkana baru bisa dibeli dengan koin tabungan. Semua senjata bisa dipilih dan dicampur per kelas. Versi LAN naik ke 5. Belum dicoba di HP
- **25 Des 2026** — Atas permintaan, tiap halaman lobby punya ruang sendiri: Senjata di gudang senjata laut, Latihan di lorong tembak bawah tanah, Rekor di aula marmer; Beranda tetap di pemakaman. Piala dan sasaran latihan diganti model baru. Belum dicoba di HP
- **24 Des 2026** — Atas permintaan, senjata awal bisa dipilih di lobby dan semua senjata yang dimiliki bisa diganti kapan saja saat bermain (tombol 1–5, roda mouse, tombol sentuh)
- **24 Des 2026** — Semua senjata diganti tema laut fantasy atas permintaan: model, nama, efek air, dan suara baru. Angka permainan tidak berubah. FPS tempur 74–75, sebelumnya 71–72
- **23 Des 2026** — Atas permintaan, peluru menembus iblis dan seluruh UI dirombak: panel logam gelap, huruf Oswald, tab di atas, tombol sentuh berikon, pengaturan per bagian. Belum dicoba di HP.
- **23 Des 2026** — Game punya dua bahasa, Indonesia dan Inggris, atas permintaan; seluruh kalimat ditulis ulang agar luwes dan profesional. Pesan LAN tampil dalam bahasa tiap pemain. Belum dibaca oleh penutur asli bahasa Inggris.
- **23 Des 2026** — Semua suara diganti rekaman CC0: senjata asli, iblis, langkah, lonceng, angin malam, dan musik. Belum didengar langsung oleh penguji.
- **23 Des 2026** — Dioptimasi lagi karena masih terasa berat: diukur di layar penuh, tempur 34 → 75 FPS dan lobby 29 → 65 FPS di PC uji. Belum diukur di HP.
- **23 Des 2026** — Tampilan seluruh game dirombak atas permintaan agar lebih realistis dan lebih ringan: tanah, cahaya, tekstur, iblis, dan HUD baru. Draw call turun dari sekitar 560 ke 264. Belum diukur di HP.
- **23 Des 2026** — HP semua iblis diturunkan sekitar 35–40% dan naik lebih pelan per wave; jumlah, kecepatan muncul, dan ukuran kelompok dinaikkan lagi atas permintaan; batas di layar 48 → 56.
- **23 Des 2026** — Atas permintaan, makin lama wave makin ramai: jumlah iblis bertambah makin cepat, jeda muncul turun lebih tajam, keluar berkelompok sampai 4, dan batas hidup bersamaan naik lebih cepat ke 48. Wave 1 tetap. Koin yang didapat ikut bertambah sehingga senjata lebih cepat terbeli; belum diseimbangkan lewat playtest.
- **23 Des 2026** — Musuh diganti dari zombie menjadi iblis atas permintaan: Imp, Anjing Neraka, Ksatria Neraka, Raja Iblis, dengan model dan animasi baru, suara geraman lebih berat, serta efek mati terbakar. Peta, senjata, dan angka permainan tidak berubah. Ini menggantikan tema zombie di catatan desain.
- **23 Des 2026** — Diperbaiki: game membeku 350–600 ms setiap bangunan menjadi tembus pandang. Penyebabnya material transparan dibuat lalu dibuang lagi sehingga shader dikompilasi ulang. Sekarang material disimpan dan disiapkan saat persiapan; hasil ukur di PC uji 23–47 ms (frame biasa ±23 ms).
- **22 Des 2026** — Efek tembakan dibuat ulang dan game dioptimasi atas permintaan (rincian di bagian Efek tembakan, Optimasi, dan Bug yang diperbaiki). Proyek dikirim ke GitHub.
- **22 Des 2026** — Senjata dibuat 4 tahap atas permintaan: pistol → shotgun → rifle → minigun (senjata baru), dibeli dengan koin hasil membunuh zombie langsung saat bermain. Shotgun dan rifle tidak lagi dijual di toko; harga shotgun 750 → 400; "Cash" di layar menjadi "koin". Harga dan damage belum diseimbangkan lewat playtest.
- **22 Des 2026** — Peta lama Foundry dihapus dari game atas permintaan: berkas arena diganti menjadi `cemetery.gd` / `Cemetery.tscn`, latar hanggar lobby diganti pemakaman, screenshot lama dibuang. Catatan peta lengkap dibuat di [[17 Peta Pemakaman]].
- **22 Des 2026** — Peta diganti menjadi pemakaman malam atas permintaan: kapel gotik, mausoleum, kubah makam bermalaikat, petak makam berpagar, deretan nisan, pohon mati, lentera, gerbang besi. Ukuran penghalang utama tetap sama; ditambah penghalang nisan rendah. Bangunan tembus pandang saat menutupi pemain atau zombie. Model dibuat lewat kode. Menggantikan tema bengkel Foundry di catatan desain.
- **22 Des 2026** — Tombol Skip Wave (G / SKIP): wave berikutnya langsung datang dan zombie berdatangan terus tanpa jeda belanja sampai dimatikan. Wave yang jumlah zombienya sudah dihabisi tetap dihitung dan dibayar, pemain gugur kembali. Di LAN berlaku untuk seluruh tim.
- **22 Des 2026** — Isi ulang dihapus atas permintaan: peluru semua senjata tak terbatas, tombol R/ISI, opsi isi ulang otomatis, dan barang amunisi di toko dibuang. Ini menggantikan aturan magasin di catatan desain.
- **22 Des 2026** — Lobby dibuat 3D satu layar penuh bergaya battle royale atas permintaan (desain sendiri): hanggar, operator di tengah, tim berdiri bersama, kamera meluncur antar halaman, tombol Siap besar di kanan bawah. Belum diukur di HP.
- **22 Des 2026** — Model karakter dan senjata dibangun ulang atas permintaan agar lebih realistis: bentuk melengkung, detail (rel, magasin, popor kayu, rompi, helm, wajah, jari), loreng dan serat kayu. Dipakai di menu dan di arena. Zombie belum diubah.
- **22 Des 2026** — Menu persiapan dibuat bergaya 3D atas permintaan: barang tampil sebagai model, halaman bergeser. Ini menggantikan arahan ilustrasi 2D tanpa render 3D di [[01 Lobby dan Persiapan]]. Performa jendela 3D di HP belum diukur.
- **22 Des 2026** — Lobby 3D diganti menu 2D penuh sesuai [[Prompt Eksekusi Claude - Lobby UI 2D]]. Latihan menjadi simulator di dalam menu. Screenshot di `docs/screenshots/`.
- **22 Des 2026** — Sudut pandang diubah atas permintaan: dari orang pertama menjadi **tampilan atas 2.5D** (kamera miring 62°, jarak bisa diatur di Setelan).
  - Dinding dan mesin digambar setinggi 1.5 m supaya tidak menutupi pemain dan zombie. Collider tidak berubah.
  - PC: bidik mengikuti kursor, gerak WASD mengikuti arah layar.
  - Sentuh: tahan TEMBAK = bidik otomatis ke zombie terdekat yang terlihat, geser untuk mengarahkan sendiri.
  - Headshot tidak ada lagi karena peluru terbang mendatar setinggi badan.
  - Menggantikan ketentuan orang pertama di [[Prompt Lengkap Claude - EVERHOSTILE Godot 4]].
- **22 Des 2026** — Sistem tembak diubah atas permintaan: semua senjata otomatis dan jauh lebih cepat, magasin dan cadangan diperbesar, isi ulang dipercepat. Ini menggantikan angka senjata di [[Prompt Lengkap Claude - EVERHOSTILE Godot 4]]. Damage dan harga tidak berubah, jadi game menjadi lebih mudah dan perlu diseimbangkan setelah playtest.
- **22 Des 2026** — Proyek dibangun dari proyek kosong sampai solo + LAN teruji di PC. Build Windows dibuat. Android ditunda.
