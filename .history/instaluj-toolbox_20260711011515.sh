#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Automatyczny instalator najnowszej wersji JetBrains Toolbox dla Linuxa.
# ==============================================================================

set -euo pipefail

# Kolory
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         INSTALATOR JETBRAINS TOOLBOX (najnowsza wersja)               ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# Ścieżki
TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
DOWNLOAD_DIR="$HOME/Pobrane"
mkdir -p "$TARGET_DIR" "$DOWNLOAD_DIR"

# KROK 1: Wymagane narzędzia
echo -e "${YELLOW}[1/4] Sprawdzanie wymaganych pakietów...${NC}"
for cmd in wget tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        echo -e "${RED}Brak '$cmd'. Instaluję...${NC}"
        sudo apt update && sudo apt install -y wget tar
    fi
done
echo -e "${GREEN}[OK] Narzędzia gotowe.${NC}"

# KROK 2: Pobieranie najnowszej wersji
ARCHIVE_PATH="$DOWNLOAD_DIR/jetbrains-toolbox-latest.tar.gz"

echo -e "\n${YELLOW}[2/4] Pobieranie najnowszej wersji JetBrains Toolbox...${NC}"

DOWNLOAD_URL="https://data.services.jetbrains.com/products/download?platform=linux&code=TBA"

if wget -q --show-progress --user-agent="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36" \
    "$DOWNLOAD_URL" -O "$ARCHIVE_PATH"; then
    echo -e "${GREEN}[SUKCES] Pobrano najnowszą wersję.${NC}"
else
    echo -e "${RED}BŁĄD: Nie udało się pobrać pliku.${NC}"
    exit 1
fi

# KROK 3: Rozpakowanie i instalacja
echo -e "\n${YELLOW}[3/4] Rozpakowywanie i instalacja...${NC}"
TEMP_DIR="/tmp/jetbrains-toolbox-unpack"
mkdir -p "$TEMP_DIR"

if ! tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR" --strip-components=1; then
    echo -e "${RED}BŁĄD: Rozpakowanie nie powiodło się.${NC}"
    rm -rf "$TEMP_DIR" "$ARCHIVE_PATH"
    exit 1
fi

# Znajdź binarkę (zazwyczaj jest tylko jeden plik wykonywalny)
URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -executable -name "jetbrains-toolbox" | head -n 1)

if [ -z "$URUCHOMIALNY_PLIK" ] || [ ! -f "$URUCHOMIALNY_PLIK" ]; then
    echo -e "${RED}BŁĄD: Nie znaleziono pliku wykonywalnego.${NC}"
    rm -rf "$TEMP_DIR"
    exit 1
fi

# Porównanie z istniejącą wersją
if [ -f "$TARGET_DIR/jetbrains-toolbox" ]; then
    if cmp -s "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"; then
        echo -e "${GREEN}Masz już najnowszą wersję. Nic nie zmieniam.${NC}"
        rm -rf "$TEMP_DIR" "$ARCHIVE_PATH"
        exit 0
    fi
fi

# Instalacja
rm -rf "$TARGET_DIR"/*
cp "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"
chmod +x "$TARGET_DIR/jetbrains-toolbox"

rm -rf "$TEMP_DIR"
echo -e "${GREEN}[SUKCES] Toolbox został zainstalowany.${NC}"

# KROK 4: Skrót .desktop + ikona
echo -e "\n${YELLOW}[4/4] Tworzenie skrótu w menu...${NC}"
APPS_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$APPS_DIR" "$ICON_DIR"

# Ikona (lepsze źródło)
wget -q -O "$ICON_DIR/jetbrains-toolbox.svg" \
    "https://resources.jetbrains.com/storage/products/toolbox/icon.svg" || true

cat <<EOF > "$APPS_DIR/jetbrains-toolbox.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=JetBrains Toolbox
Comment=Zarządzanie narzędziami JetBrains
Exec=$TARGET_DIR/jetbrains-toolbox --minimize
Icon=jetbrains-toolbox
Terminal=false
StartupNotify=false
Categories=Development;IDE;Utility;
X-GNOME-Autostart-enabled=true
EOF

update-desktop-database "$APPS_DIR" 2>/dev/null || true

# Zakończenie
echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}SUKCES! JetBrains Toolbox został zainstalowany.${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e " 📁  Plik wykonywalny: ${GREEN}$TARGET_DIR/jetbrains-toolbox${NC}"
echo -e " 📦  Archiwum: ${GREEN}$ARCHIVE_PATH${NC}"
echo -e "\nUruchom Toolbox z menu lub komendą:"
echo -e "   ${GREEN}$TARGET_DIR/jetbrains-toolbox${NC}"
