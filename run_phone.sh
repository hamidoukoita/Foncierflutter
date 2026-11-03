#!/usr/bin/env bash
# Lance l'app Flutter sur un téléphone Android branché en USB (multi-appareils).
#
# Usage   : ./run_phone.sh [NUMERO_DE_SERIE] [--mirror] [options flutter...]
# Exemples: ./run_phone.sh                                  (un seul téléphone branché)
#           ./run_phone.sh 0826605000010453 --mirror        (+ ouvre scrcpy)
#           ./run_phone.sh 0826611000003235 --mirror --release
set -euo pipefail

PORT="${PORT:-8080}"

# --- adb : celui du SDK, sinon celui du PATH ---------------------------------
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
ADB="$SDK/platform-tools/adb"
if [ ! -x "$ADB" ]; then
  ADB="$(command -v adb || true)"
  [ -n "$ADB" ] || { echo "❌ adb introuvable : définis ANDROID_HOME."; exit 1; }
fi
# scrcpy lit la variable ADB : il utilisera le même serveur adb que Flutter
# (évite les "Device disconnected" causés par deux versions d'adb).
export ADB

cd "$(dirname "$0")"

# --- Arguments ---------------------------------------------------------------
SERIAL=""
if [ $# -gt 0 ] && [[ "$1" != -* ]]; then
  SERIAL="$1"
  shift
fi

MIRROR=0
FLUTTER_EXTRA=()
for arg in "$@"; do
  if [ "$arg" = "--mirror" ]; then MIRROR=1; else FLUTTER_EXTRA+=("$arg"); fi
done

# --- Détection / vérification de l'appareil ----------------------------------
"$ADB" start-server >/dev/null
mapfile -t DEVICES < <("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}')

if [ -z "$SERIAL" ]; then
  case ${#DEVICES[@]} in
    0) echo "❌ Aucun téléphone autorisé. Vérifie le câble et accepte la popup de débogage USB."
       "$ADB" devices -l; exit 1 ;;
    1) SERIAL="${DEVICES[0]}" ;;
    *) echo "❌ Plusieurs téléphones branchés, précise le numéro de série :"
       printf '   ./run_phone.sh %s\n' "${DEVICES[@]}"; exit 1 ;;
  esac
fi

if ! printf '%s\n' "${DEVICES[@]}" | grep -qx "$SERIAL"; then
  echo "❌ L'appareil $SERIAL n'est pas connecté ou pas autorisé :"
  "$ADB" devices -l
  exit 1
fi
echo "📱 Appareil cible : $SERIAL"

# --- Backend -----------------------------------------------------------------
if ! curl -s --max-time 3 -o /dev/null "http://localhost:$PORT/api/programmes-fonciers"; then
  echo "⚠  Le backend ne répond pas sur le port $PORT : lance Foncierback d'abord."
fi

# --- Tunnel USB (propre à chaque téléphone) ----------------------------------
"$ADB" -s "$SERIAL" reverse "tcp:$PORT" "tcp:$PORT"
echo "✓ Tunnel USB actif sur $SERIAL (127.0.0.1:$PORT → PC :$PORT)"

# --- Miroir scrcpy (optionnel) -----------------------------------------------
if [ "$MIRROR" -eq 1 ]; then
  if command -v scrcpy >/dev/null; then
    scrcpy -s "$SERIAL" --window-title "Foncier+ – $SERIAL" \
           --stay-awake --max-size 1024 >/dev/null 2>&1 &
    echo "✓ scrcpy lancé pour $SERIAL"
  else
    echo "⚠  scrcpy introuvable, miroir ignoré."
  fi
fi

# --- Lancement Flutter -------------------------------------------------------
flutter run -d "$SERIAL" \
  --dart-define=API_BASE_URL="http://127.0.0.1:$PORT/api" \
  ${FLUTTER_EXTRA[@]+"${FLUTTER_EXTRA[@]}"}