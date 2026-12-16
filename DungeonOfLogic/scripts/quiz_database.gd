extends RefCounted
class_name QuizDatabase

const ROOM_DECK_META := &"_logic_quiz_deck"
const GENERATED_BATCH_SIZE := 12
const TIME_LIMITS := {2: 15.0, 3: 20.0, 4: 25.0, 5: 30.0}

# Each entry contains the prompt, the correct answer, then three distractors.
const QUESTION_BANKS := {
	2: [
		["Apa hasil AND jika A = 1 dan B = 0?", "0", "1", "2", "Tidak terdefinisi"],
		["Apa hasil OR jika A = 0 dan B = 1?", "1", "0", "2", "Tidak terdefinisi"],
		["Apa keluaran NOT ketika input bernilai 1?", "0", "1", "2", "Tidak terdefinisi"],
		["Kapan gerbang XOR menghasilkan 1?", "Kedua input berbeda", "Kedua input sama", "Kedua input 0", "Selalu"],
		["Apa hasil NAND jika kedua input bernilai 1?", "0", "1", "2", "Tidak terdefinisi"],
		["Apa tujuan utama sebuah algoritma?", "Menyusun langkah untuk menyelesaikan masalah", "Mengganti perangkat keras", "Menghapus data", "Menyimpan listrik"],
		["Variabel dalam program digunakan untuk apa?", "Menyimpan nilai", "Menghubungkan kabel", "Mendinginkan CPU", "Mengganti monitor"],
		["Struktur data mana yang mengikuti prinsip LIFO?", "Stack", "Queue", "Tree", "Graph"],
		["Komponen yang menjalankan instruksi program adalah ...", "CPU", "Monitor", "Keyboard", "Speaker"],
		["Bilangan desimal 2 ditulis sebagai apa dalam biner?", "10", "01", "11", "100"],
		["Perulangan digunakan untuk ...", "Mengulang instruksi", "Menghapus variabel", "Mematikan komputer", "Mengubah monitor"],
		["Struktur data mana yang umum memakai prinsip FIFO?", "Queue", "Stack", "Tree", "Set"],
		["Kapan gerbang OR menghasilkan 0?", "Jika kedua input 0", "Jika salah satu input 1", "Jika kedua input 1", "Tidak pernah"],
		["Berapa hasil AND jika A = 1 dan B = 1?", "1", "0", "2", "Tidak terdefinisi"],
		["Perangkat untuk memasukkan teks ke komputer adalah ...", "Keyboard", "Monitor", "Proyektor", "Speaker"],
		["Dalam flowchart, simbol belah ketupat menandakan ...", "Keputusan atau kondisi", "Mulai atau selesai", "Proses hitung", "Dokumen"]
	],
	3: [
		["A = 0, B = 1, C = 0. Berapa hasil (A OR B) AND C?", "0", "1", "2", "Tidak terdefinisi"],
		["A = 1 dan B = 0. Berapa hasil A XOR (NOT B)?", "0", "1", "2", "Tidak terdefinisi"],
		["A = 1 dan B = 0. Berapa hasil NOT (A AND B)?", "1", "0", "2", "Tidak terdefinisi"],
		["A = 1, B = 1, C = 1. Berapa hasil (A XOR B) OR C?", "1", "0", "2", "Tidak terdefinisi"],
		["Jika A = B = 1, berapa hasil AND dan XOR, berturut-turut?", "1 dan 0", "0 dan 1", "1 dan 1", "0 dan 0"],
		["x = 7. Jika x > 5, kurangi x dengan 2. Jika tidak, tambah 3. Berapa x?", "5", "4", "7", "10"],
		["Mulai dari jumlah 0. Tambahkan i untuk i = 1 sampai 4. Berapa jumlah akhirnya?", "10", "6", "8", "12"],
		["Bilangan biner 10110 bernilai berapa dalam desimal?", "22", "18", "20", "24"],
		["Bilangan desimal 29 ditulis sebagai apa dalam biner?", "11101", "11011", "11110", "10111"],
		["Pasangan (A, B) mana yang menghasilkan (NOT A) AND B = 1?", "(0, 1)", "(1, 0)", "(1, 1)", "(0, 0)"],
		["A = 1, B = 0, C = 1. Berapa hasil (A OR B) XOR C?", "0", "1", "2", "Tidak terdefinisi"],
		["Jika A = 0 dan B = 1, berapa hasil NAND dan NOR, berturut-turut?", "1 dan 0", "0 dan 1", "1 dan 1", "0 dan 0"]
	],
	4: [
		["A = 1, B = 0, C = 0. Berapa hasil (A XOR B) AND (NOT C)?", "1", "0", "2", "Tidak terdefinisi"],
		["A = 0, B = 1, C = 1. Berapa hasil NOT ((A OR B) AND C)?", "0", "1", "2", "Tidak terdefinisi"],
		["Berapa kombinasi (A, B, C) yang membuat (A AND B) OR C bernilai 1?", "5", "3", "4", "6"],
		["Berapa kombinasi (A, B, C) yang membuat (A XOR B) AND C bernilai 1?", "2", "3", "4", "6"],
		["Hitung 1110 AND 1011, bit demi bit.", "1010", "1111", "0101", "1000"],
		["Hitung 1101 XOR 1011, bit demi bit.", "0110", "1111", "1001", "0100"],
		["A NAND B = 0 dan A XOR C = 1. Apa nilai (A, B, C)?", "(1, 1, 0)", "(1, 1, 1)", "(0, 0, 1)", "(1, 0, 0)"],
		["Mulai dari x = 3. Ulangi x = 2 × x − 1 sebanyak 4 kali. Berapa x?", "33", "17", "31", "47"],
		["x = 1. Untuk i = 1 sampai 6, tambah i ke x jika i genap. Berapa x?", "13", "10", "12", "16"],
		["A = 1, B = 0, C = 0. Berapa hasil (A OR B) AND ((NOT A) OR C)?", "0", "1", "2", "Tidak terdefinisi"],
		["Berapa kombinasi (A, B, C) yang membuat (NOT A) AND (B OR C) bernilai 1?", "3", "2", "4", "6"],
		["x = 14. Jika genap, bagi x dengan 2. Setelah itu, tambah 3. Berapa x?", "10", "7", "8", "17"],
		["Hitung 1001 OR 0110, bit demi bit.", "1111", "0000", "1001", "0110"],
		["x = 5. Selama x < 20, ganti x dengan 2 × x + 1. Berapa x saat berhenti?", "23", "11", "20", "47"]
	],
	5: [
		["Berapa kombinasi (A, B, C, D) yang membuat (A XOR B) OR (C AND D) bernilai 1?", "10", "6", "8", "12"],
		["Berapa kombinasi (A, B, C, D) yang membuat (A OR B) AND (C XOR D) bernilai 1?", "6", "4", "8", "9"],
		["Berapa kombinasi (A, B, C, D) yang membuat (A AND B) XOR (C AND D) bernilai 1?", "6", "4", "7", "8"],
		["Rumus apa yang setara dengan NOT (A OR (B AND C))?", "(NOT A) AND ((NOT B) OR (NOT C))", "(NOT A) OR (B AND C)", "(NOT A) AND (B OR C)", "A AND ((NOT B) OR (NOT C))"],
		["Sederhanakan (A AND B) OR (A AND (NOT B)).", "A", "B", "NOT A", "A XOR B"],
		["A XOR B = 1 dan A AND C = 1. Apa nilai (A, B, C)?", "(1, 0, 1)", "(0, 1, 1)", "(1, 1, 1)", "(1, 0, 0)"],
		["x = 2. Untuk i = 1..3, gandakan x, lalu tambah i hanya jika i ganjil. Berapa x?", "23", "16", "21", "27"],
		["Untuk i = 1..4 dan j = 1..3, ada berapa pasangan (i, j) dengan i + j genap?", "6", "4", "8", "12"],
		["x = 0. Untuk i = 1..4 dan j = 1..2, tambah j ke x jika i ≤ j. Berapa x?", "5", "3", "6", "12"],
		["Hitung (10110 XOR 01101) AND 10110, bit demi bit.", "10010", "10110", "11011", "00100"],
		["Hitung (1110 AND 1101) XOR 0111, bit demi bit.", "1011", "0101", "1111", "0111"],
		["x = 21. Selama x habis dibagi 3, bagi x dengan 3. Lalu tambah 4. Berapa x?", "11", "7", "13", "25"],
		["Berapa kombinasi (A, B, C, D) yang membuat (A NAND B) AND (C XOR D) bernilai 1?", "6", "4", "8", "10"],
		["x = 1. Untuk i = 1..3, ganti x dengan 2 × x + i. Berapa x akhirnya?", "19", "11", "14", "22"]
	]
}

var _level_number: int
var _next_variant: int
var _draw_pile: Array[Dictionary] = []


func _init(level_number: int = 2, boss_room: bool = false) -> void:
	_level_number = clampi(level_number, 2, 5)
	var room_offset := int(boss_room)
	_next_variant = room_offset
	var bank: Array = QUESTION_BANKS[_level_number]
	# Room and boss use disjoint entries from the same difficulty.
	for index in range(room_offset, bank.size(), 2):
		var entry: Array = bank[index]
		_draw_pile.append({
			"id": "level_%d_authored_%d" % [_level_number, index],
			"question": entry[0],
			"answers": entry.slice(1)
		})
	_draw_pile.shuffle()


static func draw_for_room(room: Node) -> Dictionary:
	var deck: QuizDatabase
	if room.has_meta(ROOM_DECK_META):
		deck = room.get_meta(ROOM_DECK_META) as QuizDatabase
	else:
		var scene_name := room.scene_file_path.get_file().get_basename()
		deck = QuizDatabase.new(scene_name.right(2).to_int(), scene_name.begins_with("level_boss_"))
		room.set_meta(ROOM_DECK_META, deck)
	return deck.draw_question()


func draw_question() -> Dictionary:
	if _draw_pile.is_empty():
		for index in GENERATED_BATCH_SIZE:
			_draw_pile.append(_generate_question(_next_variant))
			_next_variant += 2
		_draw_pile.shuffle()

	var selected: Dictionary = _draw_pile.pop_back()
	var options: Array = selected["answers"].duplicate()
	var correct: String = options[0]
	options.shuffle()
	return {
		"id": selected["id"],
		"question": selected["question"],
		"options": options,
		"correct_answer": options.find(correct),
		"time_limit": TIME_LIMITS[_level_number]
	}


func _generate_question(variant: int) -> Dictionary:
	# New starting values keep retries unique even after the authored bank is used up.
	var start := 8 + variant
	var prompt: String
	var values: Array[int]
	match _level_number:
		2:
			prompt = "Bilangan biner %s bernilai berapa dalam desimal?" % String.num_uint64(start, 2)
			values = [start, start - 1, start + 1, start + 2]
		3:
			prompt = "x = %d. Tambah 3 jika x habis dibagi 3, atau kurangi 2 jika tidak. Berapa x?" % start
			var divides_by_three := start % 3 == 0
			values = [start + 3 if divides_by_three else start - 2,
				start - 2 if divides_by_three else start + 3, start, start + 1]
		4:
			var limit := 4 + variant % 4
			var odd_count := ceili(limit / 2.0)
			var odd_sum := odd_count * odd_count
			prompt = "x = %d. Tambah setiap i ganjil dari 1..%d ke x, lalu gandakan x. Berapa hasilnya?" % [start, limit]
			values = [2 * (start + odd_sum), 2 * start + odd_sum, 2 * (start + odd_sum + 1), 2 * start]
		5:
			var limit := 4 + variant % 4
			var even_count := floori(limit / 2.0)
			prompt = "x = %d. Untuk i = 1..%d dan j = 1..2, tambah j ke x jika i + j genap. Berapa x?" % [start, limit]
			values = [start + limit + even_count, start + limit, start + 2 * limit, start + 3 * limit]

	var answers: Array[String] = []
	for value in values:
		answers.append(str(value))
	return {
		"id": "level_%d_generated_%d" % [_level_number, variant],
		"question": prompt,
		"answers": answers
	}
