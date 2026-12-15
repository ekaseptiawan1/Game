# Island Survival

Prototipe game survival pulau 3D untuk Android, dibuat dengan Godot 4.

## Preferensi desain

- Visual: realistis 3D (aset final orisinal).
- Kamera: dapat berganti first-person dan third-person.
- Target awal: Android; prototipe saat ini juga dapat diuji di desktop.

## Fitur prototipe saat ini

- Lingkungan 3D dasar dengan langit, pencahayaan, pulau, laut, dan pohon.
- Karakter berbasis `CharacterBody3D` dengan gravitasi dan tabrakan.
- Kontrol desktop: WASD/tombol panah, Shift untuk lari, Space untuk lompat.
- Kontrol sentuh Android: joystick virtual di kiri, geser sisi kanan untuk melihat sekitar.
- Tombol layar untuk lompat, lari, dan berganti kamera FPS/TPS.
- Kamera: tombol V di desktop untuk berganti first-person/third-person.

## Cara menjalankan

1. Instal Godot 4.x.
2. Clone atau unduh repository ini.
3. Di Godot, pilih **Import** dan buka `project.godot`.
4. Jalankan proyek dengan tombol Play.

## Status dan batasan

Ini masih prototipe awal, bukan game lengkap. Model karakter masih kapsul placeholder. Animasi karakter, aset lingkungan berkualitas produksi, inventory, crafting, pembangunan, penyimpanan, dan multiplayer online belum dibuat. Kontrol sentuh sudah disiapkan tetapi tetap perlu diuji pada perangkat Android dan disesuaikan jika ada perbedaan ukuran layar.

## Roadmap

1. Model karakter, animasi, dan kontrol sentuh yang dipoles.
2. Sistem interaksi, pengumpulan sumber daya, inventory, dan crafting.
3. Pembangunan markas dan penyimpanan progres.
4. Multiplayer online dengan server otoritatif.
5. Optimasi perangkat Android dan ekspor APK.

Semua nama, aset, karakter, dan desain visual final akan dibuat orisinal; proyek hanya mengambil inspirasi dari genre survival pulau.
