# Backlog · Mie Ayam Gang Kenanga

Daftar pekerjaan prioritas untuk build Godot di `godot/`. Pekerjaan dikelompokkan per **topik** (K-01, K-02, ...). Setiap topik dipecah jadi **tugas kecil** (K-02a, K-02b, ...) yang bisa selesai dalam satu sesi kerja. Orang atau agen AI bisa mengambil satu tugas kecil tanpa harus mengerjakan seluruh topik.

`BUILD_PLAN.md` berisi checkpoint jangka panjang (C0–C4). File ini berisi pekerjaan yang sedang diprioritaskan.

## Cara pakai

1. Pilih tugas dengan status **Belum diambil** yang semua tugas di **Bergantung pada**-nya sudah **Selesai**.
2. Tulis nama kamu di tabel ringkasan dan di tugasnya, lalu ubah status jadi **Dikerjakan**. Commit perubahan ini bersama pekerjaanmu.
3. Buat branch dari `gadot-main` (dulu bernama `godot-prototype`). Satu tugas kecil = satu PR. Base PR selalu `gadot-main`.
4. Centang acceptance criteria yang sudah terpenuhi. Tugas selesai kalau semua kotak tercentang dan PR sudah di-merge.
5. Merge PR dengan **Create a merge commit**, bukan squash. Squash memutus riwayat dan membuat branch turunan bentrok (kasus #2 dan #4).

**Status:** Belum diambil · Dikerjakan · Review · Selesai · Nanti (belum dirinci, perlu diskusi dulu)

**Ukuran:** XS = di bawah 1 jam · S = sampai setengah hari · M = sampai 1 hari. Tidak ada tugas yang lebih besar dari M. Kalau ternyata lebih besar, pecah lagi.

**Cek wajib untuk setiap tugas yang mengubah kode game:**

- `godot/tools/kenanga.py test` lulus. Ketiga skrip tes harus PASS.
- Layout dicek di 1280×720 dan 1600×720 (`kenanga.py resize 1600x720`).
- PR berisi screenshot sebelum dan sesudah dari `kenanga.py shot` atau `kenanga.py capture`.

Lihat `AGENTS.md` untuk cara menjalankan dan mengendalikan game lewat `kenanga.py`.

## Ringkasan

| ID | Tugas | Ukuran | Status | Diambil oleh | Bergantung pada |
| --- | --- | --- | --- | --- | --- |
| **K-00** | **Persiapan** | | | | |
| K-00a | Merge PR #6 ke `gadot-main` | XS | Selesai | Rzkykhrllh | — |
| K-00b | Perbaiki `capture_stations.gd` yang macet | S | Belum diambil | — | K-00a |
| **K-01** | **Waktu rebus per jenis mi** | | | | |
| K-01a | Waktu dan bar rebus per jenis mi | M | Selesai | Rzkykhrllh | — |
| K-01b | Kapsul Rebus memakai `ui_style.gd` | S | Selesai | Rzkykhrllh | K-00a |
| K-01c | PR waktu rebus ke `gadot-main` | XS | Selesai | Rzkykhrllh | K-01b |
| **K-02** | **Tombol stasiun di bawah** | | | | |
| K-02a | Kertas di baris bawah jadi tombol enamel | S | Review | Rzkykhrllh | K-00a |
| K-02b | Pembeda warna per stasiun | XS | Review | Rzkykhrllh | K-02a |
| K-02c | Tampilan tombol stasiun aktif | XS | Review | Rzkykhrllh | K-02a |
| **K-03** | **Notifikasi** | | | | |
| K-03a | Sumber kejadian: mi siap, mi kelewat, pelanggan datang | S | Belum diambil | — | K-00a |
| K-03b | Badge di tombol Rebus | S | Belum diambil | — | K-02a, K-03a |
| K-03c | Badge di tombol Pesan | XS | Belum diambil | — | K-03b |
| K-03d | Pemberitahuan sesaat (toast) | S | Belum diambil | — | K-03a, K-04a |
| K-03e | Ketuk pemberitahuan untuk pindah stasiun | XS | Belum diambil | — | K-03d |
| K-03f | Titik pemutar suara per kejadian | XS | Belum diambil | — | K-03a |
| **K-04** | **Tiket gantung** | | | | |
| K-04a | Putuskan posisi rel tiket | XS | Review | Codex | K-00a |
| K-04b | Rel tiket tampil di semua stasiun | S | Review | Codex | K-04a |
| K-04c | Isi tiket kecil dan tanda tiket aktif | S | Review | Codex | K-04b |
| K-04d | Tukar nota papan dan kanan dengan drag | M | Review | Codex | K-04b |
| K-04e | Tata nota bebas saat papan penuh | S | Review | Codex | K-04b |
| K-04f | Rapikan kaki panel tiket | XS | Review | Codex | K-04d |
| K-04g | Save dan Lanjut untuk rel tiket | S | Review | Codex | K-04d |
| **K-05** | **Alur waktu pelanggan** | | Nanti | | K-03 |
| **K-06** | **Sistem skor** | | Nanti | | K-05 |
| **K-07** | **Rapikan aset** | | | | |
| K-07a | Panduan gaya aset | S | Belum diambil | — | — |
| K-07b | Tumpukan mi di rak Rebus | S | Belum diambil | — | K-07a |
| K-07c | Satu jenis mi terlihat sama di semua stasiun | M | Belum diambil | — | K-07a |
| K-07d | Uap rebus | S | Belum diambil | — | K-07a |
| K-07e | Chip nomor saringan kosong | XS | Belum diambil | — | K-00a |
| K-07f | Botol bumbu dan wadah isian | M | Belum diambil | — | K-07a |
| K-07g | Bayangan kontak di semua stasiun | S | Belum diambil | — | K-07a |

**Mulai dari mana?** K-00a sudah selesai, jadi tugas-tugas ini bisa dikerjakan bersamaan tanpa saling tunggu: K-00b, K-01b, K-02a, K-03a, K-04a, K-07a, dan K-07e.

**Hati-hati bentrok:** K-03d dan K-04b sama-sama memakai area atas layar. Selesaikan K-04a dulu supaya posisi rel dan pemberitahuan tidak bertabrakan.

---

## K-00 · Persiapan

### K-00a · Merge PR #6 ke `gadot-main`

- **Ukuran:** XS · **Status:** Selesai (`0e39989`) · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** —

PR #4 (gaya Bon & seng) di-merge ke `fix/shift-feedback`, bukan ke `gadot-main`. PR #6 membawanya ke `gadot-main`. Konfliknya sudah dibereskan lewat merge commit `802abde`. Hampir semua tugas lain mengubah `kitchen.gd` dan `rebus.gd`, jadi PR ini harus masuk dulu.

- [x] PR #6 di-merge dengan **Create a merge commit**.
- [x] `gadot-main` berisi `godot/ui_style.gd` dan font di `godot/assets/fonts`.
- [x] `kenanga.py test` lulus di `gadot-main`.

### K-00b · Perbaiki `capture_stations.gd` yang macet

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-00a
- **File:** `godot/tools/capture_stations.gd`

`kenanga.py capture` berhenti setelah `06-isian-kosong.png` dan tidak pernah selesai. Kemungkinan `apply_item` sekarang menunggu animasi topping, dan skrip capture tidak menunggunya. Capture ini dipakai untuk screenshot PR.

- [ ] `kenanga.py capture` menghasilkan semua gambar `01` sampai `11` dalam waktu kurang dari 1 menit.
- [ ] Gambar Isian dan Sajikan menunjukkan topping dan kuah dalam keadaan akhir, bukan di tengah animasi.
- [ ] Kalau capture gagal, skrip keluar dengan pesan galat, bukan macet.

---

## K-01 · Waktu rebus per jenis mi

**Konteks.** Sebelumnya kedua jenis mi matang di waktu yang sama. Zona pas cuma sekitar 4,4 detik (detik 9,1–13,5). Bar berhenti di 16,5 detik, padahal skor rebus masih turun sampai sekitar 22 detik. Pemain yang pindah ke stasiun lain hampir pasti kelewat.

**Tujuan.** Mi tipis matang lebih cepat dari mi keriting. Zona pas cukup lebar untuk pindah stasiun lalu kembali.

| Jenis | Siap | Pas sampai | Skor rebus 0 |
| --- | --- | --- | --- |
| Keriting | 12 dtk | 20 dtk | 32 dtk |
| Kecil | 8 dtk | 14 dtk | 24 dtk |

### K-01a · Waktu dan bar rebus per jenis mi

- **Ukuran:** M · **Status:** Selesai (PR #8) · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** —
- **File:** `godot/shift.gd`, `godot/kitchen_shift.gd`, `godot/rebus.gd`, `godot/tests/rebus_smoke.gd`

- [x] `RebusShift.COOK_TIMES` menyimpan waktu siap, pas, dan habis untuk tiap jenis mi.
- [x] Status (Rebus, Siap, Kelewat), skor rebus, dan bar memakai waktu dari jenis mi di saringan itu.
- [x] Bar berakhir tepat di titik skor rebus 0.
- [x] Tes di `rebus_smoke.gd` mengecek batas waktu kedua jenis mi.

Cara cek:

```sh
K=godot/tools/kenanga.py
$K start; $K tap "Catat pesanan"; $K tap Rebus
$K drag "Mi Keriting" "Saringan 1"; $K drag "Mi Kecil" "Saringan 2"
$K advance 10; $K ui    # Saringan 1: Rebus, Saringan 2: Siap
$K advance 6;  $K ui    # Saringan 1: Siap, Saringan 2: Kelewat
```

### K-01b · Kapsul Rebus memakai `ui_style.gd`

- **Ukuran:** S · **Status:** Selesai (PR #8) · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** K-00a
- **File:** `godot/rebus.gd`

Di `improve/kenanga-polish`, kapsul status Rebus sudah bergaya enamel (grid 8 px, ekor penunjuk saringan, bar cekung, tab kobalt). Warnanya masih didefinisikan sendiri di `rebus.gd`. Setelah #6 masuk, sudah ada gaya bersama di `ui_style.gd`.

- [x] Branch di-rebase ke `gadot-main` setelah K-00a.
- [x] Kapsul dan bar memakai warna dan material dari `ui_style.gd`. Tidak ada konstanta enamel ganda di `rebus.gd`.
- [x] Spacing grid 8 px, ekor penunjuk, dan bar cekung tetap ada.

### K-01c · PR waktu rebus ke `gadot-main`

- **Ukuran:** XS · **Status:** Selesai (PR #8) · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** K-01b

- [x] PR berisi K-01a dan K-01b, dengan screenshot Rebus sebelum dan sesudah.
- [x] PR di-merge ke `gadot-main`.

---

## K-02 · Tombol stasiun di bawah

**Konteks.** Setelah #4, navigasi stasiun di bawah berupa empat kertas nota di tali. Bahannya sama dengan tiket di kanan. Di review #4, pemain mengira kertas itu daftar pesanan pelanggan lain, bukan tombol. Kertasnya juga terpotong di tepi bawah layar, dan jepitan menimpa judul stasiun.

**Referensi.** Station bar di game Papa's: tombol pil tebal dengan warna sendiri, ikon, dan label. Stasiun aktif diberi bingkai menyala. Tiket satu-satunya benda berbahan kertas.

**Tujuan.** Pemain langsung tahu bahwa baris bawah adalah tombol. Kertas hanya dipakai untuk pesanan.

**File:** `godot/kitchen.gd` (`_build_dock`, `station_status`, `_update_nav_status`), `godot/ui_style.gd`

### K-02a · Kertas di baris bawah jadi tombol enamel

- **Ukuran:** S · **Status:** Review · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** K-00a

- [x] Setiap stasiun berupa pelat enamel timbul (`STYLE.enamel`) dengan ikon dan nama stasiun.
- [x] Tidak ada kertas, tali, atau jepitan di baris bawah.
- [x] Teks status ("2 antre", "1 kelewat") dihapus dari tombol. Informasinya nanti pindah ke badge (K-03b, K-03c). Sampai saat itu, info ini muncul sebagai tooltip saat kursor di atas tombol.
- [x] Tidak ada tombol yang terpotong di tepi layar. Tinggi area sentuh minimal 48 px.
- [x] `tests/layout_geometry.gd` lulus di 16:9 dan 20:9.

### K-02b · Pembeda warna per stasiun

- **Ukuran:** XS · **Status:** Review · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** K-02a

- [x] Setiap stasiun punya warna pinggiran atau isi yang berbeda, dan tetap cocok dengan palet `ui_style.gd`.
- [x] Teks tetap terbaca di atas warna itu (kontras cukup).

### K-02c · Tampilan tombol stasiun aktif

- **Ukuran:** XS · **Status:** Review · **Diambil oleh:** Rzkykhrllh · **Bergantung pada:** K-02a

- [x] Stasiun aktif ditandai lewat tampilan tombolnya, misalnya terisi kobalt atau bingkai menyala, bukan teks "kamu di sini".
- [x] Bedanya terlihat jelas walaupun tanpa warna (misalnya tombol aktif juga lebih tinggi atau bingkainya lebih tebal).

---

## K-03 · Notifikasi

**Konteks.** Mi terus mendidih saat pemain berada di stasiun lain. Tidak ada tanda saat mi siap atau mulai kelewat. Pelanggan datang di detik tertentu (`RECIPES[i]["at"]`), tetapi kedatangan hanya terlihat kalau pemain sedang di Pesan. Sekarang hanya ada satu chip teks di atas (`show_notice`) yang hilang setelah 2,5 detik.

**Tujuan.** Pemain tahu kapan harus pindah stasiun, dari stasiun mana pun.

**File:** `godot/kitchen.gd` (`_process`, `show_notice`, `_arrived`), `godot/kitchen_shift.gd`, `godot/tests/kitchen_smoke.gd`

### K-03a · Sumber kejadian: mi siap, mi kelewat, pelanggan datang

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-00a

Hanya logika, tanpa tampilan.

- [ ] Logika shift (bukan kode gambar) mengeluarkan tiga jenis kejadian: `mi_siap` (saringan masuk zona pas), `mi_kelewat` (saringan lewat zona pas), dan `pelanggan_datang`. Setiap kejadian membawa data seperti nomor saringan, jenis mi, atau nama pelanggan.
- [ ] Setiap kejadian muncul sekali per perubahan keadaan, tidak berulang setiap frame.
- [ ] Setelah save lalu Lanjut, kejadian yang sudah lewat tidak muncul lagi.
- [ ] `kitchen_smoke.gd` mengecek ketiga kejadian dengan `shift.advance`: masing-masing muncul tepat sekali.

### K-03b · Badge di tombol Rebus

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-02a, K-03a

- [ ] Tombol Rebus menampilkan badge berisi jumlah saringan yang siap atau kelewat.
- [ ] Badge merah kalau ada yang kelewat, dan netral kalau hanya ada yang siap.
- [ ] Badge hilang kalau tidak ada saringan yang siap atau kelewat.
- [ ] Badge punya angka atau ikon, jadi tidak hanya dibedakan lewat warna.

### K-03c · Badge di tombol Pesan

- **Ukuran:** XS · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-03b

- [ ] Tombol Pesan menampilkan badge berisi jumlah pelanggan yang menunggu dicatat.
- [ ] Bentuk badge sama dengan K-03b.

### K-03d · Pemberitahuan sesaat (toast)

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-03a, K-04a (posisi)

- [ ] Saat kejadian terjadi di stasiun yang sedang tidak dibuka, muncul pemberitahuan singkat, misalnya "Mi kecil di saringan 2 siap" atau "Mbak Sari datang".
- [ ] Pemberitahuan hilang sendiri setelah sekitar 3 detik. Paling banyak 2 tampil bersamaan, sisanya antre.
- [ ] Tidak ada pemberitahuan untuk stasiun yang sedang dibuka.
- [ ] Pemberitahuan tidak menghalangi drag dan tidak menutupi tiket atau area masak.

### K-03e · Ketuk pemberitahuan untuk pindah stasiun

- **Ukuran:** XS · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-03d

- [ ] Mengetuk pemberitahuan membuka stasiun terkait dan menutup pemberitahuan itu.

### K-03f · Titik pemutar suara per kejadian

- **Ukuran:** XS · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-03a

Belum ada suara di game. Tugas ini hanya menyiapkan tempatnya.

- [ ] Ada satu fungsi di kode yang dipanggil untuk setiap kejadian, dan ke situlah suara nanti dipasang.
- [ ] Fungsi itu tidak melakukan apa pun kalau suaranya belum ada.

Cara cek K-03:

```sh
$K start; $K tap "Catat pesanan"; $K tap Rebus
$K drag "Mi Kecil" "Saringan 1"; $K tap Pesan
$K advance 9;  $K shot   # badge Rebus + pemberitahuan "siap"
$K advance 7;  $K shot   # badge merah + pemberitahuan "kelewat"
$K advance 30; $K shot   # pemberitahuan pelanggan datang
```

---

## K-04 · Tiket gantung

**Konteks.** Panel tiket di kanan menampilkan satu tiket aktif lengkap dan bisa dikecilkan. Tiket lain hanya bisa dibuka lewat tombol "‹ Dimas · Sari ›" di kaki panel. Tiket gantung (slip kecil nama pelanggan) hanya muncul di stasiun Pesan, di rel jendela kiri atas (`_build_hanging_tickets`). Pemain tidak bisa melihat semua pesanan dari stasiun lain.

**Referensi.** Rel tiket di game Papa's. Tiket yang sudah dicatat tergantung kecil di rel atas. Pemain menyeret satu tiket ke panel kanan untuk melihatnya lengkap.

**Tujuan.** Pemain menata sendiri nota pesanan di papan kayu atas dan menyeret satu nota ke kanan untuk dibaca dalam ukuran lebih besar. Papan dan nota kanan tampil di semua stasiun.

**File:** `godot/kitchen.gd`, `godot/ticket_note.gd`, `godot/kitchen_shift.gd`.

### K-04a · Putuskan posisi rel tiket

- **Ukuran:** XS · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-00a

- [x] Arah visual dan cara menukar nota sudah dicatat.
- [x] Cek ukuran akhir papan, area masak, dan ruang notifikasi pada build 1280×720 dan 1600×720.

**Keputusan desain**

Papan nota menempel pada kayu di bagian atas gerobak dan posisinya tetap saat pemain pindah stasiun. Jam, kas, Ulangi, dan notifikasi punya area sendiri supaya tidak tertutup nota yang diseret. Setiap pesanan punya satu nota. Di papan ukurannya kecil. Di kanan nota yang sama tampil lebih besar. Keduanya memakai kertas bergaris, tepi bawah robek, dan selotip di atas.

Pemain bebas menggeser tiap nota di dalam papan. Nota bisa saling menutupi sesuai susunan pemain. Papan selalu satu bidang tanpa scroll atau halaman. Nota yang sedang dipindah tampil di lapisan depan.

Seret nota dari papan ke kanan untuk memperbesarnya. Jika sudah ada nota di kanan, nota lama kembali ke posisi yang baru dikosongkan oleh nota pilihan. Posisi dan lapisan nota lainnya tetap. Pemain juga bisa menyeret nota besar langsung kembali ke titik pilihannya di papan.

[Mockup pertukaran nota di stasiun Rebus](docs/ui/nota-tukar-tempat.png). Referensi awal untuk HUD dan kolom kanan tersedia di [1280×720](docs/ui/rel-tiket-1280x720.png) dan [1600×720](docs/ui/rel-tiket-1600x720.png).

### K-04b · Rel tiket tampil di semua stasiun

- **Ukuran:** S · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-04a

- [x] Rel tiket tampil di keempat stasiun, di posisi yang sama.
- [x] Setiap pesanan yang sudah dicatat dan belum disajikan punya satu nota. Nota muncul di papan atau di kanan sesuai posisinya. Nota yang sudah disajikan hilang.
- [x] Rel tidak menutupi area masak di stasiun mana pun (lihat `FOCUS` di `kitchen.gd`).

### K-04c · Isi tiket kecil dan tanda tiket aktif

- **Ukuran:** S · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-04b

- [x] Nota kecil dan besar menampilkan pesanan yang sama, termasuk nomor, nama pelanggan, jenis mi, isian, bumbu, dan kuah.
- [x] Kedua ukuran memakai kertas bergaris, tepi sobek, dan selotip. Nota besar di kanan menunjukkan pesanan yang sedang dipakai.

### K-04d · Tukar nota papan dan kanan dengan drag

- **Ukuran:** M · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-04b

- [x] Menyeret nota ke kanan memperbesarnya dan menjadikannya tiket aktif. Nota yang sebelumnya di kanan kembali tepat ke posisi asal nota yang diseret. Nota lain tidak berpindah.
- [x] Selama diseret, panel kanan menunjukkan bahwa nota bisa dijatuhkan di sana.
- [x] Nota besar bisa diseret kembali ke posisi pilihan pemain di papan.
- [x] Melepas nota di luar papan dan panel mengembalikannya ke posisi asal.
- [x] Mangkuk yang sedang diisi ikut berganti ke mangkuk milik tiket yang dipilih.
- [x] Panel tetap bisa dikecilkan dan dibuka.
- [x] `kitchen_smoke.gd` mengecek pertukaran nota, drag balik ke papan, dan drag yang batal.
- [x] Saat nota diseret, kertas terangkat dan area tujuan terlihat. Setelah dilepas, kedua nota bergerak ke tempatnya.

### K-04e · Tata nota bebas saat papan penuh

- **Ukuran:** S · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-04b

- [x] Pemain bisa memindahkan nota ke posisi mana pun di dalam papan. Posisi lepas disimpan, termasuk saat nota saling menutupi.
- [x] Menggeser nota teratas bisa menyingkap nota di bawahnya. Nota lain tidak bergeser otomatis.
- [x] Cek minimal 10 pesanan terbuka di satu papan tanpa scroll atau halaman dengan data uji.

### K-04f · Rapikan kaki panel tiket

- **Ukuran:** XS · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-04d

- [x] Tombol "‹ nama · nama ›" di kaki panel dihapus, atau dipertahankan dengan alasan yang ditulis di PR.

### K-04g · Save dan Lanjut untuk rel tiket

- **Ukuran:** S · **Status:** Review · **Diambil oleh:** Codex · **Bergantung pada:** K-04d

- [x] Setelah save lalu Lanjut, posisi nota, urutan lapisan, dan nota yang diperbesar kembali seperti sebelumnya.
- [x] Save dari versi sebelum rel tetap bisa dibuka.
- [x] `kitchen_smoke.gd` mengecek kedua hal di atas.

Verifikasi lokal di Godot 4.7.2. Tiga skrip `kenanga.py test` lulus. Keempat stasiun dicek di 1280×720 dan 1600×720, termasuk panel terbuka dan dikecilkan. Tes geometri memakai sepuluh pesanan contoh untuk papan penuh.

---

## K-05 · Alur waktu pelanggan

- **Status:** Nanti · **Bergantung pada:** K-03

Belum dipecah jadi tugas. Diskusikan dulu sebelum ada yang mengambil.

**Kondisi sekarang.** Tiga pelanggan tetap datang di detik 0, 28, dan 60 (`KitchenShift.RECIPES`). Shift selesai di detik 180 (`DAY_SECONDS`) atau setelah ketiganya dilayani. Kesabaran pelanggan dihitung di skor Tunggu tetapi tidak terlihat oleh pemain.

**Hal yang perlu diputuskan:**

- Berapa pelanggan per shift, dan berapa jarak kedatangannya?
- Apakah pesanan diacak dari bahan yang ada?
- Bagaimana kesabaran ditampilkan, dan apa yang terjadi kalau habis?
- Apakah ada hari berikutnya dengan tempo lebih cepat?

---

## K-06 · Sistem skor

- **Status:** Nanti · **Bergantung pada:** K-05

Belum dipecah jadi tugas. Diskusikan dulu sebelum ada yang mengambil.

**Kondisi sekarang.** Skor pesanan adalah rata-rata lima nilai: Tunggu, Rebus, Isian, Bumbu, dan Kuah (`kitchen_shift.gd`). Tip = skor × 40 (skor 100 berarti Rp4.000). Skor 100 mudah didapat, dan tidak ada target per shift.

**Hal yang perlu diputuskan:**

- Apakah semua kategori sama bobotnya?
- Apakah ada bintang per pesanan atau target tip harian?
- Bagaimana kartu hasil menjelaskan kenapa skor turun?

---

## K-07 · Rapikan aset

**Konteks.** Latar dan perabot (gerobak, rak, bak rebus, loyang, talenan) dilukis dengan cahaya hangat dan tekstur. Beberapa aset lain terlihat seperti stiker vektor yang ditempel di atasnya. Temuan di bawah berasal dari capture 1280×720 dan perlu dicek ulang saat mulai.

**Tujuan.** Semua benda di adegan terlihat berasal dari satu dunia: gaya lukisan, arah cahaya, dan warna garis yang sama.

**File:** `godot/assets/`, `godot/assets/gerobak/`, kode gambar di `godot/rebus.gd` dan `godot/kitchen.gd`

**Aturan untuk semua tugas K-07:** aset baru atau pengganti disimpan di `godot/assets/gerobak/` dengan nama berbahasa Indonesia. Sumber dan lisensinya dicatat. PR berisi screenshot sebelum dan sesudah.

### K-07a · Panduan gaya aset

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** —

- [ ] Ada `godot/assets/README.md` berisi gaya lukisan, arah cahaya, warna garis (cokelat, bukan hitam), aturan bayangan kontak, dan ukuran file maksimal.
- [ ] Panduan menyertakan satu contoh aset yang sudah benar dan satu yang belum, dengan screenshot.

### K-07b · Tumpukan mi di rak Rebus

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-07a

Tumpukan mi Keriting dan Kecil di rak bergaya kartun dengan garis tebal, dan tampak melayang.

- [ ] Kedua tumpukan mengikuti panduan K-07a.
- [ ] Tumpukan duduk di permukaan rak, dengan bayangan kontak.
- [ ] Keriting dan kecil tetap mudah dibedakan dari jauh.

### K-07c · Satu jenis mi terlihat sama di semua stasiun

- **Ukuran:** M · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-07a

Sekarang mi yang sama terlihat berbeda di rak, di saringan, dan di mangkuk.

- [ ] Mi keriting terlihat sebagai mi yang sama di rak, saringan, mangkuk loyang, talenan Isian, dan Sajikan. Begitu juga mi kecil.
- [ ] Screenshot kelima tempat itu dijajarkan di PR untuk tiap jenis mi.

### K-07d · Uap rebus

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-07a

Uap sekarang digambar sebagai garis vektor putih.

- [ ] Uap terlihat lembut dan menyatu dengan lukisan latar, misalnya dengan tekstur atau gradasi transparan.
- [ ] Uap tetap makin tebal saat mi makin matang, seperti sekarang.

### K-07e · Chip nomor saringan kosong

- **Ukuran:** XS · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-00a

Chip nomor saringan kosong ("4") mengambang di tengah air, jauh dari saringannya.

- [ ] Nomor saringan kosong menempel ke saringannya, atau dihapus kalau tidak dibutuhkan.

### K-07f · Botol bumbu dan wadah isian

- **Ukuran:** M · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-07a

Di Isian & Bumbu, botol bumbu dan wadah isian lebih mirip ilustrasi vektor daripada lukisan latar.

- [ ] Botol dan wadah mengikuti panduan K-07a.
- [ ] Label botol (cuka, tomat, sambal, kecap) tetap terbaca di HP.

### K-07g · Bayangan kontak di semua stasiun

- **Ukuran:** S · **Status:** Belum diambil · **Diambil oleh:** — · **Bergantung pada:** K-07a

- [ ] Setiap benda yang berdiri di permukaan punya bayangan kontak yang searah dengan cahaya latar, di keempat stasiun.
- [ ] Daftar benda yang dicek ditulis di PR.
