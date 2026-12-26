#!/system/bin/sh
# Archangel RAM Brain Fase 0 - pencatat pola saja, tidak mengubah apa pun
LOG=/data/local/tmp/archangel-rambrain.log
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
echo "=== $(date '+%Y-%m-%d %H:%M:%S') rambrain fase0 mulai ===" >> $LOG
LAST=""
while true; do
  APP=$(dumpsys activity activities 2>/dev/null | grep -m1 topResumedActivity | sed 's/.*u0 //;s#/.*##')
  if [ -n "$APP" ] && [ "$APP" != "$LAST" ]; then
    MA=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
    SF=$(grep SwapFree /proc/meminfo | awk '{print $2}')
    BD=$(cat /sys/block/zram0/bd_stat 2>/dev/null)
    echo "$(date '+%Y-%m-%d %H:%M:%S') app=$APP memavail_kb=$MA swapfree_kb=$SF bd_stat=\"$BD\"" >> $LOG
    LAST=$APP
  fi
  # jaga log tetap kecil demi eMMC: potong bila > 512KB
  SZ=$(stat -c %s $LOG 2>/dev/null || echo 0)
  if [ "$SZ" -gt 524288 ]; then tail -n 2000 $LOG > $LOG.tmp && mv $LOG.tmp $LOG; fi
  sleep 30
done
