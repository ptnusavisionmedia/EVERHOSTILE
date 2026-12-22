# 02 — Arena Foundry di Godot 4

[[Konsep Game|Indeks]] · [[06 Prompt Claude - Godot|Koordinat lengkap]] · [[09 Pembangunan Level|Denah dan navigasi]]

## Checklist Foundry.tscn

- [ ] Siapkan lantai 60 × 48 m dengan pusat permukaan lokal (0, 0, 0). Gunakan StaticBody3D dan CollisionShape3D untuk penghalang.
- [ ] Tempatkan kontainer di barat laut, tangki di timur laut, bengkel di barat daya, pipa di tenggara dan mesin press di tengah.
- [ ] Pasang delapan Marker3D untuk peserta. Pisahkan dari marker zombie di lorong gerbang.
- [ ] Gunakan empat instance Gate.tscn. Pasang penutup visual, lampu, audio peringatan dan pembatas pemain.
- [ ] Uji jalur dalam dan luar menggunakan AStarGrid2D atau NavigationRegion3D sebelum memasang dekorasi.

| Gerbang | Posisi lokal (X, Z) dalam meter | Wave mulai aktif |
|---|---|---:|
| G1 utara | (0, −24) | 1 |
| G2 selatan | (0, 24) | 1 |
| G3 timur | (30, 6) | 5 |
| G4 barat | (−30, −6) | 10 |

**Uji penerimaan.** Walker dan Crusher dapat mencapai delapan titik pemain serta empat sudut dari setiap gerbang. Setelah reset, G3 dan G4 tertutup kembali.
