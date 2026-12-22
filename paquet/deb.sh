#!/usr/bin/env bash
# Paquet .deb (Ubuntu, Debian, Linux Mint) à partir de export/Apocalips.x86_64 : ./deb.sh
# Installer : sudo apt install ./apocalips_*_amd64.deb      Enlever : sudo apt remove apocalips
set -e
cd "$(dirname "$(readlink -f "$0")")"
V=$(grep -m1 '^version/name=' ../export_presets.cfg | cut -d'"' -f2)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; D=$T/data; mkdir -p "$T/control" "$D/usr/bin"
install -Dm755 ../export/Apocalips.x86_64 "$D/usr/lib/apocalips/apocalips"
ln -s ../lib/apocalips/apocalips "$D/usr/bin/apocalips"
install -Dm644 apocalips.desktop "$D/usr/share/applications/apocalips.desktop"
install -Dm644 ../jeu/images/icone.png "$D/usr/share/icons/hicolor/192x192/apps/apocalips.png"
cat > "$T/control/control" <<FIN
Package: apocalips
Version: $V-1
Architecture: amd64
Maintainer: APOCALIPS <apocalips@localhost>
Installed-Size: $(du -sk "$D" | cut -f1)
Depends: libc6, libgl1, libfontconfig1
Recommends: libx11-6, libxcursor1, libxinerama1, libxrandr2, libxi6, libxkbcommon0, libpulse0
Section: games
Priority: optional
Description: Jeu de plateforme 2D post-apocalyptique
 An 2087. Le dernier soldat traverse une ville en ruine, entre zombies
 et robots, pour retrouver son unité. Jeu hors ligne, en français.
FIN
(cd "$D" && find usr -type f -exec md5sum {} +) > "$T/control/md5sums"
tar -C "$T/control" --owner=0 --group=0 --numeric-owner -cJf "$T/control.tar.xz" ./control ./md5sums
tar -C "$D" --owner=0 --group=0 --numeric-owner -cf - ./usr | xz -T0 -6 > "$T/data.tar.xz"
echo 2.0 > "$T/debian-binary"; rm -f apocalips_*_amd64.deb
(cd "$T" && ar rcD paquet.deb debian-binary control.tar.xz data.tar.xz); cp "$T/paquet.deb" "apocalips_$V-1_amd64.deb"; ls -lh apocalips_*_amd64.deb
