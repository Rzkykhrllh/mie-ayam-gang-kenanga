# Mie Ayam Gang Kenanga

Game memasak santai tentang satu shift di warung mie ayam. Catat pesanan, rebus mi di empat saringan, tambah topping, racik bumbu, dan sajikan sesuai tiket.

## Main lokal

Jalankan dari folder ini.

```sh
python3 -m http.server 8765
```

Buka [game di localhost](http://127.0.0.1:8765/) dalam posisi landscape. Bisa juga langsung buka `index.html` di browser.

## Struktur project

- `index.html` berisi tampilan awal. `styles.css` mengatur UI.
- `rules.js` berisi pesanan, timer, dan penilaian. `app.js` menangani tampilan, input, dan audio.
- `assets/` berisi ilustrasi PNG. `assets/atlas-map.json` memetakan sprite di setiap sheet.

Project ini bisa di-host sebagai situs statis dengan `index.html` sebagai halaman utama.
