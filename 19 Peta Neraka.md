# 19 — Peta Neraka

Ditambahkan 27 Desember 2026. Acuan: [[18 Aturan Desain Map dan Senjata Baru]] • [[17 Peta Pemakaman]] • [[16 Progres Pengembangan]]

![[94_neraka_jantung.jpg]]

## Cara memilih

Di Beranda ada dua tombol: **Pemakaman** dan **Neraka**. Solo dan host yang memilih; klien mengikuti. Pilihan disimpan di profil.

![[97_pilih_peta.jpg]]

## Denah (beda dari pemakaman)

| Bagian | Isi |
|---|---|
| Ukuran | 60 × 48 m |
| Batas | tebing obsidian dan batu dengan air terjun lahar |
| Jalan | jalan melingkar mengelilingi Jantung Neraka, enam jalan setapak berkelok |
| Titik bangkit | 22 lingkaran pemanggilan: utara 6, selatan 6, timur 5 (wave 5), barat 5 (wave 10) |
| Gerbang | empat pasang taring raksasa bersegel api dan rantai |
| Penghalang rendah | 20 rumpun kristal |
| Obor | 10 obor roh dari tulang punggung melingkar |
| Luar arena | enam gunung api, empat tangan iblis terantai di lautan lahar, batu melayang |

## Landmark

| Landmark | Letak |
|---|---|
| Jantung Neraka: jantung raksasa dirantai ke empat cakar, di atas sumur lahar | tengah |
| Tengkorak Titan bertanduk, rongga mata menyala | barat laut |
| Kerangka Naga: tulang punggung melengkung dan tengkorak | timur laut |
| Pohon Jiwa berwajah, dengan lentera arwah | barat daya |
| Portal Cakar: dua tangan iblis mengapit pusaran, mata penjaga di atas | tenggara |

![[95_neraka_tengkorak.jpg]]
![[96_neraka_portal.jpg]]

## Iblis

| Zombie di pemakaman | Iblis di Neraka |
|---|---|
| Zombie Warga | Imp dan Pemuja |
| Zombie Pelari | Pemburu |
| Zombie Ksatria | Penjaga Neraka |
| Raja Zombie | Iblis Agung |

HP, kecepatan, dan serangan sama; yang beda modelnya.

![[98_iblis.jpg]]

## Token iblis

Di Neraka, yang jatuh adalah **token iblis** (peluang sama dengan token zombie). Token iblis membeli senjata Iblis (350, 700, 1.200, 2.200). Senjata Undead tetap memakai token zombie. Senjata yang sudah dimiliki tidak hilang. Rekor wave berlaku untuk kedua peta.

## Lobby

Saat Neraka dipilih, keempat halaman lobby memakai ruang Neraka (`scripts/ui/hell_rooms.gd`): beranda di depan Portal Cakar, ruang senjata bergerbang taring, lorong latihan di jurang lahar dengan perisai sasaran, dan aula takhta untuk rekor. Kembali ke Pemakaman mengembalikan ruang lama.

![[100_lobby_neraka.jpg]]
![[101_senjata_neraka.jpg]]
![[102_latihan_neraka.jpg]]
![[103_rekor_neraka.jpg]]

## Teknis

- `scripts/hell.gd` (turunan `cemetery.gd`), `shaders/hell_ground.gdshader`, `shaders/lava.gdshader`.
- Panggang cahaya: `-s tools/bake_arena.gd -- hell` menghasilkan `assets/hell_light.png` dan `assets/hell_mask.png`.
- Model iblis: `tools/blender/demons.py`. Protokol LAN naik ke 15.

## Kinerja (PC uji Intel HD 4600, layar penuh, wave 12, ±60 musuh, menembak)

| Kamera | Pemakaman | Neraka |
|---|---|---|
| Atas | 42,5 FPS | 44,8 FPS |
| First person | 31,0 FPS | 36,2 FPS |

## Belum

- Belum dibuat APK baru dan belum dicoba di HP.
