#!/bin/bash
# =============================================
# Poprawny instalator JetBrains Toolbox v4 (Debian Forky Fix)
# =============================================

clear

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
ARCHIVE_PATH="$HOME/Pobrane/jetbrains-toolbox-latest.tar.gz"

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         JETBRAINS TOOLBOX - INSTALATOR                               ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# 1. Sprawdzenie czy plik jest już pobrany
if [ -f "$ARCHIVE_PATH" ]; then
    echo -e "${YELLOW}Plik instalacyjny już istnieje.${NC}"
    read -p "Pobrać ponownie? (t/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Tt]$ ]]; then
        rm -f "$ARCHIVE_PATH"
    fi
fi

# Pobieranie jeśli nie ma lub użytkownik chce
if [ ! -f "$ARCHIVE_PATH" ]; then
    echo -e "${YELLOW}Pobieranie najnowszej wersji...${NC}"
    wget --show-progress --user-agent="Mozilla/5.0" \
      "https://data.services.jetbrains.com/products/download?platform=linux&code=TBA" \
      -O "$ARCHIVE_PATH"
fi

# 2. Sprawdzenie czy jest już zainstalowany
if [ -f "$TARGET_DIR/jetbrains-toolbox" ]; then
    echo -e "${YELLOW}Toolbox jest już zainstalowany.${NC}"
    read -p "Nadpisać instalację (reinstalacja)? (t/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Tt]$ ]]; then
        echo -e "${BLUE}Pomijam instalację.${NC}"
        SKIP_INSTALL=true
    fi
fi

# 3. Instalacja (jeśli nie pominięto)
if [ "${SKIP_INSTALL:-false}" != true ]; then
    echo -e "${YELLOW}Rozpakowywanie i instalacja...${NC}"
    TEMP_DIR=$(mktemp -d)
    tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR" --strip-components=1
    
    BIN=$(find "$TEMP_DIR" -name "jetbrains-toolbox" -executable | head -n1)
    
    if [ -z "$BIN" ]; then
        echo -e "${RED}BŁĄD: Nie znaleziono pliku wykonywalnego!${NC}"
        exit 1
    fi

    rm -rf "$TARGET_DIR"/*
    mkdir -p "$TARGET_DIR"
    cp "$BIN" "$TARGET_DIR/jetbrains-toolbox"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"

    # Skrót desktop z poprawką dla wydań Linuksa bez libfuse2
    mkdir -p "$HOME/.local/share/applications"
    cat > "$HOME/.local/share/applications/jetbrains-toolbox.desktop" << EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=JetBrains Toolbox
Exec=$TARGET_DIR/jetbrains-toolbox --appimage-extract-and-run --minimize
Icon=jetbrains-toolbox
Terminal=false
Categories=Development;IDE;
EOF

    echo -e "${GREEN}✓ Instalacja zakończona pomyślnie!${NC}"
fi

# 4. Zawsze pytaj o uruchomienie
echo
read -p "Uruchomić JetBrains Toolbox teraz? (t/n): " -n 1 -r
echo

if [[ $REPLY =~ ^[Tt]$ ]]; then
    echo -e "${YELLOW}Uruchamianie Toolbox...${NC}"
    # Tutaj również dodana flaga naprawcza
    nohup "$TARGET_DIR/jetbrains-toolbox" --appimage-extract-and-run > /dev/null 2>&1 &
    echo -e "${GREEN}✓ Toolbox uruchomiony w tle.${NC}"
else
    echo -e "${BLUE}Uruchom później komendą lub z menu aplikacji: $TARGET_DIR/jetbrains-toolbox --appimage-extract-and-run${NC}"
fi

echo -e "${BLUE}======================================================================${NC}"
