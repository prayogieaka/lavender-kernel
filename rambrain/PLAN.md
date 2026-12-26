# Archangel RAM Brain — Rencana AI Manajemen RAM untuk Lavender

Disusun 2026-12-26 malam, atas pilihan Prayogi: AI untuk manajemen RAM yang mengatur kernel.
Status: rencana. Eksekusi dimulai setelah masa pantau DAMON_RECLAIM 2–3 hari selesai
(ada data pembanding), kecuali Fase 0 yang hanya mencatat dan tidak mengubah apa pun.

## Prinsip

- Kernel Archangel tetap yang bekerja. RAM Brain adalah pengatur strategi kecil
  di userspace (modul BakaSU dulu, layanan ROM kemudian) yang belajar pola
  pemakaian Prayogi dan menyetel parameter kernel dalam rentang aman yang
  sudah diuji.
- Bukan LLM di kernel. Modelnya statistik sederhana: frekuensi, recency,
  urutan aplikasi, jam pemakaian. Ringan, bisa diaudit, bisa dicabut.
- Semua keputusan dicatat di log. Efek terburuk yang boleh terjadi hanya
  aplikasi reload, tidak boleh bootloop, tidak boleh mematikan LMKD,
  tidak boleh menaikkan batas panas, tidak boleh menambah beban eMMC.
- Reversible-first: modul yang bisa dihapus dari manager, rollback = hapus
  modul + reboot, HP kembali persis seperti DAMONEXP sekarang.

## Fondasi yang sudah ada (terverifikasi 2026-12-26)

- Kernel DAMONEXP: DAMON_RECLAIM aktif konservatif via modul
  archangel_damon_boot (min_age 300 s, quota 32 MiB, quota_ms 5,
  wmarks 10/35/70), MGLRU aktif, ZRAM 1,87 GB lz4 + writeback 512 MB,
  LMKD ambang sehat, iocost + mq-deadline via archangel_iocost_boot.
- Baseline angka: MemAvailable ~1,08–1,24 GiB, swap terpakai ~0,73–1,05 GiB,
  writeback ~511 MiB per 10 jam pada boot C24EXP 2026-12-26 (delta dicek
  2026-12-27 19:12 WIB), eMMC life_time 90–100% terpakai, pre_eol normal.

## Yang diatur RAM Brain

1. DAMON_RECLAIM: agresivitas (quota_sz, min_age) mengikuti konteks —
   santai saat chat/baca, lebih agresif sebelum aplikasi berat.
2. Swappiness / dorongan ke ZRAM: aplikasi yang diprediksi tidak kembali
   didorong lebih awal; aplikasi favorit ditahan.
3. Prioritas aplikasi (oom_score_adj halus dalam batas aman): yang
   diprediksi kembali dilindungi, yang tidak jadi korban pertama LMKD.
4. Writeback: jadwal dan laju dibatasi demi umur eMMC; tidak pernah
   menaikkan laju di atas baseline tanpa bukti manfaat.

## Fase

### Fase 0 — Pencatat pola (aman, boleh mulai kapan saja)
- Modul skrip mencatat: aplikasi foreground berganti, jam, MemAvailable,
  swap, PSI, bd_stat, baterai. Interval longgar, log kecil berputar.
- Tidak mengubah parameter apa pun. Tujuannya data pembanding dan bahan belajar.
- Selesai bila: 3 hari data terkumpul, beban baterai tidak terasa.

### Fase 1 — Penyetel konservatif
- Aturan sederhana dari data Fase 0: daftar aplikasi favorit Prayogi
  dilindungi; DAMON quota naik-turun dalam rentang 16–64 MiB mengikuti
  tekanan memori; swappiness dalam rentang 60–120.
- Setiap perubahan parameter dicatat dengan alasannya.
- Selesai bila: seminggu tanpa regresi (reload, panas, baterai, writeback).

### Fase 2 — Prediksi urutan aplikasi
- Model urutan: setelah aplikasi A biasanya B. Aplikasi yang diprediksi
  dibuka berikutnya dilindungi/disiapkan; yang jauh dari prediksi
  didorong ke ZRAM lebih awal.
- Belajar dari kesalahan: reload yang terjadi menaikkan perlindungan
  aplikasi itu berikutnya.
- Selesai bila: reload aplikasi favorit turun terukur dibanding baseline.

### Fase 3 — Layanan ROM permanen (bersama proyek Archangel ROM)
- Pindah dari modul ke layanan sistem di ROM source build, pengaturan
  di Settings, default mati, satu saklar untuk mematikan total.
- Hanya setelah Fase 1–2 terbukti dan ROM source build berjalan.

## Pengukuran keberhasilan

- Reload aplikasi favorit per hari (rasa Prayogi + log).
- PSI memory full total per hari, MemAvailable rata-rata.
- Writeback MiB/hari tidak naik di atas baseline.
- Baterai semalam dan panas pemakaian normal tidak memburuk.
- Tidak ada regresi kamera/QS/Dolby/root.

## Batas aman (tidak boleh dilanggar)

- Tidak mematikan LMKD, tidak mengubah ambang LMKD di Fase 0–1.
- Tidak menaikkan batas thermal, tidak overclock.
- Parameter hanya dalam rentang yang tertulis di fase masing-masing.
- Log dibatasi ukurannya, tidak menulis besar-besaran ke eMMC.
- Satu saklar mati total: hapus modul + reboot selalu cukup.

## Keputusan yang masih dibutuhkan Prayogi

- Daftar aplikasi favorit yang wajib dilindungi (usulan awal: WhatsApp,
  Muse, BitChord, MiuiCamera, galeri, Termux).
- Mulai Fase 0 sekarang atau tunggu masa pantau DAMON selesai.
