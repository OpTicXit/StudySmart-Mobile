#!/usr/bin/env bash
# Regenera las capturas de store/capturas con datos de ejemplo.
# Requiere Flutter, Python 3 y Node con Playwright (npm i -g playwright && npx playwright install chromium).
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn -t tools/main_capturas.dart -o build/capturas
python3 -m http.server 8765 -d build/capturas >/dev/null 2>&1 &
SERVIDOR=$!
trap 'kill $SERVIDOR' EXIT
sleep 1
node tools/capturar.js http://localhost:8765 store/capturas \
  "01-mi-asignatura|tab=0|2.5" "02-mis-materias|tab=1|2.5" "03-recomendaciones|tab=2|2.5" \
  "04-ajustes|tab=3|2.5" "05-modo-oscuro|tab=0&tema=oscuro|2.5" "06-bienvenida|onboarding=1|2.5"
