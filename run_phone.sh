#!/usr/bin/env bash
# Lance l'app Flutter sur le(s) téléphone(s) Android branché(s) en USB.
#
# Usage   : ./run_phone.sh [NUMERO_DE_SERIE] [--mirror] [options flutter...]
# Exemples: ./run_phone.sh                                (tous les téléphones branchés)
#           ./run_phone.sh 0826605000010453               (un seul, avec hot reload)
#           ./run_phone.sh 0826605000010453 --mirror      (+ écran du téléphone sur le PC via scrcpy)
#           ./run_phone.sh --mirror --release
#
# --mirror (ou --miroir) : ouvre une fenêtre scrcpy par téléphone ciblé (souris et clavier du PC utilisables).
# - 1 téléphone (ou numéro de série donné) : `flutter run` classique, hot reload actif.
# - Plusieurs téléphones : l'APK est compilé une seule fois puis installé et
#   lancé sur chacun (pas de hot reload, relance le script après modification).
set -euo pipefail

PORT="${PORT:-8080}"
PACKAGE="com.example.flutter_mobile_prospect_agent"
API_URL="http://127.0.0.1:$PORT/api"

# --- adb : celui du SDK, sinon celui du PATH ---------------------------------
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
ADB="$SDK/platform-tools/adb"
if [ ! -x "$ADB" ]; then
  ADB="$(command -v adb || true)"
  [ -n "$ADB" ] || { echo "❌ adb introuvable : définis ANDROID_HOME."; exit 1; }
fi
# scrcpy lit la variable ADB : il utilise le même serveur adb que Flutter
# (évite les « Device disconnected » causés par deux versions d'adb).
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
  case "$arg" in
    --mirror|--miroir|--mirroir) MIRROR=1 ;;
    *) FLUTTER_EXTRA+=("$arg") ;;
  esac
done

# --- Détection des appareils -------------------------------------------------
"$ADB" start-server >/dev/null
mapfile -t DEVICES < <("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}')

if [ ${#DEVICES[@]} -eq 0 ]; then
  echo "❌ Aucun téléphone autorisé. Vérifie le câble et accepte la popup de débogage USB."
  "$ADB" devices -l
  exit 1
fi

if [ -n "$SERIAL" ]; then
  if ! printf '%s\n' "${DEVICES[@]}" | grep -qx "$SERIAL"; then
    echo "❌ L'appareil $SERIAL n'est pas connecté ou pas autorisé :"
    "$ADB" devices -l
    exit 1
  fi
  TARGETS=("$SERIAL")
else
  TARGETS=("${DEVICES[@]}")
fi
echo "📱 Appareil(s) cible(s) : ${TARGETS[*]}"

# --- Backend -----------------------------------------------------------------
if ! curl -s --max-time 3 -o /dev/null "http://localhost:$PORT/api/programmes-fonciers"; then
  echo "⚠  Le backend ne répond pas sur le port $PORT : lance Foncierback d'abord."
fi

# --- Tunnel USB (propre à chaque téléphone) ----------------------------------
for s in "${TARGETS[@]}"; do
  "$ADB" -s "$s" reverse "tcp:$PORT" "tcp:$PORT"
  echo "✓ Tunnel USB actif sur $s (127.0.0.1:$PORT → PC :$PORT)"
done

# --- Miroir scrcpy (--mirror) ------------------------------------------------
if [ "$MIRROR" -eq 1 ]; then
  if command -v scrcpy >/dev/null; then
    for s in "${TARGETS[@]}"; do
      scrcpy -s "$s" --window-title "Foncier+ – $s" \
             --stay-awake --max-size 1024 >/dev/null 2>&1 &
      echo "✓ Miroir scrcpy ouvert pour $s"
    done
  else
    echo "⚠  scrcpy introuvable (sudo snap install scrcpy) : miroir ignoré."
  fi
fi

# --- Un seul téléphone : flutter run (hot reload) ----------------------------
if [ ${#TARGETS[@]} -eq 1 ]; then
  exec flutter run -d "${TARGETS[0]}" \
    --dart-define=API_BASE_URL="$API_URL" \
    ${FLUTTER_EXTRA[@]+"${FLUTTER_EXTRA[@]}"}
fi

# --- Plusieurs téléphones : build unique puis install + lancement ------------
MODE="debug"
for arg in ${FLUTTER_EXTRA[@]+"${FLUTTER_EXTRA[@]}"}; do
  case "$arg" in
    --release) MODE="release" ;;
    --profile) MODE="profile" ;;
  esac
done
MODE_FLAG=()
[ "$MODE" = "debug" ] && MODE_FLAG=(--debug)

flutter build apk ${MODE_FLAG[@]+"${MODE_FLAG[@]}"} \
  --dart-define=API_BASE_URL="$API_URL" \
  ${FLUTTER_EXTRA[@]+"${FLUTTER_EXTRA[@]}"}
APK="build/app/outputs/flutter-apk/app-$MODE.apk"

for s in "${TARGETS[@]}"; do
  echo "→ Installation sur $s…"
  "$ADB" -s "$s" install -r "$APK" >/dev/null
  "$ADB" -s "$s" shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  echo "✓ App lancée sur $s"
done
