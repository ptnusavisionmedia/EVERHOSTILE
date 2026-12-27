# 17 — Peta Pemakaman

> [!info] Peta yang dipakai per 27 Desember 2026
> Pemakaman malam, 60 × 48 m. Ini **satu-satunya peta di game**. Zombie tidak lagi datang dari gerbang: mereka **bangkit dari kubur** di dalam arena. Peta bengkel Foundry sudah dihapus ([[02 Arena Foundry]] tetap disimpan sebagai catatan desain lama).

Terkait: [[16 Progres Pengembangan]] • [[09 Pembangunan Level]]

![[88_peta_kubur_denah.jpg]]

## 1. Denah

Atas layar = utara. Koordinat (x, z) dalam meter dari tengah arena; x positif ke kanan, z positif ke bawah. `o` = kubur tempat zombie bangkit.

```
                       gerbang terkunci (utara)
   +-----------------------[#####]------------------------+
   |  . . . . . . . . nisan . o   o . nisan . . . . . . . |
   |  o  [Mausoleum] [Mausoleum] o   o (Kubah)  (Kubah) o |
   |  ================== jalan batu ===================== |
   |  o    o    o           +----------+    o    o     o  |
   #                        |  KAPEL   |                  # gerbang terkunci
   |                        +----------+                  |
   |  ================== jalan batu ===================== |
   |  o  [Petak keluarga] x2 o  * spawn o [Teras makam] x2 o |
   |  . . . . . . . . nisan . o   o . nisan . . . . . . . |
   +-----------------------[#####]------------------------+
                       gerbang terkunci (selatan)
```

## 2. Bangunan utama

| Bangunan | Jumlah | Posisi (x, z) | Ukuran dasar | Isi detail |
|---|---:|---|---|---|
| Kapel gotik | 1 | (0, 0) | 9,6 × 6 m | dinding bata, fondasi batu, penopang berpuncak runcing, jendela lancip menyala, jendela bundar, dua pintu kayu bergelang besi, atap sirap, menara lonceng beratap limas, salib emas |
| Mausoleum keluarga | 2 | (-19,8, -13,2) dan (-12, -13,2) | 4,2 × 8,4 m | 4 tiang beralur, pedimen segitiga, salib di puncak, pintu jeruji besi, papan nama kosong, jendela samping, guci, lentera, anak tangga; satu dinding batu, satu bata |
| Kubah makam | 2 | (12, -13,2) dan (20,4, -13,2) | jari-jari 2,4 m | 10 tiang marmer melingkar, jendela lancip, kubah sirap berusuk, patung malaikat bersayap |
| Petak makam keluarga | 2 | (-19,8, 13,2) dan (-12, 13,2) | 4,2 × 7,2 m | pagar besi tempa, 4 pilar, lantai batu, 6 nisan per petak, kubur, lilin |
| Teras makam batu | 2 | (12, 13,2) dan (20,4, 13,2) | 4,2 × 7,8 m | alas batu, 6 peti batu bertutup marmer bersalib per teras, nisan salib, lilin |

Kelima kelompok ini **tidak bisa ditembus** pemain, zombie, maupun peluru. Ukurannya sama dengan penghalang peta lama, sehingga rute zombie tidak berubah.

## 3. Makam dan nisan

- **38 nisan berdiri** dalam deretan (z = -21 dan 18,6 sepanjang sisi kiri-kanan; z = -2,6 di dekat tembok barat dan timur). Menjadi penghalang rendah 0,6 × 0,3 m: pemain dan zombie memutarinya, peluru lewat di atasnya.
- **5 bentuk nisan:** kepala bulat, kepala lancip, salib batu, salib Celtic, obelisk kecil. Sebagian miring, berlumut, dan berukir salib.
- **Kubur:** lempeng batu bersalib atau gundukan tanah bertepi batu, sebagian dengan bunga layu.
- **Kubur datar tambahan** berplakat di lapangan antara bangunan dan jalan. Bisa dilangkahi.

## 4. Kubur bangkit dan gerbang terkunci

| Sisi | Jumlah kubur | Posisi (x, z) | Aktif mulai |
|---|---:|---|---|
| Utara | 6 | (±25, -16), (±7, -16), (±3,8, -20,2) | wave 1 |
| Selatan | 6 | (±25, 16), (±7, 15,5), (±4,4, 20) | wave 1 |
| Timur | 5 | (16,5, 1,5), (21, 2,2), (26, 1), (26, -10,5), (26, 10) | wave 5 |
| Barat | 5 | (-16,5, 1,5), (-21, 2,2), (-26, 1), (-26, -10,5), (-26, 10) | wave 10 |

![[89_zombie_bangkit.jpg]]

- Tiap kubur: liang gelap, tepi batu pecah, gundukan dan bongkah tanah, papan peti patah, retakan, nisan retak miring di kepalanya (penghalang rendah), dan sekop atau tulang di sebagian kubur
- Sisi yang aktif berpendar hijau di tanah; sisi yang segera aktif berkedip merah
- Zombie naik dari tanah: tangan muncul lebih dulu sambil mencakar, badan menggeliat, tanah terlempar, debu dan cincin hijau, suara kubur terbuka. Lama bangkit: warga 1,5 dtk, pelari 1,1 dtk, ksatria 1,7 dtk, Raja Zombie 2,6 dtk
- **Selama bangkit zombie diam, tidak bisa ditembak, dan tidak bisa menyerang**
- Kubur yang dipilih minimal 7,2 m dari semua pemain, tidak sedang dipakai, bergiliran antar sisi
- Empat bukaan tembok ditutup gerbang besi berantai dan bergembok dengan tengkorak, diapit patung malaikat (8 patung)

## 5. Hiasan dan lingkungan

- Tembok bata rendah berpagar besi runcing, pilar tiap ±4,5 m, dengan tanaman rambat di muka dalamnya
- Di luar tembok: pemakaman tua berisi nisan dan salib miring (tidak bisa didatangi)
- 16 pohon berdaun ungu dan merah di sudut dan luar tembok
- Labu berukir
- 10 tiang lentera
- Lilin menyala di beberapa makam
- Jalan batu: dua jalan melintang (z = ±6,6), jalan ke gerbang utara dan selatan, dua jalan samping kapel, pelataran tempat muncul pemain
- Batu pinggir jalan, semak di sepanjang tembok, ribuan daun gugur, rumpun rumput

## 6. Suasana dan teknik

- Senja ajaib bergaya kartun: batu ungu, rumput hijau kebiruan, tanah plum, atap ungu, cahaya kuning dari 10 lentera dan jendela kapel, area luar tembok menggelap ke ungu
- Cahaya dibagi tiga tingkat yang tegas dan tepi benda diberi garis tinta
- Cahaya lentera, jendela, dan bayangan bulan dihitung lebih dulu (`assets/arena_light.png`), bukan saat bermain
- Tekstur kartun buatan kode, tanpa relief: rumput, tanah, batu, batu gelap, bata, sirap, batu jalan, kulit kayu, marmer
- Bangunan **tembus pandang** bila menutupi pemain atau zombie yang dekat. Tampilan transparannya disiapkan sebelum wave supaya tidak membuat game membeku
- Di first person tampak langit ungu ke merah muda dengan bulan, bintang, dan awan; rumput lebih dari 30 m tidak digambar
- Grafis **Hemat** mematikan rumpun rumput, semak, dan daun; bayangan tetap ada karena sudah tersimpan
- Latar 3D lobby memakai pemakaman yang sama: kapel, mausoleum, kubah, pagar, nisan, lentera, bulan, kunang-kunang. Sejak 26 Des 2026 halaman Beranda ditambah gerbang batu bertengkorak, makam terbuka, kuali, dan peti harta; hiasan ini tidak ada di arena

![[54_toon_zombie.png]]

Tampilan lama (sebelum 26 Des 2026):

![[15_pemakaman_main.png]]
![[16_pemakaman_makam.png]]

## 7. Berkas

| Berkas | Fungsi |
|---|---|
| `scripts/cemetery.gd`, `scenes/Cemetery.tscn` | tata letak arena, kubur bangkit, penghalang, navigasi zombie |
| `scripts/cemetery_kit.gd` | model bangunan, nisan, pagar, pohon, lentera, tekstur |
| `tools/bake_arena.gd` | menghitung cahaya dan bayangan; jalankan ulang bila tata letak berubah |
| `scripts/occluder.gd` | bangunan tembus pandang |
| `scripts/grave_zone.gd` | kelompok kubur tempat zombie bangkit |
| `scripts/ui/stage3d.gd` | latar lobby |

## 8. Performa (PC uji: Intel HD 4600, 1280 × 720)

Bayangan bangunan sudah tersimpan sebagai gambar, jadi tampil di semua preset tanpa beban tambahan. Semua cahaya di arena sudah dihitung lebih dulu atau dihitung per titik sudut, jadi tidak ada lampu waktu nyata. Angka pertempuran penuh ada di [[16 Progres Pengembangan]].

**Peta dan spawn baru (27 Des, layar penuh, preset Seimbang):** peta kosong tetap 60 FPS di kedua versi. Saat wave 12 dan menembak terus: kamera atas 52 → 46–47, first person 33–39 → 29–34. Penyebab utamanya zombie kini bangkit lebih dekat, sehingga lebih banyak yang tergambar di layar.

Di HP belum diukur.

## 9. Yang masih kurang

- [ ] Model dan tekstur buatan kode, bukan aset seniman
- [x] Suara lingkungan: angin, jangkrik, gagak, dahan berderit, lonceng
- [ ] Belum ada cuaca (hujan, angin)
- [x] Musuh sesuai tema kuburan: zombie
- [ ] Belum dimainkan manusia; letak nisan dan kubur bangkit belum diseimbangkan
