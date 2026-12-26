# 17 — Peta Pemakaman

> [!info] Peta yang dipakai per 26 Desember 2026
> Pemakaman malam, 60 × 48 m. Ini **satu-satunya peta di game**. Peta bengkel Foundry sudah dihapus dari game ([[02 Arena Foundry]] tetap disimpan sebagai catatan desain lama).

Terkait: [[16 Progres Pengembangan]] • [[09 Pembangunan Level]]

![[55_toon_atas.png]]

## 1. Denah

Atas layar = utara. Koordinat (x, z) dalam meter dari tengah arena; x positif ke kanan, z positif ke bawah.

```
                         G1 (0, -24)  wave 1
   +-----------------------[     ]------------------------+
   |  . . . . . . . . nisan . . . .   . . nisan . . . . . |
   |     [Mausoleum] [Mausoleum]        (Kubah)  (Kubah)  |
   |  ================== jalan batu ===================== |
   |  kubur datar        +------------+       kubur datar |
G4 ]   nisan             |   KAPEL    |          nisan    |
wave 10                  +------------+                   [ G3 (30, 6) wave 5
   |  ================== jalan batu ===================== |
   |     [Petak keluarga] x2   * spawn   [Teras makam] x2 |
   |  . . . . . . . . nisan . . . .   . . nisan . . . . . |
   +-----------------------[     ]------------------------+
                         G2 (0, 24)  wave 1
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

## 4. Gerbang

| Gerbang | Posisi | Aktif mulai |
|---|---|---|
| G1 (utara) | (0, -24) | wave 1 |
| G2 (selatan) | (0, 24) | wave 1 |
| G3 (timur) | (30, 6) | wave 5 |
| G4 (barat) | (-30, -6) | wave 10 |

Tiap gerbang: dua tiang bata berbola batu, lengkung besi bersalib, jeruji besi (hilang saat aktif), lampu peringatan merah berkedip, lorong tanah 10 m dengan dua sekat batu. Zombie muncul di ujung lorong; pemain tidak bisa masuk lorong.

## 5. Hiasan dan lingkungan

- Tembok bata rendah berpagar besi runcing, pilar tiap ±4,5 m
- 16 pohon berdaun ungu dan merah di sudut dan luar tembok
- Labu berukir
- 10 tiang lentera
- 2 lubang galian dengan gundukan tanah dan tutup peti kayu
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
| `scripts/cemetery.gd`, `scenes/Cemetery.tscn` | tata letak arena, penghalang, navigasi zombie |
| `scripts/cemetery_kit.gd` | model bangunan, nisan, pagar, pohon, lentera, tekstur |
| `tools/bake_arena.gd` | menghitung cahaya dan bayangan; jalankan ulang bila tata letak berubah |
| `scripts/occluder.gd` | bangunan tembus pandang |
| `scripts/gate.gd` | gerbang |
| `scripts/ui/stage3d.gd` | latar lobby |

## 8. Performa (PC uji: Intel HD 4600, 1280 × 720)

Bayangan bangunan sudah tersimpan sebagai gambar, jadi tampil di semua preset tanpa beban tambahan. Semua cahaya di arena sudah dihitung lebih dulu atau dihitung per titik sudut, jadi tidak ada lampu waktu nyata. Angka pertempuran penuh ada di [[16 Progres Pengembangan]].

Di HP belum diukur.

## 9. Yang masih kurang

- [ ] Model dan tekstur buatan kode, bukan aset seniman
- [x] Suara lingkungan: angin, jangkrik, gagak, dahan berderit, lonceng
- [ ] Belum ada cuaca (hujan, angin)
- [x] Musuh sesuai tema kuburan: zombie
- [ ] Belum dimainkan manusia; letak nisan belum diseimbangkan
