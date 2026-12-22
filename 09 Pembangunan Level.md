# 09 — Transisi menu dan pembangunan Foundry
[[Konsep Game|Indeks]] · [[08 Arsitektur Godot|Sebelumnya]] · [[10 Pemain dan Pertarungan|Berikutnya]]

## Langkah awal

Gunakan meter dengan +Y ke atas dan −Z ke utara. Pertahankan ARENA_ORIGIN di (180, 0, 0). Gunakan transform global Marker3D tujuan sekali saja.

Buat modul lantai dan blok dengan MeshInstance3D serta StaticBody3D. Untuk objek ukuran lebar × kedalaman × tinggi di catatan 06, isi ukuran BoxMesh Godot dalam urutan X, Y, Z yaitu lebar, tinggi, kedalaman. Misalnya Press memakai ukuran (9.6, 6, 6) dan pusat (0, 3, 0). Lantai tebal 0.4 m dipusatkan pada Y −0.2 agar permukaan persis Y 0.

## Batas antarmuka dan arena

Lobby adalah layar Control terpisah. Delapan marker di bawah hanya untuk peserta pertandingan di Foundry. Pengunjung tetap menggunakan dashboard atau menonton. Jangan buat geometri lobby atau marker pemain tambahan.

## Foundry 60 × 48 m

~~~text
                       G1 (0, −24)
         ┌────────────────┬─────────────────┐
         │   A   ▉ ▉      ↓       ◉ ◉   B   │
         │                                  │
G4 ──────┤═══════ jalur Z −6 ═══════════════│
(−30,−6) │          ┌──────────┐            │
         │          │ E  PRESS │            │
         │          └──────────┘            │
         │═══════ jalur Z +6 ═══════════════├── G3 (30,6)
         │   C   ▣ ▣     • • • •    ▰ ▰  D  │
         │               • • • •            │
         └────────────────┴─────────────────┘
                       G2 (0, 24)
~~~

Bangun dalam tiga putaran. Pertama gunakan blok polos sesuai tabel koordinat catatan 06. Kedua uji jalur dan pertempuran. Ketiga tambahkan model dan efek selama siluet collision tidak berubah.

| Area | Keuntungan posisi | Risiko | Detail visual |
|---|---|---|---|
| A | Celah 3.6 m di antara kontainer untuk reload | Jalur keluar barat diserang saat G4 aktif | Sudut biru, nomor putih A1 dan A2 |
| B | Jalur melingkar memberi kesempatan berbelok | Tangki melindungi Runner dari pandangan | Pita diagonal merah dan pipa atas |
| C | Dua penutup saat menolong rekan | Musuh dari G2 dapat memotong jalur selatan | Mesin hijau, simbol kunci pas |
| D | Koridor ke timur dan jalur selatan | G3 memotong jalur sejak wave 5 | Pipa kuning dengan penanda D |
| E | Putaran pendek, pemecah garis pandang | Pemain tidak bisa mengawasi G1 dan G2 sekaligus | Press jingga dengan panah arah |

### Rangkaian pengukuran

- Putaran dalam melalui X ±7.2, Z ±6 panjang garis tengah 52.8 m. Pada 4.2 m/s tanpa sprint dan tanpa hambatan, target waktu sekitar 12.6 detik.
- Putaran luar melalui X ±25.8, Z ±20.4 panjang 184.8 m. Waktu jalan teoritis 44 detik. Gunakan selisih besar untuk menemukan collider yang tidak terlihat.
- Jalur X ±7.2 di dekat press memiliki ruang ke tepi press 2.4 m. Tepi mesin di X ±4.8. Pastikan model dekoratif tidak mempersempit jalur di sudut.
- Titik spawn paling selatan berjarak 12 m dari G2. Saat persiapan tampilkan ikon G2 di belakang pemain supaya arah serangan kedua tidak mengejutkan tanpa peringatan.

## Gerbang modular dan navigasi

Gunakan koordinat lokal gerbang dengan +Z menghadap ke dalam arena. Rotasikan modul di empat sisi. Buat gap dinding selebar 5.4 m. Pasang tiga marker pada X −1.5, 0, 1.5. Tempatkan marker minimal 7.2 m di belakang batas gerak pemain. Tambahkan ruang di belakang marker untuk radius badan NPC. Belokan di tengah lorong memutus pandangan. Panjang efektif lorong boleh bertambah agar aturan jarak dan sekat terpenuhi.

Pisahkan penutup visual, blocker pemain dan status spawn. Saat gerbang belum aktif, AI tidak boleh memilih tujuan di dalam lorong. Bangun navigasi dari lantai dan penghalang permanen, kecualikan pintu animasi. Beri NPC tujuan awal di bibir gerbang sebelum mengejar pemain. Setelah keluar, jangan gunakan lorong sebagai jalan pintas.

Untuk prototipe satu lantai, pilihan sederhana adalah grid dengan sel 0.5 m. Tandai sel tertutup sesuai radius NPC terbesar ditambah toleransi 0.1 m. Cegah pemotongan diagonal di sudut. Gunakan titik jalan di kedua sisi sekat. Jika memakai navmesh, periksa konektivitas setelah sinkronisasi dan sebelum countdown berakhir.

**Kasus gagal.** Bila pintu dijaga semua pemain, pilih titik terlindung valid terjauh, beri peringatan, lalu spawn. Jika seluruh titik benar-benar tidak valid, jangan mengurangi jumlah target. Coba titik cadangan terlindung, catat ID gerbang dan tampilkan diagnostik pada build debug. Jika selama 15 detik semua rute rusak, akhiri sesi sebagai gangguan teknis dan kembalikan tim ke lobby tanpa menghapus rekor sebelumnya.

## Pemeriksaan level

- [ ] Semua 8 spawn bebas, termasuk ketika delapan avatar muncul pada tick yang sama.
- [ ] Dari tiap gerbang, uji rute menuju 8 spawn dan 4 sudut untuk Walker dan Crusher. Total 96 kombinasi.
- [ ] Tidak ada peluru menembus press atau pembatas lorong.
- [ ] Uji saat pemain menekan Siap di menu dan saat karakter di arena melewati sudut dinding.
- [ ] Matikan warna sementara. Area tetap terbaca lewat siluet, ikon dan huruf.

