#!/usr/bin/env bash
# Fabrique les versions Linux, Windows et Android dans export/ (aussi : Web, Mac) (ou une seule : ./exporter.sh Android)
# La clé de signature Android est dans ~/.ruee-secrets : à garder, elle sert pour toutes les mises à jour.
set -e
cd "$(dirname "$(readlink -f "$0")")"
SDK=${ANDROID_SDK:-$HOME/.bubblewrap/android_sdk}; JDK=${JAVA_SDK:-$HOME/.bubblewrap/jdk21}; CLE=$HOME/.ruee-secrets
if [ ! -f "$CLE/ruee.keystore" ]; then
  mkdir -p "$CLE"; chmod 700 "$CLE"
  (umask 077; head -c 18 /dev/urandom | base64 | tr -d '/+=' > "$CLE/motdepasse")
  "$JDK/bin/keytool" -genkeypair -keystore "$CLE/ruee.keystore" -alias ruee -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass "$(cat "$CLE/motdepasse")" -keypass "$(cat "$CLE/motdepasse")" -dname "CN=Ruee Stellaire"
fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$CLE/ruee.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=ruee GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$CLE/motdepasse")"
# Réglages d'éditeur temporaires : ceux de ton éditeur Godot ne sont pas modifiés.
TMPC=$(mktemp -d); trap 'rm -rf "$TMPC"' EXIT; mkdir -p "$TMPC/godot"
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = "%s"\nexport/android/android_sdk_path = "%s"\n' "$JDK" "$SDK" > "$TMPC/godot/editor_settings-4.7.tres"
mkdir -p export; touch export/.gdignore
for p in ${@:-Linux Windows Android}; do
  case $p in Linux) f=Apocalips.x86_64;; Windows) f=Apocalips.exe;; Android) f=Apocalips.apk;; Web) f=web/index.html;; Mac) f=Apocalips-Mac.zip;; esac; mkdir -p "export/$(dirname "$f")"
  XDG_CONFIG_HOME=$TMPC godot --headless --export-release "$p" "export/$f" 2>&1 | grep -E 'ERROR|error|WARNING' || true
  ls -lh "export/$f"
done
