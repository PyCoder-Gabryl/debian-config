#!/bin/bash

clear
set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         LOKALNY INSTALATOR JETBRAINS TOOLBOX (Z PLIKU POBRANE)       ${NC}"
echo -e "${BLUE}======================================================================${NC}"

TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
DOWNLOAD_DIR="$HOME/Pobrane"
mkdir -p "$TARGET_DIR"

echo -e "${YELLOW}[1/3] Szukanie pobranego archiwum w folderze Pobrane...${NC}"

# Szukamy prawdziwego pliku .tar.gz pobranego przez przeglądarkę
ARCHIVE_PATH=$(find "$DOWNLOAD_DIR" -maxdepth 1 -type f -name "jetbrains-toolbox-*.tar.gz" ! -name "*-latest*" | head -n 1 || true)

# Jeśli nie znalazł pliku z numerem wersji, szuka jakiegokolwiek pasującego
if [ -z "$ARCHIVE_PATH" ]; then
    ARCHIVE_PATH=$(find "$DOWNLOAD_DIR" -maxdepth 1 -type f -name "*jetbrains-toolbox*.tar.gz" | head -n 1 || true)
fi

if [ -z "$ARCHIVE_PATH" ] || [ ! -f "$ARCHIVE_PATH" ]; then
    echo -e "${RED}BŁĄD: Nie znaleziono pliku jetbrains-toolbox w folderze: $DOWNLOAD_DIR${NC}"
    echo "Upewnij się, że pobrałeś plik przez przeglądarkę internetową przed uruchomieniem skryptu."
    exit 1
fi

echo -e "${GREEN}[SUKCES] Znaleziono plik: $ARCHIVE_PATH (${GREEN}$(du -sh "$ARCHIVE_PATH" | awk '{print $1}')${NC})${NC}"

echo -e "\n${YELLOW}[2/3] Rozpakowywanie archiwum i instalacja...${NC}"
TEMP_DIR="/tmp/jetbrains-toolbox-unpack"
mkdir -p "$TEMP_DIR"

tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR"
rm -rf "$TARGET_DIR"/*

# Szukamy pliku wykonywalnego w rozpakowanej paczce
URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -executable | head -n 1)
if [ -z "$URUCHOMIALNY_PLIK" ]; then
    URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -name "*jetbrains-toolbox*" | head -n 1)
fi

if [ -n "$URUCHOMIALNY_PLIK" ] && [ -f "$URUCHOMIALNY_PLIK" ]; then
    cp "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
    echo -e "${GREEN}[SUKCES] Program został pomyślnie wdrożony.${NC}"
else
    echo -e "${RED}BŁĄD: Nie znaleziono pliku wykonywalnego po rozpakowaniu paczki.${NC}"
    rm -rf "$TEMP_DIR"
    exit 1
fi
rm -rf "$TEMP_DIR"

echo -e "\n${YELLOW}[3/3] Tworzenie ikony i wpisu w menu programów GNOME...${NC}"
APPS_DIR="$HOME/.local/share/applications"
mkdir -p "$APPS_DIR"

ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$ICON_DIR"
curl -sL "https://githubusercontent.com" -o "$ICON_DIR/jetbrains-toolbox.svg" || true

cat <<EOF > "$APPS_DIR/jetbrains-toolbox.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=JetBrains Toolbox
Comment=Zarządzaj swoimi projektami i środowiskami deweloperskimi JetBrains
Exec="$TARGET_DIR/jetbrains-toolbox" --minify
Icon=jetbrains-toolbox
Terminal=false
StartupNotify=false
Categories=Development;IDE;
X-GNOME-Autostart-enabled=true
EOF

update-desktop-database "$APPS_DIR" || true

echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}SUKCES! JetBrains Toolbox został zainstalowany z pliku lokalnego.${NC}"
echo -e "${BLUE}======================================================================${NC}"
