#!/bin/sh
# Background housekeeping, started by config.sh from /tmp/localcam (it keeps
# nothing open on the SD card, see config.sh). Usage: watch.sh BLOCK_INTERNET
PATH=$PATH:/bin:/sbin:/usr/bin:/usr/sbin
BLOCK_INTERNET=$1
EV=/mnt/debug/events.log
PEND=/tmp/localcam/events.pending
cd /

# A dated line in the card's events.log (same file as localcam's own lines).
# While the card cannot be written, lines wait in RAM and go on once it can.
ev() {
	echo "$(date '+%Y-%m-%d %H:%M:%S') [watch] $*" >> $PEND
	[ -d /mnt/debug ] && cat $PEND >> $EV 2>/dev/null && : > $PEND
}

ev "camera started, card: $(grep ' /mnt ' /proc/mounts | cut -d' ' -f1,3,4)"
tick=0

while true; do
	# Nothing should add a default route or DNS servers (scripts/udhcpc.sh
	# ignores them), but if something does, take them away again.
	if [ "$BLOCK_INTERNET" = 1 ]; then
		route del default 2>/dev/null
		[ -s /etc/jffs2/resolv.conf ] && : > /etc/jffs2/resolv.conf
	fi
	# At startup anyka_ipc remounts the card with "mount -t vfat", which
	# fails for exFAT cards and leaves it unmounted. Mount it again.
	if ! grep -q " /mnt " /proc/mounts; then
		[ "$card" = unmounted ] || ev "SD card not mounted"
		card=unmounted
		for dev in /dev/mmcblk0p1 /dev/mmcblk0; do
			if [ -e $dev ] && mount -rw $dev /mnt 2>/dev/null; then
				echo "[localcam] $(date +%T) SD card mounted again ($dev)" > /dev/console
				ev "SD card mounted again ($dev)"
				break
			fi
		done
	fi
	# Every 5 min: can the card be read, and has record/ lost hour folders?
	# (anyka_ipc deletes recordings itself and logs nothing about it.)
	if [ $((tick % 60)) = 0 ]; then
		if [ -r /mnt/debug/wifi.conf ]; then
			[ "$card" = ok ] || [ -z "$card" ] || ev "SD card readable again"
			n=$(ls /mnt/record 2>/dev/null | wc -l)
			[ -n "$hours" ] && [ "$n" -lt "$hours" ] &&
				ev "record/: $hours -> $n hour folders, $(df -k /mnt | awk 'NR==2 {print $4}') KB free"
			hours=$n
			card=ok
		elif [ "$card" = ok ] || [ -z "$card" ]; then
			ev "SD card cannot be read ($(grep ' /mnt ' /proc/mounts | cut -d' ' -f1,3,4))"
			card=unreadable
		fi
	fi
	tick=$((tick + 1))
	sleep 5
done
