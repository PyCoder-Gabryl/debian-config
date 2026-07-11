#!/bin/bash
# =============================================
# Poprawny instalator JetBrains Toolbox
# =============================================

clear

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         JETBRAINS TOOLBOX - INSTALATOR                               ${NC}"
echo -e "${BLUE}======================================================================${NC}"

TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
mkdir -p "$TARGET_DIR" "$HOME/Pobrane"

echo -e "${YELLOW}Pobieranie najnowszej wersji...${NC}"
wget --quiet --show-progress --user-agent="Mozilla/5.0" \
  "https://data.services.jetbrains.com/products/download?platform=linux&code=TBA" \
  -O "$HOME/Pobrane/jetbrains-toolbox-latest.tar.gz"

echo -e "${YELLOW}Rozpakowywanie i instalacja...${NC}"
TEMP_DIR=$(mktemp -d)
tar -xzf "$HOME/Pobrane/jetbrains-toolbox-latest.tar.gz" -C "$TEMP_DIR" --strip-components=1

BIN=$(find "$TEMP_DIR" -name "jetbrains-toolbox" -executable | head -n1)

if [ -z "$BIN" ]; then
    echo -e "${RED}BŁĄD: Nie znaleziono pliku wykonywalnego!${NC}"
    exit 1
fi

cp "$BIN" "$TARGET_DIR/jetbrains-toolbox"
chmod +x "$TARGET_DIR/jetbrains-toolbox"

# Skrót desktop
cat > "$HOME/.local/share/applications/jetbrains-toolbox.desktop" << EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=JetBrains Toolbox
Exec=$TARGET_DIR/jetbrains-toolbox --minimize
Icon=jetbrains-toolbox
Terminal=false
Categories=Development;IDE;
EOF

echo -e "${GREEN}✓ Instalacja zakończona pomyślnie!${NC}"
echo -e "Plik: ${GREEN}$TARGET_DIR/jetbrains-toolbox${NC}"

# Uruchomienie
read -p "Uruchomić JetBrains Toolbox teraz? (t/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Tt]$ ]]; then
    echo -e "${YELLOW}Uruchamianie...${NC}"
    nohup "$TARGET_DIR/jetbrains-toolbox" >/dev/null 2>&1 &
    echo -e "${GREEN}Toolbox uruchomiony.${NC}"
fi

echo -e "${BLUE}Koniec.${NC}"