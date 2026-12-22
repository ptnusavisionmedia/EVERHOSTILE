# 03 — Pertandingan dan wave di Godot 4

[[Konsep Game|Indeks]] · [[08 Arsitektur Godot|Struktur scene]] · [[11 Wave dan Ekonomi|Rumus dan contoh perhitungan]]

## Checklist MatchDirector dan WaveDirector

- [ ] Jadikan host sebagai pemilik fase. Gunakan simulasi lokal yang sama saat solo.
- [ ] Terapkan urutan Lobby → Countdown → Prepare → Wave → Shop → Wave. Saat semua pemain tumbang, pindah ke Results → Reset → Lobby.
- [ ] Tetapkan jumlah peserta pada awal setiap wave. Abaikan pengunjung dan penonton lobby.
- [ ] Hitung sisa zombie dari antrean, slot yang sedang diproses, dan musuh hidup. Masukkan Crusher setiap kelipatan 10.
- [ ] Cek kekalahan sebelum membayar bonus. Jika tim masih bertahan dan sisa musuh nol, bayar sekali dan buka toko 20 detik.
- [ ] Simpan wave yang selesai dan waktu aktif saja. Tampilkan hasil selama maksimal 12 detik.
- [ ] Bersihkan timer, NPC, transaksi dan status siap. Tolak callback dari sesi sebelumnya.

**Uji penerimaan.** Saat empat pemain mencapai wave 10, HUD menampilkan 66 musuh termasuk satu Crusher. Maksimal 31 hidup bersamaan. Jika kalah di wave ini, catat 9 wave selesai.
