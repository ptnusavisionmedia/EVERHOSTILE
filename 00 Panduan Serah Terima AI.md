# 00 — Panduan serah terima untuk AI berikutnya

> [!important] Baca ini lebih dulu
> Keadaan per **28 Desember 2026**. Catatan ini menjelaskan cara kerja game, cara mendesainnya, dan apa yang belum selesai. Kalau catatan lama berbeda dengan kode, **kode yang benar**.

Terkait: [[16 Progres Pengembangan]] • [[17 Peta Pemakaman]] • [[18 Aturan Desain Map dan Senjata Baru]] • [[19 Peta Neraka]] • [[Konsep Game]]

## 1. Game ini apa

**EVERHOSTILE**: game bertahan melawan gerombolan musuh tanpa batas. Tujuan pemain satu: bertahan selama mungkin. Tidak ada cerita, misi, atau wave terakhir.

| Hal | Isi |
|---|---|
| Engine | Godot **4.8 stable**, GDScript, renderer Compatibility. Jangan buka dengan 4.7 (setelan `.import` terhapus) |
| Platform | Android (utama) dan Windows |
| Kamera | atas 2.5D (utama) dan first person, bisa diganti |
| Mode | solo offline dan co-op LAN 2–8 pemain |
| Bahasa | Indonesia dan Inggris, keduanya wajib lengkap |
| Versi | APK 0.4.0, protokol LAN `Cfg.PROTOCOL = 15`, paket `id.contoh.everhostile` (masih contoh) |
| Repositori | https://github.com/ptnusavisionmedia/EVERHOSTILE, cabang `main` |

### Alur pertandingan

Lobby → Siap → hitung mundur (5 dtk solo, 20 dtk tim) → persiapan arena 10 dtk → wave → jeda 5 dtk (`SHOP` di kode, tanpa toko) → wave berikutnya → semua gugur → hasil → lobby.

Catatan lama yang menyebut jeda 20 detik, arena Foundry, magasin, atau toko **sudah tidak berlaku**.

### Aturan inti

- Peluru tak terbatas, tembakan ditahan, **tanpa bidik otomatis**. Pelurunya yang mengejar musuh di dekat garis tembak (`seeker.gd`, `homing.gd`) dan menembus beberapa musuh.
- Koin: hanya untuk satu pertandingan, dipakai menaikkan tahap senjata dan HP.
- Token zombie (Pemakaman) dan token iblis (Neraka): ditabung di profil, dipakai membeli senjata di lobby.
- Semua pemain mulai dari senjata tahap 1: pistol → shotgun → rifle → minigun.
- Host berwenang penuh di LAN; klien hanya mengirim permintaan.

## 2. Senjata

Pegangan: **semua pistol dipegang satu tangan** (kanan); shotgun, rifle, minigun dua tangan. Pistol Iblis tahap 1 ("Pakta Darah") sengaja dibuat seram dan ramai, atas permintaan pemilik.

Id = `keluarga_kelas` (contoh `demon_rifle`). Keluarga Laut memakai nama kelas saja (`rifle`). Semua angka ada di `scripts/config.gd`.

| Keluarga | Status | Cara dapat | Harga tahap 1–4 |
|---|---|---|---|
| Klasik | terbuka | gratis, senjata bawaan (`Cfg.STARTER`) | – |
| Laut | **Coming Soon** (`Cfg.SOON`) | tidak bisa dibeli, dipakai, atau dicoba | – |
| Undead | terbuka | token zombie | 200, 450, 800, 1.500 |
| Iblis | terbuka | token iblis | 350, 700, 1.200, 2.200 |

Skill otomatis senjata tahap 4: Hujan Roket (Klasik), Amukan Kraken (Laut), Kebangkitan Raja Kubur (Undead), Tatapan Gerhana (Iblis). Diatur di `Cfg.SKILLS` dan `scripts/skills.gd`.

Membuka Laut lagi: hapus `"sea"` dari `Cfg.SOON`, lalu sesuaikan tes yang memeriksa Coming Soon (`run_tests.gd`, `lobby_test.gd`).

### Perilaku yang baru diputuskan (jangan dikembalikan)

- **Membidik di first person tidak melambatkan** dan tetap bisa sambil lari (`ADS_SPEED` sudah dihapus).
- **Skip Wave**: selama menyala, wave naik tiap 5 detik (`Cfg.RUSH_INTERVAL`) tanpa menunggu kill.
- **Layar sentuh, kamera atas**: stik gerak di kiri, stik arah tembak di kanan bawah (hanya mengubah arah), tombol TEMBAK di atasnya.

## 3. Cara mendesain game ini

### 3.1 Aturan tetap untuk peta dan senjata baru

Dari [[18 Aturan Desain Map dan Senjata Baru]]: **jangan meniru model yang sudah ada. Yang ditiru hanya art style-nya.**

- Denah, landmark, hiasan, musuh, dan senjata harus baru, lebih fantasy, dan berbeda satu sama lain.
- Siluet lama yang masih dikenali = rancang ulang. Ganti warna saja tidak dihitung.
- Hiasan harus sesuai tema (Pusaran Kraken yang diberi tulang ditolak; senjata Iblis versi pertama ditolak karena konsepnya sama dengan Undead).
- Sebelum selesai: bandingkan dengan yang lama, lihat dari kamera atas dan first person, ukur FPS, pastikan semua titik bangkit terjangkau.

### 3.2 Gaya visual

- Kartun/toon berwarna cerah, tiga tingkat cahaya, garis tinta. Bahan menghitung cahayanya sendiri (`scripts/look.gd`, `shaders/`), tanpa lampu atau bayangan langsung.
- Cahaya lentera dan bayangan bangunan **dipanggang** (`tools/bake_arena.gd`), bukan dihitung tiap frame.
- Model dibuat lewat skrip: Blender (`tools/blender/`) lalu diimpor (`tools/import_*.gd`), atau dibentuk kode (`model_kit.gd`, `cemetery_kit.gd`, `hell.gd`). Jangan mengedit hasil impor dengan tangan.
- Suara dan musik dari rekaman CC0, dicatat di `docs/assets.md`.

### 3.3 Antarmuka lobby (desain minimalis, disetujui 27 Des 2026)

Prinsip: **semua elemen menempel di tepi, tengah layar kosong, tidak ada yang bertumpuk.** HUD saat bertempur terpisah dan tidak termasuk perubahan ini.

```text
┌──────────────────────────────────────────────┐
│ EVERHOSTILE      ⌂  ⚔  ◎  🏆     nama  ID ⚙ │
│ isi halaman          (kosong: karakter,      │
│ (kolom tipis)        senjata, atau latar)    │
│ pilihan kecil                    👤 ⋔ [SIAP] │
└──────────────────────────────────────────────┘
```

| Halaman | Isi | Berkas |
|---|---|---|
| Beranda | chip token di kiri atas; nama peta, dua tombol peta, empat ikon senjata di bawah | `pages.gd` → `Home` |
| Senjata | layar penuh: ikon kelas di kiri, model di tengah, panel statistik tipis di kanan, empat kartu keluarga di bawah, tombol Pakai di kanan bawah | `pages.gd` → `Weapons` |
| Latihan | ikon senjata dan keluarga di atas, angka hasil satu baris, tombol tembak dan jarak di bawah | `training_panel.gd` |
| Rekor | judul kecil, lencana wave (layar tinggi), dua kartu kecil di bawah | `pages.gd` → `Records` |
| Kerangka | bilah atas, kolom kanan (panel tim LAN, mode, Siap) | `lobby_screen.gd` |

Aturan saat menambah UI:

- Target sentuh minimal **48 unit**. Ikon tanpa tulisan wajib punya `tooltip_text`.
- Ukuran UI mengikuti ukuran fisik layar (`fit.gd`). Uji di **760×390** (HP kecil), **948×427** (Galaxy A53), dan **1280×720** (PC).
- Lebar deretan dihitung dari **jumlah isinya** (pernah salah: lebar kartu dibagi 3 padahal keluarganya 4, sehingga tombol Pakai tertimpa).
- Label panjang di kolom sempit diberi `autowrap_mode`, kalau tidak kolomnya melebar dan menimpa tetangganya.
- Semua teks lewat `Txt` (`scripts/txt.gd`) dalam dua bahasa. Kunci yang tidak dipakai lagi harus dihapus, karena `language_test.gd` menggagalkannya.
- Warna, huruf, panel, dan tombol diambil dari `ui_kit.gd`.

### 3.4 Prajurit dan animasi lobby

Prajurit (`scripts/soldier_rig.gd`) punya dua cara bergerak:

| Dipakai di | Sumber gerak |
|---|---|
| Arena dan tangan first person (`calm = false`) | rumus di `soldier_rig.gd` (jalan, lari, bidik) |
| Lobby (`calm = true`) | loop 10 detik yang di-keyframe di Blender |

**Alur animasi lobby** (satu loop per kelas: pistol, shotgun, rifle, minigun):

```powershell
blender -b --factory-startup -P tools/blender/lobby_anim.py -- D:/keluaran
godot --headless --path . -s tools/import_lobby.gd -- D:/keluaran
```

- Hasil: `assets/soldier/lobby_*.res`. Blender juga menyimpan `*.blend` di folder keluaran untuk dibuka dan dilihat; sumber kebenarannya tetap skrip.
- Kaki: IK Blender dengan **pole target** di depan lutut (tanpa itu lutut masuk ke dalam). Lutut dibiarkan hampir lurus dan jarak kaki selebar bahu.
- Yang direkam: putaran tulang badan, kaki, lengan bebas, serta letak senjata. **Tangan yang memegang senjata tidak direkam**: dicari di game dengan IK dari `Models3D.hold_of(id)`, jadi satu animasi pas untuk 12 senjata.
- Mengubah pose senjata: ubah angka di fungsi `pistol`/`rifle`/`shotgun`/`minigun`. Tiap kunci = (detik, (letak genggaman kanan, pitch, yaw), roll). Sumbu game: x = kanan prajurit, y = atas, -z = depan; yaw positif memutar moncong menyilang ke kiri prajurit.

**Jebakan yang sudah pernah kena:**

1. Kamera lobby melihat dari **sisi kiri prajurit** (prajurit diputar `PI - 0,3`). Moncong dengan yaw sekitar 0,7–0,9 menunjuk lensa dan terlihat menggumpal. Pakai yaw 1,2–1,5.
2. Senjata Iblis besar: kalau diangkat terlalu tinggi menutupi muka.
3. Nilai pose **hanya lewat kamera lobby asli**, bukan render terpisah:

```powershell
godot --path . -s tests/lobby_poses.gd -- D:/keluaran/pose.png
```

4. Kalau genggaman digeser jauh dari badan, tangan kiri tidak sampai ke pompa shotgun (sekarang meleset sampai sekitar 3 cm). Ukur jarak `rig.bone_at("hand_l")` ke `rig.grip("l", rig.gun.transform)[0]` sepanjang loop.
5. Pemilik menolak dua versi sebelumnya ("aneh"): gerak dari rumus, lalu kaki setengah jongkok berbentuk X. Gerak harus punya ancang-ancang, sedikit kebablasan, lalu mengendap.

## 4. Peta kode

| Berkas | Tugas |
|---|---|
| `scripts/config.gd` | angka senjata, musuh, harga, rumus wave. **Ubah balancing di sini** |
| `scripts/match_sim.gd` | aturan pertandingan tanpa tampilan; dipakai sama oleh solo dan host |
| `scripts/game.gd` | akar game: dunia, input, AI, combat, sinkronisasi, aksi menu |
| `scripts/net.gd` | ENet LAN, UDP 24580 |
| `scripts/profile_store.gd` | rekor, token, senjata dibeli, setelan (`user://profile.json`) |
| `scripts/cemetery.gd`, `cemetery_kit.gd` | peta Pemakaman |
| `scripts/hell.gd` | peta Neraka (turunan `cemetery.gd`) |
| `scripts/grave_zone.gd`, `occluder.gd`, `topdown.gd` | titik bangkit, bangunan tembus pandang, kamera atas |
| `scripts/crowd.gd`, `enemy.gd` | musuh |
| `scripts/viewmodel.gd`, `soldier_rig.gd` | first person dan prajurit |
| `tools/blender/soldier.py` → `tools/import_soldier.gd` | model dan tulang prajurit |
| `tools/blender/lobby_anim.py` → `tools/import_lobby.gd` | animasi lobby (lihat 3.4) |
| `tools/blender/build_weapons.py` → `tools/import_weapons.gd` | model senjata (`classic.py`, `sea.py`, `undead.py`, `demon.py`) |
| `scripts/ui/hud.gd`, `combat_panel.gd`, `touch.gd` | HUD tempur dan kontrol sentuh |
| `scripts/ui/stage3d.gd`, `rooms.gd`, `hell_rooms.gd` | latar 3D lobby tiap halaman dan peta |

Folder `scenes/` hampir kosong dari geometri: dunia dibangun lewat skrip. Alasan dan rincian keputusan ada di `README.md` dan [[16 Progres Pengembangan]].

## 5. Menjalankan dan menguji

Buka `project.godot`, tekan F5. Di PC uji, Godot ada di folder `Documents` pengguna (`Godot_v4.8-stable_win64_console.exe`).

```powershell
godot --headless --path . -s tests/run_tests.gd
```

Tes lain, dengan pola yang sama: `integration.gd`, `lobby_test.gd`, `language_test.gd`, `fit_test.gd`, `view_test.gd`, `pierce_test.gd`, `skill_test.gd`, `load_test.gd`. LAN: lihat `README.md`.

Foto empat halaman lobby seukuran HP sekaligus mencari tombol yang bertumpuk (butuh jendela, bukan headless). Argumen: folder keluaran, lebar, tinggi, dpi.

```powershell
godot --path . -s tests/ui_overlap.gd -- D:/keluaran 1600 720 270
```

Tiga ukuran wajib: `1520 780 320`, `1600 720 270`, `1280 720 96`. Hasil yang benar: semua baris `TUMPUK ...: 0`.

Membuat ulang satu senjata (folder keluaran harus sudah ada):

```powershell
blender -b --factory-startup -P tools/blender/build_weapons.py -- D:/keluaran demon_pistol
godot --headless --path . -s tools/import_weapons.gd -- D:/keluaran
```

Ikon siluet senjata (`assets/weapons/icons/`) dibuat `tools/make_silhouettes.py`; ikut dibuat ulang bila bentuk senjata berubah. PC uji **tidak punya Python** (pakai Node untuk skrip bantu), jadi ikon Pakta Darah dibuat ulang dengan skrip Godot sementara yang setara.

### Catatan lingkungan PC uji (Windows)

- Editor Godot yang sedang terbuka mengubah `project.godot` dan `scenes/Loading.tscn` sendiri, dan membuat `tests/ui_overlap.gd.uid`. **Jangan ikut di-commit** kecuali memang perubahan yang dimaksud.
- Berkas teks bercampur akhir baris CRLF; saat mengedit lewat skrip, pertahankan.
- Di Git Bash, perintah adb dengan path HP perlu `MSYS_NO_PATHCONV=1`.
- `view_test.gd` dan tes LB07 di `integration.gd` pernah gagal sekali lalu lulus saat diulang. Ulangi sebelum menyimpulkan ada kerusakan.

## 6. HP (Android)

- Ekspor dan pasang: lihat bagian Ekspor di `README.md`. APK memakai kunci debug.
- **Jangan memasang ke HP tanpa diminta.**
- 28 Des 2026: Galaxy A53 sudah memakai versi terbaru (commit `ae6e83d`: lobby minimalis, stik arah tembak, Skip Wave, Pakta Darah, pistol satu tangan, bidik sambil lari, animasi lobby).
- Ekspor uji dari PC ini: `godot --headless --path . --export-debug Android ../build/android/EVERHOSTILE.apk` (folder `build` ada di luar repositori), lalu `adb install -r`. Cadangan profil HP ada di `../build/cadangan_hp/`.
- Riwayat pemasangan pertama: Karena kunci debug berbeda dari APK lama, game dihapus lalu dipasang ulang (atas izin) dan profilnya dikembalikan. Pasang berikutnya dari PC ini cukup `adb install -r`. Dari PC lain, salin dulu `debug.keystore`-nya.
- Profil di HP berisi progres asli. Jangan ditimpa atau dihapus; bila perlu diubah, cadangkan dulu (`run-as id.contoh.everhostile` lewat adb, khusus build debug).
- Semua senjata Undead dan Iblis sudah dibuka di profil PC uji dan di Galaxy A53 (perubahan data profil, bukan kode). Profil baru tetap mulai terkunci.

## 7. Cara bekerja dengan pemilik proyek

- Pemilik menulis dalam Bahasa Indonesia santai; jawab dengan bahasa yang sama dan sederhana.
- Untuk perubahan tampilan yang besar, tunjukkan pilihan atau sketsa dulu, lalu buktikan hasilnya dengan screenshot.
- Catat setiap perubahan di [[16 Progres Pengembangan]] (bagian bertanggal, plus Riwayat bila besar).
- Commit dan push **hanya bila diminta**. Pesan commit dalam Bahasa Indonesia.
- Laporkan apa adanya: bedakan yang sudah diuji, yang belum, dan yang belum dicoba manusia.

## 8. Belum selesai dan langkah berikutnya

Daftar lengkap ada di bagian "Batasan yang diketahui" pada [[16 Progres Pengembangan]]. Yang paling penting:

1. Tunggu penilaian pemilik atas animasi lobby di HP, lalu coba stik arah tembak, pistol satu tangan, dan bidik sambil lari dengan jari sungguhan.
2. Playtest manusia: tingkat kesulitan, peluru tembus, harga token, kekuatan skill.
3. LAN belum diuji antar perangkat, dan belum dengan 4–8 perangkat asli.
4. FPS saat bertempur di HP belum diukur untuk versi 0.4.0.
5. Senjata keluarga Laut masih Coming Soon.
6. Animasi lobby: tangan kiri di shotgun masih meleset sampai sekitar 3 cm; jari tidak dianimasikan (mengikuti genggaman tetap); satu loop saja per kelas.
7. Sebelum rilis: ganti nama paket `id.contoh.everhostile`, buat kunci rilis, samakan `Cfg.BUILD` (masih "0.2.0") dengan versi APK.
