# 01 — Lobby persiapan layar penuh

[[Konsep Game|Indeks]] · [[Prompt Eksekusi Claude - Lobby UI 2D|Prompt eksekusi Claude]] · [[16 Progres Pengembangan|Progres]]

**EVERHOSTILE · Spesifikasi antarmuka v0.3 · Android lanskap dan Windows**  
Status rancangan untuk implementasi. Arena tetap menggunakan kamera atas 2.5D yang sudah berjalan. Lobby sepenuhnya berupa antarmuka 2D. Tidak ada ruangan, avatar untuk digerakkan, kamera dunia, jalur jalan, pintu, titik spawn lobby atau interaksi berdasarkan jarak.

## 1. Tujuan dan batas fitur

Saat game dibuka, pemain langsung melihat peta yang akan dimainkan, siapa yang ikut dan satu tombol utama untuk bersiap. Solo menjadi pilihan awal dan berfungsi tanpa jaringan. Pemain yang sudah tahu caranya cukup mengetuk **Siap** satu kali lalu menunggu lima detik. Tidak ada layar “ketuk untuk masuk” tambahan.

- Pertahankan Foundry, senjata otomatis, mode Solo dan LAN, rekor lokal, pengaturan, latihan, penonton serta hasil pertandingan.
- Persiapan tidak memberi Cash atau perlengkapan tambahan. Pistol dan pisau menjadi perlengkapan awal semua peserta. Senjata utama dibeli saat jeda pertandingan.
- Foundry adalah satu-satunya arena. Tampilkan nama dan karakteristiknya secara langsung. Jangan menampilkan tombol pemilihan peta, toko permanen, hadiah, akun atau slot undangan jika fiturnya belum tersedia.
- Bedakan **lobby** untuk mengambil keputusan sebelum bertanding dan **persiapan arena** selama 10 detik untuk mengambil posisi setelah daftar peserta terkunci.

## 2. Komposisi layar

Gunakan satu bidang utama bergaya poster industri dengan ilustrasi asli Foundry di kiri dan satu panel tim yang lebih terang di kanan. Hindari deretan kartu kecil dengan bobot visual sama. Aksi utama selalu menempel di bawah panel tim. Semua teks berikut adalah contoh tampilan, bukan data yang ditanam tetap.

~~~text
┌──────────────────────────────────────────────────────────────────────┐
│ EVERHOSTILE            [ Solo ] [ LAN ]              [⚙ Setelan]    │
├──────────────────────────────────────────┬───────────────────────────┤
│                                          │ TIM                 3 / 8 │
│      ilustrasi 2D mesin press            │ 2 siap                     │
│      dengan siluet crane dan pipa        │ ✓ Nara     Host    Siap    │
│                                          │ ✓ Dika     Kamu    Siap    │
│  ENDLESS SURVIVAL                        │ ○ Salma            Menunggu│
│  FOUNDRY                                 │                           │
│  Bertahan selama mungkin.                │ Mulai dalam 00:14          │
│  Perlengkapan awal   Pistol · Pisau      │ [      BATAL SIAP       ] │
├──────────────────────────────────────────┴───────────────────────────┤
│ [Senjata]      [Latihan]      [Rekor]             LAN · Terhubung    │
└──────────────────────────────────────────────────────────────────────┘
~~~

**Tampilan Solo.** Sorot Solo. Panel kanan berjudul “Bermain sendiri”, memuat nama lokal atau “Kamu”, status “Offline”, rekor Solo dan keterangan “Mulai 5 detik setelah siap”. Tampilkan **Siap**. Hilangkan tujuh slot kosong, alamat IP, indikator jaringan LAN dan tombol Tonton. Jika belum ada rekor, tulis “Belum ada pertandingan” hanya bila profil memang mencatat belum pernah bermain. Jika tidak tersedia riwayat, gunakan “Rekor 0 wave”.

**Tampilan LAN.** Panel kanan menampilkan jumlah koneksi dari kapasitas sesi, jumlah siap, nama, penanda Kamu dan Host, serta status per baris. Angka 3/8 berarti tiga koneksi dari delapan slot, sedangkan 2 siap berarti dua peserta siap. Setelah penguncian, ubah penamaan menjadi “Bermain” dan “Menonton” sesuai peran yang diketahui. Pengunjung yang belum menonton ditandai “Di lobby”. Jangan menebak status jaringan atau menampilkan ping palsu.

### Ukuran acuan dan adaptasi

| Bagian | Acuan 1280 × 720 | Perilaku |
|---|---|---|
| Area isi | Margin kiri kanan 40, atas bawah 24 | Di dalam batas aman. Padding dapat turun hingga 12 unit pada tampilan ringkas |
| Header | Tinggi 72 | Logo teks kiri, pilihan mode tengah, Setelan kanan |
| Isi | Tinggi 504, dua kolom lebar 728 dan 448, sela 24 | Pakai rasio kira-kira 62/38 dari ruang setelah sela |
| Footer | Tinggi 64 | Senjata, Latihan, Rekor dan status sesi |
| Jarak vertikal | 16 antara header, isi dan footer | Total 24 + 72 + 16 + 504 + 16 + 64 + 24 = 720 |
| Panel tim | Padding 24, baris pemain 52, tombol utama 64 | Hanya daftar pemain bergulir. Judul, waktu dan aksi utama tetap terlihat |

Ukuran adalah unit desain, bukan piksel fisik wajib. Gunakan Container dan minimum size. Hitung ruang setelah safe area serta skala teks. Target sentuh setara minimal 48 dp. Jika ruang sempit, kurangi dekorasi, ringkas keterangan dan pindahkan aksi sekunder ke menu **Lainnya**. Jika dua kolom tetap tidak muat, gunakan banner Foundry pendek di atas panel tim. Prioritaskan status, waktu dan tombol di layar pertama. Jangan mengecilkan seluruh UI sampai teks sulit dibaca.

Pada layar 20:9 perluas ilustrasi dengan crop proporsional. Pada tablet 4:3 batasi lebar isi dan biarkan daftar memakai tinggi tambahan. Untuk ukuran sangat pendek, sembunyikan ilustrasi dan pertahankan judul Foundry. Uji juga skala teks 125%, nama panjang dan delapan pemain. Nama memakai elipsis dan bisa dibaca penuh saat diketuk. Tag Host/Kamu tetap terlihat.

## 3. Arah seni dan umpan balik

- Dasar #101418, panel #1C242B, garis pemisah #39444D, teks utama #F4F5F1, teks sekunder #BCC7CF. Gunakan amber #FFAE38 untuk aksi utama dengan teks gelap #15191D. Status siap memakai centang dan teks hijau #9EDCAF. Kesalahan memakai ikon serta teks #FF9898.
- Ilustrasi memakai siluet press, tangki dan jalur berpipa dengan cahaya jingga dari sisi kiri. Gelapkan area di belakang judul. Buat menggunakan SVG lokal, TextureRect atau gambar bentuk melalui Control._draw(). Jika gambar gagal dimuat, tampilkan bidang warna, pola garis dan nama peta. Hindari render dunia 3D untuk dekorasi.
- Judul Foundry 56 unit tebal, judul panel 26, aksi utama 22 tebal, teks 18 dan label pendukung 16 pada acuan. Gunakan font lokal yang memuat seluruh karakter. Ikon harus punya label atau nama aksesibel dan tetap terbaca tanpa emoji.
- Tombol mempunyai keadaan normal, fokus keyboard, ditekan, menunggu, nonaktif dan gagal. Beri garis fokus jelas, perubahan warna saat ditekan dan alasan dekat tombol yang tidak aktif. Batal Siap memakai bidang gelap dengan garis amber, bukan tombol merah destruktif.
- Transisi panel 140–180 ms. Kurangi atau matikan animasi jika pengguna memilihnya. Bunyi ketuk sekali per aksi dan bunyi hitung sekali per detik untuk lima detik terakhir. Jangan menduplikasi bunyi yang sudah dijalankan game.gd. Informasi kritis tetap terbaca saat suara mati.

## 4. Fungsi panel

| Aksi | Isi dan perilaku | Saat ditutup |
|---|---|---|
| Solo | Mode lokal default. Jika sedang terhubung, jelaskan konsekuensi sebelum keluar dari LAN | Kembali ke dashboard lokal hanya setelah koneksi dilepas |
| LAN | Pilihan Buat Sesi dan Gabung. Tampilkan port bawaan dari Cfg.PORT, alamat host bila valid, input IP, port dan tombol Batal | Jika dibatalkan saat menghubungkan, hentikan percobaan lama dan abaikan hasil terlambat |
| Senjata | Bandingkan pistol, pisau, shotgun dan rifle melalui Cfg.WEAPONS. Tampilkan damage per pelet, magasin, cadangan, reload, harga dan penanda Awal atau Beli saat jeda | Tidak memberi barang, tidak mengubah loadout awal |
| Latihan | Simulator sasaran 2D dalam panel layar penuh dengan pilihan senjata, target, tombol tembak, isi ulang, damage terakhir dan reset | Hapus status latihan serta input tahan. Kembali ke fokus sebelumnya |
| Rekor | Baca best_solo dan best_coop dari profil lokal. Tampilkan wave selesai serta waktu aktif dari rekor yang sama | Catatan tetap tersimpan. Beri pesan bila profil gagal dibaca |
| Setelan | Gunakan panel yang ada untuk audio, grafis, kamera atas dan kontrol sentuh. Sediakan Terapkan dan Kembali | Jangan tinggalkan joystick aktif setelah keluar dari pratinjau tata letak |
| Tonton | Muncul untuk pengunjung saat PREPARE, WAVE atau SHOP dengan target valid | Tombol Kembali membuka dashboard tanpa menambah peserta |
| Keluar sesi | Client meninggalkan LAN. Host diberi peringatan jika tindakannya memutus semua pemain | Batal mempertahankan sesi, konfirmasi memulihkan Solo |

**Latihan 2D.** Gunakan target grafis dengan opsi jarak simulasi 3.6, 7.2 dan 10.8 m untuk senjata api. Sediakan target dekat 1 m untuk pisau. Modelkan damage badan saja, laju tembak, jumlah pelet dan waktu isi ulang menurut konfigurasi aktif. Beri label “Simulasi • tanpa hadiah”. Cadangan tak terbatas, tetapi magasin berkurang. Jika sebaran atau fisika tidak disimulasikan, tulis “Damage maksimum pada sasaran” untuk total pelet ideal. Tidak ada ray ke dunia, pemanggilan RPC serangan, kill, Cash atau perubahan profil. Jika peserta siap hendak masuk, tutup latihan sebelum memberi kontrol arena.

**Navigasi.** Sentuh atau klik untuk memilih. Tab dan Shift+Tab berpindah fokus, Enter atau Spasi mengaktifkan tombol, F memicu aksi Siap hanya dari dashboard aktif. Jangan proses F saat mengetik, mengedit kontrol atau membuka modal. Esc dan Kembali Android menutup keyboard virtual, lalu panel teratas, lalu konfirmasi keluar sesuai mode, satu langkah per input. Kembalikan fokus ke tombol asal setelah panel ditutup.

## 5. Sistem kesiapan dan koneksi

Pisahkan fase pertandingan milik host, mode jaringan, dan panel lokal. Membuka Setelan tidak mengubah fase. Waktu pada layar berasal dari snapshot host. Animasi, callback UI dan pergantian tab tidak pernah memulai pertandingan sendiri.

| Kondisi | Aksi utama | Respons |
|---|---|---|
| Solo, belum siap | Siap | Satu permintaan siap. Setelah diterima, tampilkan 00:05 dan Batal Siap |
| LAN belum terhubung | Buat Sesi atau Gabung | Jangan aktifkan Siap sampai identitas dan snapshot awal tersedia |
| Permintaan sedang diproses | Menghubungkan… atau Memperbarui… | Cegah kirim ganda. Sediakan batal untuk sambungan baru |
| Sebagian siap | Siap atau Batal Siap menurut pemain lokal | Host memulai 20 detik saat peserta pertama siap |
| Semua siap | Batal Siap | Pangkas sisa menjadi min(sisa, 5 detik). Jangan menambah waktu yang sudah lebih pendek |
| Ada yang batal atau keluar | Sesuai daftar terbaru | Jika tersisa peserta siap, waktu tidak diperpanjang. Jika nol, hapus timer dan kembali LOBBY |
| Timer mencapai nol | Memuat Foundry… bagi peserta yang dikunci | Host mengunci daftar sekali. Tampilkan status memuat tanpa persentase palsu |
| Pengunjung saat arena dipakai | Tonton atau Menunggu pemain aktif | Tampilkan fase dan wave bila tersedia. Jangan tampilkan “Wave 0” saat persiapan |
| RESULTS | Kembali ke Lobby untuk peserta | Setelah kembali lebih awal tampilkan “Menunggu sesi selesai” hingga reset global. Pengunjung tidak menerima hasil pribadi |
| Koneksi terputus | Kembali ke Solo atau Coba Lagi | Tampilkan alasan, hapus status menunggu serta timer lama, pertahankan profil |

- Gunakan ready_count dari peers sebelum penguncian. Setelah _lock_roster(), peers.ready sudah direset. Tentukan siapa yang masuk dari daftar peserta pertandingan, bukan centang sebelumnya.
- Satu tekanan mengirim nilai tujuan eksplisit. Blokir ketuk ganda, pengulangan tombol dan event emulasi mouse. Lepaskan status pending jika snapshot mengonfirmasi, permintaan ditolak, fase berubah, atau koneksi hilang. Bila tidak ada konfirmasi dalam 3 detik, tampilkan “Status belum terkonfirmasi” dan baca ulang keadaan terbaru sebelum mencoba lagi. Jangan memaksa sukses.
- Jika pemain menekan batal tepat saat waktu habis, keputusan host yang berlaku. Selama countdown, tampilkan waktu dan akses Batal Siap di atas panel sekunder bagi peserta siap. Jangan menutupi tombol dengan pesan singkat. Jangan berpindah mode ketika COUNTDOWN atau saat permintaan siap tertunda.
- Jika host tidak ikut bermain, dashboard tetap aktif sementara host menyimulasikan arena untuk peserta lain. Jangan menjeda SceneTree, jaringan, pengatur wave atau AI secara global karena menu seseorang terbuka.

## 6. Susunan scene yang disarankan

~~~text
Interface (HUD yang sudah ada)
└── SafeArea
    ├── LobbyScreen (Control, Full Rect)
    │   ├── Background (TextureRect atau Control)
    │   └── MarginContainer
    │       └── VBoxContainer
    │           ├── Header (logo, mode, Setelan)
    │           ├── Content (banner Foundry, panel sesi)
    │           │   └── SessionPanel
    │           │       ├── Status
    │           │       ├── ScrollContainer > RosterRows
    │           │       ├── Countdown
    │           │       └── PrimaryButton
    │           └── Footer (Senjata, Latihan, Rekor)
    ├── ModalLayer (LAN, setelan, statistik, latihan)
    └── CountdownOverlay (waktu dan batal saat modal terbuka)
~~~

Satu pengendali menerjemahkan snapshot menjadi tampilan. Hubungkan signal satu kali. Perbarui perbedaan data per ID pemain, bukan membangun ulang semua tombol setiap frame. Pertahankan posisi gulir dan fokus ketika nama, jumlah siap atau waktu berubah. Matikan penerimaan input pada dekorasi, blokir sentuhan yang menembus modal, dan cegah fokus pada kontrol tersembunyi.

Saat dashboard tampil, sembunyikan gamepad virtual, garis bidik, HUD tempur, indikator dunia dan reticle. Input mouse bebas. Hentikan input gerak dan tembak lokal, tetapi biarkan pesan jaringan, UI, dan simulasi host berjalan. Saat masuk Foundry, kosongkan input lama dan aktifkan kontrol permainan hanya setelah avatar serta kamera valid. Saat kembali, bersihkan target spectator, latihan, status pending dan efek sesi. Jangan ubah posisi arena atau mekanik combat.

## 7. Kriteria penerimaan

| ID | Tindakan | Hasil wajib |
|---|---|---|
| LB01 | Buka game offline dari profil baru | Dashboard Solo tampil langsung, tidak ada objek lobby fisik atau input gerak |
| LB02 | Tekan Siap lalu batal sebelum habis | Satu timer 5 detik, kembali idle tanpa masuk arena |
| LB03 | Tekan F dan ketuk Siap hampir bersamaan | Satu permintaan, satu perubahan status dan satu bunyi |
| LB04 | Empat koneksi LAN, tiga siap, satu melihat Senjata | Tiga masuk, wave 1 berisi 16 Walker, pengunjung bisa menonton |
| LB05 | Semua siap lalu satu batal | Sisa tidak naik, batal terakhir menghapus timer |
| LB06 | Masuk saat wave 7 lalu keluar dari spectator | Kembali ke menu, tidak mendapat Cash atau mengubah jumlah musuh |
| LB07 | Berlatih dengan rifle, tutup sambil menahan tembak | Tidak ada tembakan liar, hadiah atau senjata latihan di arena |
| LB08 | Tekan Siap, buka Setelan hingga waktu habis | Waktu tetap terlihat. Hanya peserta terkunci masuk arena dengan kontrol bersih |
| LB09 | IP salah, sesi penuh, host putus atau percobaan dibatalkan | Tidak ada status menggantung. Solo bisa dimainkan tanpa memulai ulang |
| LB10 | Host tetap di menu dan dua client bermain | Wave berjalan untuk dua peserta. Host bisa menonton lalu kembali |
| LB11 | Delapan nama panjang, 125% teks, cek 16:9, 20:9 dan 4:3 | Tidak ada elemen bertumpuk. Daftar bisa digulir, waktu dan aksi utama tetap terlihat |
| LB12 | Ketik IP lalu tekan Kembali Android berulang | Keyboard lalu modal tertutup secara berurutan. Tidak ada aksi ganda |
| LB13 | Kalah, kembali lebih awal, mainkan tiga sesi | Profil bertahan, tombol aktif kembali setelah reset, tidak ada duplikasi node atau signal |
| LB14 | Pulihkan aplikasi setelah kehilangan fokus saat countdown | Solo mengikuti aturan jeda, LAN mengikuti snapshot terbaru. Tidak ada ketukan sisa |
| LB15 | Periksa kamera dan senjata dalam Foundry sesudah migrasi | Kamera atas, tembakan otomatis, kontrol sentuh, toko dan revive tetap bekerja |

Bukti minimal berupa screenshot Solo, LAN penuh, countdown, pengunjung dan tampilan sempit. Sertakan hasil tes aktual, perangkat dan keterbatasan. Semua skenario di atas masih berupa target sampai implementasi dijalankan.
