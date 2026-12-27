# Hasil pengujian

Tanggal 2026-12-27 • Windows 11 • Godot 4.8 • Intel HD 4600. Pengecualian: uji tahan dan LAN 3 proses terakhir dijalankan di Godot 4.7.2.

| Berkas | Hasil |
|---|---|
| tests/run_tests.gd | 231 pemeriksaan, 0 gagal; termasuk denah Neraka yang berbeda dan semua titik bangkitnya terjangkau, termasuk jeda antar wave 5 detik, peluang dan harga token undead serta pemindahan profil lama |
| tests/integration.gd (scene Main) | 61 pemeriksaan, 0 gagal; termasuk 22 kubur terjangkau dan zombie bangkit diam serta kebal |
| tests/language_test.gd | 2.897 pemeriksaan, 0 gagal: kamus lengkap, ganti bahasa di semua layar, teks muat di 1280×720 dan 960×540 dengan UI 125% |
| tests/view_test.gd | 109 pemeriksaan, 0 gagal: ke-16 senjata di kanan bawah, terlihat jelas, dan bagian tertingginya di bawah titik bidik (biasa dan membidik), setelan FOV tidak menggeser senjata, model peluru tiap senjata keluar dan hilang, ganti kamera, tembakan ditahan, peluru mengejar tanpa memutar pemain, tangan di semua jenis senjata, kaki tidak meluncur, sentuh, kursor |
| tests/pierce_test.gd | 39 pemeriksaan, 0 gagal: posisi dan arah acak di seluruh peta, zombie di belakang atau terhalang tidak dikejar, zombie yang sedang bangkit kebal, peluru menembus enam zombie, berhenti di tembok |
| tests/skill_test.gd | 181 pemeriksaan, 0 gagal: pengisian, pemicu, arah tembakan, kill untuk pemilik, tidak beruntun, pesan rusak ditolak, semua berkas suara ada |
| tests/fit_test.gd | 3.220 pemeriksaan, 0 gagal: UI di 12 ukuran layar (HP, tablet, lipat, PC, ultrawide), tangan kanan dan kidal: semua tombol di dalam layar, tidak bertumpuk, cukup besar, tengah layar kosong; kedua tangan menempel di 16 senjata saat diam, lari, dan membidik |
| tests/lobby_test.gd | 254 pemeriksaan, 0 gagal; termasuk senjata diputar lebih dari satu putaran dengan geseran, tombol utama tetap di dalam layar saat tim berisi delapan orang, gerak senjata fantasy: data lengkap, gagang diam, senjata klasik tidak bergerak |
| tests/lan_lobby_test.gd (3 dan 4 proses) | semua proses 0 gagal |
| tests/lan_test.gd (2 proses, 127.0.0.1) | host dan client, 0 gagal; termasuk client melihat skill host dan menembak dengan tombol ditahan |
| tests/load_test.gd | 8 peserta, wave 30, 64 zombie: p50 7,8–8,9 ms; p95 14–38 ms (tiga kali jalan); versi sebelumnya p95 18–20 ms, setara |
| FPS di PC uji, layar penuh, preset Seimbang, wave 12, senjata undead | kamera atas 44–45, first person 33–35 (Kraken pada pengukuran yang sama 45 dan 37). Senjata laut baru: kamera atas 44–45, first person 31–38; rifle lama dan baru dibandingkan bergantian, 35 dan 36; letak senjata first person lama dan baru dibandingkan bergantian, 32–39 dan 32–38; saat skill Raja Kubur keluar 43–45 |
| FPS lobby, layar penuh, preset Seimbang | Beranda 44, Senjata 55, Latihan 48, Rekor 60 |
| tests/screenshots.gd | dijalankan untuk Indonesia dan Inggris tanpa error; layar utama diperiksa mata |
| Ekspor Windows release | jadi dengan Godot 4.8, berjalan 300 frame tanpa error; belum dimainkan |
| Ekspor Android | APK 0.4.0 (kunci debug) terpasang di Galaxy A53 5G; lobby kedua peta sekitar 60 FPS dan pindah peta tanpa frame jatuh; FPS saat bertempur belum diukur; rincian di catatan 16 |

Uji tahan 6 pertandingan berturut-turut, sebelum skill ditambahkan (skip wave, upgrade, ganti senjata, jeda, kalah, kembali ke lobby): tanpa error dan tanpa kebocoran node.

## Lobby (LB01–LB15)

Sejak 22 Des 2026 lobby tampil 3D satu layar. Uji otomatis dan LAN (LB04, LB10) dijalankan ulang dan lulus; performa di HP belum diukur.

Semua di PC Windows, satu komputer. Belum ada perangkat Android.

| ID | Status | Catatan |
|---|---|---|
| LB01 | Lulus | lobby_test, integration, screenshot |
| LB02 | Lulus | |
| LB03 | Lulus | tombol F dan sinyal tombol dalam satu frame; jumlah bunyi tidak diukur |
| LB04 | Lulus | 4 proses di satu komputer |
| LB05 | Lulus (logika) | run_tests |
| LB06 | Sebagian | masuk saat wave 2, bukan 7; Cash dan jumlah musuh tidak diperiksa khusus |
| LB07 | Lulus | integration |
| LB08 | Lulus | |
| LB09 | Sebagian | IP salah, batal, host putus lulus; sesi penuh belum diuji |
| LB10 | Lulus | 3 proses |
| LB11 | Sebagian | 16:9, 20:9, 4:3, 960×540, teks 125%, 8 nama: dilihat di screenshot PC. Tata letak satu kolom (lebar < 760) belum diuji |
| LB12 | Sebagian | urutan panel lalu konfirmasi lulus; keyboard virtual butuh HP |
| LB13 | Lulus | 3 sesi, jumlah node dan sambungan signal tetap |
| LB14 | Belum diuji | butuh perangkat atau uji fokus manual |
| LB15 | Sebagian | tembak, upgrade HP, revive lewat tes; sentuh asli belum |

Screenshot: `docs/screenshots/`.

## Skenario permainan

"Logika" = diuji pada MatchSim saja, belum lewat tampilan.

| ID | Status | Catatan |
|---|---|---|
| F01 | Lulus | integrasi |
| L01 | Lulus | integrasi |
| L02 | Lulus (logika) | 3 siap dari 4 → 16 Walker |
| L03 | Lulus (logika) | |
| L04 | Belum diuji | |
| A01 | Lulus | 22 kubur × 12 tujuan, satu grid berjarak Crusher |
| A02, A03 | Belum diuji | |
| W01, W02 | Lulus (logika) | |
| W03 | Sebagian | antre ulang lulus; deteksi macet 8 dtk belum diuji |
| W04 | Sebagian | urutan kalah sebelum bonus, logika |
| W05 | Lulus | G4 aktif, Crusher mencapai pemain |
| C01 | Belum diuji | |
| C02 | Sebagian | peluru tak terbatas; Esc saat menembak belum diuji |
| C03–C05 | Lulus (logika) | |
| E01 | Lulus | 360 lewat tembakan; 780/1260 logika |
| E02 | Lulus (logika) | |
| E03 | Sebagian | upgrade 4 tahap dengan koin lulus |
| N01 | Sebagian | masuk tengah wave 2, bukan wave 7 |
| N02 | Sebagian | putus client dan host lulus, bukan saat revive |
| N03 | Lulus (logika) | belum 4 perangkat |
| N04 | Belum diuji | |
| S01 | Sebagian | simpan/muat lulus; restart aplikasi belum |
| S02 | Lulus (logika) | |
| U01, U02 | Belum diuji | |
| P01 | Sebagian | 2 pertandingan, jumlah node sama (bukan 10) |
| P02 | Sebagian | lihat load_test |
| B01 | Sebagian | Windows saja, headless |
| AND01–AND12 | Belum diuji | APK terpasang dan FPS terukur di Galaxy A53 5G; matriks sentuh belum dijalankan |
