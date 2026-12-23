# Archangel kernel — lavender

Kernel Redmi Note 7 (lavender, SDM660, 4.19) untuk Android 13,
basis SouthWest-NG 0.25.1 + BakaSU, dikemas AnyKernel3.
Build dijalankan manual lewat GitHub Actions (`workflow_dispatch`).

## Varian

| Varian | Workflow | Artifact |
| --- | --- | --- |
| Stabil | `build-a13-bakasu.yml` | `Archangel-lavender-a13-bakasu.zip` |
| Performance v1 | `build-a13-bakasu-performance.yml` | `Archangel-lavender-a13-bakasu-performance-v1.zip` |

Varian stabil tidak diubah oleh varian performance. Keduanya memakai
source, patch BakaSU, toolchain, dan AnyKernel3 yang sama persis;
performance v1 hanya menambah satu config fragment
(`configs/archangel-performance.config`) dan nama versi berbeda
(`-Archangel-A13-Perf1`).

## Performance v1

Target: respons UI dan multitasking harian di RAM 4 GB
(ArrowOS 13 EXT vanilla + NikGapps Core). Sengaja kecil dan terukur —
tanpa overclock, tanpa boost CPU/GPU tambahan, tanpa mengubah batas
thermal, dan `HZ` tetap 100. Tuning powerhint/post-boot ROM itu sudah
agresif; yang kurang hanya dua hal ini:

1. **`CONFIG_ZRAM_DEDUP=y`** — ArrowOS sudah menulis `1` ke
   `/sys/block/zram0/use_dedup` sebelum `swapon_all`, tapi node itu
   hanya ada kalau dedup dikompilasi ke kernel. Tanpa config ini
   tulisan init gagal diam-diam dan deduplikasi ZRAM tidak pernah
   jalan. Ukuran ZRAM (50% RAM) dan kompresor lz4 diatur ROM,
   jadi tidak diubah.
2. **TCP BBR + FQ** — `CONFIG_TCP_CONG_BBR=y` sebagai default
   congestion control (CUBIC tetap ada sebagai fallback), plus
   `CONFIG_NET_SCH_FQ=y` dijadikan default qdisc
   (`CONFIG_DEFAULT_FQ=y`) supaya pacing BBR benar-benar diterapkan,
   bukan hanya tersedia.

Workflow memverifikasi semua simbol itu benar-benar masuk `.config`
final sebelum compile, dan `.config` final ikut di-upload sebagai
artifact supaya bisa diaudit.

## Verifikasi di perangkat

Setelah flash dan boot selesai:

```sh
uname -r
# ...-Archangel-A13-Perf1

cat /sys/block/zram0/use_dedup
# 1

cat /sys/block/zram0/comp_algorithm
# ... [lz4] ...

cat /proc/sys/net/ipv4/tcp_congestion_control
# bbr

cat /proc/sys/net/core/default_qdisc
# fq

zcat /proc/config.gz | grep -E 'ZRAM_DEDUP|TCP_CONG_BBR|DEFAULT_TCP_CONG|NET_SCH_FQ|DEFAULT_NET_SCH'
```

Catatan: Android/netd bisa saja menimpa qdisc pada interface tertentu
(mis. Wi-Fi). Kalau `default_qdisc` menunjukkan `fq` tapi qdisc aktif
di `wlan0` berbeda, itu keputusan framework, bukan kegagalan kernel.

## Evaluasi A/B

Bandingkan dengan kernel stabil pada pemakaian yang sama, bukan
benchmark sesaat:

- Seberapa sering aplikasi reload saat pindah-pindah aplikasi harian
  (chat, browser, sosmed, kamera).
- `cat /sys/block/zram0/mm_stat` setelah beberapa jam: kolom
  dup/meta menunjukkan berapa RAM yang dihemat dedup vs metadata-nya.
- Suhu dan baterai pada pola pakai yang sama. Dedup menukar CPU
  dengan RAM; kalau HP terasa lebih panas tanpa reload berkurang,
  varian ini tidak layak dipertahankan.
- Scrolling/jank: seharusnya tidak berubah banyak, karena tidak ada
  perubahan scheduler/frekuensi. Kalau berubah drastis, itu sinyal
  ada variabel lain (thermal, dexopt latar, update Play Services).

Rollback: flash ulang zip varian stabil, atau restore backup boot
image dari recovery. Selalu backup `boot` sebelum flash kernel baru.
