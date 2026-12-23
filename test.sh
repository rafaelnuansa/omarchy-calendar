#!/bin/bash
# Uji art.sh: sumber, jenis, dan ukuran sampul. Tanpa jaringan (curl tiruan).
set -e
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir "$t/bin"
printf '#!/bin/bash\necho "$@" >>"%s/curl"; cat "%s/preview.png"\n' "$t" "$here" >"$t/bin/curl"
chmod +x "$t/bin/curl"
art() { PATH=$t/bin:$PATH timeout 5 bash "$here/art.sh" "$1" >"$t/out"; }
tolak() { local rc=0; art "$1" || rc=$?; [[ $rc == 1 && ! -s $t/out ]] || { echo "tidak ditolak: $1 ($rc)" >&2; exit 1; }; }

cp "$here/preview.png" "$t/sampul 100%.png"
art "file://$t/sampul%20100%25.png"
[[ $(<"$t/out") == "data:image/png;base64,$(base64 -w0 "$here/preview.png")" ]]

{ cat "$here/preview.png"; head -c 6000000 /dev/zero; } | head -c 6000000 >"$t/pas.png"
art "file://$t/pas.png"
{ cat "$t/pas.png"; echo -n x; } >"$t/lebih1.png"
mkfifo "$t/fifo"; echo teks >"$t/teks.png"
{ cat "$here/preview.png"; head -c 6000000 /dev/zero; } >"$t/besar.png"
for u in "file://$t/fifo" file:///dev/zero "file://$t/teks.png" "file://$t/besar.png" "file://$t/lebih1.png" "file://$t/tidak-ada" \
  http://i.scdn.co/a https://127.0.0.1/a https://i.scdn.co.evil.test/a https://i.scdn.co@evil.test/a ftp://i.scdn.co/a ""; do
  tolak "$u"
done
[[ ! -e $t/curl ]] # tidak satu pun yang ditolak sampai ke jaringan

art https://i.scdn.co/image/abc
grep -q -- '--max-time 10 --max-filesize 6000000' "$t/curl"
echo ok
