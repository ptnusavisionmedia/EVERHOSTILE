# 16 — Progres pengembangan EVERHOSTILE

> [!info] Ringkasan per 23 Desember 2026
> Game **bisa dimainkan di PC** (F5 dan build Windows). Solo lengkap dan co-op LAN lulus tes otomatis. **APK Android belum ada** (ditunda, JDK dan Android SDK belum dipasang). Belum ada playtest manusia yang dicatat.

Versi: 0.2.0 • Godot 4.7.2 stable • GDScript • renderer Compatibility
Acuan: [[Prompt Lengkap Claude - EVERHOSTILE Godot 4]] • Peta: [[17 Peta Pemakaman]]

![[01_solo.png]]

## 0. Sekilas keadaan sekarang

| Bagian | Keadaan |
|---|---|
| Jenis game | Survival melawan iblis tanpa akhir, tampilan atas 2.5D (awalnya dirancang sebagai FPS zombie) |
| Platform | Windows bisa dimainkan; Android belum dibuat |
| Mode | Solo (offline) dan co-op LAN 2–8 pemain |
| Peta | 1 peta: pemakaman malam ([[17 Peta Pemakaman]]) |
| Senjata | 4 tahap (pistol, shotgun, rifle, minigun) + pisau |
| Musuh | 4 jenis iblis: Imp, Anjing Neraka, Ksatria Neraka, Raja Iblis |
| Mata uang | koin, hanya berlaku dalam satu pertandingan |
| Bahasa | Indonesia |

![[14_pemakaman.png]]

## 1. Status tahap M0–M6

| Tahap | Isi | Status | Yang masih kurang |
|---|---|---|---|
| M0 Fondasi | proyek, kamera, karakter, input sentuh, setelan | Teruji di PC | APK di HP |
| M1 Lobby | lobby 3D satu layar | Teruji di PC | uji di HP |
| M2 Solo lengkap | iblis, senjata, wave, kalah, reset | Teruji otomatis | playtest manusia |
| M3 Variasi | latihan, shotgun, rifle, upgrade, gerbang, 4 jenis iblis | Selesai ditulis | tembakan shotgun/rifle di dunia 3D belum diuji khusus |
| M4 LAN | host, join, sinkronisasi, revive, penonton, putus | Teruji 2–4 proses di 1 komputer | 2 perangkat, 8 pemain sungguhan |
| M5 Presentasi | model, peta, audio, setelan, rekor, editor sentuh | Versi dasar | animasi lebih halus, ikon, getaran |
| M6 Kandidat rilis | profil performa, ekspor | Ekspor Windows jadi | ekspor Android, profil di HP |

## 2. Fitur yang sudah ada

### Alur pertandingan
- [x] Lobby → Siap → hitung mundur (20 dtk, 5 dtk bila semua siap) → persiapan 10 dtk
- [x] Wave → toko 20 dtk → wave berikutnya; upgrade senjata kapan saja, tanpa batas
- [x] **Skip Wave** (tombol G / SKIP): wave berikutnya langsung datang, iblis datang terus tanpa jeda sampai dimatikan; bonus dan rekor wave tetap dihitung; pemain gugur hidup lagi tiap satu wave lewat; di LAN berlaku untuk seluruh tim
- [x] Kalah → hasil (otomatis kembali 12 dtk) → lobby
- [x] Rekor Solo dan Co-op terpisah
- [x] Pengunjung bisa menonton dan kembali ke menu

### Cara bermain, urut dari awal
1. Buka game: tampil lobby 3D. Pilih **Solo** atau **LAN**, tekan **Siap**.
2. Hitung mundur, lalu 10 detik persiapan di tengah pemakaman.
3. Iblis keluar dari gerbang G1 dan G2. Gerbang G3 terbuka di wave 5, G4 di wave 10.
4. Tembak iblis untuk mendapat koin. Tekan **Q** / **UPGRADE** bila koin cukup untuk senjata berikutnya.
5. Wave habis: bonus koin, lalu toko 20 detik (HP dan upgrade damage). Pemain yang gugur hidup lagi.
6. Ingin lebih menantang: **Skip Wave** (G / SKIP).
7. HP habis: down 30 detik, bisa di-revive rekan. Semua tumbang = kalah.
8. Layar hasil, rekor disimpan, kembali ke lobby.

![[13_arena_sentuh.png]]

### Layar saat bermain (HUD)
- Atas tengah: nomor wave dan sisa iblis
- Kanan atas: waktu dan jumlah koin
- Kiri bawah: HP dan stamina
- Kanan bawah: tahap senjata, nama senjata, peluru ∞
- Bawah tengah: tombol upgrade (menyala bila koin cukup)
- Tengah atas: tombol skip wave dan pesan kejadian
- Panah ancaman, penanda kena, dan cincin revive

### Lobby 3D
- [x] Latar pemakaman malam, operator di panggung bercahaya (bisa diseret untuk memutar), rekan tim berdiri di sampingnya sampai 8 orang
- [x] Kiri atas: nama dan rekor. Kiri: menu berikon Beranda, Senjata, Latihan, Rekor
- [x] Kanan bawah: panel tim, pilihan Solo/LAN, tombol Siap besar
- [x] Senjata: kamera meluncur ke model 3D berputar dan batang statistik
- [x] Latihan: jalur tembak tanpa hadiah untuk semua senjata termasuk minigun. Rekor: dua piala

![[04_weapons.png]]
![[05_lan_penuh.png]]

### Peta pemakaman
Rincian lengkap di [[17 Peta Pemakaman]]: kapel, 2 mausoleum, 2 kubah makam, 2 petak keluarga, 2 teras makam, 38 nisan berdiri, 4 gerbang, pohon mati, lentera. Bangunan tembus pandang saat menutupi pemain.

### Kamera dan kontrol
- [x] Tampilan atas 2.5D (miring 62°, jarak bisa diatur)
- [x] PC: WASD gerak, mouse bidik, klik kiri tahan untuk menembak, Shift lari, 1/2/3 senjata, E revive, B toko, G skip wave, Esc menu
- [x] Sentuh: joystick, tembak sambil geser bidik (otomatis ke iblis terdekat), bidik, lari, slot, aksi, belanja, skip, menu
- [x] Tata letak kidal, tombol bisa dipindah, transparansi, skala UI, kontras tinggi

| Aksi | PC | HP |
|---|---|---|
| Gerak | WASD | joystick kiri |
| Bidik | gerakkan mouse | geser dari tombol tembak |
| Tembak (otomatis) | tahan klik kiri | tahan TEMBAK |
| Lari | Shift | LARI |
| Ganti senjata | 1 pistol, 2 senjata utama, 3 pisau | tombol slot |
| Upgrade senjata | Q | NAIK |
| Revive | tahan E | tahan REVIVE |
| Toko (saat jeda) | B | BELANJA |
| Skip wave | G | SKIP |
| Menu / jeda | Esc | MENU |

Kecepatan pemain: jalan 4,2 • lari 6,0 • merangkak saat down 0,9 (m/dtk).

### Setelan yang bisa diubah
Nama pemain, sensitivitas, jarak kamera (14–28), volume utama/musik/efek, guncangan kamera, kurangi kilatan, preset grafis (Hemat, Seimbang, Lancar), skala UI (80–140%), transparansi tombol sentuh, tata letak kidal, kontras tinggi, dan beberapa pilihan kontrol sentuh.

### Karakter dan senjata
- [x] Operator: seragam loreng, rompi, ransel, helm, wajah, sarung tangan, sepatu bot; warna berbeda tiap pemain; senjata di tangan ikut berganti
- [x] Pistol, shotgun, rifle, minigun (6 laras, kotak peluru), pisau dengan detail (rel, teropong, magasin, popor kayu, bilah bergerigi)

### Efek tembakan
![[18_efek_tembakan.png]]
![[19_efek_dekat.png]]

| Efek | Isi |
|---|---|
| Kilatan laras | lidah api bercabang, pendar, dan cahaya sesaat yang menerangi sekitar; makin besar untuk shotgun dan minigun |
| Jejak peluru | peluru terlihat melesat dari laras ke sasaran |
| Selongsong | terlontar ke samping, jatuh, dan memantul; merah untuk shotgun |
| Asap | kepulan tipis di mulut laras |
| Kena batu atau besi | percikan api, kilat kecil, debu |
| Kena iblis | semburan darah, lebih besar bila kena kepala |
| Iblis mati | semburan dan genangan di tanah yang memudar |
| Hantaman Raja Iblis | cincin debu dan puing |
| Senjata | badan terdorong mundur, kamera berguncang sesuai senjata, pisau diayun |

- Senjata operator kini diarahkan lurus ke depan saat bermain, searah peluru
- Garis bidik dibuat tipis dan hilang saat menembak
- Opsi **kurangi kilatan** mematikan kilatan dan cahaya; preset **Hemat** mengurangi partikel

### Optimasi

| Yang dikerjakan | Alasan |
|---|---|
| Efek memakai MultiMesh berkapasitas tetap, tanpa membuat objek saat menembak | minigun menembak ±22 kali per detik |
| Iblis digambar dari mesh bersama dengan warna di vertex | jauh lebih sedikit draw call |
| Material polos pada model digabung | sama |
| Bayangan karakter diganti bulatan bayangan | bayangan asli tiap iblis mahal |
| Bayangan bulan: 1 peta 2048, bukan 4 pembagian 4096 | beban GPU |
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

Belum 60 FPS stabil pada keadaan paling berat di PC ini. Belum diukur di HP.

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

### Iblis
![[20_iblis.png]]

| Jenis | Wujud | HP dasar | Kecepatan | Damage / jeda serang | Koin |
|---|---|---:|---:|---|---:|
| Imp | iblis merah kecil bertanduk, bersayap, berekor | 100 | 2,4 | 15 / 1,6 dtk | 25 |
| Anjing Neraka | berkaki empat, surai dan retakan bara; mendongak lalu menerkam | 65 | 5,1 | 10 / 1,2 dtk | 35 |
| Ksatria Neraka | berzirah, helm bermata bara, pedang besar, jubah robek (dada tahan 35%) | 220 | 2,1 | 25 / 2 dtk | 50 |
| Raja Iblis | raksasa ungu bertanduk mahkota, sayap lebar, inti api di dada | 1200 × skala | 2,7 | 40 / 4 dtk, area 3 m | 250 |

- Jumlah iblis biasa per wave: (8 + 4 × (wave − 1) + (wave − 1)² ÷ 10) × (1 + 0,5 × (pemain − 1)); pembagian dibulatkan ke bawah, hasil akhir ke atas
- Hidup bersamaan: 16 + 4 × (pemain − 1) + 2 × (wave − 1), paling banyak 48
- Keluar sekaligus: 1 di wave 1–5, lalu 2, 3, dan 4 (mulai wave 16)
- Anjing Neraka mulai wave 5, Ksatria mulai wave 10, Raja Iblis tiap kelipatan 10
- HP naik 6% per wave
- Bonus selesai wave: 150 + 10 × wave, paling banyak 400 koin
- Jeda muncul: 1,1 dtk di wave 1, turun 10% tiap wave (solo), paling cepat 0,12 dtk

| Wave (solo) | 1 | 5 | 10 | 15 | 20 | 30 |
|---|---:|---:|---:|---:|---:|---:|
| Iblis biasa | 8 | 25 | 52 | 83 | 120 | 208 |
| Jeda muncul (dtk) | 1,10 | 0,72 | 0,43 | 0,25 | 0,15 | 0,12 |
| Keluar sekaligus | 1 | 1 | 2 | 3 | 4 | 4 |
| Hidup bersamaan | 16 | 24 | 34 | 44 | 48 | 48 |
- Saat mati, iblis terbakar jadi bara dan abu lalu meninggalkan bekas hangus
- Model dibuat lewat kode (`scripts/demon_models.gd`), ±1.400–2.600 segitiga per iblis; kotak kena sama dengan sebelumnya, jadi keseimbangan tidak berubah
- Hasil ukur uji berat (8 pemain, 48 iblis, minigun): 43 FPS preset Seimbang, 46 FPS preset Lancar (dengan iblis sebelumnya 46–54)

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
| 1 | 8 | 0 | 0 | 0 | 360 | 360 |
| 2 | 12 | 0 | 0 | 0 | 470 | 830 |
| 3 | 16 | 0 | 0 | 0 | 580 | 1.410 |
| 4 | 20 | 0 | 0 | 0 | 690 | 2.100 |
| 5 | 20 | 5 | 0 | 0 | 875 | 2.975 |
| 6 | 24 | 6 | 0 | 0 | 1.020 | 3.995 |
| 7 | 28 | 7 | 0 | 0 | 1.165 | 5.160 |
| 8 | 32 | 8 | 0 | 0 | 1.310 | 6.470 |
| 9 | 37 | 9 | 0 | 0 | 1.480 | 7.950 |
| 10 | 37 | 10 | 5 | 1 | 2.025 | 9.975 |
| 15 | 59 | 16 | 8 | 0 | 2.735 | 21.655 |
| 20 | 72 | 30 | 18 | 1 | 4.350 | 39.145 |

**Perkiraan kapan senjata terbeli** (solo, tanpa belanja lain): shotgun di wave 2, rifle di wave 4, minigun di wave 7. Jika membeli upgrade damage atau HP, mundur beberapa wave.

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
- [ ] Minigun terbeli di wave 7: terlalu cepat atau tidak
- [ ] Lama satu wave di wave 20 ke atas (120+ iblis) masih nyaman
- [ ] Co-op 8 pemain: wave 30 berisi 936 iblis, kemungkinan terlalu panjang

### Senjata 4 tahap dan toko
Semua senjata **otomatis selama tombol ditahan**, peluru **tak terbatas**. Koin didapat dari membunuh iblis (dan bonus wave). Upgrade bisa dilakukan **kapan saja saat bermain** (tombol Q / UPGRADE, di HP tombol NAIK), berurutan:

| Tahap | Senjata | Damage | Jeda tembak | Jangkauan | Harga |
|---:|---|---|---|---|---:|
| 1 | Pistol | 34 | 0,115 dtk | 75 m | awal |
| 2 | Shotgun | 8 × 16 | 0,33 dtk | 18 m | 400 |
| 3 | Rifle | 27 | 0,065 dtk | 75 m | 1200 |
| 4 | Minigun | 32 | 0,045 dtk | 75 m | 3000 |

Pisau (45 damage) selalu tersedia sebagai senjata samping. Pistol tetap bisa dipilih (tombol 1), senjata tahap tertinggi di tombol 2. Tahap senjata kembali ke 1 setiap pertandingan baru.

Toko saat jeda: pulihkan 40 HP 100, upgrade damage I (+20%) 600, II (+40%) 1200.

### Co-op LAN
- [x] UDP 24580, host + 7 client, host berwenang atas damage dan koin
- [x] Down 30 dtk, revive tahan 4 dtk dalam 1,8 m
- [x] Assist: minimal 20% HP target mendapat 40% nilai kill
- [x] Cek versi, sesi penuh, host keluar → kembali ke solo

## 3. Hasil pengujian terakhir (23 Des 2026)

Tes aturan, alur, lobby, LAN 2 proses, uji tahan, dan build Windows dijalankan ulang 23 Desember setelah perubahan iblis dan wave. Lobby LAN 4 proses dan beban terakhir dijalankan 22 Desember.

| Tes | Hasil |
|---|---|
| Aturan (`tests/run_tests.gd`) | 96 / 96 lulus |
| Alur penuh (`tests/integration.gd`) | 40 / 40 lulus |
| Lobby (`tests/lobby_test.gd`) | 35 / 35 lulus |
| LAN 2 proses | host dan client lulus, termasuk client menerima efek tembakan |
| Lobby LAN 4 proses | lulus |
| Uji tahan 6 pertandingan berturut-turut | tanpa error; jumlah node kembali sama di lobby, tanpa node yatim, memori tetap |
| Beban 8 peserta, wave 30, 48 NPC | physics p95 5,5–8,8 ms |
| Build Windows | jalan 300 frame tanpa error skrip |

Tidak ada tes yang bisa menjamin bebas bug sepenuhnya; playtest manusia tetap diperlukan. Status per ID skenario: `docs/TESTS.md`.

## 4. Perbedaan dari catatan desain (atas permintaan)

| Desain awal | Sekarang |
|---|---|
| Sudut pandang orang pertama | tampilan atas 2.5D |
| Magasin, cadangan, isi ulang | peluru tak terbatas |
| Lobby 2D tanpa render 3D | lobby 3D satu layar |
| Arena bengkel Foundry | peta pemakaman |
| Tidak ada skip wave | ada |

## 5. Keputusan teknis
- Aturan pertandingan di `scripts/match_sim.gd`, dipakai sama oleh solo dan host
- Angka balancing di `scripts/config.gd`
- Semua model, tekstur, dan suara dibuat lewat kode, tanpa aset luar
- Client memprediksi geraknya sendiri, host mengoreksi

## 6. Susunan berkas proyek

| Berkas | Tugas |
|---|---|
| `scripts/config.gd` | angka senjata, iblis, harga, rumus wave |
| `scripts/match_sim.gd` | aturan pertandingan, koin, upgrade, skip wave |
| `scripts/game.gd` | dunia 3D, input, tembakan, AI, sinkronisasi |
| `scripts/player.gd` | pemain dan gerak |
| `scripts/enemy.gd`, `demon_models.gd` | iblis: perilaku, animasi, dan model |
| `scripts/net.gd` | jaringan LAN |
| `scripts/cemetery.gd`, `cemetery_kit.gd` | peta dan model bangunan |
| `scripts/gate.gd`, `occluder.gd` | gerbang dan bangunan tembus pandang |
| `scripts/topdown.gd` | kamera atas |
| `scripts/build.gd`, `audio.gd` | bentuk dasar dan suara sintetis |
| `scripts/effects.gd` | semua efek tempur dan bayangan karakter |
| `scripts/profile_store.gd` | rekor dan setelan (JSON dengan cadangan) |
| `scripts/ui/hud.gd`, `reticle.gd` | layar saat bermain dan panel |
| `scripts/ui/touch.gd` | kontrol sentuh |
| `scripts/ui/shop_panel.gd`, `results_panel.gd` | toko dan hasil |
| `scripts/ui/lobby_screen.gd`, `pages.gd`, `nav_icon.gd`, `ui_kit.gd` | tampilan menu |
| `scripts/ui/stage3d.gd`, `view3d.gd` | latar 3D lobby |
| `scripts/ui/models3d.gd`, `model_kit.gd` | model operator dan senjata |
| `scripts/ui/training_panel.gd` | latihan |
| `tests/` | tes aturan, alur, lobby, LAN, beban, screenshot |

### Cara menjalankan tes
Dari folder proyek, dengan `godot` berupa Godot 4.7.2 versi console:

```powershell
godot --headless --path . -s tests/run_tests.gd
```

## 7. Batasan yang diketahui
- [ ] APK belum dibuat (ditunda atas permintaan)
- [ ] Belum ada tes di HP dan multi-sentuh asli
- [ ] Belum playtest manusia yang dicatat; tanpa isi ulang game menjadi lebih mudah dan perlu diseimbangkan
- [ ] LAN belum diuji antar perangkat; skip wave dari client belum diuji khusus
- [ ] Animasi masih sederhana
- [ ] Model iblis buatan kode, bukan model seniman; tanpa animasi serang khusus per senjata Ksatria
- [ ] Uji berat 43–46 FPS di PC uji, belum 60; belum diukur di HP
- [ ] Kotak kena tidak mengikuti bentuk baru (tanduk, sayap, moncong tidak bisa ditembak)
- [ ] Muat awal game beberapa detik (membuat model dan tekstur)
- [ ] Editor sentuh belum bisa mengubah ukuran per tombol; belum ada getaran
- [ ] Ikon bawaan Godot; nama paket Android masih contoh `id.contoh.everhostile`

## 8. Langkah berikutnya
1. Playtest di PC, catat yang janggal
2. Playtest tampilan iblis: mudah dibedakan atau tidak, lalu suara lingkungan pemakaman
3. Uji LAN dengan dua komputer
4. Pasang JDK 17 + Android SDK saat disetujui, ekspor APK, jalankan uji [[15 Android dan Kontrol Sentuh]]
5. Seimbangkan angka dari hasil playtest ([[14 Uji dan Rilis]])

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
