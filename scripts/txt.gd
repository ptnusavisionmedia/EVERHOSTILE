class_name Txt
## Semua teks yang dibaca pemain, dalam Bahasa Indonesia dan Inggris.
##
## Txt.t("kunci", [isi]) mengembalikan teks dalam bahasa aktif.
## Pesan yang lewat jaringan dikirim sebagai [kunci, isi] lalu dibaca dengan Txt.say(),
## sehingga tiap pemain LAN melihat bahasanya sendiri.

const LANGS := {"id": "Indonesia", "en": "English"}
const GROUP := "i18n"
## Node yang menyusun teksnya sendiri lewat fungsi retranslate().
const LIVE := "i18n_live"

static var lang := "id"

## kunci: [Indonesia, Inggris]
const T := {
	# Umum
	"cancel": ["Batal", "Cancel"],
	"settings": ["Pengaturan", "Settings"],
	"loading": ["Memuat...", "Loading..."],
	"coop": ["Co-op", "Co-op"],
	"solo": ["Solo", "Solo"],
	"lan": ["LAN", "LAN"],

	# Senjata dan musuh
	"weapon.pistol": ["Duri Karang", "Coral Spine"],
	"weapon.shotgun": ["Kerang Badai", "Storm Conch"],
	"weapon.rifle": ["Tombak Leviathan", "Leviathan Lance"],
	"weapon.minigun": ["Pusaran Kraken", "Kraken Maelstrom"],
	"weapon.classic_pistol": ["Pistol", "Pistol"],
	"weapon.classic_shotgun": ["Shotgun", "Shotgun"],
	"weapon.classic_rifle": ["Rifle", "Rifle"],
	"weapon.classic_minigun": ["Minigun", "Minigun"],
	"weapon.undead_pistol": ["Jari Lich", "Lich Finger"],
	"weapon.undead_shotgun": ["Rahang Kubur", "Grave Maw"],
	"weapon.undead_rifle": ["Gagak Penuai", "Reaper Raven"],
	"weapon.undead_minigun": ["Raja Kubur", "Grave King"],
	"weapon.demon_pistol": ["Pakta Darah", "Blood Pact"],
	"weapon.demon_shotgun": ["Gerbang Neraka", "Hellgate"],
	"weapon.demon_rifle": ["Trisula Belial", "Belial Trident"],
	"weapon.demon_minigun": ["Gerhana Abaddon", "Abaddon Eclipse"],
	"skill.rockets": ["Hujan Roket", "Rocket Barrage"],
	"skill.rockets_info": ["Tiap %d tembakan, %d roket menghantam zombie di arah tembakanmu.", "Every %d shots, %d rockets strike the zombies in your line of fire."],
	"skill.kraken": ["Amukan Kraken", "Kraken's Wrath"],
	"skill.kraken_info": ["Tiap %d kill, pusaran dan %d tentakel menghantam zombie di arah tembakanmu.", "Every %d kills, a maelstrom with %d tentacles crushes zombies in your line of fire."],
	"skill.grave": ["Kebangkitan Raja Kubur", "Rise of the Grave King"],
	"skill.grave_info": ["Tiap %d kill, %d tangan mencengkeram zombie di arah tembakanmu, lalu Raja Kubur menebas dengan sabitnya.", "Every %d kills, %d hands seize zombies in your line of fire, then the Grave King reaps them."],
	"skill.eclipse": ["Tatapan Gerhana", "Eclipse Gaze"],
	"skill.eclipse_info": ["Tiap %d kill, matahari hitam terbit di arah tembakanmu: %d sinar neraka menyapu medan, lalu matahari itu jatuh dan meledak.", "Every %d kills, a black sun rises in your line of fire: %d hellfire beams sweep the field, then the sun falls and erupts."],
	"skill.ready": ["SIAP", "READY"],
	"family.classic": ["KLASIK", "CLASSIC"],
	"family.sea": ["LAUT", "SEA"],
	"family.undead": ["UNDEAD", "UNDEAD"],
	"family.demon": ["IBLIS", "DEMON"],
	"class.pistol": ["PISTOL", "PISTOL"],
	"class.shotgun": ["SHOTGUN", "SHOTGUN"],
	"class.rifle": ["RIFLE", "RIFLE"],
	"class.minigun": ["MINIGUN", "MINIGUN"],
	"boss": ["RAJA ZOMBIE", "ZOMBIE KING"],
	"zone.north": ["utara", "north"],
	"zone.south": ["selatan", "south"],
	"zone.east": ["timur", "east"],
	"zone.west": ["barat", "west"],

	# Lobby
	"nav.home": ["BERANDA", "HOME"],
	"nav.weapons": ["SENJATA", "WEAPONS"],
	"nav.training": ["LATIHAN", "TRAINING"],
	"nav.records": ["REKOR", "RECORDS"],
	"map.graveyard": ["PEMAKAMAN", "GRAVEYARD"],
	"map.hell": ["NERAKA", "HELL"],
	"map.pick_graveyard": ["Pemakaman", "Graveyard"],
	"map.pick_hell": ["Neraka", "Hell"],
	"map.host": ["Peta dipilih oleh host", "The host picks the map"],
	"weapons.demon_tokens": ["Token iblis", "Demon tokens"],
	"hud.zone_east.hell": ["CELAH TIMUR TERBUKA DALAM %d", "EAST RIFTS OPEN IN %d"],
	"hud.zone_west.hell": ["CELAH BARAT TERBUKA DALAM %d", "WEST RIFTS OPEN IN %d"],
	"boss.hell": ["RAJA IBLIS", "DEMON KING"],
	"say.prepare.hell": ["Bersiaplah! Iblis akan keluar dari celah lahar di utara dan selatan.", "Get ready! Demons will crawl out of the northern and southern rifts."],
	"say.rush_on.hell": ["%s menyalakan Skip Wave. Iblis akan terus berdatangan!", "%s turned on Skip Wave. Demons will keep coming!"],
	"say.rush_off.hell": ["Skip Wave dimatikan. Habisi sisa iblis untuk beristirahat.", "Skip Wave is off. Clear the remaining demons to take a break."],
	"say.zone_forced.hell": ["Iblis muncul dekat sekali, di celah %s!", "Demons are rising close by, from the %s rifts!"],
	"say.hold_touch.hell": ["Tahan TEMBAK untuk menembak terus. Peluru mengejar iblis sendiri. Tombol KAMERA mengganti sudut pandang.", "Hold FIRE to keep shooting. Bullets chase demons on their own. The CAMERA button switches the view."],
	"say.hold_key.hell": ["Tahan klik kiri atau Spasi untuk menembak terus. Peluru mengejar iblis sendiri. Tekan V untuk mengganti kamera.", "Hold left-click or Space to keep shooting. Bullets chase demons on their own. Press V to switch the camera."],
	"res.kills.hell": ["Iblis dikalahkan", "Demons taken down"],
	"res.tokens.hell": ["+%d token iblis • tabungan %d", "+%d demon tokens • %d saved"],
	"home.mode": ["ENDLESS SURVIVAL", "ENDLESS SURVIVAL"],
	"home.tag": ["Seberapa lama kamu bisa bertahan?", "How long can you survive?"],
	"lobby.retry": ["Coba Lagi", "Try Again"],
	"lobby.leave": ["Keluar Sesi", "Leave Session"],
	"lobby.record_none": ["Belum ada rekor", "No record yet"],
	"lobby.record_time": ["Rekor: wave %d • %s", "Best: wave %d • %s"],
	"lobby.ready": ["Siap", "Ready"],
	"lobby.unready": ["Batal Siap", "Not Ready"],
	"lobby.updating": ["Sebentar...", "One moment..."],
	"lobby.offline": ["OFFLINE", "OFFLINE"],
	"lobby.connecting": ["Menghubungkan...", "Connecting..."],
	"lobby.session_host": ["LAN • Host", "LAN • Host"],
	"lobby.session_joined": ["LAN • Terhubung", "LAN • Connected"],
	"lobby.lan_title": ["Sesi LAN", "LAN Session"],
	"lobby.loading": ["Memuat data sesi...", "Loading session..."],
	"lobby.solo_title": ["Main Sendiri", "Solo Run"],
	"lobby.solo_status": ["Tanpa koneksi internet", "No connection needed"],
	"lobby.solo_info": ["Permainan dimulai 5 detik setelah kamu siap.", "The match starts 5 seconds after you ready up."],
	"lobby.team": ["TIM", "SQUAD"],
	"lobby.running": ["%d bermain • %d di lobby", "%d playing • %d in lobby"],
	"lobby.ready_count": ["%d pemain siap", "%d ready"],
	"lobby.state_ready": ["Siap", "Ready"],
	"lobby.state_waiting": ["Menunggu", "Waiting"],
	"lobby.state_playing": ["Bermain", "Playing"],
	"lobby.state_watching": ["Menonton", "Watching"],
	"lobby.state_lobby": ["Di lobby", "In lobby"],
	"lobby.tag_host": ["Host", "Host"],
	"lobby.tag_me": ["Kamu", "You"],
	"lobby.host_ip": ["IP host: %s • port %d", "Host IP: %s • port %d"],
	"lobby.starts": ["Mulai dalam %s", "Starting in %s"],
	"lobby.busy": ["Sedang berlangsung • %s", "In progress • %s"],
	"lobby.stage_prepare": ["Persiapan", "Getting ready"],
	"lobby.stage_wave": ["Wave %d", "Wave %d"],
	"lobby.stage_results": ["Hasil akhir", "Final results"],
	"lobby.wait_end": ["Menunggu Tim Selesai", "Waiting for Squad"],
	"lobby.wait_players": ["Menunggu Pemain", "Waiting for Players"],
	"lobby.watch": ["Tonton", "Spectate"],

	# Halaman senjata, rekor, latihan
	"stat.damage": ["Damage", "Damage"],
	"stat.rate": ["Laju tembak", "Fire rate"],
	"stat.range": ["Jangkauan", "Range"],
	"stat.dps": ["Damage/detik", "Damage/second"],
	"stat.per_sec": ["%.1f/dtk", "%.1f/s"],
	"home.goal": ["%s  %d/%d", "%s  %d/%d"],
	"home.can": ["%s sudah bisa dibeli!", "%s is ready to buy!"],
	"weapons.turn": ["Geser untuk memutar 360°", "Drag to spin 360°"],
	"weapons.equip": ["Pakai", "Equip"],
	"weapons.equipped": ["Sedang Dipakai", "Equipped"],
	"weapons.badge": ["DIPAKAI", "EQUIPPED"],
	"weapons.tokens": ["Token zombie", "Zombie tokens"],
	"weapons.soon": ["COMING SOON", "COMING SOON"],
	"weapons.buy": ["Beli • %d token", "Buy • %d tokens"],
	"weapons.confirm": ["Tekan Lagi untuk Beli", "Press Again to Buy"],
	"weapons.short": ["Kurang %d Token", "%d Tokens Short"],
	"weapons.failed": ["Profil gagal disimpan, token dikembalikan", "Could not save your profile, tokens refunded"],
	"weapons.first": ["TAHAP 1 • SENJATA AWAL", "TIER 1 • STARTER"],
	"weapons.tier": ["TAHAP %d • UPGRADE %d KOIN", "TIER %d • UPGRADE %d COINS"],
	"records.title": ["REKOR TERBAIKMU", "YOUR BEST RUNS"],
	"records.solo": ["SOLO", "SOLO"],
	"records.coop": ["CO-OP", "CO-OP"],
	"records.wave": ["WAVE %d", "WAVE %d"],
	"records.none": ["BELUM ADA", "NONE YET"],
	"records.time": ["Bertahan %s", "Survived %s"],
	"records.next": ["Target berikutnya: wave %d", "Next target: wave %d"],
	"records.full": ["Semua lencana sudah diraih", "Every badge earned"],
	"train.shots": ["Tembakan", "Shots"],
	"train.hit": ["Damage", "Damage"],
	"train.dps": ["Per detik", "Per second"],
	"train.total": ["Total damage", "Total damage"],
	"train.need": ["TEMBAKAN PER ZOMBIE", "SHOTS PER ZOMBIE"],
	"foe.walker": ["Pejalan", "Walker"],
	"foe.runner": ["Pelari", "Runner"],
	"foe.armored": ["Berzirah", "Armored"],
	"foe.crusher": ["Penghancur", "Crusher"],
	"train.fire": ["TEMBAK (tahan)", "FIRE (hold)"],
	"train.reset": ["Ulangi", "Reset"],

	# Kontrol sentuh
	"touch.fire": ["TEMBAK", "FIRE"],
	"touch.view": ["KAMERA", "CAMERA"],
	"touch.ads": ["BIDIK", "AIM"],
	"touch.interact": ["TOLONG", "REVIVE"],
	"touch.pistol": ["KARANG", "CORAL"],
	"touch.shotgun": ["BADAI", "CONCH"],
	"touch.rifle": ["TOMBAK", "LANCE"],
	"touch.minigun": ["KRAKEN", "KRAKEN"],
	"touch.classic_pistol": ["PISTOL", "PISTOL"],
	"touch.classic_shotgun": ["SHOTGUN", "SHOTGUN"],
	"touch.classic_rifle": ["RIFLE", "RIFLE"],
	"touch.classic_minigun": ["MINIGUN", "MINIGUN"],
	"touch.undead_pistol": ["JARI", "FINGER"],
	"touch.undead_shotgun": ["RAHANG", "MAW"],
	"touch.undead_rifle": ["GAGAK", "RAVEN"],
	"touch.undead_minigun": ["RAJA", "KING"],
	"touch.demon_pistol": ["PAKTA", "PACT"],
	"touch.demon_shotgun": ["GERBANG", "GATE"],
	"touch.demon_rifle": ["TRISULA", "TRIDENT"],
	"touch.demon_minigun": ["GERHANA", "ECLIPSE"],
	"touch.ready": ["SIAP", "READY"],
	"touch.skip": ["SKIP", "SKIP"],
	"touch.stop": ["STOP", "STOP"],
	"touch.health": ["+HP", "+HP"],
	"item.health": ["upgrade HP", "HP upgrade"],
	"hud.health": ["+HP  •  %d koin  [H]", "+HP  •  %d coins  [H]"],
	"hud.heal": ["PULIHKAN HP  •  %d koin  [H]", "HEAL  •  %d coins  [H]"],
	"hud.break": ["Wave berikutnya dalam %d detik", "Next wave in %d seconds"],
	"say.break": ["Istirahat sebentar. Upgrade senjata atau HP kamu.", "Take a breath. Upgrade your weapon or HP."],
	"say.health": ["HP maksimum naik jadi %d", "Max HP is now %d"],
	"say.healed": ["HP pulih penuh", "HP fully restored"],
	"touch.upgrade": ["UPGRADE", "UPGRADE"],
	"touch.menu": ["MENU", "MENU"],

	# Layar bermain
	"hud.wave": ["WAVE", "WAVE"],
	"hud.prepare": ["BERSIAP • %d", "GET READY • %d"],
	"hud.cleared": ["WAVE %d SELESAI", "WAVE %d CLEARED"],
	"hud.finished": ["PERMAINAN SELESAI", "GAME OVER"],
	"hud.zone_east": ["KUBURAN TIMUR BANGKIT DALAM %d", "EAST GRAVES AWAKEN IN %d"],
	"hud.zone_west": ["KUBURAN BARAT BANGKIT DALAM %d", "WEST GRAVES AWAKEN IN %d"],
	"hud.skip": ["SKIP WAVE  [G]", "SKIP WAVE  [G]"],
	"hud.skip_stop": ["SKIP WAVE AKTIF  [G]", "SKIP WAVE ON  [G]"],
	"hud.view_top": ["TEMBAK [TAHAN KLIK]     FIRST PERSON [V]", "FIRE [HOLD CLICK]     FIRST PERSON [V]"],
	"hud.view_fps": ["TEMBAK [TAHAN KLIK]     DARI ATAS [V]", "FIRE [HOLD CLICK]     TOP-DOWN [V]"],
	"hud.upgrade": ["UPGRADE KE %s  •  %d koin  [Q]", "UPGRADE TO %s  •  %d coins  [Q]"],
	"hud.down_short": ["TUMBANG %d", "DOWN %d"],
	"hud.dead_short": ["GUGUR", "DEAD"],
	"hud.down": ["TUMBANG • tunggu bantuan, %d detik lagi", "DOWN • hold on for help, %d seconds left"],
	"hud.helped": ["Rekanmu sedang menolong", "A teammate is reviving you"],
	"hud.helping": ["Menolong... %.1f detik", "Reviving... %.1f seconds"],
	"hud.help": ["Tahan untuk menolong %s", "Hold to revive %s"],
	"hud.help_key": ["[E] Tahan untuk menolong %s", "[E] Hold to revive %s"],
	"hud.dead": ["Kamu gugur dan akan kembali saat jeda • Menonton %s", "You died and will return at the next break • Watching %s"],
	"hud.watching": ["Menonton %s", "Watching %s"],
	"hud.watch_wave": ["WAVE %d", "WAVE %d"],
	"hud.watch_prepare": ["PERSIAPAN", "GETTING READY"],
	"hud.watch_break": ["JEDA", "BREAK"],
	"hud.back": ["Kembali ke Menu", "Back to Menu"],
	"hud.coins": ["+%d koin", "+%d coins"],

	# Kejadian dalam pertandingan (juga dikirim lewat LAN)
	"say.wave_start": ["Wave %d dimulai!", "Wave %d has begun!"],
	"say.hold_touch": ["Tahan TEMBAK untuk menembak terus. Peluru mengejar zombie sendiri. Tombol KAMERA mengganti sudut pandang.", "Hold FIRE to keep shooting. Bullets chase zombies on their own. The CAMERA button switches the view."],
	"say.hold_key": ["Tahan klik kiri atau Spasi untuk menembak terus. Peluru mengejar zombie sendiri. Tekan V untuk mengganti kamera.", "Hold left-click or Space to keep shooting. Bullets chase zombies on their own. Press V to switch the camera."],
	"say.view_fps": ["Kamera first person", "First-person camera"],
	"say.view_top": ["Kamera dari atas", "Top-down camera"],
	"say.wave_next": ["Wave %d datang!", "Wave %d incoming!"],
	"say.wave_passed": ["Wave %d terlewati • bonus %d koin", "Wave %d survived • %d bonus coins"],
	"say.wave_cleared": ["Wave %d selesai • bonus %d koin", "Wave %d cleared • %d bonus coins"],
	"say.rush_on": ["%s menyalakan Skip Wave. Zombie akan terus berdatangan!", "%s turned on Skip Wave. Zombies will keep coming!"],
	"say.rush_off": ["Skip Wave dimatikan. Habisi sisa zombie untuk beristirahat.", "Skip Wave is off. Clear the remaining zombies to take a break."],
	"say.zone_east": ["Kubur di sisi timur akan bangkit di wave berikutnya", "The eastern graves awaken next wave"],
	"say.zone_west": ["Kubur di sisi barat akan bangkit di wave berikutnya", "The western graves awaken next wave"],
	"say.zone_forced": ["Zombie bangkit dekat sekali, di kubur %s!", "Zombies are rising close by, in the %s graves!"],
	"say.boss": ["RAJA ZOMBIE bangkit dari kubur %s!", "THE ZOMBIE KING is rising from the %s graves!"],
	"say.down": ["%s tumbang!", "%s is down!"],
	"say.dead": ["%s gugur", "%s has fallen"],
	"say.revived": ["%s bangkit kembali", "%s is back up"],
	"say.busy_help": ["Rekan lain sudah menolongnya", "Another teammate is already helping"],
	"say.locked": ["Kamu belum punya %s", "You don't have the %s yet"],
	"say.short": ["Butuh %d koin lagi untuk %s", "You need %d more coins for the %s"],
	"say.weapon_up": ["Senjata tahap %d didapat: %s", "Tier %d weapon unlocked: %s"],
	"say.prepare": ["Bersiaplah! Zombie akan bangkit dari kubur di utara dan selatan.", "Get ready! Zombies will rise from the northern and southern graves."],
	"say.back": ["Kamu kembali bertempur!", "You're back in the fight!"],
	"end.team": ["Seluruh tim gugur", "Your squad was wiped out"],
	"end.solo": ["Kamu gugur", "You were defeated"],
	"end.error": ["Permainan dihentikan karena gangguan teknis", "The match was stopped by a technical problem"],

	# Toko

	# Hasil
	"res.title": ["PERMAINAN SELESAI", "GAME OVER"],
	"res.waves": ["Wave selesai", "Waves cleared"],
	"res.time": ["Waktu bertahan", "Time survived"],
	"res.kills": ["Zombie dikalahkan", "Zombies taken down"],
	"res.score": ["%d kill • %d assist", "%d kills • %d assists"],
	"res.tokens": ["+%d token zombie • tabungan %d", "+%d zombie tokens • %d saved"],
	"res.best": ["Rekor terbaik: wave %d • %s", "Personal best: wave %d • %s"],
	"res.new": ["REKOR BARU!", "NEW RECORD!"],
	"res.return": ["Kembali ke lobby dalam %d detik", "Returning to the lobby in %d seconds"],
	"res.retry": ["Simpan Ulang", "Try Saving Again"],
	"res.back": ["Kembali ke Lobby", "Back to Lobby"],

	# Jeda dan keluar
	"pause.title": ["JEDA", "PAUSED"],
	"pause.resume": ["Lanjutkan", "Resume"],
	"pause.lan": ["Main Bersama (LAN)", "Play Together (LAN)"],
	"pause.lobby": ["Kembali ke Lobby", "Back to Lobby"],
	"pause.quit": ["Keluar dari Game", "Quit Game"],
	"quit.title": ["Keluar dari EVERHOSTILE?", "Quit EVERHOSTILE?"],
	"quit.yes": ["Ya, Keluar", "Yes, Quit"],
	"leave.title": ["Keluar dari sesi LAN?", "Leave the LAN session?"],
	"leave.host": ["Kamu adalah host. Jika kamu keluar, semua pemain akan terputus.", "You are the host. Leaving will disconnect everyone."],
	"leave.client": ["Kamu akan kembali ke mode Solo.", "You will return to Solo mode."],
	"leave.yes": ["Ya, Keluar Sesi", "Yes, Leave"],

	# Pengaturan
	"set.title": ["PENGATURAN", "SETTINGS"],
	"set.tab_general": ["Umum", "General"],
	"set.tab_audio": ["Suara", "Audio"],
	"set.tab_view": ["Tampilan", "Display"],
	"set.tab_controls": ["Kontrol", "Controls"],
	"set.language": ["Bahasa", "Language"],
	"set.camera_view": ["Sudut pandang", "Camera view"],
	"set.view_top": ["Dari atas", "Top-down"],
	"set.view_fps": ["First person", "First person"],
	"set.fov": ["Luas pandang (first person)", "Field of view (first person)"],
	"set.cam_distance": ["Jarak kamera (dari atas)", "Camera distance (top-down)"],
	"set.master": ["Volume utama", "Master volume"],
	"set.music": ["Volume musik", "Music volume"],
	"set.effects": ["Volume efek suara", "Sound effects volume"],
	"set.camera_shake": ["Guncangan kamera", "Camera shake"],
	"set.touch_opacity": ["Kejelasan tombol sentuh", "Touch button opacity"],
	"set.ui_scale": ["Ukuran tampilan", "Interface size"],
	"set.reduce_flashes": ["Kurangi kilatan dan animasi", "Reduce flashes and motion"],
	"set.left_handed": ["Mode kidal", "Left-handed layout"],
	"set.left_fire": ["Tombol tembak tambahan di kiri", "Extra fire button on the left"],
	"set.look_sensitivity": ["Kecepatan kamera (first person)", "Camera speed (first person)"],
	"set.hold_ads": ["Tahan tombol untuk membidik", "Hold to aim"],
	"set.tap_revive": ["Cukup ketuk untuk menolong rekan", "Tap instead of hold to revive"],
	"set.high_contrast": ["Kontras tinggi", "High contrast"],
	"set.force_touch": ["Tampilkan kontrol sentuh di PC", "Show touch controls on PC"],
	"set.preset": ["Kualitas grafis", "Graphics quality"],
	"set.hemat": ["Hemat", "Low"],
	"set.seimbang": ["Seimbang", "Balanced"],
	"set.lancar": ["Lancar", "Smooth"],
	"set.tinggi": ["Tinggi", "High"],
	"set.preset_used": ["Kualitas grafis: %s", "Graphics quality: %s"],
	"set.name": ["Nama pemain", "Player name"],
	"set.layout": ["Atur Posisi Tombol Sentuh", "Customize Touch Buttons"],
	"set.reset": ["Kembalikan ke Pengaturan Awal", "Restore Defaults"],
	"set.apply": ["Simpan & Kembali", "Save & Return"],
	"edit.done": ["Selesai", "Done"],
	"edit.reset": ["Kembalikan Posisi", "Reset Layout"],

	# LAN
	"lan.title": ["MAIN BERSAMA (LAN)", "PLAY TOGETHER (LAN)"],
	"lan.ip_hint": ["IP host, misalnya 192.168.1.10", "Host IP, e.g. 192.168.1.10"],
	"lan.port_hint": ["Port (biasanya %d)", "Port (default %d)"],
	"lan.create": ["Buat Sesi", "Host Game"],
	"lan.join": ["Gabung", "Join"],
	"lan.paste": ["Tempel IP", "Paste IP"],
	"lan.check": ["Cek IP", "Check IP"],
	"lan.connecting": ["Menghubungkan ke %s:%d...", "Connecting to %s:%d..."],
	"lan.host_ok": ["Sesi aktif • IP %s • port %d • %d/%d pemain", "Session is live • IP %s • port %d • %d/%d players"],
	"lan.host_no_ip": ["Sesi aktif, tetapi perangkat ini belum tersambung ke Wi-Fi atau LAN", "Session is live, but this device isn't on Wi-Fi or LAN yet"],
	"lan.joined": ["Terhubung ke %s:%d", "Connected to %s:%d"],
	"lan.solo_ip": ["Kamu sedang bermain solo. IP perangkat ini: %s", "You're playing solo. This device's IP: %s"],
	"lan.solo_no_ip": ["Kamu sedang bermain solo. Sambungkan perangkat ke Wi-Fi atau LAN untuk main bersama.", "You're playing solo. Connect to Wi-Fi or LAN to play together."],
	"lan.created": ["Sesi LAN siap! Bagikan IP %s dan port %d ke temanmu.", "LAN session ready! Share IP %s and port %d with your friends."],
	"lan.no_ip": ["Belum tersambung ke Wi-Fi atau LAN", "Not connected to Wi-Fi or LAN"],
	"lan.connected": ["Berhasil terhubung", "Connected"],
	"lan.cancelled": ["Sambungan dibatalkan", "Connection cancelled"],
	"lan.peer_joined": ["%s bergabung", "%s joined"],
	"lan.peer_left": ["%s keluar", "%s left"],
	"lan.lobby_only": ["Kembali ke lobby dan batalkan status siap untuk berganti mode", "Return to the lobby and un-ready to switch modes"],
	"lan.left": ["Kamu keluar dari sesi", "You left the session"],
	"lan.back_solo": ["Kembali ke mode Solo", "Back in Solo mode"],
	"lan.ready_lost": ["Status siapmu belum diterima host. Coba lagi.", "The host hasn't received your ready status. Try again."],
	"lan.no_match": ["Belum ada permainan untuk ditonton", "There's no match to watch yet"],
	"net.fail": ["Tidak dapat terhubung ke host", "Couldn't connect to the host"],
	"net.host_left": ["Host mengakhiri sesi. Kamu kembali ke lobby.", "The host ended the session. You're back in the lobby."],
	"net.port": ["Port %d tidak dapat dibuka. Coba port lain.", "Port %d couldn't be opened. Try another port."],
	"net.bad_ip": ["Alamat IP tidak valid", "Invalid IP address"],
	"net.no_reach": ["Host tidak dapat dihubungi. Periksa jaringan dan izin aplikasi.", "Couldn't reach the host. Check your network and app permissions."],
	"net.timeout": ["Host tidak merespons. Periksa IP dan jaringan.", "The host didn't respond. Check the IP and your network."],
	"net.version": ["Versi game kamu berbeda dengan host. Gunakan versi yang sama.", "Your game version doesn't match the host. Use the same version."],
	"net.full": ["Sesi sudah penuh", "This session is full"],

	# Profil
	"profile.broken": ["Data pemain rusak, jadi cadangannya dipakai. Berkas lama tetap disimpan.", "Your player data was damaged, so a backup was loaded. The old file was kept."],
	"profile.newer": ["Data pemain berasal dari versi game yang lebih baru dan tidak akan diubah.", "Your player data is from a newer version of the game and won't be changed."],
	"profile.unsaved": ["Rekor belum tersimpan", "Your record hasn't been saved"],
}


static var hell := false    # peta Neraka: kunci "<kunci>.hell" dipakai bila ada


static func set_language(value: String) -> void:
	lang = value if LANGS.has(value) else "id"


## Isi berupa Array dianggap pesan [kunci, isi] dan ikut diterjemahkan.
static func t(key: String, args: Array = []) -> String:
	if hell and T.has(key + ".hell"):
		key += ".hell"
	if not T.has(key):
		return key
	var text: String = T[key][1 if lang == "en" else 0]
	if args.is_empty():
		return text
	return text % args.map(func(a): return say(a) if a is Array else a)


## Baca pesan: [kunci, isi] diterjemahkan, teks biasa (misalnya nama pemain) tidak diubah.
static func say(message) -> String:
	if message is Array:
		if message.is_empty():
			return ""
		return t(str(message[0]), message[1] if message.size() > 1 and message[1] is Array else [])
	return str(message)


static func weapon(id: String) -> String:
	return t("weapon." + id)


## Pasang teks tetap pada sebuah node; ikut berganti saat bahasa diubah.
static func bind(node: Node, key: String, property := "text", args: Array = []) -> void:
	node.set_meta("i18n", [key, property, args])
	node.add_to_group(GROUP)
	node.set(property, t(key, args))


static func refresh(tree: SceneTree) -> void:
	tree.call_group(LIVE, "retranslate")
	for node in tree.get_nodes_in_group(GROUP):
		var m: Array = node.get_meta("i18n")
		node.set(m[1], t(m[0], m[2]))
