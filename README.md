# Island Survival

Prototipe game survival pulau 3D untuk Android, dibuat dengan Godot 4.

## Fitur prototipe saat ini

- Pulau 3D dasar dengan langit, pencahayaan, laut, pohon, dan batu.
- Siklus siang dan malam otomatis selama 12 menit per satu hari game, dengan perubahan cahaya matahari, warna langit, pencahayaan lingkungan, dan jam pada HUD.
- Cuaca dinamis berganti antara cerah, hujan, dan badai; hujan memakai partikel ringan dan badai memiliki kilatan petir visual. Intensitas cahaya ikut berubah sesuai cuaca.
- Sistem berenang dasar saat pemain melewati tepi pulau dan masuk ke laut; karakter mengapung, dapat berenang ke atas, menyelam, dan bergerak lebih lambat di air.
- Stamina 0–100: berkurang saat berlari, berenang, atau menyelam, lalu pulih saat berjalan/beristirahat; stamina rendah membatasi kecepatan berenang.
- HUD menampilkan bar stamina. Kontrol PC: Space untuk berenang ke atas dan tahan Ctrl untuk menyelam. Android: tombol LOMPAT untuk naik dan tahan SELAM untuk menyelam.
- Sistem oksigen saat menyelam: oksigen berkurang saat karakter berada di bawah permukaan, pulih ketika kembali ke permukaan, dan kesehatan berkurang perlahan jika oksigen habis. Karakter otomatis terdorong naik ketika oksigen habis.
- Batas kedalaman menyelam sekitar 12 meter di bawah permukaan laut, dengan indikator oksigen dan kedalaman pada HUD.
- Eksplorasi bawah laut dengan formasi karang dekoratif, cangkang mutiara yang dapat dikumpulkan untuk mendapatkan sumber daya, kawanan ikan kecil yang berenang berkelompok, dan rumput laut yang bergoyang mengikuti arus.
- Sistem memancing: buat joran dengan 4 kayu untuk menangkap ikan dari tepi pantai, atau tombak ikan dengan 2 kayu + 3 batu untuk menangkap ikan saat berenang/menyelam. Model 3D joran dan tombak tampil di tangan karakter pada kamera third-person.
- Animasi karakter prosedural saat membawa joran atau tombak menggunakan kedua tangan, dengan gerakan tubuh saat melempar kail dan melakukan gerakan tangkap. Saat berenang, alat disimpan secara visual di punggung agar kedua tangan bebas untuk gerakan renang. Animasi berjalan dan berlari memiliki ayunan kaki/lengan yang berbeda, pose melompat mempertahankan pegangan alat, dan transisi antarpose diperhalus dengan interpolasi. Ikan yang tertangkap menambah 1 makanan ke inventaris, disertai partikel berkilau dan teks animasi +1 IKAN.
- Ikan yang ditangkap akan muncul kembali setelah sekitar 18–28 detik sehingga kawanan ikan dapat terus dipancing. Makanan ikan dapat digunakan seperti buah untuk memulihkan rasa lapar.
- Animasi renang prosedural dengan gerakan tangan dan kaki, efek gelembung saat berada di air, serta permukaan laut bergerak dengan kilau dan pantulan warna sederhana.
- Suara lingkungan dibuat secara prosedural: ambience hujan dan angin menyesuaikan cuaca, suara ombak lebih jelas saat pemain mendekati tepi pulau, suara gemuruh petir menyusul kilatan badai, serta variasi langkah kaki untuk rumput dan zona pantai.
- Karakter survivor 3D prosedural dengan animasi idle, berjalan, berlari, dan melompat.
- Animasi interaksi sumber daya: karakter berjongkok/berlutut saat mengambil makanan, mengayunkan kapak saat menebang pohon, dan melakukan gerakan pukulan alat saat menambang batu. Model kapak 3D sederhana terlihat di tangan ketika alat pengumpul dimiliki.
- Animasi interaksi markas: karakter menunduk dan menjangkau peti saat membuka/menutupnya, dengan tutup peti bergerak halus. Karakter melakukan pose kerja saat membangun lantai, dinding, atau pintu, serta pose khusus saat memasang api unggun.
- Animasi pemindahan inventaris: karakter membuat gerakan membawa barang ketika mengambil isi peti dan gerakan meletakkan/menyimpan barang ketika memasukkan seluruh inventaris ke peti.
- Sistem pertarungan dasar: serangan kapak dan tombak ikan ke satwa liar dalam jangkauan, dengan cooldown dan nilai damage yang berbeda.
- Satwa liar memiliki 100 HP, menerima hit dengan efek kilat singkat, terdorong menjauh, lalu menghilang dengan transisi sederhana saat HP habis.
- Animasi prosedural untuk ayunan kapak, tusukan tombak, reaksi terkena serangan, dan gerakan menghindar.
- Menghindar memakai 18 stamina, memiliki cooldown, dan memberi jendela singkat untuk menghindari damage dari sistem damage.
- Kontrol PC: klik kiri untuk menyerang dan Q untuk menghindar. Android: tombol SERANG dan HINDAR pada kontrol layar.
- Sistem pertarungan dasar: serangan kapak dan tombak ikan ke satwa liar dalam jangkauan, dengan cooldown dan nilai damage yang berbeda.
- Satwa liar memiliki 100 HP, menerima hit dengan efek kilat singkat, terdorong menjauh, lalu menghilang dengan transisi sederhana saat HP habis.
- Animasi prosedural untuk ayunan kapak, tusukan tombak, reaksi terkena serangan, dan gerakan menghindar.
- Menghindar memakai 18 stamina, memiliki cooldown, dan memberi jendela singkat untuk menghindari damage dari sistem damage.
- Kontrol PC: klik kiri untuk menyerang dan Q untuk menghindar. Android: tombol SERANG dan HINDAR pada kontrol layar.
- Kamera first-person dan third-person.
- Satwa liar sederhana berkeliaran di pulau dan menjauh saat pemain mendekat.
- Semak buah liar yang dapat dipanen untuk menambah persediaan makanan.
- Bar kesehatan dan lapar, keduanya ditampilkan pada HUD.
- Makan satu buah memulihkan 30 poin lapar; tombol makan tersedia di panel tas dan tombol F di PC.
- Rasa lapar berkurang perlahan; saat lapar di bawah 20%, kecepatan gerak menurun.
- Jika lapar mencapai 0%, kesehatan berkurang. Kesehatan pulih perlahan saat lapar minimal 60%.
- Saat kesehatan habis, pemain kembali ke titik awal setelah jeda singkat dengan kesehatan 60% dan lapar 40%.
- Kontrol desktop: WASD/tombol panah, Shift untuk lari, Space untuk lompat, V untuk kamera, E untuk interaksi, C untuk membuat alat, I/Tab untuk tas, R untuk membuat joran, P untuk membuat tombak ikan, F untuk makan, B untuk menu bangun, G untuk memasang, X untuk mode bongkar.
- Kontrol Android: joystick kiri, geser sisi kanan untuk melihat, tombol lompat, lari, kamera, ambil, buat, dan tas. Tombol makan tersedia di panel tas.
- Inventory menampilkan kayu, batu, dan buah liar.
- Panel crafting untuk alat pengumpul: 3 kayu + 2 batu; joran: 4 kayu; tombak ikan: 2 kayu + 3 batu.
- Sistem pembangunan markas dengan grid 2 meter dan preview lokasi: lantai (4 kayu), dinding (3 kayu), pintu (4 kayu), peti (5 kayu + 2 batu), dan api unggun (3 kayu + 2 batu).
- Pilih bangunan dari tombol **BANGUN**, lalu tekan **PASANG**; di PC gunakan **B** untuk membuka panel dan **G** untuk memasang.
- Peti bisa dibuka dengan mengarahkan kamera ke peti lalu menekan E/AMBIL; tombol SIMPAN SEMUA dan AMBIL SEMUA memindahkan kayu, batu, dan buah antara inventaris dan peti.
- Mode bongkar dapat diaktifkan dengan tombol MODE BONGKAR atau tombol X; arahkan kamera ke bangunan lalu tekan E/AMBIL. Bahan yang dikembalikan sebesar 50% biaya awal (dibulatkan ke bawah).
- Api unggun memberi cahaya dekoratif.
- Sistem save/load menyediakan 3 slot dunia terpisah (`user://save_slot_1.json` sampai `user://save_slot_3.json`) untuk menyimpan posisi dan rotasi pemain, kesehatan, lapar, inventaris, alat pengumpul, semua bangunan, serta isi setiap peti.
- Pilih slot 1, 2, atau 3 di HUD, lalu gunakan SIMPAN atau MUAT. PC juga dapat menggunakan F5 untuk menyimpan dan F9 untuk memuat slot yang sedang dipilih.
- Setiap slot menyimpan nama dunia, tanggal/waktu simpan terakhir, dan total waktu bermain.
- Buat dunia baru pada slot yang dipilih; dunia baru tidak mengubah slot lain. Progres slot terpilih baru diganti ketika tombol SIMPAN digunakan.
- Hapus dunia hanya pada slot terpilih. Tombol dunia baru dan hapus meminta konfirmasi dengan menekan tombol dua kali.
- Game mencoba menyimpan otomatis ketika aplikasi ditutup. Berkas save berada di penyimpanan privat aplikasi Godot pada perangkat masing-masing. Slot kosong tidak akan menimpa slot lain.

## Cara menjalankan

1. Instal Godot 4.x.
2. Clone atau unduh repository ini.
3. Di Godot, pilih **Import** dan buka `project.godot`.
4. Jalankan proyek dengan tombol Play.

## Status dan batasan

Ini masih prototipe awal. Sistem kesehatan dan lapar memakai angka sederhana; efek audio masih berupa suara prosedural sederhana dan belum memakai rekaman lingkungan berkualitas tinggi atau efek layar. Sistem sumber daya dan crafting masih sederhana. Multiplayer belum tersedia. Penyimpanan progres lokal tersedia, tetapi belum disinkronkan ke cloud dan dapat hilang jika data aplikasi dihapus atau aplikasi di-uninstall. Semua kontrol dan script perlu diuji di Godot 4 dan perangkat Android.

## Roadmap

1. Menambahkan variasi spesies ikan, perilaku makhluk laut, dan interaksi bawah laut yang lebih beragam.
2. Menambahkan perlengkapan selam dan peningkatan kapasitas oksigen.
3. Sinkronisasi cloud untuk progres permainan.
4. Mengembangkan multiplayer online, optimasi Android, dan ekspor APK.

Semua nama, aset, karakter, dan desain visual final akan dibuat orisinal; proyek hanya mengambil inspirasi dari genre survival pulau.
