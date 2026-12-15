# Island Survival

Prototipe game survival pulau 3D untuk Android, dibuat dengan Godot 4.

## Fitur prototipe saat ini

- Pulau 3D dasar dengan langit, pencahayaan, laut, pohon, dan batu.
- Karakter survivor 3D prosedural dengan animasi idle, berjalan, berlari, dan melompat.
- Kamera first-person dan third-person.
- Kontrol desktop: WASD/tombol panah, Shift untuk lari, Space untuk lompat, V untuk kamera, E untuk ambil, C untuk membuat alat, I/Tab untuk membuka tas.
- Kontrol Android: joystick kiri, geser sisi kanan untuk melihat, tombol lompat, lari, kamera, ambil, buat, dan tas.
- Pengumpulan sumber daya: arahkan kamera ke pohon atau batu, lalu tekan E atau tombol AMBIL.
- Tas/inventory menampilkan jumlah kayu dan batu.
- Panel crafting menampilkan resep alat pengumpul: 3 kayu + 2 batu.
- Alat pengumpul meningkatkan hasil pengumpulan menjadi 2 kali lipat.

## Cara menjalankan

1. Instal Godot 4.x.
2. Clone atau unduh repository ini.
3. Di Godot, pilih **Import** dan buka `project.godot`.
4. Jalankan proyek dengan tombol Play.

## Status dan batasan

Ini masih prototipe awal. Karakter dan animasinya dibuat dari mesh primitif prosedural. Sistem sumber daya dan crafting masih sederhana: pohon dan batu diambil sekali dengan tombol interaksi, dan alat yang dibuat hanya meningkatkan hasil pengumpulan. Belum ada animasi menebang, alat 3D di tangan, slot item yang dapat dipindahkan, resep tambahan, penyimpanan progres, atau multiplayer. Semua kontrol dan script perlu diuji di Godot 4 dan perangkat Android.

## Roadmap

1. Menambahkan animasi dan efek visual saat mengumpulkan sumber daya.
2. Menambahkan item dan resep crafting baru.
3. Menambahkan pembangunan markas dan penyimpanan progres.
4. Mengembangkan multiplayer online dengan server otoritatif.
5. Optimasi Android dan ekspor APK.

Semua nama, aset, karakter, dan desain visual final akan dibuat orisinal; proyek hanya mengambil inspirasi dari genre survival pulau.
