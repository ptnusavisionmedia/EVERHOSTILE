# EVERHOSTILE

Game bertahan melawan gerombolan zombie tanpa batas dengan kamera dari atas (2.5D) atau first person, solo atau co-op LAN 2–8 pemain. Diuji dengan **Godot 4.8 stable**, GDScript, renderer Compatibility.

## Menjalankan

1. Buka `project.godot` di Godot 4.8. Jangan pakai 4.7: setelan di berkas `.import` akan terhapus.
2. Tekan **F5**. Game terbuka layar penuh (F11 untuk jendela) dan langsung membuka lobby 3D dalam mode Solo, offline. Tekan **Siap**, pertandingan mulai 5 detik kemudian.

Build Windows hasil ekspor: `../build/windows/EVERHOSTILE.exe` (harus satu folder dengan `.pck`).

## Kontrol

| Aksi | PC | Sentuh |
|---|---|---|
| Bergerak | WASD (arah layar) | joystick kiri |
| Ganti kamera (atas / first person) | V, atau Pengaturan → Tampilan | KAMERA |
| Arah hadap | kamera atas: kursor; first person: gerakkan mouse | kamera atas: stik bidik di kanan bawah (tanpa stik: mengikuti arah jalan); first person: geser sisi kanan |
| Tembak (tahan) | klik kiri atau Spasi | tahan TEMBAK |
| Membidik dekat (first person) | tahan klik kanan | BIDIK |
| Lari (menahan tembak didahulukan) | Shift | LARI, atau dorong stik penuh |
| Ganti senjata (tahap 1–4) | 1–4, atau roda mouse | tombol bawah |
| Revive (tahan) | E | AKSI |
| Siap / Batal Siap (di menu) | F atau tombol Siap | tombol Siap |
| Pindah tombol menu | Tab / Shift+Tab, Enter atau Spasi | ketuk |
| Upgrade senjata (kapan saja, pakai koin) | Q atau tombol UPGRADE | NAIK |
| Upgrade HP (koin, maks HP +25 dan pulih penuh) | H atau tombol HP di kiri | tombol hati di kiri |
| Skip wave (wave baru tiap 5 detik; tekan lagi untuk berhenti) | G atau tombol SKIP WAVE | SKIP |
| Layar penuh / jendela | F11 | - |
| Menu | Esc | MENU / tombol Kembali Android |
| Ganti target penonton | panah kiri / kanan | < > |

Tidak ada bidik otomatis. Pelurunya yang mengejar zombie, dan hanya zombie yang terlihat, berjarak sampai 38 m, dan ada di depan pemain (sekitar 63° tiap sisi). Zombie di belakang, di balik bangunan, atau masih bangkit dari kubur tidak dikejar.

Kontrol sentuh dapat dicoba di PC lewat Pengaturan → "Tampilkan kontrol sentuh di PC" (hanya satu jari dengan mouse).

Khusus build debug: **F9** membunuh semua zombie yang hidup, **F10** kebal.

## Menu lobby

| Tombol | Isi |
|---|---|
| Solo / LAN | pilih mode; keluar dari sesi LAN selalu meminta konfirmasi |
| Beranda | prajurit di gerbang pemakaman 3D, tabungan token zombie, dan senjata bawaan; rekan tim berdiri di sampingnya (geser untuk memutar) |
| Senjata | kripta senjata satu layar penuh: kelas di kiri, model besar di tengah (geser untuk memutar 360°, ketuk dua kali untuk kembali ke depan), pilihan Klasik, Undead, dan Iblis di bawah (Laut belum dibuka: siluet hitam berlabel Coming Soon), statistik di kanan; tombol Pakai memilih senjata tiap tahap (pertandingan selalu mulai dari tahap 1), Undead dibeli dengan token zombie, Iblis dengan token iblis. Senjata tahap 4 punya skill yang keluar otomatis ke arah tembakan |
| Latihan | lorong tembak bawah tanah, tanpa hadiah; tahan TEMBAK, lalu lihat jumlah tembakan untuk mengalahkan tiap zombie |
| Rekor | aula piala dengan rekor Solo dan Co-op serta lencana wave 5, 10, 15, 20, dan 30 |
| Pengaturan | bahasa, audio, grafis, kamera, kontrol sentuh, nama |
| Tonton | muncul bila arena sedang dipakai orang lain; "Kembali ke Menu" untuk berhenti |

Beranda, Senjata, Latihan dan Rekor adalah halaman yang bergeser; panel tim dan tombol Siap tetap terlihat, kecuali di halaman Senjata yang memakai seluruh layar. "Kurangi kilatan dan animasi" mematikan geseran, putaran, dan peralihan antar ruang.

## Peta

Pilih **Pemakaman** atau **Neraka** di Beranda (host yang menentukan di LAN). Di Neraka musuhnya iblis dan yang jatuh token iblis, mata uang senjata Iblis. Rincian: `19 Peta Neraka.md`.

## Token zombie

Zombie yang kamu kalahkan kadang menjatuhkan token zombie, dan token itu langsung masuk tabungan. Koin tetap hanya untuk upgrade di dalam pertandingan.

| Zombie | Peluang | Jumlah |
|---|---|---|
| Pejalan | 15% | 1 |
| Pelari | 18% | 1 |
| Berzirah | 30% | 1 |
| Penghancur (Raja Zombie) | pasti | 15 |

| Senjata | Tahap | Harga |
|---|---|---|
| Jari Lich | 1 | 200 |
| Rahang Kubur | 2 | 450 |
| Gagak Penuai | 3 | 800 |
| Raja Kubur | 4 | 1.500 |

Menurut hitungan rancangan, bermain solo sampai wave 8 memberi rata-rata sekitar 117 token dan sampai wave 10 sekitar 200. Skill Raja Kubur keluar tiap 16 kill: delapan tangan tulang mencengkeram zombie, lalu Raja Kubur bangkit dan menebas dua kali.

## LAN

1. Perangkat host: LAN → **Buat Sesi** (UDP 24580). IP lokal tampil di layar.
2. Perangkat lain di jaringan yang sama: LAN → isi IP host → **Gabung**.
3. Semua menekan Siap. Jika Windows Firewall bertanya, izinkan jaringan privat.

## Profil

`user://profile.json` (Windows: `%APPDATA%\Godot\app_userdata\EVERHOSTILE\`). Berisi rekor Solo dan Co-op, token zombie, senjata yang dibeli, dan pengaturan. Cadangan: `.bak`; berkas rusak disalin ke `.rusak`.

## Tes

Jalankan dari folder proyek. Ganti `godot` dengan path `Godot_v4.8-stable_win64_console.exe`.

```powershell
godot --headless --path . -s tests/run_tests.gd
```

```powershell
godot --headless --path . -s tests/integration.gd
```

```powershell
godot --headless --path . -s tests/load_test.gd
```

```powershell
godot --headless --path . -s tests/lobby_test.gd
```

```powershell
godot --headless --path . -s tests/language_test.gd
```

```powershell
godot --headless --path . -s tests/view_test.gd
```

```powershell
godot --headless --path . -s tests/pierce_test.gd
```

```powershell
godot --headless --path . -s tests/skill_test.gd
```

LAN, di dua terminal (host dulu):

```powershell
godot --headless --path . -s tests/lan_test.gd -- host
```

```powershell
godot --headless --path . -s tests/lan_test.gd -- client
```

`tests/lan_lobby_test.gd` menguji lobby dengan 3–4 proses; argumennya `<peran> <jumlah-koneksi>` (host: `host 4` lalu `ready 4`, `ready 4`, `view 4`; atau `hostmenu 3` lalu `ready 3`, `ready 3`).

Status per skenario ada di [docs/TESTS.md](docs/TESTS.md).

## Ekspor

Preset "Windows" dan "Android" ada di `export_presets.cfg`. Pasang export template dulu (Editor → Manage Export Templates).

Untuk APK diperlukan JDK 17 dan Android SDK, lalu path keduanya diisi di Editor Settings → Export → Android:

```powershell
godot --headless --path . --export-release Android ../build/android/EVERHOSTILE.apk
```

Godot 4.8 meminta build-tools 36.1.0, platform android-36, dan cmdline-tools. Ekspor rilis juga butuh kunci tanda tangan lewat `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, dan `_PASSWORD`.

Nama paket `id.contoh.everhostile` masih contoh. Ganti sebelum rilis.

## Membuat ulang tekstur, cahaya, dan ruang lobby

Hanya perlu bila tekstur, tata letak, lentera, atau arah bulan berubah. Butuh Python dengan numpy dan Pillow untuk tekstur.

```powershell
python tools/make_textures.py
```

```powershell
godot --headless --path . -s tools/bake_arena.gd
```

Setelah mengubah `scripts/ui/rooms.gd` (lorong latihan, aula rekor):

```powershell
godot --headless --path . -s tools/bake_rooms.gd
```

Setelan model senjata ada di `tools/blender/` (butuh Blender 4.5). Kartu grafis tua seperti Intel HD 4600 cukup untuk skrip ini, tetapi render EEVEE dan Workbench crash di sana; pakai Cycles CPU. Ganti `D:/keluaran` dengan folder kosong mana saja:

```powershell
blender -b --factory-startup -P tools/blender/build_weapons.py -- D:/keluaran
```

```powershell
godot --headless --path . -s tools/import_weapons.gd -- D:/keluaran
```

Peluru, ledakan, dan benda skill dibuat dengan cara yang sama ke `assets/vfx`; pakai folder keluaran lain yang kosong:

```powershell
blender -b --factory-startup -P tools/blender/vfx.py -- D:/keluaran_vfx
```

```powershell
godot --headless --path . -s tools/import_weapons.gd -- D:/keluaran_vfx vfx
```

Gerak senjata fantasy ditandai lewat `tools/blender/alive.py` dan dijalankan `shaders/relic_motion.gdshaderinc`.

Model prajurit dibuat dengan cara yang sama:

```powershell
blender -b --factory-startup -P tools/blender/soldier.py -- D:/keluaran
```

```powershell
godot --headless --path . -s tools/import_soldier.gd -- D:/keluaran
```

Pola loreng dibuat `tools/make_camo.py`; tulangnya dihitung di `shaders/soldier.gdshaderinc`.

Terakhir, impor ulang:

```powershell
godot --headless --path . --import
```

## Struktur

| Folder | Isi |
|---|---|
| `scripts/config.gd` | angka senjata, musuh, harga, rumus wave |
| `scripts/match_sim.gd` | aturan pertandingan (dipakai solo dan host) |
| `scripts/seeker.gd`, `homing.gd` | memilih zombie yang dikejar peluru, dan batas pengejarannya |
| `scripts/soldier_rig.gd` | rangka dan animasi prajurit TNI (jalan, lari, tangan di senjata) |
| `scripts/viewmodel.gd` | senjata dan tangan di first person: letak tiap jenis (`POSES`), ayunan, lari, membidik, hentakan |
| `scripts/game.gd` | dunia, input, AI, combat, sinkronisasi |
| `scripts/skills.gd` | skill senjata tahap 4 |
| `scripts/net.gd` | ENet LAN |
| `scripts/*.gd` lain | arena pemakaman, kubur bangkit, pemain, zombie, audio, profil |
| `scripts/ui/` | HUD, menu lobby, halaman dan model 3D, latihan, kontrol sentuh, hasil |
| `scenes/` | scene (geometri dibangun lewat script) |
| `shaders/`, `assets/` | shader, tekstur, dan cahaya arena yang sudah dihitung |
| `tools/` | pembuat tekstur, cahaya, ruang lobby, suara, panel UI, dan model senjata (Blender) |
| `scripts/txt.gd` | semua teks, Indonesia dan Inggris (ganti lewat tombol ID/EN di lobby) |
| `tests/` | tes logika, alur penuh, beban, LAN, screenshot |

## Keputusan desain

- Lobby adalah antarmuka (tidak ada ruang untuk berjalan); adegan 3D hanya latar pajangan. Avatar dibuat untuk peserta yang dikunci saat persiapan dan dihapus setelah pertandingan.
- Peta: pemakaman malam (`scripts/cemetery_kit.gd`). Bangunan tinggi menjadi tembus pandang bila menutupi pemain atau zombie dekat (`scripts/occluder.gd`). Grafis "hemat" mematikan rumput dan daun.
- Kamera miring 62° dari atas. Dinding dan mesin hanya **digambar** rendah (1.5 m) agar tidak menutupi pandangan; collider tetap, jadi peluru dan zombie masih terhalang. Atur di `scripts/topdown.gd`.

- Navigasi memakai `AStarGrid2D` 0.5 m dengan jarak aman 0.62 m (cukup untuk Raja Zombie).
- Zombie bangkit dari 22 kubur di dalam arena (minimal 7,2 m dari pemain); selama bangkit mereka diam dan kebal. Jeda antar wave 5 detik.
- Client memprediksi gerak sendiri; host mensimulasikan input yang sama dan mengoreksi bila melenceng.
- Tampilan kartun: warna cerah, tiga tingkat cahaya, dan garis tinta. Bahan menghitung cahayanya sendiri, tanpa lampu atau bayangan langsung. Zombie jauh memakai model ringkas (`scripts/crowd.gd`).
- Antarmuka memakai bahan gelap netral: papan peti mati untuk panel, batu untuk tombol, perunggu bertepi emas untuk yang terpilih, kuningan untuk tombol utama, merah untuk batal siap. Warnanya ada di `scripts/ui/ui_kit.gd`, teksturnya dibuat `tools/make_ui.py`.
- Ukuran UI mengikuti ukuran fisik layar: HP, tablet, layar lipat, dan jendela PC kecil sama-sama terbaca. Tombol sentuh menempel di sudut dekat jempol.
- HUD saat bermain tipis dan menempel di tepi layar. Tombol upgrade hanya muncul saat koin cukup; sebelum itu harganya tampil di rak senjata. Petunjuk tombol hanya tampil saat bersiap.
- Gambar dibuat oleh kode; suara dan musik dari rekaman CC0. Lihat [docs/assets.md](docs/assets.md).

## Batasan saat ini

- APK baru dicoba di satu HP (Galaxy A53 5G). Waktu bukanya masih 4–8 detik, dan FPS di first person sambil menembak 52–66 saat HP panas (preset Seimbang, tanpa batas FPS).
- Multi-sentuh belum diuji dengan jari sungguhan.
- LAN baru diuji 2 proses di satu komputer, belum dua perangkat, 4 atau 8 pemain.
- Belum dimainkan manusia: rasa bermain dan keseimbangan belum dinilai.
- Model dan animasi masih primitif.
- Editor tata letak sentuh hanya memindahkan tombol; ukuran per tombol belum bisa (ada Skala UI global).
- Tidak ada getaran.

## Preset grafis

Bayangan bangunan ada di semua preset karena sudah dihitung lebih dulu. Tinggi gambar 3D dibatasi sebesar layar (Tinggi, dengan MSAA dan pendar), 1080 baris (Seimbang), 720 (Lancar), atau 540 (Hemat) dan turun otomatis bila perangkat tidak kuat; teks dan tombol tetap tajam. Hemat juga mengurangi rumput, semak, daun, dan partikel. Ganti di Pengaturan.
