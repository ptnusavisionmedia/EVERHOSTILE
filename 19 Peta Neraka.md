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
| Batas | tebing batu hangus bergerigi berpuncak patah, retakan menyala di kakinya |
| Jalan | jalan melingkar mengelilingi Jantung Neraka, enam jalan setapak berkelok |
| Titik bangkit | 22 lingkaran pemanggilan: utara 6, selatan 6, timur 5 (wave 5), barat 5 (wave 10) |
| Gerbang | empat pasang taring raksasa berduri, segel bersinar tergantung rantai |
| Penghalang rendah | 20 rumpun kristal |
| Obor | 10 obor roh dari tulang punggung melingkar |
| Luar arena | enam gunung api, empat tangan iblis terantai di lautan lahar, batu melayang |

## Landmark

| Landmark | Letak |
|---|---|
| Mata Neraka: bola mata raksasa berkelopak dirantai ke empat cakar, di atas sumur lahar | tengah |
| Tengkorak Titan bertanduk, rongga mata menyala | barat laut |
| Kerangka Naga: lengkung rusuk tebal, ruas punggung berduri, dan tengkorak | timur laut |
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

## Perbaikan bagian yang aneh (27 Des 2026)

| Sebelum | Sesudah |
|---|---|
| Jantung tampak seperti bentuk hati pipih berwarna merah muda | bola mata raksasa dengan iris menyala, pupil celah, kelopak berduri, dan urat |
| Kerangka Naga tampak seperti balok panjang berkaki lidi | rusuk melengkung tebal, ruas tulang, dan duri punggung |
| Tebing berupa kerucut ungu seragam berbercak lumut hijau | bongkah batu hangus merah gelap dengan puncak patah |
| Garis kuning melayang di lereng gunung | lelehan pendek yang menempel di lereng |
| Lumut hijau pada batu (tekstur pemakaman) | warna batu polos khusus Neraka, juga di lobby |

![[104_neraka_mata.jpg]]
![[105_neraka_naga.jpg]]

## Suara Neraka (27 Des 2026)

Jangkrik, gagak, dan lolongan hanya terdengar di pemakaman. Di Neraka ada lapisan latar sendiri (gelembung lahar, desis api, gua gelap) dan bunyi jauh sesekali: seruan iblis, gemuruh lahar, dan rantai diseret. Semua rekaman CC0 (lihat `docs/assets.md`), dibuat oleh `tools/make_demon_sounds.py`.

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

Setelah perbaikan bagian aneh, versi lama dan baru diukur bergantian: kamera atas 44,2 dan 44,8 FPS; first person 35,5 dan 37,9 FPS. Tidak lebih berat. Angka first person bisa turun sampai 28 FPS di PC ini bila ada program lain yang berjalan.

## Belum

- Belum dibuat APK baru dan belum dicoba di HP.
