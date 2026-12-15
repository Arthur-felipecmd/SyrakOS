#!/usr/bin/env bash
set -euo pipefail

pkill -9 wget 2>/dev/null || true
cd /mnt/lfs/sources

MIRROR="https://ftp.osuosl.org/pub/lfs/lfs-packages/12.4"

while read -r sum file; do
  [ -z "$sum" ] && continue
  if [ ! -f "$file" ] || [ "$(md5sum "$file" | awk '{print $1}')" != "$sum" ]; then
    echo "Baixando do mirror oficial: $file"
    curl -4 -fL --retry 3 --connect-timeout 15 "$MIRROR/$file" -o "$file"
  fi
done < md5sums

echo "Validando todos os MD5SUMS..."
md5sum -c md5sums > /tmp/md5check.log
TOTAL=$(wc -l < /tmp/md5check.log)
OK=$(grep -c ': OK$' /tmp/md5check.log)
echo "Validados: $OK / $TOTAL"
chown root:root /mnt/lfs/sources/*
echo "=== TODOS OS FONTES PRONTOS ==="
