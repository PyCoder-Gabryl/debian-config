#!/bin/bash
# ================================================
# instaluj-toolbox.sh - Pełna instalacja JetBrains Toolbox
# ================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         JETBRAINS TOOLBOX - INSTALATOR v3                           ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# Ścieżki
TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
DOWNLOAD_DIR="$HOME/Pobrane"
mkdir -p "$TARGET_DIR" "$DOWNLOAD_DIR"

ARCHIVE_PATH="$DOWNLOAD_DIR/jetbrains-toolbox-latest.tar.gz"

# 1. Pobieranie
echo -e "${YELLOW}[1/4] Pobieranie najnowszej wersji...${NC}"
wget -q --show-progress --user-agent="Mozilla/5.0 (X11; Linux x86_64)" \
    "https://data.services.jetbrains.com/products/download?platform=linux&code=TBA" \
    -O "$ARCHIVE_PATH"

# 2. Rozpakowanie
echo -e "${YELLOW}[2/4] Rozpakowywanie...${NC}"
TEMP_DIR=$(mktemp -d)
tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR" --strip-components=1

# Znalezienie binarki
BIN_FILE=$(find "$TEMP_DIR" -name "jetbrains-toolbox" -type f -executable | head -n 1)

if [ -z "$BIN_FILE" ]; then
    echo -e "${RED}BŁĄD: Nie znaleziono pliku jetbrains-toolbox!${NC}"
    exit 1
fi

# 3. Instalacja
echo -e "${YELLOW}[3/4] Instalowanie do katalogu...${NC}"
# shellcheck disable=SC2115
rm -rf "$TARGET_DIR"/*
mkdir -p "$TARGET_DIR"
cp "$BIN_FILE" "$TARGET_DIR/jetbrains-toolbox"
chmod +x "$TARGET_DIR/jetbrains-toolbox"

# Ikona
echo -e "${YELLOW}[4/4] Tworzenie ikony i skrótu...${NC}"
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$ICON_DIR"
wget -q -O "$ICON_DIR/jetbrains-toolbox.svg" "https://resources.jetbrains.com/storage/products/toolbox/icon.svg" || true

# Plik .desktop
mkdir -p "$HOME/.local/share/applications"
cat > "$HOME/.local/share/applications/jetbrains-toolbox.desktop" << EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=JetBrains Toolbox
Comment=Zarządzanie narzędziami JetBrains
Exec=$TARGET_DIR/jetbrains-toolbox --minimize
Icon=jetbrains-toolbox
Terminal=false
Categories=Development;IDE;
StartupNotify=false
X-GNOME-Autostart-enabled=true
EOF

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

echo -e "${GREEN}✓ Instalacja zakończona pomyślnie!${NC}"
echo -e "Plik wykonywalny: ${GREEN}$TARGET_DIR/jetbrains-toolbox${NC}"

# Pytanie o uruchomienie
echo
read -p "Czy chcesz teraz uruchomić JetBrains Toolbox? (t/n): " -n 1 -r
echo

if [[ $REPLY =~ ^[Tt]$ ]]; then
    echo -e "${YELLOW}Uruchamianie JetBrains Toolbox...${NC}"
    nohup "$TARGET_DIR/jetbrains-toolbox" >/dev/null 2>&1 &
    echo -e "${GREEN}Toolbox został uruchomiony.${NC}"
else
    echo -e "${BLUE}Aby uruchomić później wpisz:${NC}"
    echo -e "${GREEN}$TARGET_DIR/jetbrains-toolbox${NC}"
fi

echo -e "\n${BLUE}======================================================================${NC}"