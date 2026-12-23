# Panduan Bermain: Dungeon of Logic

## Tujuan

Jelajahi dungeon, pecahkan gerbang logika, lalu kalahkan penjaga untuk memperoleh Chip NAND. Gunakan chip itu untuk membuka portal dan menghadapi Core Guardian.

## Kontrol

| Aksi | Android | PC |
|---|---|---|
| Bergerak | Tahan panah pada D-pad kiri bawah. Geser jari ke panah lain untuk belok. | W, A, S, D atau tombol panah |
| Berinteraksi dengan saklar, NPC, atau portal terdekat | Sentuh **E** di dekat tombol pedang | E atau Space |
| Menyerang | Sentuh tombol pedang di kanan bawah | J atau klik kiri |
| Membuka inventory | Sentuh tombol Inventory di HUD | I atau klik tombol Inventory di HUD |
| Jeda | Sentuh tombol Jeda di HUD | Esc atau klik tombol Jeda di HUD |
| Angel of Hanhan: Divine Crescent | Sentuh **Crescent** | F |
| Angel of Hanhan: Celestial Wings | Sentuh **Wings** | G |
| Angel of Hanhan: Heaven Judgment | Sentuh **Judgment** | H |
| Berlari sebagai Angel of Hanhan | Tahan **Lari** sambil bergerak | Shift sambil bergerak |

Kamu bisa menahan panah dan menyentuh pedang secara bersamaan. Skill dan lari tersedia saat Angel of Hanhan dipilih. Skill memiliki waktu cooldown.

Untuk mencoba kontrol sentuh di editor Godot, aktifkan **Project Settings → Input Devices → Pointing → Emulate Touch From Mouse**, lalu jalankan salah satu level. Matikan opsi itu untuk kembali ke kontrol PC.

## Urutan permainan

1. **Buka gerbang AND di Level 1.** Nyalakan Saklar A dan Saklar B. Gerbang terbuka ketika keduanya ON (`1 AND 1 = 1`).
2. **Kalahkan monster penjaga.** Untuk penjaga berperisai XOR, nyalakan tepat satu dari dua inputnya agar perisai mati. Serang hingga HP penjaga habis.
3. **Ambil loot penjaga.** Dekati peti yang dijatuhkan penjaga. Kamu akan mendapat satu senjata acak, Chip NAND, dan berpeluang mendapat satu ramuan. Satu senjata dapat terpasang. Buka inventory untuk mengganti senjata dengan **Pasang** atau memulihkan HP dengan **Pakai** pada ramuan.
4. **Lewati jebakan NOT dan masuk portal.** Nyalakan Saklar NOT hingga input bernilai `1`. Output NOT menjadi `0` sehingga jebakan aman. Dekati portal, lalu tekan **E** atau pilih **Pakai** pada Chip NAND di inventory.
5. **Kalahkan Core Guardian.** Perisai boss mengikuti rumus `(A AND B) XOR C`. Serang saat output rumus `1`. Kombinasi termudah adalah A OFF, B OFF, C ON. Kalahkan boss untuk membuka level berikutnya sampai Level 5. Setiap kemenangan memberi 50–100 koin sesuai waktu penyelesaian, termasuk saat mengulang level.

## Tips

- Penanda interaksi muncul pada kristal atau input terdekat dalam jangkauan. Pada input dengan kuis, jawab dengan benar untuk mengaktifkannya.
- Perhatikan status perisai dan nilai saklar yang ditampilkan di atas musuh/boss.
- Jika HP habis, kamu kembali ke titik awal ruangan dengan HP penuh. Kemajuan saklar dan perlengkapan tetap ada selama sesi permainan.
- Bicaralah dengan Profesor Logic untuk mendapatkan petunjuk puzzle.
- Memilih **Mulai Petualangan** memulai run baru. Item, koin, dan perlengkapan yang tersimpan di menu utama tidak ikut terhapus.

## Shop dan item

1. Dari menu utama, tekan logo toko berukuran 17x17 di pojok kanan atas.
2. Kategori Shop adalah **Potion**, **Weapon**, dan **Skin / Karakter**. Pilih kartu untuk melihat deskripsi, efek, dan harga.
3. Tekan **Beli** jika saldo koin cukup. Potion dapat dibeli berkali-kali. Senjata dan skin hanya dapat dibeli sekali. Skin yang baru dibeli langsung dipakai. Pilih **Gunakan** untuk memakai skin lain yang sudah dimiliki.
4. Gunakan ikon **Inventory** di sebelah kiri ikon Shop pada menu utama untuk melihat Potion, Senjata, dan Skin yang dimiliki, termasuk jumlah potion dan status **Terpasang**. Gunakan inventory dalam level untuk memakai potion.
5. Kalahkan bos Level 5 untuk mendapatkan **Angel of Hanhan**. Setelah menang, buka **Hero → Skin**, pilih **Angel of Hanhan**, lalu tekan **Gunakan**. Statistik dasarnya HP 300, ATK 60, dan DEF 50. Slot **Senjata** berlaku untuk semua skin, termasuk Angel of Hanhan. Bonus ATK senjata menambah serangan dasar dan masuk dalam perhitungan skill Angel.
6. Loot senjata dan potion dari penjaga tersimpan permanen dan muncul di Inventory menu utama. Senjata loot yang sama tidak menggandakan kepemilikan, sedangkan potion loot menambah jumlah. **Chip NAND** tetap item quest untuk run saat ini.
7. Saat berada di level, tekan **I** atau tombol Inventory pada HUD untuk membuka inventory permainan. Gunakan **Pakai** pada potion untuk memulihkan HP; pemulihan tidak akan melewati HP maksimum. Inventory dalam level juga digunakan untuk memakai Chip NAND pada portal.

Saldo, item Shop dan loot, serta perlengkapan yang dipilih di menu Hero disimpan otomatis. Tombol **Kembali** atau **Esc** pada Shop, Inventory, dan Hero membawa kamu ke menu utama.
