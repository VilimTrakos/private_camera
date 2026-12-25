#!/bin/bash
# Skine s kamere /tmp/localcam.log i /mnt/debug/wifi.conf u ftp/ i kaze je li
# WEB_PASSWORD unutar prvih 4095 bajtova (toliko ga stranica cita).
# FTP lozinka (root) je u .ftp_lozinka, jedna linija; ta datoteka nije u gitu.
set -euo pipefail
cd "$(dirname "$0")"
CAM=${1:-192.168.1.46}
[ -s .ftp_lozinka ] || { echo "Upisi FTP lozinku u $(pwd)/.ftp_lozinka"; exit 1; }
chmod 600 .ftp_lozinka
mkdir -p ftp && chmod 700 ftp
# lozinka ide curlu kroz netrc, ne u naredbu (ne vidi se u ps)
NETRC="machine $CAM login root password $(head -n1 .ftp_lozinka | tr -d '\r')"
get() { curl -sS -m 20 --netrc-file <(echo "$NETRC") -o "ftp/$2" "ftp://$CAM$1"; }

get /tmp/localcam.log localcam.log && echo "ftp/localcam.log: $(wc -l < ftp/localcam.log) linija"
get /mnt/debug/wifi.conf wifi.conf
f=ftp/wifi.conf
echo "ftp/wifi.conf: $(wc -c < $f) bajtova (stranica cita prvih 4095)"
# samo kljucevi i polozaj, bez vrijednosti
grep -nab '^[A-Z_]*=' $f | sed 's/=.*/=/' | awk -F: '{printf "  linija %s, bajt %s: %s\n", $1, $2, $3}'
off=$(grep -ab -m1 '^WEB_PASSWORD=' $f | cut -d: -f1 || true)
if [ -z "$off" ]; then echo "WEB_PASSWORD NEMA u wifi.conf"
elif ! grep -q '^WEB_PASSWORD=..*' $f; then echo "WEB_PASSWORD postoji, ali je prazan"
elif ! head -c 4095 $f | grep -q '^WEB_PASSWORD=.*[^[:space:]]'; then echo "WEB_PASSWORD je na bajtu $off: izvan (ili odrezan na rubu) onoga sto stranica procita"
else echo "WEB_PASSWORD je na bajtu $off i nije prazan"; fi
echo "--- log, redovi o lozinki i pokretanju ---"
grep -n -i 'password\|wifi.conf\|start' ftp/localcam.log | tail -n 30 || true
