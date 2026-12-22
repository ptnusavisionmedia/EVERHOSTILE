# 08 — Proyek, scene dan data runtime
[[Konsep Game|Indeks]] · [[07 Produksi Godot|Sebelumnya]] · [[09 Pembangunan Level|Berikutnya]]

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

Lihat [[15 Android dan Kontrol Sentuh]] untuk persyaratan perangkat dan pengujian sejak M0.
