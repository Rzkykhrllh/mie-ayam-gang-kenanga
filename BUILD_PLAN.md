# Build Plan · Mie Ayam Gang Kenanga

Target versi pertama adalah game masak santai yang bisa diinstal di HP. Pemain bisa menyelesaikan satu shift di gerobak mie ayam, melihat hasilnya, dan melanjutkan dari save lokal setelah menutup aplikasi. Godot jadi basis build yang dimainkan. Preview web jadi acuan tampilan saat membandingkan layout.

## Desain yang jadi patokan

- Empat stasiun bermain berurutan: **Pesan → Rebus → Isian & Bumbu → Sajikan**. Secara fisik ada tiga bukaan gerobak. Pesan dan Sajikan berbagi bukaan tengah, Rebus di kiri, dan Isian & Bumbu di kanan. Ketiganya melihat potongan dari satu panorama Gang Kenanga, dekat Malioboro.
- **Pesan** menampilkan satu pelanggan di loket. Setelah pesanan dicatat, pelanggan berikutnya maju saat sudah datang. Pesanan tercatat bisa dibuka lewat tiket gantung atau tombol tiket. Tiket punya bagian mi, isian, bumbu, dan kuah.
- **Rebus** punya dua jenis mi dari etalase, empat saringan, dan satu loyang isi empat mangkuk. Seret mi ke saringan, lalu seret saringan ke mangkuk. Ada pilihan ketuk untuk gerakan yang sama.
- **Isian & Bumbu** ada di satu layar. Pemain menambah isian dulu, lalu mengatur bumbu dan saus sesuai tiket. Stok isian tampak penuh di rak dua tingkat dan botol mengikuti kedalaman meja. Wadah, talenan, loyang, dan botol punya aset masing-masing.
- **Sajikan** punya dua hasil yang terlihat berbeda. Kuah campur meninggalkan permukaan kuah di sela mi. Kuah pisah menambah mangkuk kecil di samping.

## C0 · Satu shift sudah jalan

- [x] Proyek Godot lokal membuka empat stasiun dengan navigasi di bawah.
- [x] Dua jenis mi, empat saringan, dan empat slot loyang bisa dipakai dalam satu shift.
- [x] Tiga pelanggan punya tiket masing-masing. Alur mencatat, berpindah tiket, menambahkan bahan, memilih kuah, dan menyajikan lulus tes.
- [x] Skor, tip, dan ringkasan akhir shift berjalan. Tes save lokal mengembalikan isi dapur dan tiket, termasuk save dari versi lima stasiun.
- [x] Layar Pesan terbaru dicek di jendela game Godot. Dialog pelanggan langsung diikuti navigasi bawah tanpa deretan kartu pelanggan.

## C1 · Kunci layout dan interaksi Godot

### C1.1 · Framing dan UI umum

- [ ] Buka empat stasiun dari build Godot yang sama. Bandingkan tangkapan layarnya dengan preview web, termasuk crop panorama, ukuran teks, dan posisi navigasi.
- [ ] Kecilkan dan buka lagi tiket di setiap stasiun. Detail tiket terbaca dan tidak menimpa area masak. Nama pelanggan aktif cocok dengan tiket.
- Sudah diubah (5 Des): layout landscape HP ala Papa's. Viewport dasar 1280×720 dengan aspect `expand`. Layar bawah hanya berisi navigasi stasiun. Jam, tip, notifikasi, dan Ulangi jadi chip kecil di pojok kiri atas. Tiket tergantung di kolom kanan dengan ikon bahan dan jumlahnya, punya tombol ‹ › untuk ganti pelanggan, dan bisa dikecilkan jadi tab sehingga adegan melebar. Tombol aksi ada di dalam adegan: Catat pesanan di gelembung dialog, Angkat dan Pakai Mangkuk di atas loyang, Urungkan dan Ke Sajikan di meja, Kuah dan Sajikan di konter. Tiap stasiun membingkai baris adegan yang dibutuhkan (`FOCUS` di `kitchen.gd`). `tests/layout_geometry.gd` mengecek 1280×720 dan 1600×720 dengan tiket terbuka dan dikecilkan.

### C1.2 · Pesan dan antrean

- [ ] Cek layar saat kosong, saat pelanggan datang, dan setelah pesanan dicatat. Pelanggan tampil satu per satu dan dialog terpanjang tetap muat.
- [ ] Cek tangan pelanggan bertumpu di kayu dan papan Gang Kenanga tetap terlihat.
- Sudah diperbaiki (5 Des): rel tiket gantung menempel ke kusen jendela dengan braket, jadi tidak lagi melayang di depan panorama.
- [ ] Catat dua pesanan, lalu pindah tiket lewat tiket gantung. Nama dan isi tiket ikut berganti, dan tiket lama masih bisa dibuka.

### C1.3 · Rebus dan pindah mangkuk

- [ ] Masukkan kedua jenis mi ke empat saringan. Cek indikator dari sedang direbus, siap diangkat, sampai kelewat.
- [ ] Isi empat mangkuk di loyang. Uji drop ke mangkuk kosong, drop ke slot terisi, dan drag yang batal. Mi berpindah hanya saat jatuh ke target yang sah.
- [ ] Coba alur yang sama lewat ketuk, lalu pasang mangkuk ke tiket aktif. Cek label dan area sentuh saat semua slot penuh.
- Sudah diperbaiki (5 Des): status dan bar matang tiap saringan digambar di atas semua saringan, jadi baris depan tidak lagi menutupi timer baris belakang. Kapsul berwarna kuning saat siap dan merah saat kelewat.
- Sudah diperbaiki (5 Des): rak punya permukaan atas. Tumpukan mi duduk di atas rak dengan bayangan kontak, mi kecil direbahkan, dan label pindah ke papan depan rak.

### C1.4 · Isian dan bumbu

- [ ] Cek empat wadah menapak di rak, ukuran isian, dan deret botol mengikuti kedalaman meja. Bandingkan saat mangkuk kosong dan terisi.
- [ ] Tambah satu isian, dua takar bumbu, lalu urungkan. Tampilan mangkuk dan isi pesanan cocok dengan aksi yang dilakukan.
- Sudah diperbaiki (5 Des): wadah isian duduk di permukaan rak, botol berjajar di konter antara wadah terakhir dan tiang jendela, merica berdiri sendiri di samping talenan, dan bayangan mangkuk jatuh tepat di dasar mangkuk di Isian maupun Sajikan.
- Sudah diperbaiki (5 Des): ringkasan mangkuk memakai format dan jumlah yang sama dengan tiket, misalnya "Ayam · 2 pangsit · Merica 1×".

### C1.5 · Kuah, hasil, dan satu shift penuh

- [ ] Bandingkan satu mangkuk kuah campur dan satu mangkuk kuah pisah. Kuah campur terlihat menggenang di sela mi, dan kuah pisah terlihat di mangkuk kecil di samping.
- [ ] Sajikan, lalu cek skor, tip, dan bahwa tiket yang dilayani selesai tepat satu kali.
- [ ] Mainkan satu shift penuh di jendela Godot. Jalankan juga tes Rebus, alur shift, dan geometri. Simpan tangkapan layar dan hasil tes dari build yang dicek.

**Lolos kalau** empat stasiun enak dibaca dalam kondisi bermain, dan satu shift bisa diselesaikan dari tampilan Godot tanpa kontrol bertabrakan atau membingungkan.

## C2 · Build yang bisa diinstal di HP

### C2.1 · Perangkat dan instalasi

- [ ] Tentukan HP Android pertama untuk tes, siapkan ekspor Godot, lalu instal build internal di perangkat fisik.
- [ ] Buka build dari ikon aplikasi dan mainkan sampai pelanggan pertama muncul. Catat versi build, model HP, dan versi Android. Evaluasi kebutuhan iOS setelah percobaan ini.

### C2.2 · Layout dan kontrol sentuh

- [ ] Bandingkan orientasi pada perangkat uji dan pilih yang paling nyaman. Cek layar yang lebih sempit, area aman layar, teks, dan jangkauan navigasi bawah.
- [x] `project.godot` memakai orientasi sensor landscape dan `emulate_mouse_from_touch`, jadi drag dan ketuk bisa dipakai dengan jari.
- [ ] Selesaikan satu shift pakai jari. Coba drag yang batal, drop ke slot terisi, dan alternatif ketuk. Periksa kelancaran saat empat saringan aktif.

### C2.3 · Save dan buka lagi

- [ ] Pindah aplikasi saat mi sedang direbus, lalu kembali. Cek bahwa timer mengikuti aturan game.
- [ ] Tutup paksa aplikasi saat ada tiket, mangkuk, dan bumbu yang belum disajikan. Buka lagi dan cocokkan isi yang kembali.
- [ ] Tutup dan buka aplikasi setelah menyajikan. Cek hasil shift dan pastikan tip tetap tercatat sekali.

**Lolos kalau** build bisa diinstal dan satu shift bisa dimainkan sampai selesai di perangkat fisik, termasuk melanjutkan save setelah aplikasi ditutup.

## C3 · Demo untuk teman

### C3.1 · Pesanan pertama

- [ ] Buat arahan singkat dari catat pesanan sampai memilih kuah. Cek bahwa pemain masih bisa melihat tiket saat mengikuti arahan.
- [ ] Cek pemain bisa mengenali mi matang, bahan yang berhasil masuk, dan hasil pesanan. Sesuaikan tempo shift pertama supaya terasa santai.

### C3.2 · Playtest dan perbaikan

- [ ] Bagikan build internal ke beberapa teman. Catat bagian yang mereka pahami sendiri, yang membuat ragu, dan yang bikin mereka berhenti.
- [ ] Perbaiki masalah yang muncul berulang, lalu cek dengan pemain baru di build berikutnya.

**Lolos kalau** pemain baru bisa mencatat dan menyajikan pesanan pertama tanpa dibimbing langsung.

## C4 · Perluas isi setelah demo stabil

### C4.1 · Resep dan kapasitas rak

- [ ] Pilih satu variasi resep atau pelanggan dari hasil playtest, lalu cek tiket, penilaian, dan alur menyajikannya.
- [ ] Saat menambah jenis mi atau isian, uji satu bahan baru di rak tingkat kedua. Cek apakah tiap bahan tetap gampang dikenali dan dijangkau saat semua slot terisi.

### C4.2 · Perkembangan antar-shift

- [ ] Tentukan apa yang berubah dari satu shift ke shift berikutnya berdasarkan bagian yang ingin dimainkan lagi oleh tester.
- [ ] Uji perubahan itu dalam dua shift beruntun dan cek progres setelah aplikasi ditutup lalu dibuka lagi.

## Cara centang checkpoint

Centang setelah dicek di build yang disebut. Saat menutup checkpoint, catat versi build atau commit, perangkat atau ukuran jendela yang dipakai, serta link tangkapan layar atau hasil tes jika ada. Taruh temuan yang masih terbuka di checkpoint terkait.

Jalankan dari root repo setelah proyek Godot diimpor.

```sh
godot --headless --path godot --script tests/rebus_smoke.gd
godot --headless --path godot --script tests/kitchen_smoke.gd
godot --headless --path godot --script tests/layout_geometry.gd
```

Untuk tangkapan layar tiap stasiun, jalankan perintah ini dengan layar (atau `xvfb-run` di Linux). Hasil PNG masuk ke folder yang disebut setelah `--`.

```sh
godot --path godot --resolution 1280x1128 --script tools/capture_stations.gd -- captures/nama-build
```
