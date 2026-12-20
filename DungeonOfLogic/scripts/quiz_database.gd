extends RefCounted
class_name QuizDatabase

const TIME_LIMITS := {2: 15.0, 3: 20.0, 4: 25.0, 5: 30.0}
const QUESTION_CATEGORIES := {2: "Logika Dasar", 3: "Logika Menengah", 4: "Logika Lanjutan", 5: "Logika Tantangan"}

# Each entry contains the prompt, the correct answer, then three distractors.
# Sumber: Bank_Soal_Logika_Berpikir_Level_2_5_dan_Bos.pdf.
# Level 2-5 memakai kategori sesuai PDF; soal Logika Master pada bagian bos sengaja tidak digunakan.
# Semua level bos memakai bank level 2-5 yang sesuai tingkatnya.
const QUESTION_BANKS := {
	2: [
		["Lanjutkan pola angka berikut: 2, 4, 6, 8, ...", "10", "11", "12", "9"],
		["Andi lebih tinggi dari Budi. Budi lebih tinggi dari Citra. Siapa yang paling tinggi?", "Andi", "Tidak dapat ditentukan", "Budi", "Citra"],
		["Panas berhubungan dengan Api, sebagaimana Dingin berhubungan dengan ...", "Es", "Kayu", "Lampu", "Asap"],
		["Jika hari ini adalah hari Rabu, dua hari setelah besok adalah hari ...", "Sabtu", "Minggu", "Jumat", "Kamis"],
		["Manakah yang TIDAK termasuk dalam kelompok yang sama: Apel, Mangga, Wortel, Pisang?", "Wortel", "Pisang", "Apel", "Mangga"],
		["Lanjutkan pola huruf berikut: A, C, E, G, ...", "I", "J", "H", "K"],
		["Kotak Merah lebih berat dari Kotak Biru. Kotak Hijau lebih ringan dari Kotak Biru. Kotak mana yang paling ringan?", "Kotak Hijau", "Kotak Merah", "Kotak Biru", "Merah dan Hijau sama"],
		["Burung terbang dengan Sayap, sebagaimana Ikan berenang dengan ...", "Sirip", "Ekor saja", "Sisik", "Insang"],
		["Lanjutkan pola angka berikut: 5, 10, 15, 20, ...", "25", "30", "22", "24"],
		["Semua kucing adalah hewan. Milo adalah seekor kucing. Kesimpulan yang benar adalah ...", "Milo adalah hewan", "Milo bukan hewan", "Kucing bukan hewan", "Semua hewan adalah kucing"],
		["Di sebuah antrean, Rina berdiri tepat di depan Sinta. Tono berdiri tepat di belakang Sinta. Siapa yang berada di tengah?", "Sinta", "Tidak ada", "Tono", "Rina"],
		["Jika hujan turun, jalanan menjadi basah. Saat ini hujan turun. Maka ...", "Jalanan menjadi basah", "Hujan segera berhenti", "Jalanan tetap kering", "Matahari bersinar terik"],
		["Lanjutkan pola angka menurun: 30, 27, 24, 21, ...", "18", "19", "17", "15"],
		["Dokter bekerja di Rumah Sakit, sebagaimana Guru bekerja di ...", "Sekolah", "Bandara", "Bengkel", "Pasar"],
		["Manakah yang berbeda dari lainnya: Segitiga, Persegi, Lingkaran, Kubus?", "Kubus", "Persegi", "Lingkaran", "Segitiga"],
		["Dina datang lebih awal dari Eko. Eko datang lebih awal dari Fajar. Siapa yang datang paling akhir?", "Fajar", "Dina dan Fajar", "Eko", "Dina"],
		["Lanjutkan pola huruf: Z, Y, X, W, ...", "V", "S", "T", "U"],
		["Jika semua pintu dikunci, maka tidak ada orang yang bisa masuk. Semua pintu sedang dikunci. Maka ...", "Tidak ada orang yang bisa masuk", "Sebagian orang bisa masuk", "Pintu akan terbuka sendiri", "Satu pintu tidak dikunci"],
		["Mata untuk Melihat, sebagaimana Telinga untuk ...", "Mendengar", "Berbicara", "Mencium bau", "Berjalan"],
		["Sebuah lomba diikuti 3 pelari: Ali, Bagus, dan Candra. Ali bukan juara 1 dan bukan juara 3. Juara berapakah Ali?", "Juara 2", "Tidak masuk 3 besar", "Juara 1", "Juara 3"]
	],
	3: [
		["Lanjutkan pola angka: 2, 5, 10, 17, 26, ...", "37", "36", "35", "39"],
		["Semua buku di rak atas berwarna biru. Sebagian buku milik Ani ada di rak atas. Kesimpulan yang pasti benar adalah ...", "Sebagian buku milik Ani berwarna biru", "Semua buku milik Ani berwarna biru", "Tidak ada buku Ani yang biru", "Semua buku biru milik Ani"],
		["Urutan nilai: Nilai B lebih tinggi dari A. Nilai C lebih rendah dari A. Nilai D lebih tinggi dari B. Siapa yang nilainya paling rendah?", "C", "A", "D", "B"],
		["Seseorang berjalan ke Utara, lalu belok kanan, lalu belok kanan lagi. Sekarang ia menghadap ke arah ...", "Selatan", "Barat", "Timur", "Utara"],
		["Lanjutkan pola angka: 3, 6, 12, 24, 48, ...", "96", "84", "100", "72"],
		["Tidak ada ikan yang bisa hidup di darat selamanya. Paus bukan ikan, melainkan mamalia laut. Berdasarkan pernyataan pertama, apakah lumba-lumba (bukan ikan) dibahas?", "Tidak, pernyataan hanya membahas ikan", "Ya, semua mamalia adalah ikan", "Ya, lumba-lumba hidup di darat", "Paus bisa hidup di darat"],
		["Empat rumah berjajar dari kiri ke kanan: Merah, Biru, Kuning, Hijau. Rumah Kuning berada di sebelah kanan Biru dan kiri Hijau. Rumah Merah di paling kiri. Rumah kedua dari kanan adalah ...", "Kuning", "Merah", "Biru", "Hijau"],
		["Lanjutkan pola huruf: A, B, D, G, K, ...", "P", "N", "Q", "O"],
		["Jika lampu ruangan mati, maka ruangan menjadi gelap. Saat ini ruangan terang. Kesimpulan yang pasti benar adalah ...", "Lampu ruangan tidak mati", "Di luar sedang malam", "Lampu ruangan pasti rusak", "Lampu ruangan dimatikan"],
		["Dalam sebuah keluarga, ayah Budi memiliki 3 anak: Ali, Citra, dan ... Siapa nama anak ketiga?", "Budi", "Andi", "Dedi", "Tidak dapat diketahui"],
		["Lanjutkan pola angka: 1, 1, 2, 3, 5, 8, ...", "13", "15", "12", "11"],
		["Semua siswa kelas 6 mengikuti ujian. Tidak ada peserta ujian yang boleh membawa kalkulator. Maka ...", "Tidak ada siswa kelas 6 yang boleh membawa kalkulator saat ujian", "Sebagian siswa kelas 6 boleh membawa kalkulator", "Semua peserta ujian adalah siswa kelas 6", "Siswa kelas 6 tidak ikut ujian"],
		["Hari kemarin lusa adalah hari Senin. Hari apakah besok?", "Kamis", "Selasa", "Jumat", "Rabu"],
		["Sebuah jam dinding menunjukkan pukul 03.00. Jika jarum panjang berputar 180 derajat, jam menunjukkan pukul ...", "03.30", "06.00", "09.00", "03.15"],
		["Lanjutkan pola dua larik: 2, 10, 4, 20, 6, 30, 8, ...", "40", "35", "42", "10"],
		["Jika kamu menyalip orang di posisi ke-2 dalam lomba lari, sekarang kamu berada di posisi ke-...", "2", "4", "3", "1"],
		["Sebagian burung bisa terbang. Penguin adalah burung yang tidak bisa terbang. Pernyataan yang sesuai adalah ...", "Tidak semua burung bisa terbang", "Hanya penguin yang tidak bisa terbang", "Penguin bukan burung", "Semua burung bisa terbang"],
		["Empat kotak bernomor 1 sampai 4. Kotak 1 lebih besar dari 3. Kotak 4 lebih kecil dari 2. Kotak 3 lebih besar dari 2. Kotak mana yang paling besar?", "Kotak 1", "Kotak 4", "Kotak 2", "Kotak 3"],
		["Lanjutkan pola angka: 100, 95, 85, 70, 50, ...", "25", "20", "30", "35"],
		["Sebuah kereta api listrik melaju ke arah Utara dengan kecepatan tinggi. Angin bertiup ke arah Selatan. Ke arah manakah asap kereta api itu bergerak?", "Tidak ada asap (kereta listrik)", "Ke Timur", "Ke Selatan", "Ke Utara"]
	],
	4: [
		["Jika hari Minggu, toko tutup. Toko hari ini buka. Kesimpulan yang paling tepat adalah ...", "Hari ini bukan hari Minggu", "Hari ini hari Minggu", "Besok toko tutup", "Hari ini hari Senin"],
		["Lima siswa duduk berderet dari kiri ke kanan: A, B, C, D, E. C di tengah. A di ujung kiri. B duduk di sebelah kanan A. D tidak di ujung kanan. Siapa di ujung kanan?", "E", "D", "C", "B"],
		["Pernyataan: 'Semua kesatria pemberani.' Negasi (ingkaran) yang benar dari pernyataan tersebut adalah ...", "Ada kesatria yang tidak pemberani", "Sebagian penakut adalah kesatria", "Semua kesatria penakut", "Tidak ada kesatria pemberani"],
		["Tiga kotak berlabel: 'Emas', 'Perak', dan 'Campuran'. SEMUA label salah. Kamu mengambil 1 koin dari kotak berlabel 'Campuran' dan mendapat Emas. Isi kotak berlabel 'Perak' adalah ...", "Campuran", "Perak", "Emas", "Kosong"],
		["Lanjutkan pola angka: 2, 6, 12, 20, 30, 42, ...", "56", "60", "54", "52"],
		["Ani, Budi, dan Cici masing-masing suka 1 warna berbeda: Merah, Biru, Hijau. Ani tidak suka Merah. Budi suka Hijau. Warna apa yang disukai Ani?", "Biru", "Tidak bisa ditentukan", "Merah", "Hijau"],
		["Jika Rina rajin belajar, maka ia lulus ujian. Jika ia lulus ujian, maka ia mendapat hadiah. Rina tidak mendapat hadiah. Kesimpulannya adalah ...", "Rina tidak rajin belajar", "Rina malas bekerja", "Rina lulus ujian", "Hadiahnya habis"],
		["Dalam sebuah kelas, setiap siswa yang suka Matematika juga suka Fisika. Tidak ada siswa yang suka Fisika yang suka Melukis. Jika Doni suka Melukis, maka ...", "Doni tidak suka Matematika", "Semua siswa suka Melukis", "Doni suka Matematika", "Doni suka Fisika"],
		["Ada 5 tangga menuju puncak. Dari bawah: Tangga 1, 2, 3, 4, 5. Kamu naik 3 tangga dari dasar (posisi 0), turun 1 tangga, lalu naik 2 tangga. Sekarang kamu di tangga ke-...", "4", "5", "3", "2"],
		["Hanya orang yang punya tiket yang boleh masuk gedung. Budi berada di dalam gedung. Kesimpulan yang pasti benar adalah ...", "Budi punya tiket", "Gedung sedang penuh", "Budi tidak punya tiket", "Semua pemilik tiket ada di gedung"],
		["Lanjutkan pola: 1, 4, 9, 16, 25, 36, ...", "49", "45", "64", "48"],
		["Empat teman selesai lomba: Kiki sebelum Lala, Mita sesudah Nando, Lala sebelum Nando. Urutan dari pertama hingga terakhir adalah ...", "Kiki, Lala, Nando, Mita", "Nando, Kiki, Lala, Mita", "Kiki, Nando, Lala, Mita", "Lala, Kiki, Nando, Mita"],
		["Di pulau jujur-bohong, A berkata: 'B adalah pembohong.' Jika A adalah orang jujur, maka B adalah ...", "Pembohong", "Bisa keduanya", "Orang jujur", "Tidak dapat ditentukan"],
		["Sebuah kode mengubah KATA menjadi LBUB (geser +1 huruf). Dengan aturan yang sama, kata BOLA menjadi ...", "CPMB", "CNKB", "CPMA", "DQNC"],
		["Ada 12 bola identik, tetapi 1 bola sedikit lebih berat. Berapa minimal penimbangan dengan neraca dua lengan (tanpa anak timbangan) untuk PASTI menemukan bola berat itu?", "3 kali", "6 kali", "4 kali", "2 kali"],
		["Jika hari tidak hujan, Andi bermain bola. Jika Andi bermain bola, sepatunya kotor. Hari ini sepatu Andi bersih. Maka ...", "Hari ini hujan", "Sepatu Andi baru", "Hari ini cerah", "Andi bermain bola"],
		["Lima orang duduk melingkar: P, Q, R, S, T. P duduk di antara Q dan T. R duduk di sebelah kanan T. Siapa yang duduk di antara Q dan R?", "S", "T", "Tidak ada", "P"],
		["Sebuah bakteri membelah diri menjadi 2 setiap 1 menit. Dalam 10 menit, botol penuh. Pada menit ke berapa botol terisi setengah penuh?", "Menit ke-9", "Menit ke-5", "Menit ke-6", "Menit ke-8"],
		["Pernyataan A: 'Semua apel di keranjang ini manis.' Ternyata ditemukan 1 apel yang masam. Maka pernyataan A adalah ...", "Salah", "Sebagian benar", "Benar", "Tidak relevan"],
		["Lanjutkan pola angka: 4, 7, 13, 25, 49, ...", "97", "99", "85", "95"]
	],
	5: [
		["Tiga orang (Ali, Budi, Cici) dituduh memecahkan vas. Hanya SATU pelaku dan hanya SATU yang jujur. Ali: 'Saya pelakunya.' Budi: 'Bukan saya pelakunya.' Cici: 'Bukan Ali pelakunya.' Siapa pelakunya?", "Budi", "Cici", "Tidak dapat ditentukan", "Ali"],
		["Jika X benar, maka Y salah. Jika Y salah, maka Z benar. Ternyata Z salah. Kesimpulan yang pasti benar adalah ...", "X salah dan Y benar", "X benar dan Y benar", "X salah dan Y salah", "X benar dan Y salah"],
		["Jadwal piket Senin-Kamis untuk A, B, C, D (1 orang/hari). A piket Senin. C tidak piket Kamis. D piket tepat setelah C. Siapa yang piket hari Kamis?", "B", "A", "C", "D"],
		["Lanjutkan pola angka: 1, 2, 6, 24, 120, ...", "720", "840", "640", "600"],
		["Ada 3 pintu: Pintu 1 bertuliskan 'Harta di sini', Pintu 2 'Harta tidak di sini', Pintu 3 'Harta tidak di Pintu 1'. Jika HANYA SATU tulisan yang benar, di mana hartanya?", "Pintu 2", "Pintu 1", "Pintu 3", "Tidak ada harta"],
		["Empat teman (P, Q, R, S) memakai baju Merah, Biru, Hijau, Kuning. P bukan Merah/Biru. Q memakai Hijau. R bukan Merah. Siapa memakai baju Merah?", "S", "R", "P", "Q"],
		["Sebuah pernyataan: 'Jika tidak hujan dan tidak macet, maka aku datang tepat waktu.' Aku datang terlambat. Kesimpulan yang PASTI benar adalah ...", "Hujan atau macet (minimal salah satunya terjadi)", "Pasti macet", "Pasti hujan dan macet sekaligus", "Pasti hujan"],
		["Enam orang (A, B, C, D, E, F) duduk melingkar. A berhadapan dengan D. B di sebelah kanan A. E di sebelah kiri D. C tidak di sebelah B. Siapa duduk di antara B dan D?", "F", "A", "C", "E"],
		["Dalam sebuah turnamen 8 pemain sistem gugur (kalah langsung keluar), berapa total pertandingan yang dibutuhkan untuk menentukan 1 juara?", "7 pertandingan", "8 pertandingan", "4 pertandingan", "6 pertandingan"],
		["Lanjutkan pola: 3, 5, 9, 15, 23, 33, ...", "45", "43", "47", "44"],
		["Semua penyihir bisa merapal mantra. Sebagian penjaga adalah penyihir. Tidak ada skeleton yang bisa merapal mantra. Kesimpulan yang pasti benar adalah ...", "Sebagian penjaga bukan skeleton", "Sebagian skeleton adalah penyihir", "Semua penjaga bukan skeleton", "Semua penyihir adalah penjaga"],
		["Kamu memiliki 2 jam pasir: 7 menit dan 4 menit. Bagaimana cara paling cepat mengukur tepat 3 menit?", "Balik keduanya bersamaan; saat 4 menit habis, sisa jam 7 menit adalah 3 menit", "Balik jam 7 menit lalu hentikan di tengah", "Balik jam 4 menit dua kali", "Tidak bisa diukur"],
		["Lima buku ditumpuk: Fisika tepat di atas Kimia. Biologi di paling bawah. Matematika di atas Fisika. Sejarah di antara Kimia dan Biologi. Buku nomor 2 dari atas adalah ...", "Fisika", "Kimia", "Sejarah", "Matematika"],
		["Di sebuah ruangan ada 5 orang. Setiap orang berjabat tangan tepat 1 kali dengan setiap orang lainnya. Berapa total jabat tangan yang terjadi?", "10 kali", "20 kali", "15 kali", "5 kali"],
		["Jika A > B, C < D, B > D, dan E > A. Siapa yang berada di posisi tengah (ke-3 dari 5)?", "B", "C", "A", "D"],
		["Sebuah sandi menggeser tiap huruf maju +2 (A menjadi C, B menjadi D). Jika kata aslinya 'L O G I K', sandinya adalah ...", "N Q I K M", "J M E G I", "N P I K L", "M P H J L"],
		["Tiga saklar (1, 2, 3) di luar ruangan mengontrol 3 lampu di dalam ruangan tertutup. Kamu hanya boleh masuk ruangan 1 kali. Bagaimana cara tahu saklar mana untuk lampu mana?", "Nyalakan saklar 1 lama lalu matikan, nyalakan saklar 2, lalu masuk (cek nyala, hangat, dingin)", "Nyalakan semua saklar lalu masuk", "Nyalakan saklar 1 saja lalu masuk", "Tidak mungkin diketahui"],
		["Jika hari ini bukan Jumat, maka rapat dibatalkan. Rapat hari ini dilaksanakan. Maka ...", "Hari ini adalah hari Jumat", "Hari ini bukan hari Jumat", "Rapat ditunda", "Besok ada rapat lagi"],
		["Lanjutkan pola angka: 2, 3, 5, 7, 11, 13, 17, ...", "19", "21", "20", "18"],
		["Empat kunci (K1, K2, K3, K4) membuka 4 gembok berbeda. Paling banyak berapa kali percobaan mencocokkan kunci yang diperlukan untuk PASTI mengetahui pasangan semua kunci dan gembok?", "6 kali", "16 kali", "10 kali", "4 kali"]
	]
}

static var _session_level_number: int = 0
static var _main_level_root_id: int = 0
static var _answered_question_ids: Dictionary = {}
static var _attempted_by_crystal: Dictionary = {}


static func begin_level_session(level_number: int) -> void:
	_session_level_number = clampi(level_number, 2, 5)
	_main_level_root_id = 0
	_answered_question_ids.clear()
	_attempted_by_crystal.clear()


static func draw_for_room(room: Node, crystal: Node = null) -> Dictionary:
	if room == null:
		return {}

	var scene_name := room.scene_file_path.get_file().get_basename()
	if scene_name.is_empty() and room.get_tree() and room.get_tree().current_scene:
		scene_name = room.get_tree().current_scene.scene_file_path.get_file().get_basename()
	var level_number := _level_number_from_scene(scene_name)
	var is_boss_room := scene_name.begins_with("level_boss")
	_ensure_level_session(room, level_number, is_boss_room)

	var crystal_key := _get_crystal_key(room, crystal)
	var attempted: Dictionary = _attempted_by_crystal.get(crystal_key, {})
	var candidates: Array[Dictionary] = []
	var bank: Array = QUESTION_BANKS[level_number]
	for index in range(bank.size()):
		var question_id := "level_%d_pdf_%02d" % [level_number, index + 1]
		if _answered_question_ids.has(question_id) or attempted.has(question_id):
			continue
		var entry: Array = bank[index]
		candidates.append({
			"id": question_id,
			"question": String(entry[0]),
			"answers": entry.slice(1)
		})

	if candidates.is_empty():
		return {}

	var selected: Dictionary = candidates.pick_random()
	attempted[String(selected["id"])] = true
	_attempted_by_crystal[crystal_key] = attempted
	var options: Array = selected["answers"].duplicate()
	var correct_answer: String = String(options[0])
	options.shuffle()
	return {
		"id": selected["id"],
		"question": selected["question"],
		"options": options,
		"correct_answer": options.find(correct_answer),
		"time_limit": TIME_LIMITS[level_number]
	}


static func mark_answered_for_room(room: Node, question_id: String, _crystal: Node = null) -> void:
	if room == null or question_id.is_empty():
		return
	var scene_name := room.scene_file_path.get_file().get_basename()
	if scene_name.is_empty() and room.get_tree() and room.get_tree().current_scene:
		scene_name = room.get_tree().current_scene.scene_file_path.get_file().get_basename()
	var level_number := _level_number_from_scene(scene_name)
	_ensure_level_session(room, level_number, scene_name.begins_with("level_boss"))
	_answered_question_ids[question_id] = true


static func was_answered_in_level(question_id: String) -> bool:
	return _answered_question_ids.has(question_id)


static func _ensure_level_session(room: Node, level_number: int, is_boss_room: bool) -> void:
	if _session_level_number != level_number:
		begin_level_session(level_number)
	if is_boss_room:
		return

	var root_instance_id := room.get_instance_id()
	if _main_level_root_id != 0 and _main_level_root_id != root_instance_id:
		begin_level_session(level_number)
	_main_level_root_id = root_instance_id


static func _level_number_from_scene(scene_name: String) -> int:
	if scene_name == "level_boss":
		return 2
	var suffix := scene_name.right(2)
	var parsed_level := suffix.to_int()
	return clampi(parsed_level, 2, 5)


static func _get_crystal_key(room: Node, crystal: Node) -> String:
	var crystal_path := "room"
	if crystal != null and is_instance_valid(crystal):
		crystal_path = str(room.get_path_to(crystal))
	return "%s::%s" % [room.scene_file_path, crystal_path]
