# Mie Ayam Gang Kenanga — Godot

Prototipe stasiun Rebus untuk Godot 4. Buka `project.godot` dengan edisi Standard, lalu tekan F5.

Pilih **Mi Keriting** atau **Mi Kecil**, ketuk salah satu dari empat saringan, lalu tekan **Angkat** ketika indikator berada di zona hijau. Mi pindah ke rak mangkuk. Gunakan panah jika ada beberapa mangkuk, lalu pilih **Pakai untuk Pak RT**.

Shift disimpan di perangkat. **Lanjut** mengembalikan saringan, mangkuk, dan waktu rebusan. **Ulangi** membuka konfirmasi sebelum mereset shift.

## Edit dan tes

- Timeline angkat dan tiris ada di `AnimationPlayer` dalam `rebus.tscn`.
- Timer, saringan, dan stok mangkuk ada di `shift.gd`.
- Buka stasiun tanpa menjalankan editor dengan `godot --path .`.
- Setelah impor awal, jalankan tes dengan `godot --headless --path . --script tests/rebus_smoke.gd`.

Untuk memasang di Android, siapkan export templates Godot, SDK Android, dan export preset. Prototipe ini bisa dijalankan langsung di Mac lewat editor.
