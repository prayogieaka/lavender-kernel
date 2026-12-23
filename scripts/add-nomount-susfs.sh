#!/usr/bin/env bash
# SUSFS 2.x (non-GKI 4.19) + NoMount terbaru dari mirror pihak ketiga.
# Jalankan dari root kernel, SETELAH setup KernelSU.
# Pemakaian: bash add-nomount-susfs.sh arch/arm64/configs/<defconfig>
# Belum diuji terhadap repo kamu.
set -euo pipefail
DEFCONFIG="${1:?isi path defconfig}"
[ -f Makefile ] && [ -d fs ] || { echo "Bukan root kernel"; exit 1; }
[ -f "$DEFCONFIG" ] || { echo "Defconfig tidak ada: $DEFCONFIG"; exit 1; }
grep -rqs "config KSU_SUSFS" drivers/kernelsu/ || {
  echo "Pasang dulu KernelSU yang mendukung SUSFS 2.x (mis. BakaSU)."; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
git clone --depth=1 https://github.com/XiaoMoDian/Susfs_and_Nomount-patch "$WORK/m"

# Uji dulu tanpa mengubah file, baru terapkan
bash "$WORK/m/apply.sh" --root "$PWD" --check
bash "$WORK/m/apply.sh" --root "$PWD"

for opt in CONFIG_KSU CONFIG_KSU_SUSFS CONFIG_KEYS CONFIG_NOMOUNT; do
  grep -qx "$opt=y" "$DEFCONFIG" || printf '\n%s=y\n' "$opt" >> "$DEFCONFIG"
done
echo "Selesai. Cek out/.config setelah make defconfig."
