# Asal aset

| Aset | Asal | Izin |
|---|---|---|
| Model lobby, pemakaman, senjata, operator, zombie | mesh primitif Godot dirakit lewat script di proyek ini | buatan sendiri |
| Tekstur `assets/tex` | dibuat `tools/make_textures.py` | buatan sendiri |
| Ruang lobby `assets/rooms` | dibuat `tools/bake_rooms.gd` dari `scripts/ui/rooms.gd` | buatan sendiri |
| Cahaya arena `assets/arena_*.png` | dihitung `tools/bake_arena.gd` | buatan sendiri |
| Animasi | prosedural di script | buatan sendiri |
| Suara `assets/sfx` dan musik `assets/music` | rekaman CC0, diolah `tools/make_sounds.py` lalu `tools/make_fantasy_sounds.py` dan `tools/make_demon_sounds.py` | lihat tabel di bawah |
| Panel, tombol, ikon `assets/ui` | dimodelkan dan dirender `tools/blender/ui.py`, disiapkan `tools/make_ui.py` | buatan sendiri |
| Perabot lobby `assets/props` | `tools/blender/props.py`, `tools/import_props.gd` | buatan sendiri |
| Model zombie `assets/zombies` | `tools/blender/zombies.py`, `tools/import_zombies.gd` | buatan sendiri |
| Dinding gudang senjata, bendera bahasa | `tools/blender/armory.py`, `tools/make_ui.py` | buatan sendiri |
| Ikon aplikasi, layar pembuka `assets/brand` | dirender `tools/blender/brand.py`, judul ditulis `tools/make_brand.py` | buatan sendiri |
| Koin zombie (`assets/vfx/token.res` dan ikonnya) | `token()` di `tools/blender/vfx.py` | buatan sendiri |
| Font judul `assets/fonts/Cinzel.ttf` | Cinzel, The Cinzel Project Authors, dari [google/fonts](https://github.com/google/fonts/tree/main/ofl/cinzel) | SIL OFL 1.1, teks lisensi disertakan |
| Font teks dan angka `assets/fonts/BarlowSemiCondensed-*.ttf` | Barlow, The Barlow Project Authors, dari [google/fonts](https://github.com/google/fonts/tree/main/ofl/barlowsemicondensed) | SIL OFL 1.1, teks lisensi disertakan |
| Font isi | font bawaan Godot | mengikuti lisensi Godot |
| Engine | Godot 4.8 | MIT |

## Sumber suara dan musik

Semuanya CC0 menurut halaman sumbernya, diperiksa saat diunduh, 23 dan 24 Desember 2026. CC0 tidak mewajibkan kredit; daftar ini tetap dicatat supaya asalnya jelas. Rekaman dipotong, dicampur, dan disamakan kerasnya.

| Dipakai untuk | Sumber |
|---|---|
| Menu, koin, ganti senjata, geraman hantu dan raksasa | [RPG Sound Pack (artisticdude)](https://opengameart.org/content/rpg-sound-pack) |
| Upgrade, pulih, bangkit, membuka senjata, wave selesai | [Cure Magic](https://opengameart.org/content/cure-magic) |
| Siap, ditolak | [GUI Sound Effects (Lokif)](https://opengameart.org/content/gui-sound-effects) |
| Naik wave, token, rekor | [Magic Spell SFX](https://opengameart.org/content/magic-spell-sfx) |
| Hentakan Duri Karang, Tombak, Kraken | [Silencers (EmoPreben)](https://opengameart.org/content/silencers-by-emopreben) |
| Cipratan dan gelembung semua senjata | [40 CC0 Water, Splash, Slime SFX (rubberduck)](https://opengameart.org/content/40-cc0-water-splash-slime-sfx) |
| Cipratan Tombak dan kena tembok | [6 Short Water Splashes](https://opengameart.org/content/6-short-water-splashes) |
| Ekor Duri Karang | [Bubble Sound Effects](https://opengameart.org/content/bubble-sound-effects) |
| Ledakan air Kerang Badai, ekor Tombak dan Kraken | [Tiny Naval Battle Sounds (qubodup)](https://opengameart.org/content/tiny-naval-battle-sounds-set) |
| Dentuman Kerang Badai dan Rahang Kubur | [Battle at Sea](https://opengameart.org/content/battle-at-sea) |
| Ombak setelah Kerang Badai | [Beach Ocean Waves (jasinski)](https://opengameart.org/content/beach-ocean-waves) |
| Buih | [Water Waves (transitking)](https://opengameart.org/content/water-waves) |
| Tetes air, denting Tombak, ganti senjata | [Tinysized Fantasy SFX](https://opengameart.org/content/fantasy-sound-effects-tinysized-sfx) |
| Kepak Gagak Penuai, tebasan sabit Raja Kubur | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack) |
| Tembakan senjata klasik | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) |
| Kokang Shotgun klasik | [Shotgun Reload Sound Effects](https://opengameart.org/content/shotgun-reload-sound-effects) |
| Hentakan Jari Lich, Gagak Penuai, Raja Kubur | Silencers (lihat di atas) |
| Api kubur dan sihir senjata undead | 80 CC0 RPG SFX (lihat di bawah) |
| Peluru kena daging | [8 Wet Squish, Slurp Impacts (independent.nu)](https://opengameart.org/content/8-wet-squish-slurp-impacts) |
| Tulang zombie dan derak semua senjata undead | [Deep Bone Crack/Break SFX](https://opengameart.org/content/deep-bone-crackbreak-sfx) |
| Zombie warga, serangan, ksatria | [Big Scary Troll Sounds dan Monster Snarls (Darsycho)](https://opengameart.org/content/big-scary-troll-sounds) |
| Geraman, gigitan | [Monster Snarls (Darsycho)](https://opengameart.org/content/monster-snarls) |
| Zombie warga (geraman) | [Monster Sound Effects Pack](https://opengameart.org/content/monster-sound-effects-pack) |
| Ksatria, lolongan, skip wave | [Monster or Beast Sounds (pauliuw)](https://opengameart.org/content/monster-or-beast-sounds) |
| Raja Zombie | [CC0 Deep Monster Roar](https://opengameart.org/content/cc0-deep-monster-roar) |
| Erangan zombie warga dan pelari, hentakan, napas | [80 CC0 Creature SFX 1 dan 2 (rubberduck)](https://opengameart.org/content/80-cc0-creature-sfx) |
| Hentakan (dentuman) | [Muffled Distant Explosion (NenadSimic)](https://opengameart.org/content/muffled-distant-explosion) |
| Roket, kunci peluncur, desis, pantulan peluru, siap, hitung mundur | 100 CC0 SFX, 100 CC0 Metal and Wood SFX, Tinysized Fantasy SFX, Silencers (lihat di daftar ini) |
| Ledakan roket | The Free Firearm Sound Library, Muffled Distant Explosion, Tiny Naval Battle Sounds |
| Amukan Kraken | Tiny Naval Battle Sounds, 40 CC0 Water/Splash/Slime SFX, Big Scary Troll Sounds, [Skippy Fish Water Sound Collection](https://opengameart.org/content/skippy-fish-water-sound-collection) |
| Kebangkitan Raja Kubur | Deep Bone Crack/Break SFX, CC0 Deep Monster Roar, Big Scary Troll Sounds, Monster or Beast Sounds, Swishes Sound Pack, 80 CC0 RPG SFX, Battle at Sea, Bienenkorbglocke |
| Senjata Iblis (tembakan, ekor, ganti senjata, peluru kena tembok) | Silencers, Tinysized Fantasy SFX, 80 CC0 RPG SFX, 100 CC0 SFX, 100 CC0 Metal and Wood SFX, Monster or Beast Sounds, Battle at Sea (lihat di daftar ini) |
| Tatapan Gerhana (skill Iblis) | 100 CC0 SFX (gong, ledakan), 80 CC0 RPG SFX, Monster or Beast Sounds, Tinysized Fantasy SFX, Battle at Sea |
| Token zombie | 80 CC0 RPG SFX, Deep Bone Crack/Break SFX, Bienenkorbglocke, Monster or Beast Sounds |
| Lonceng naik tahap, rekor, hasil akhir | Bienenkorbglocke (Membeth) |
| Koin, batu, tombol ditolak | [80 CC0 RPG SFX (rubberduck)](https://opengameart.org/content/80-cc0-rpg-sfx) |
| Logam, klik, hantaman | [100 CC0 SFX 1 dan 2, 100 CC0 Metal and Wood SFX (rubberduck)](https://opengameart.org/content/100-cc0-sfx) |
| Pemain kesakitan | [15 Vocal Male Strain/Hurt/Pain (qubodup)](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds) |
| Pemain tumbang | [Grunts: Male Death and Pain](https://opengameart.org/content/grunts-male-death-and-pain) |
| Langkah kaki | [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) |
| Kain dan napas saat bangkit (versi lama) | [50 RPG Sound Effects (Kenney)](https://opengameart.org/content/50-rpg-sound-effects) |
| Detak jantung | [Heartbeat Sounds](https://opengameart.org/content/heartbeat-sounds) |
| Gerbang | [Iron Door (themightyglider)](https://opengameart.org/content/iron-door) |
| Lonceng | [Bienenkorbglocke 1133 Hz (Membeth)](https://commons.wikimedia.org/wiki/File:Bienenkorbglocke.1133.Hz.ogg) |
| Gagak, kaok Gagak Penuai | [Crows Singing](https://opengameart.org/content/crows-singing) |
| Dahan | [Tree Creaking (Department64)](https://opengameart.org/content/tree-creaking) |
| Angin | [Storm Arwen 2022](https://opengameart.org/content/storm-arwen-2022) |
| Jangkrik | [Crickets Ambient Noise (Ted Kerr)](https://opengameart.org/content/crickets-ambient-noise-loopable) |
| Musik lobby | [Kokopelli's Graveyard Theme (Cleyton Kauffman)](https://opengameart.org/content/kokopellis-graveyard-theme) |
| Musik wave | [Dark Cavern Ambient (Paul Wortmann)](https://opengameart.org/content/dark-cavern-ambient) |

## Suara Neraka (27 Desember 2026)

Dari paket CC0 yang sudah ada di daftar di atas, tanpa unduhan baru.

| Suara | Sumber |
|---|---|
| Latar `assets/music/hell.ogg` | 40 CC0 Water, Splash, Slime SFX (gelembung), 80 CC0 RPG SFX (api), Dark Cavern Ambient |
| `hell_call` | Monster or Beast Sounds |
| `hell_rumble` | 100 CC0 SFX (ledakan), 80 CC0 RPG SFX (api) |
| `hell_chain` | 80 CC0 RPG SFX (rantai) |
| Geraman pada tembakan Iblis | Monster or Beast Sounds |

## Peta Neraka (27 Desember 2026)

Semua dibuat sendiri, tanpa aset luar: `scripts/hell.gd`, `shaders/hell_ground.gdshader`, `shaders/lava.gdshader`, model iblis `tools/blender/demons.py`, token `token_demon` (`tools/blender/vfx.py` dan `brand.py`), serta hasil panggang `assets/hell_light.png` dan `assets/hell_mask.png`.
