# Panduan Bermain: Dungeon of Logic

## Tujuan

Jelajahi dungeon, pecahkan gerbang logika, lalu kalahkan penjaga untuk memperoleh Chip NAND. Gunakan chip itu untuk membuka portal dan menghadapi Core Guardian.

## Kontrol

| Aksi | Tombol |
|---|---|
| Bergerak | W, A, S, D atau tombol panah |
| Berinteraksi dengan saklar, NPC, atau portal terdekat | E atau Space |
| Menyerang | J atau klik kiri |
| Membuka inventory | I atau klik tombol Inventory di HUD |
| Angel of Hanhan: Divine Crescent | F |
| Angel of Hanhan: Celestial Wings | G |
| Angel of Hanhan: Heaven Judgment | H |
| Berlari sebagai Angel of Hanhan | Shift sambil bergerak |

Skill F, G, H, dan lari hanya aktif saat Angel of Hanhan dipilih. Skill memiliki waktu cooldown.

## Urutan permainan

1. **Buka gerbang AND di Level 1.** Nyalakan Saklar A dan Saklar B. Gerbang terbuka ketika keduanya ON (`1 AND 1 = 1`).
2. **Kalahkan monster penjaga.** Untuk penjaga berperisai XOR, nyalakan tepat satu dari dua inputnya agar perisai mati. Serang dengan J atau klik kiri hingga HP penjaga habis.
3. **Ambil loot penjaga.** Dekati peti yang dijatuhkan penjaga. Kamu akan mendapat satu senjata acak, Chip NAND, dan berpeluang mendapat satu ramuan. Satu senjata dapat terpasang. Buka inventory untuk mengganti senjata dengan **Pasang** atau memulihkan HP dengan **Pakai** pada ramuan.
4. **Lewati jebakan NOT dan masuk portal.** Nyalakan Saklar NOT hingga input bernilai `1`. Output NOT menjadi `0` sehingga jebakan aman. Dekati portal, lalu tekan **E** atau klik **Pakai** pada Chip NAND di inventory.
5. **Kalahkan Core Guardian.** Perisai boss mengikuti rumus `(A AND B) XOR C`. Serang saat output rumus `1`. Kombinasi termudah adalah A OFF, B OFF, C ON. Kalahkan boss untuk membuka level berikutnya sampai Level 5. Setiap kemenangan memberi 50–100 koin sesuai waktu penyelesaian, termasuk saat mengulang level.

## Tips

- Penanda **E** muncul pada kristal atau input terdekat dalam jangkauan. Pada input dengan kuis, jawab dengan benar untuk mengaktifkannya. Setelah lulus, tekan **E** lagi untuk mengganti nilai input.
- Perhatikan status perisai dan nilai saklar yang ditampilkan di atas musuh/boss.
- Jika HP habis, kamu kembali ke titik awal ruangan dengan HP penuh. Kemajuan saklar dan perlengkapan tetap ada selama sesi permainan.
- Bicaralah dengan Profesor Logic untuk mendapatkan petunjuk puzzle.
- Memilih **Mulai Petualangan** memulai run baru. Item, koin, dan perlengkapan yang tersimpan di menu utama tidak ikut terhapus.

## Shop dan item

1. Dari menu utama, tekan logo toko berukuran 17x17 di pojok kanan atas.
2. Kategori Shop adalah **Potion**, **Weapon**, dan **Skin / Karakter**. Pilih kartu untuk melihat deskripsi, efek, dan harga.
3. Tekan **Beli** jika saldo koin cukup. Potion dapat dibeli berkali-kali. Senjata dan skin hanya dapat dibeli sekali. Skin yang baru dibeli langsung dipakai. Pilih **Gunakan** untuk memakai skin lain yang sudah dimiliki.
4. Gunakan ikon **Inventory** di sebelah kiri ikon Shop pada menu utama untuk melihat Potion, Senjata, dan Skin yang dimiliki, termasuk jumlah potion dan status **Terpasang**. Gunakan inventory dalam level untuk memakai potion.
5. Gunakan ikon **Hero** di sebelah kiri ikon Inventory. Di slot **Skin**, pilih **Angel of Hanhan** lalu tekan **Gunakan** untuk memakainya secara gratis. Statistik dasarnya HP 300, ATK 60, dan DEF 50; hero ini bukan barang Shop dan tidak memerlukan koin. Pilih skin lain untuk kembali memakai ksatria biasa. Slot **Senjata** tetap mengatur senjata untuk hero lain.
6. Loot senjata dan potion dari penjaga tersimpan permanen dan muncul di Inventory menu utama. Senjata loot yang sama tidak menggandakan kepemilikan, sedangkan potion loot menambah jumlah. **Chip NAND** tetap item quest untuk run saat ini.
7. Saat berada di level, tekan **I** atau tombol Inventory pada HUD untuk membuka inventory permainan. Gunakan **Pakai** pada potion untuk memulihkan HP; pemulihan tidak akan melewati HP maksimum. Inventory dalam level juga digunakan untuk memakai Chip NAND pada portal.

Saldo, item Shop dan loot, serta perlengkapan yang dipilih di menu Hero disimpan otomatis. Tombol **Kembali** atau **Esc** pada Shop, Inventory, dan Hero membawa kamu ke menu utama.
