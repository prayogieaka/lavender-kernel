#!/system/bin/sh
# Archangel RAM Brain Fase 1 v1.2
LOG=/data/local/tmp/archangel-rambrain.log
P=/sys/module/damon_reclaim/parameters
FAV="com.whatsapp com.music.bitchord uz.unnarsx.cherrygram com.facebook.aura com.termux com.android.camera"
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
echo "=== $(date '+%Y-%m-%d %H:%M:%S') rambrain fase2 mulai ===" >> $LOG
LAST=""; TICK=0
while true; do
  TICK=$((TICK+1))
  MA=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
  # catat pola + atur DAMON tiap 30 detik
  if [ $((TICK % 3)) -eq 0 ]; then
    APP=$(dumpsys activity activities 2>/dev/null | grep -m1 topResumedActivity | sed 's/.*u0 //;s#/.*##')
    if [ -n "$APP" ] && [ "$APP" != "$LAST" ]; then
      SF=$(grep SwapFree /proc/meminfo | awk '{print $2}')
      BD=$(cat /sys/block/zram0/bd_stat 2>/dev/null)
      echo "$(date '+%Y-%m-%d %H:%M:%S') app=$APP memavail_kb=$MA swapfree_kb=$SF bd_stat=\"$BD\"" >> $LOG
      LAST=$APP
      # prediksi aplikasi berikutnya dari riwayat transisi di log
      PRED=$(grep ' app=' $LOG | sed 's/.*app=//;s/ .*//' | awk -v cur="$APP" 'prev==cur{c[$0]++} {prev=$0} END{best="";n=0; for(k in c) if(c[k]>n){n=c[k];best=k} print best}')
      if [ -n "$PRED" ] && [ "$PRED" != "$APP" ]; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') prediksi setelah $APP -> $PRED" >> $LOG
        echo "$PRED" > /data/local/tmp/archangel-rambrain-prediksi.txt
      fi
    fi
    if [ -d "$P" ] && [ "$(cat $P/enabled 2>/dev/null)" = "Y" ]; then
      if [ "$MA" -lt 700000 ]; then Q=67108864
      elif [ "$MA" -lt 1000000 ]; then Q=33554432
      else Q=16777216; fi
      if [ "$(cat $P/quota_sz)" != "$Q" ]; then
        echo $Q > $P/quota_sz
        echo "$(date '+%Y-%m-%d %H:%M:%S') damon quota_sz=$Q memavail_kb=$MA" >> $LOG
      fi
    fi
    SZ=$(stat -c %s $LOG 2>/dev/null || echo 0)
    if [ "$SZ" -gt 524288 ]; then tail -n 2000 $LOG > $LOG.tmp && mv $LOG.tmp $LOG; fi
  fi
  # lindungi favorit tiap 10 detik, sistem mengatur ulang skor berkala
  PRED=$(cat /data/local/tmp/archangel-rambrain-prediksi.txt 2>/dev/null)
  for pkg in $FAV $PRED; do
    for pid in $(pidof $pkg 2>/dev/null); do
      CUR=$(cat /proc/$pid/oom_score_adj 2>/dev/null)
      if [ -n "$CUR" ] && [ "$CUR" -gt -100 ] && [ "$CUR" -le 1000 ]; then
        echo -100 > /proc/$pid/oom_score_adj 2>/dev/null
      fi
    done
  done
  sleep 10
done
