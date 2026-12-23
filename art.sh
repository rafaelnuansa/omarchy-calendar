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
# Gambar kecil bisa berukuran piksel raksasa: dekode di sini dengan batas, lalu
# shell hanya menerima hasil yang sudah dikecilkan.
data=$(base64 -d <<<"$data" | magick -limit width 4KP -limit height 4KP -limit memory 300MiB -limit map 0 \
  -limit disk 0 -limit thread 1 -limit time 10 "${BASH_REMATCH[1]}:-[0]" -thumbnail '640x640>' png:- 2>/dev/null | base64 -w0) || exit 1
printf 'data:image/png;base64,%s' "$data"
