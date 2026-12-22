# 11 — Pengatur wave, AI dan ekonomi
[[Konsep Game|Indeks]] · [[10 Pemain dan Pertarungan|Sebelumnya]] · [[12 LAN dan Penyimpanan|Berikutnya]]

## Kendali pertandingan

Gunakan satu jam simulasi host. Simpan batas waktu absolut per fase. UI menghitung sisa waktu dari batas itu dan tidak berwenang memulai fase. Setiap kali fase berubah, naikkan phase_seq. Sebelum callback timer mengubah data, cocokkan match_id dan phase_seq.

| Fase | Saat masuk | Saat berakhir |
|---|---|---|
| Lobby | Tampilkan dashboard 2D, bersihkan status siap | Satu pemain siap memulai hitung mundur |
| Countdown | Deadline 20 detik, pendekkan ke maksimum 5 detik bila semua siap | Nol siap membatalkan. Waktu habis mengunci roster |
| Prepare | Reset run, beri pistol dan pisau, pindahkan pemain, cek navigasi | Setelah 10 detik, mulai wave 1 |
| Wave | Bekukan P, isi antrean, aktifkan gerbang, hidupkan timer aktif | Kalah diproses dahulu. Bila bersih bayar bonus sekali |
| Shop | Pulihkan rekan, tampilkan saldo, umumkan gerbang baru dan sisa waktu | 20 detik atau deadline tercapai, kunci transaksi lalu naikkan W |
| Results | Matikan damage, hitung rekor, simpan hasil, bekukan waktu | Kembali per pemain atau otomatis setelah 12 detik |
| Reset | Kosongkan dunia, callback dan transaksi sementara | Pastikan seluruh pemain kembali ke lobby |

### Algoritme pembentukan wave

~~~text
P = peserta terhubung pada awal wave
N = ceil((6 + 2W) × (1 + 0.5 × (P − 1)))
R = floor(N × proporsi_runner)
A = floor(N × proporsi_armored)
B = 1 bila W habis dibagi 10, selain itu 0
daftar = acak(N − R − A Walker, R Runner, A Armored)
jika B = 1, sisipkan Crusher setelah ceil(N / 3) reguler
sisa = antrean + sedang_spawn + hidup
selesai hanya ketika sisa = 0 dan pemain aktif > 0
~~~

Ambil proporsi dan rumus HP dari catatan 06. Simpan seed untuk mengulang masalah urutan spawn. Gunakan nomor urut per musuh sepanjang pertandingan. HUD harus selalu memenuhi jumlah awal = sisa + kematian sah, kecuali sesi dibatalkan.

| W | P | Walker | Runner | Armored | Crusher | Total | Batas hidup |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 8 | 0 | 0 | 0 | 8 | 16 |
| 5 | 1 | 13 | 3 | 0 | 0 | 16 | 17 |
| 10 | 4 | 46 | 13 | 6 | 1 | 66 | 31 |
| 20 | 4 | 70 | 28 | 17 | 1 | 116 | 34 |
| 30 | 8 | 149 | 89 | 59 | 1 | 298 | 48 |

**Contoh perubahan hitungan.** Wave 1 baru dimulai dengan (8, 0, 0). Saat satu slot dipesan menjadi (7, 1, 0), setelah NPC valid menjadi (7, 0, 1). Jika gagal dibuat, pulihkan ke (8, 0, 0). Saat NPC mati, sisa turun hanya satu kali. Pesan slot sebelum menjalankan operasi asinkron agar batas hidup mencakup slot yang sedang diproses.

## Ritme dan AI

- Ambil gerbang dari daftar aktif yang lolos validasi jarak dan jalur. Utamakan gerbang yang paling lama tidak dipakai dan hindari tiga kali beruntun dari satu sisi bila tersedia alternatif.
- Untuk boss, beri sirene tiga detik. Simpan slot dan status sedang_spawn selama sirene. Jangan izinkan wave selesai ketika ikon boss masih menunggu.
- Ketika batas hidup tercapai, jeda interval. Setelah satu tempat tersedia, keluarkan satu NPC dan lanjutkan interval normal. Jangan memunculkan seluruh antrean susulan sekaligus.
- Pilih target aktif terdekat yang bisa dicapai. Periksa tiap 0.5 detik dengan offset antar-NPC. Ganti bila target hilang atau target lain minimal 25% lebih dekat. Perbarui jalur saat arah terhalang atau target berpindah cukup jauh.
- AI bergerak melalui fase Keluar → Kejar → Persiapan serangan → Hit → Pemulihan. Walker memberi tanda 0.5 detik, Runner 0.35, Armored 0.7 dan Crusher 1.5. Cooldown dihitung sejak awal serangan. Hindari hit jika sasaran sudah di luar jangkauan.
- Crusher mengunci pusat lingkaran saat tanda muncul. Pemain yang keluar dari radius 3 m atau terlindung penghalang tidak terkena. Gunakan garis lantai dan bunyi rendah bersamaan.
- Jika macet, pertahankan enemy_id, HP dan kontribusi saat mengantre ulang. NPC yang menunggu cooldown tidak dianggap macet. Ketika antrean kosong dan tersisa maksimal tiga NPC, beri indikator arah.

## Ekonomi per pemain

Seluruh harga dan hadiah dasar tercantum pada catatan 06. Gunakan bilangan bulat untuk Cash. Tidak ada transfer saldo antarpemain. Keputusan utama setiap jeda adalah menambah daya tembak, membeli amunisi atau memperbaiki HP.

| Jalur solo | Setelah W1 | Setelah W2 | Setelah W3 |
|---|---:|---:|---:|
| Tidak belanja | 360 | 780 | 1260 |
| Beli shotgun saat W2 selesai | 360 | 30 | 510 |
| Heal 100 saat W1, beli shotgun setelah W3 | 260 | 680 | 410 |
| Menabung rifle sampai W3 | 360 | 780 | 60 |

Asumsi semua musuh dibunuh sendiri, tidak ada pembelian lain dan pemain cukup terluka untuk membeli heal. Wave 3 memberi 12 × 25 + 180 = 480.

**Uji amunisi.** Pistol awal memiliki 84 peluru termasuk magasin. Semua tembakan badan ke Walker memerlukan 24 peluru pada wave 1, 40 pada wave 2 dan 48 pada wave 3. Total 112. Penghematan sampai rifle pada wave 3 memerlukan headshot, pisau atau pembelian amunisi. Jika membeli isi cadangan 50 setelah wave 2, saldo akhir wave 3 menjadi 1210 dan rifle masih bisa dibeli. Jadikan situasi ini petunjuk kontekstual pertama ketika cadangan menipis.

**Contoh assist.** Walker wave 1 menerima 34 damage dari A, 34 dari B dan 32 efektif dari C. A dan B masing-masing menerima 10, C menerima 25. Pemain yang hanya memberi 19 damage tidak lolos ambang 20%. Berikan bonus wave kepada peserta terhubung, termasuk yang sedang menunggu respawn.

### Transaksi belanja

1. Client mengirim item_id, weapon_id bila relevan, request_id, match_id dan phase_seq. Host memeriksa sesi, status peserta, waktu, kepemilikan dan saldo.
2. Cek syarat item. Tolak isi ulang jika cadangan penuh, heal jika HP penuh, senjata sudah dimiliki jika mencoba membeli ulang, serta upgrade II sebelum I. Pemasangan senjata yang sudah dibeli gratis dan menjaga amunisi.
3. Terapkan barang dan potongan saldo dalam satu perubahan tanpa jeda asinkron. Simpan hasil untuk request_id yang sama. Jangan menagih ulang bila pesan diulang.
4. Tampilkan alasan seperti “Kurang 40 Cash”, “Cadangan penuh” atau “Waktu belanja habis”. Jika permintaan diterima tepat pada deadline, tolak. Setelah toko tutup, tampilkan ringkasan singkat saldo final.

## Tanda perlu penyesuaian

| Gejala | Data yang diperiksa | Percobaan pertama |
|---|---|---|
| Pemain baru kehabisan peluru sebelum memahami toko | Rasio hit, jumlah reload dan penggunaan isi ulang | Perjelas kartu isi ulang saat cadangan rendah |
| Pemain dengan kill rendah terus tertinggal | Selisih waktu mendapat senjata pertama | Naikkan bagian bonus bersama dalam build uji |
| Musuh terasa terlalu tebal | Waktu bunuh dan jumlah peluru per musuh menurut wave | Uji koefisien pertumbuhan HP lebih rendah |
| Tim menyisakan satu Walker untuk menaikkan waktu | Durasi tiga musuh terakhir | Tetap utamakan wave selesai, evaluasi aturan seri sebelum papan kompetitif |

Jangan mengubah nilai dasar saat menguji lebih dari satu hipotesis sekaligus. Dokumentasikan hasil di catatan 14.

