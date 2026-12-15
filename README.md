# Island Survival

Prototipe game survival pulau 3D untuk Android, dibuat dengan Godot 4.

## Preferensi desain

- Visual: realistis 3D dengan aset orisinal.
- Kamera: dapat berganti first-person dan third-person.
- Target awal: Android; prototipe juga dapat diuji di desktop.

## Fitur prototipe saat ini

- Lingkungan 3D dasar: langit, pencahayaan, pulau, laut, dan pohon.
- Karakter survivor 3D prosedural dengan pakaian dan perlengkapan sederhana.
- Animasi prosedural idle, berjalan, berlari, dan pose melompat.
- Kontrol desktop: WASD/tombol panah, Shift untuk lari, Space untuk lompat.
- Kontrol sentuh Android: joystick virtual kiri, geser sisi kanan untuk melihat sekitar, serta tombol lompat, lari, dan kamera.
- Kamera FPS/TPS: tombol V di desktop atau tombol kamera di layar sentuh.

## Cara menjalankan

1. Instal Godot 4.x.
2. Clone atau unduh repository ini.
3. Di Godot, pilih **Import** dan buka `project.godot`.
4. Jalankan proyek dengan tombol Play.

## Status dan batasan

Ini masih prototipe awal. Karakter dan animasinya dibuat dari mesh primitif secara prosedural, bukan model manusia realistis hasil pemindaian atau rig profesional. Gerakan animasi belum memakai motion capture. Kontrol sentuh dan tampilan perlu diuji langsung di perangkat Android. Inventory, crafting, pembangunan, penyimpanan, dan multiplayer online belum dibuat.

## Roadmap

1. Mengganti mesh prototipe dengan model karakter orisinal yang lebih detail dan rig animasi.
2. Menambahkan interaksi, pengumpulan sumber daya, inventory, dan crafting.
3. Menambahkan pembangunan markas dan penyimpanan progres.
4. Mengembangkan multiplayer online dengan server otoritatif.
5. Optimasi perangkat Android dan ekspor APK.

Semua nama, aset, karakter, dan desain visual final akan dibuat orisinal; proyek hanya mengambil inspirasi dari genre survival pulau.
