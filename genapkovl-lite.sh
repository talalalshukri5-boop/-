#!/bin/sh -e
HOSTNAME="$1"
[ -n "$HOSTNAME" ] || { echo "usage: $0 hostname"; exit 1; }
cleanup() { rm -rf "$tmp"; }
rc_add() { mkdir -p "$tmp/etc/runlevels/$2"; ln -sf "/etc/init.d/$1" "$tmp/etc/runlevels/$2/$1"; }
tmp="$(mktemp -d)"; trap cleanup EXIT
mkdir -p "$tmp/etc/apk" "$tmp/etc/init.d"
echo "$HOSTNAME" > "$tmp/etc/hostname"
{ echo alpine-base; for p in $LITE_PKGS; do echo "$p"; done; } > "$tmp/etc/apk/world"
cp -a "$LITE_OVERLAY"/. "$tmp"/
chmod 755 "$tmp"/usr/local/bin/* "$tmp"/etc/local.d/* 2>/dev/null || true

cat > "$tmp/etc/init.d/liveuser" <<'INIT'
#!/sbin/openrc-run
description="Create live desktop user (autologin)"
depend() { before lightdm; need localmount; }
start() {
	id user >/dev/null 2>&1 && return 0
	adduser -D -s /bin/sh user
	echo "user:alpine" | chpasswd
	for g in wheel video audio input plugdev netdev; do addgroup user $g 2>/dev/null; done
	return 0
}
INIT
chmod 755 "$tmp/etc/init.d/liveuser"

for s in devfs dmesg udev udev-trigger modloop; do rc_add $s sysinit; done
for s in hwclock modules sysctl hostname bootmisc syslog cgroups; do rc_add $s boot; done
for s in udev-postmount dbus elogind alsa acpid tlp bluetooth networkmanager liveuser lightdm local; do rc_add $s default; done
for s in mount-ro killprocs savecache; do rc_add $s shutdown; done

chown -R root:root "$tmp" 2>/dev/null || true
tar -c -C "$tmp" etc usr 2>/dev/null | gzip -9n > "$HOSTNAME.apkovl.tar.gz"
