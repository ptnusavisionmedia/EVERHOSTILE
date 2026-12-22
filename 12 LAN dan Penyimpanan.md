# 12 — Multiplayer LAN dan penyimpanan
[[Konsep Game|Indeks]] · [[11 Wave dan Ekonomi|Sebelumnya]] · [[13 Antarmuka dan Aset|Berikutnya]]

## Tiga cara masuk

**Solo** memakai simulasi lokal tanpa membuka port. **Buat Sesi LAN** membuat host yang juga bisa bermain. **Gabung LAN** meminta alamat IP lokal host dan port yang bisa diubah, usulan awal UDP 24580. Batasi tujuh client ditambah host. Tampilkan status Menghubungkan, Terhubung, Penuh, Versi Berbeda, Waktu Habis atau Host Keluar.

Hanya izinkan mengganti mode melalui lobby saat tidak sedang siap. Jika gagal bergabung setelah target waktu 10 detik, lepaskan peer sementara dan kembalikan kontrol ke lobby lokal. Jangan hapus pengaturan atau rekor. Tidak perlu akun, relay atau konfigurasi internet untuk target awal.

## Urutan sinkronisasi

1. Host memeriksa versi protokol, build, kapasitas, nama tampilan dan kesiapan scene. Tetapkan ID dari koneksi. Nama hanya label tampilan, bukan identitas permanen.
2. Kirim snapshot awal mencakup sesi, nomor fase, jam host, roster, status siap, wave, gerbang dan pemain aktif. Sertakan musuh hidup untuk penonton dan inventaris pribadi untuk pemilik.
3. Client menyiapkan map, menghapus entitas lama, membuat entitas snapshot menurut ID lalu mengonfirmasi siap. Terapkan pembaruan yang lebih baru saja. Tunda kontrol sampai kamera, map dan data pemain tersedia.
4. Host memproses input dan mengirim keadaan berkala. Awali uji dengan simulasi 60 Hz, pengiriman input gerak 30 Hz dan snapshot gerak 15 Hz. Ini anggaran percobaan, sesuaikan setelah profiling. Interpolasi avatar lain, koreksi avatar lokal bila melenceng.
5. Akhir sesi memakai hasil otoritatif yang sama untuk semua peserta. Statistik pribadi dihitung dari ID masing-masing. Penonton murni tidak menerima rekor.

| Pesan konseptual | Arah dan pengiriman | Isi dan pemeriksaan |
|---|---|---|
| request_ready | Client → host, reliable | Nilai siap yang diinginkan. Cek fase dan koneksi |
| move_input | Client → host, unreliable ordered | seq, arah, yaw, pitch, sprint. Tolak urutan lama dan normalisasi input |
| weapon_action | Client → host, reliable | ID aksi, slot, arah dan nomor tembakan. Host memutuskan peluru, cadence, asal dan hit |
| revive_action | Client → host, reliable | Mulai atau batal, ID target. Host mengukur waktu dan jarak terus-menerus |
| buy_item | Client → host, reliable | ID transaksi dan barang. Harga diambil dari konfigurasi host |
| world_delta | Host → client, unreliable ordered | Tick dan transform entitas relevan. Jangan membuat NPC dari paket gerak terlambat |
| entity_event | Host → client, reliable | Spawn, mati, respawn, perubahan HP dan gerbang, dengan ID sesi |
| phase_snapshot | Host → client, reliable | Deadline, wave, hasil dan nomor fase |
| purchase_result | Host → pemilik, reliable | ID transaksi, berhasil atau alasan gagal, saldo dan inventaris terbaru |

Gunakan node pengirim RPC dengan jalur yang konsisten pada semua peer. Pisahkan aliran pesan kritis dan gerak. Host lokal menjalankan fungsi validasi yang sama dengan client. Jangan mengirim ulang seluruh daftar konfigurasi atau mesh setiap tick.

## Keputusan untuk kondisi tidak biasa

| Kejadian | Respons |
|---|---|
| Pemain keluar sebelum kunci | Hapus status siap. Jika daftar kosong, batalkan countdown |
| Pemain aktif keluar saat wave | Hapus avatar dan lock revive, pilih ulang target AI. Jumlah musuh wave ini tetap |
| Pemain terakhir yang berdiri keluar | Jika masih ada peserta down atau gugur, game over. Jika tidak ada peserta, reset langsung |
| Koneksi kembali saat sesi berjalan | Masuk sebagai pengunjung, jangan menggandakan avatar atau mewarisi inventaris lewat nama |
| Pengunjung menonton | Ganti kamera tanpa memberi input gameplay. Kembali ke lobby dengan satu tombol |
| Penghuni lobby menjadi host tanpa ikut wave | Simulasi tetap berjalan untuk peserta lain selama host terhubung |
| Host terputus | Hapus koneksi, tunjukkan alasan, kembalikan client ke solo. Tidak ada migrasi host pada versi awal |
| Dua pemain mencoba revive bersamaan | Terima permintaan valid pertama. Kembalikan status sedang ditolong pada lainnya |
| Client masuk terlambat ke fase toko | Gunakan deadline host, jangan memberi 20 detik baru |

## Profil lokal

Simpan data contoh berikut sebagai JSON di user://profile.json. Waktu disimpan dalam milidetik agar perbandingan tidak bergantung pada pembulatan HUD.

~~~json
{
  "version": 1,
  "best_solo": {"completed": 0, "active_ms": 0},
  "best_coop": {"completed": 0, "active_ms": 0},
  "settings": {
    "look_sensitivity": 1.0,
    "fov": 75,
    "master": 0.8,
    "music": 0.4,
    "effects": 0.8,
    "camera_shake": 0.5,
    "reduce_flashes": false,
    "touch_layout": {}
  }
}
~~~

- Muat profil sebelum menampilkan papan. Jika belum ada berkas, gunakan nilai awal. Bila rusak, simpan salinan untuk pemulihan dan cari cadangan terakhir yang valid. Jangan langsung menimpa data yang gagal dimuat.
- Validasi tipe, versi dan batas pengaturan. Jika versi lebih baru dari build, buka dengan nilai aman tanpa menimpa berkas lebih baru. Simpan versi lama sebelum migrasi.
- Bandingkan pasangan completed dan active_ms dari run yang sama. Urutkan berdasarkan completed dahulu, lalu waktu lebih lama. Kategori Solo atau Co-op ditetapkan dari jumlah peserta wave 1 dan tidak berubah meski pemain lain keluar.
- Tulis checkpoint setelah akhir wave dan hasil akhir. Simpan sementara, baca ulang, pastikan valid, lalu ganti profil sambil menjaga cadangan. Bila gagal tampilkan “Rekor belum tersimpan” dan sediakan coba lagi. Hindari penulisan tiap frame.
- Profil lokal tidak menyimpan alamat IP, identitas jaringan, inventaris pertandingan atau Cash. Host hanya mengirim hasil peserta. Masing-masing perangkat menjaga rekor sendiri.

## Uji dua perangkat

Jalankan host dan satu client dengan profil uji berbeda. Bergabung, siap bersamaan, lalu catat jumlah musuh awal wave 1 yang harus sama-sama 12. Selesaikan wave, beli dua barang berbeda, putuskan client di wave berikutnya dan cek host tetap dapat bermain. Ulangi dengan host yang keluar, kemudian pastikan client bisa memulai solo tanpa membuka ulang aplikasi.

Lihat [[15 Android dan Kontrol Sentuh]] untuk persyaratan perangkat dan pengujian sejak M0.
