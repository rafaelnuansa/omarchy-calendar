#!/bin/bash
# Cetak sampul lagu sebagai data: URI. URL berasal dari pemutar, jadi hanya berkas
# lokal dan server sampul yang dikenal yang diterima, dengan batas ukuran.
set -o pipefail
max=6000000 # kelipatan 3, agar panjang base64-nya pas
case $1 in
  file:///*)
    path=${1#file://}; path=${path//\\/\\\\}
    printf -v path '%b' "${path//%/\\x}"
    [[ -f $path ]] || exit 1 # bukan FIFO atau perangkat
    source=(head -c $((max + 1)) -- "$path") ;;
  https://i.scdn.co/* | https://i.ytimg.com/* | https://lh3.googleusercontent.com/*)
    source=(curl -gfsS --proto =https --max-time 10 --max-filesize $max -- "$1") ;;
  *) exit 1 ;;
esac
data=$("${source[@]}" | base64 -w0) || exit 1
((${#data} <= max / 3 * 4)) || exit 1
mime=$(base64 -d <<<"$data" | file -b --mime-type -)
[[ $mime =~ ^image/(jpeg|png|webp)$ ]] || exit 1
printf 'data:%s;base64,%s' "$mime" "$data"
