# Mie Ayam Gang Kenanga — Godot

Prototipe satu shift yang bisa dimainkan di Godot 4.7 Standard. Buka `project.godot`, lalu tekan F5.

- **Pesan** — pilih pelanggan dan catat pesanan. Ketuk tab tiket untuk pindah pesanan.
- **Rebus** — seret mi ke saringan kosong. Saat masuk zona hijau, seret saringan ke mangkuk kosong di loyang. Pilih mangkuk terisi dan pakai untuk tiket aktif.
- **Isian & Bumbu** — seret isian atau botol ke mangkuk. Bisa juga ketuk bahan. **Urungkan** membatalkan bahan terakhir.
- **Sajikan** — pilih cara penyajian kuah, lalu kirim pesanan untuk melihat skor dan tip.

Game menyimpan shift di perangkat. **Lanjut** mengembalikan tiket, isi mangkuk, timer, dan stasiun yang dipilih. **Ulangi** membuka konfirmasi sebelum mereset shift.

## Verifikasi lokal

Setelah project diimpor, jalankan `godot --headless --path . --script tests/kitchen_smoke.gd` untuk menguji alur keempat stasiun, save, dan skor. Gunakan `tests/rebus_smoke.gd` untuk tes saringan dan loyang.
