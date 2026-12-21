#!/usr/bin/env bash
set -euo pipefail

DEST_REPO="Alogerf/tenkaichi-downloads"
PC_REPO="Alogerf/tenkaichi-launcher"
MOBILE_REPO="Alogerf/tenkaichi-launcher-mobile"
TAG="latest"

WORK_DIR="$(pwd)/.dl_work"
MODS_DIR="$WORK_DIR/mods"
rm -rf "$WORK_DIR"
mkdir -p "$MODS_DIR"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "[1/5] Baixando PC Launcher (latest)..."
PC_TAG=$(gh release view -R "$PC_REPO" --json tagName --jq '.tagName')
PC_VER="${PC_TAG#v}"
gh release download "$PC_TAG" -R "$PC_REPO" -D "$WORK_DIR" \
  -p "Tenkaichi-Setup-${PC_VER}.exe" \
  -p "Tenkaichi-${PC_VER}.AppImage" \
  -p "modpack-manifest.json" \
  --clobber

mv "$WORK_DIR/Tenkaichi-Setup-${PC_VER}.exe" "$WORK_DIR/Tenkaichi-PC-Setup.exe"
mv "$WORK_DIR/Tenkaichi-${PC_VER}.AppImage" "$WORK_DIR/Tenkaichi-PC.AppImage"

echo "[2/5] Baixando mods do manifest ($PC_TAG)..."
mapfile -t MOD_FILES < <(python3 -c "import json,sys; print('\n'.join(m['fileName'] for m in json.load(open(sys.argv[1]))['mods']))" "$WORK_DIR/modpack-manifest.json")
for f in "${MOD_FILES[@]}"; do
  echo "  - $f"
  gh release download "$PC_TAG" -R "$PC_REPO" -D "$MODS_DIR" -p "$f" --clobber
done

echo "[3/5] Gerando Tenkaichi-Mods-1.20.1.zip..."
(cd "$MODS_DIR" && zip -q -1 "$WORK_DIR/Tenkaichi-Mods-1.20.1.zip" *.jar)

echo "[4/5] Baixando Mobile Launcher (latest)..."
MOB_TAG=$(gh release view -R "$MOBILE_REPO" --json tagName --jq '.tagName')
gh release download "$MOB_TAG" -R "$MOBILE_REPO" -D "$WORK_DIR" -p "Tenkaichi-1.20.1-Release.apk" --clobber
mv "$WORK_DIR/Tenkaichi-1.20.1-Release.apk" "$WORK_DIR/Tenkaichi-Mobile.apk"

NOTES="Atualizado automaticamente — PC: \`${PC_TAG}\` | Mobile: \`${MOB_TAG}\` | Forge \`1.20.1\`

- **PC (Windows):** \`Tenkaichi-PC-Setup.exe\`
- **PC (Linux):** \`Tenkaichi-PC.AppImage\`
- **Mods (Forge 1.20.1):** \`Tenkaichi-Mods-1.20.1.zip\` (${#MOD_FILES[@]} mods)
- **Mobile (Android):** \`Tenkaichi-Mobile.apk\`"

echo "[5/5] Publicando na release '$TAG' de $DEST_REPO..."
if gh release view "$TAG" -R "$DEST_REPO" >/dev/null 2>&1; then
  gh release edit "$TAG" -R "$DEST_REPO" --title "Tenkaichi Downloads (Latest)" --notes "$NOTES"
  gh release upload "$TAG" -R "$DEST_REPO" --clobber \
    "$WORK_DIR/Tenkaichi-PC-Setup.exe" \
    "$WORK_DIR/Tenkaichi-PC.AppImage" \
    "$WORK_DIR/Tenkaichi-Mods-1.20.1.zip" \
    "$WORK_DIR/Tenkaichi-Mobile.apk"
else
  gh release create "$TAG" -R "$DEST_REPO" \
    --title "Tenkaichi Downloads (Latest)" \
    --notes "$NOTES" \
    --latest \
    "$WORK_DIR/Tenkaichi-PC-Setup.exe" \
    "$WORK_DIR/Tenkaichi-PC.AppImage" \
    "$WORK_DIR/Tenkaichi-Mods-1.20.1.zip" \
    "$WORK_DIR/Tenkaichi-Mobile.apk"
fi

echo "OK! PC=${PC_TAG} Mobile=${MOB_TAG} Mods=${#MOD_FILES[@]}"
