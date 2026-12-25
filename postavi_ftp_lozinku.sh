#!/bin/bash
# Nova FTP lozinka za kameru: pita lozinku (ne vidi se dok se tipka), upise
# njezin MD5-crypt hash kao FTP_PASSWORD_HASH u wifi.conf na kartici i samu
# lozinku u .ftp_lozinka (za kamera_ftp.sh). Kamera ga procita pri paljenju.
#   ./postavi_ftp_lozinku.sh [PUT_DO_wifi.conf]   (zadano /mnt/d/debug/wifi.conf)
# Kartica u WSL-u: sudo mkdir -p /mnt/d && sudo mount -t drvfs D: /mnt/d
set -euo pipefail
cd "$(dirname "$0")"
CONF=${1:-/mnt/d/debug/wifi.conf}
[ -f "$CONF" ] || { echo "Nema $CONF (je li kartica montirana? vidi vrh skripte)"; exit 1; }

read -rsp "Nova FTP lozinka: " P1; echo
read -rsp "Ponovi: " P2; echo
[ "$P1" = "$P2" ] || { echo "Lozinke se razlikuju"; exit 1; }
[ -n "$P1" ] || { echo "Prazna lozinka"; exit 1; }
case "$P1" in *[[:space:]:]*) echo "Bez razmaka i dvotocke"; exit 1;; esac

# -1 = MD5-crypt, jedini koji kamerin uClibc zna (config.sh prihvaca samo $1$)
HASH=$(printf '%s' "$P1" | openssl passwd -1 -stdin)
# zamijeni postojecu liniju ili dodaj novu; CRLF ostaje kakav je bio
tmp=$(mktemp)
HASH=$HASH awk '
	/^FTP_PASSWORD_HASH=/ { cr = /\r$/ ? "\r" : ""; print "FTP_PASSWORD_HASH=" ENVIRON["HASH"] cr; done = 1; next }
	{ if (/\r$/) crlf = 1; print }
	END { if (!done) printf "FTP_PASSWORD_HASH=%s%s\n", ENVIRON["HASH"], crlf ? "\r" : "" }
' "$CONF" > "$tmp"
grep -qF "FTP_PASSWORD_HASH=$HASH" "$tmp"
cat "$tmp" > "$CONF" && rm -f "$tmp"

printf '%s\n' "$P1" > .ftp_lozinka && chmod 600 .ftp_lozinka
echo "Upisano u $CONF i .ftp_lozinka. Vrati karticu u kameru i upali je: tek tada vrijedi."
