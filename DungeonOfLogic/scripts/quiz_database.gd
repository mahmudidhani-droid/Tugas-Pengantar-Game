extends RefCounted
class_name QuizDatabase

const QUESTIONS: Array[Dictionary] = [
	{
		"id": "logic_and_01",
		"question": "Apa hasil AND jika A = 1 dan B = 0?",
		"options": ["0", "1", "TRUE", "ERROR"],
		"correct_answer": 0
	},
	{
		"id": "logic_or_01",
		"question": "Apa hasil OR jika A = 0 dan B = 1?",
		"options": ["0", "1", "Tidak terdefinisi", "ERROR"],
		"correct_answer": 1
	},
	{
		"id": "logic_not_01",
		"question": "Apa keluaran NOT ketika input bernilai 1?",
		"options": ["1", "0", "Keduanya", "ERROR"],
		"correct_answer": 1
	},
	{
		"id": "logic_xor_01",
		"question": "Kapan gerbang XOR menghasilkan 1?",
		"options": ["Kedua input sama", "Kedua input berbeda", "Kedua input 0", "Selalu"],
		"correct_answer": 1
	},
	{
		"id": "logic_nand_01",
		"question": "Apa hasil NAND jika kedua input bernilai 1?",
		"options": ["0", "1", "TRUE dan FALSE", "ERROR"],
		"correct_answer": 0
	},
	{
		"id": "algorithm_01",
		"question": "Apa tujuan utama sebuah algoritma?",
		"options": ["Mengurutkan file saja", "Langkah terstruktur untuk menyelesaikan masalah", "Mengganti perangkat keras", "Menghapus data"],
		"correct_answer": 1
	},
	{
		"id": "programming_01",
		"question": "Variabel dalam program digunakan untuk apa?",
		"options": ["Menyimpan nilai", "Menghubungkan kabel", "Mendinginkan CPU", "Menampilkan listrik"],
		"correct_answer": 0
	},
	{
		"id": "data_structure_01",
		"question": "Struktur data mana yang mengikuti prinsip LIFO?",
		"options": ["Queue", "Stack", "Tree", "Graph"],
		"correct_answer": 1
	},
	{
		"id": "computer_01",
		"question": "Komponen yang menjalankan instruksi program adalah ...",
		"options": ["CPU", "Monitor", "Keyboard", "Speaker"],
		"correct_answer": 0
	},
	{
		"id": "binary_01",
		"question": "Bilangan desimal 2 ditulis sebagai apa dalam biner?",
		"options": ["10", "01", "11", "100"],
		"correct_answer": 0
	},
	{
		"id": "programming_02",
		"question": "Perulangan digunakan untuk ...",
		"options": ["Mengulang instruksi", "Menghapus variabel", "Mematikan komputer", "Mengubah monitor"],
		"correct_answer": 0
	},
	{
		"id": "data_structure_02",
		"question": "Struktur data mana yang umum memakai prinsip FIFO?",
		"options": ["Stack", "Queue", "Tree", "Set"],
		"correct_answer": 1
	},
	{
		"id": "logic_or_02",
		"question": "Kapan gerbang OR menghasilkan 0?",
		"options": ["Jika kedua input 0", "Jika salah satu input 1", "Jika kedua input 1", "Tidak pernah"],
		"correct_answer": 0
	},
	{
		"id": "logic_and_02",
		"question": "Berapa hasil AND jika A = 1 dan B = 1?",
		"options": ["0", "1", "2", "ERROR"],
		"correct_answer": 1
	},
	{
		"id": "computer_02",
		"question": "Perangkat untuk memasukkan teks ke komputer adalah ...",
		"options": ["Keyboard", "Monitor", "Proyektor", "Speaker"],
		"correct_answer": 0
	},
	{
		"id": "algorithm_02",
		"question": "Dalam flowchart, simbol belah ketupat biasanya menandakan ...",
		"options": ["Keputusan atau kondisi", "Mulai/selesai", "Proses hitung", "Dokumen"],
		"correct_answer": 0
	}
]

static func draw_question(used_ids: Array[String]) -> Dictionary:
	var available: Array[Dictionary] = []
	for question in QUESTIONS:
		if not used_ids.has(String(question["id"])):
			available.append(question)
	if available.is_empty():
		return {}

	var selected: Dictionary = available.pick_random()
	var option_order: Array[int] = [0, 1, 2, 3]
	option_order.shuffle()
	var displayed_options: Array[String] = []
	var displayed_answer := -1
	var source_options: Array = selected["options"]
	for index in range(option_order.size()):
		var source_index: int = option_order[index]
		displayed_options.append(String(source_options[source_index]))
		if source_index == int(selected["correct_answer"]):
			displayed_answer = index

	return {
		"id": String(selected["id"]),
		"question": String(selected["question"]),
		"options": displayed_options,
		"correct_answer": displayed_answer
	}
