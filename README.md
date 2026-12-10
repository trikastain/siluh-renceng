# Siluh Renceng

Game RPG turn-based bertema wuxia dibuat dengan Godot 4.3. Lu Chen menempuh perjalanan dari prologu menuju Simpang Tiga, melewati Lembah Bulan, menghadapi pendaki, penjaga, dan Jiang Yue di puncak.

## Menjalankan

```bash
godot --path .
```

Atau buka folder ini di editor Godot 4.3 lalu jalankan skenario utama.

## Fitur

- Peta dunia dengan simpul cerita, kamp, pertempuran, dan gerbang akhir.
- Empat area: Simpang Tiga, Pegunungan Ungu, Kuil Batu, dan Lembah Bulan.
- Sistem pertarungan turn-based: serangan dasar, keahlian, item, dan lolos.
- **Qi Resonance**: sistem elemen (Api, Air, Tanah, Bambu, Baja, Fisik) yang mempengaruhi kerusakan berdasarkan kelemahan/kekuatan musuh.
- Penyimpanan otomatis/manual, status pahlawan, toko, dan pengaturan suara/layar penuh.
- Alur cerita bertema wuxia dengan banyak titik cerita dan musuh.
- Pilihan akhir: **MELEPAS PEGANGAN** (ending sejati) atau **TINGGAL SAYA**
  (ending alternatif).
- **New Game+**: setelah ending sejati, mulai ulang dengan warisan (XP, bonus HP/Qi/Gold, skill Starfall terbuka awal).
- Konten tambahan Lembah Bulan: Tebing Kerak, Taman Kerambit, Penjaga Lembah,
  Sumur Bulan, dan Kamp Bulan.
- Tiga musuh baru: Larva Batu, Hantu Angin, dan Penjaga Lembah, masing-masing
  dengan aset karakter sendiri.
- Empat keahlian baru: Tebas Kerak, Serang Garuda, Air Sumur, dan Mantra Kerang.
- Tiga item baru: Ramuan Ahli, Bunga Bintang, dan Kerang Qi.
- Dua adegan cerita baru dengan Sela, penjaga lembah, serta musik area baru.

## Kontrol

- Gunakan mouse untuk memilih tombol.
- Di pertempuran, pilih aksi (serangan/keahlian/item) sambil mengelola HP dan Qi.
- Tombol kembali/menu untuk berhenti sejenak; data tersimpan di `siluh_save.json`.

## Struktur

- `screens/` — layar peta, pertempuran, kamp, dialog, status, akhir, dan pilihan akhir.
- `scripts/` — data konten, unit, UI, dan logika permainan.
- `assets/` — gambar, suara, dan aset proyeksi.
- `autoload/` — audio dan state global permainan.

## Konten baru: Lembah Bulan

| Simpul | Jenis | Isi |
| --- | --- | --- |
| Tebing Kerak | Pertempuran | Larva Batu dan Hantu Angin. |
| Taman Kerambit | Cerita | Sela menjelaskan bunga yang tumbuh dari suara pintu yang ditutup. |
| Penjaga Lembah | Boss | Tangga pertahanan bertubuh batu dan kerang, 1100 HP. |
| Sumur Bulan | Cerita | Asal air kuil dan pilihan yang tidak akan selesai di lembah ini. |
| Kamp Bulan | Kamp | Checkpoint terakhir sebelum Jiang Yue. |

Keahlian baru terbuka pada level 5 (Tebas Kerak), 6 (Air Sumur), 7 (Serang Garuda),
dan 3 (Mantra Kerang). Semua item baru terjual di toko kamp.

## Meng-generate ulang aset

Semua gambar dan suara asli diproduksi oleh skrip Python di `tools/`:

```bash
python3 tools/gen_art.py
python3 tools/gen_characters.py
python3 tools/gen_audio.py
```

Untuk mengembalikan aset baru saja, import modulnya dan panggil fungsi yang sesuai
(`valley_bg()`, `larva()`, `hantu()`, `penjaga()`, `make_track("area4", ...)`).

## Tes

```bash
godot --headless --path . --script res://tools/test_content.gd
godot --headless --path . res://tools/test_map.tscn
```

Tes pertama memvalidasi data, aset, dan keterkaitan konten. Tes kedua membangun peta
dan mensimulasikan penutupan jalur sampai simpul akhir.

## Qi Resonance (Resonansi Qi)

Setiap keahlian dan musuh memiliki elemen: **Api, Air, Tanah, Bambu, Baja, Fisik**.
Saat menyerang, kerusakan dikalikan dengan faktor resonansi:

| Serangan \ Musuh | Api | Air | Tanah | Bambu | Baja | Fisik |
|------------------|-----|-----|-------|-------|------|-------|
| **Api**          | 80% | 150%| 70%   | 120%  | 100% | 100%  |
| **Air**          | 70% | 80% | 150%  | 100%  | 120% | 100%  |
| **Tanah**        | 120%| 70% | 80%   | 150%  | 100% | 100%  |
| **Bambu**        | 100%| 120%| 70%   | 80%   | 150% | 100%  |
| **Baja**         | 150%| 100%| 120%  | 70%   | 80%  | 100%  |
| **Fisik**        | 100%| 100%| 100%  | 100%  | 100% | 100%  |

Contoh: *Cakar Harimau* (Api) melancarkan 150% kerusakan ke musuh Air (Anjing Roh),
tapi hanya 70% ke musuh Tanah (Ibu Jamur). Tooltip keahlian menampilkan elemennya.

## New Game+

Setelah ending sejati (**MELEPAS PEGANGAN**), tombol **NEW GAME+** muncul.
Memulai New Game+ membawa warisan:

- **Carried XP**: 10% total XP dari playthrough sebelumnya → level awal lebih tinggi.
- **Inherited Ability**: Skill *Starfall* (Hujan Bintang) terbuka sejak level 1.
- **Realm Legacy**: +30 Max HP, +15 Max Qi, +500 Gold permanen.
- **Completion Count**: Skala musuh/boss meningkat setiap NG+ (via `flags.ng_plus_count`).

Data warisan disimpan di `flags` dan `legacy_data` saat save.
