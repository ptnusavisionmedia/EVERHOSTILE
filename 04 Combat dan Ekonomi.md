# 04 — Pertarungan dan ekonomi di Godot 4

[[Konsep Game|Indeks]] · [[10 Pemain dan Pertarungan|Kontrol dan damage]] · [[11 Wave dan Ekonomi|Toko dan simulasi Cash]]

## Checklist Player.tscn

- [ ] Gunakan CharacterBody3D, Camera3D, WeaponPivot dan InputMap. Mulai dengan 100 HP, pistol, pisau dan 0 Cash.
- [ ] Uji arah tembak dari kamera dan cek kembali penghalang dari laras. Hitbox kepala dan torso memakai Area3D terpisah.
- [ ] Simpan peluru dan upgrade per pemain. Ganti senjata saat reload harus membatalkan transfer peluru.
- [ ] Terapkan batas waktu down 30 detik. Revive memerlukan 4 detik dalam jarak 1.8 m. Saat semua tumbang, segera akhiri pertandingan.
- [ ] Hubungkan ShopPanel ke WalletService. Periksa saldo, kepemilikan, deadline dan ID transaksi sebelum mengubah inventaris.

| Pilihan | Harga dalam Cash |
|---|---:|
| Isi cadangan pistol / shotgun / rifle | 50 / 100 / 150 |
| Pulihkan 40 HP | 100 |
| Shotgun / rifle | 750 / 1200 |
| Upgrade I / II | 600 / 1200 |

**Uji penerimaan.** Solo tanpa belanja menghasilkan 360, 780 dan 1260 Cash setelah tiga wave pertama. Gunakan headshot atau pisau agar cadangan pistol cukup.
