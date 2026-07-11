#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Inteligentny instalator najnowszej wersji JetBrains Toolbox dla Linuxa.
# MODYFIKACJA: Pełny i głośny podgląd pobierania na żywo za pomocą paska curl.
# ==============================================================================

clear

set -euo pipefail

# Kolory dla komunikatów
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         INTELIGENTNY INSTALATOR JETBRAINS TOOLBOX (LOGI NA ŻYWO)     ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# Ścieżki instalacji i pobierania
TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
DOWNLOAD_DIR="$HOME/Pobrane"
mkdir -p "$TARGET_DIR" "$DOWNLOAD_DIR"

# KROK 1: Sprawdzenie podstawowych narzędzi systemowych
echo -e "${YELLOW}[1/5] Sprawdzanie wymaganych pakietów systemowych...${NC}"
for cmd in curl tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        echo -e "${RED}BŁĄD: Brak zainstalowanego narzędzia '$cmd'.${NC}"
        echo "Zainstaluj je komendą: sudo apt install curl tar"
        exit 1
    fi
done
echo -e "${GREEN}[OK] Wszystkie niezbędne narzędzia są obecne w systemie.${NC}"

# KROK 2: Sprawdzenie najnowszej wersji JetBrains Toolbox przez niezawodne tekstowe API
echo -e "\n${YELLOW}[2/5] Sprawdzanie najnowszej wersji JetBrains Toolbox na serwerach...${NC}"
API_URL="https://jetbrains.com"

RAW_API=$(curl -s "$API_URL" || true)
VERSION=$(echo "$RAW_API" | grep -oP '"version":"\K[^"]+' | head -n 1 || true)
DOWNLOAD_URL=$(echo "$RAW_API" | grep -oP '"link":"\K[^"]+' | grep "linux" | head -n 1 || true)

# Jeśli API zawiodło, używamy danych awaryjnych, ale nie przerywamy pracy
if [ -z "$VERSION" ] || [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${YELLOW}[OSTRZEŻENIE] Serwer API JetBrains nie odpowiedział. Przełączam w tryb wymuszonej instalacji najnowszej wersji...${NC}"
    VERSION="latest"
    DOWNLOAD_URL="https://jetbrains.com"
fi

echo -e "${GREEN}[SUKCES] Najwyższa dostępna wersja na serwerze: $VERSION${NC}"

# KROK 3: Sprawdzenie, czy aktualna wersja jest już zainstalowana
if [ "$VERSION" != "latest" ] && [ -f "$TARGET_DIR/jetbrains-toolbox" ]; then
    CURRENT_APP_VERSION=$("$TARGET_DIR/jetbrains-toolbox" --version 2>/dev/null | awk '{print $2}' || true)
    if [ "$CURRENT_APP_VERSION" == "$VERSION" ]; then
        echo -e "${GREEN}➔ JetBrains Toolbox w wersji $VERSION jest już zainstalowany. Nic nie robię!${NC}"
        exit 0
    fi
fi

# KROK 4: Sprawdzenie lokalnego archiwum i pobieranie na żywo
ARCHIVE_PATH="$DOWNLOAD_DIR/jetbrains-toolbox-$VERSION.tar.gz"
POTRZEBA_POBRANIA=true

if [ "$VERSION" != "latest" ] && [ -f "$ARCHIVE_PATH" ]; then
    echo -e "${GREEN}➔ Wykryto pobrany wcześniej plik: jetbrains-toolbox-$VERSION.tar.gz${NC}"
    echo -e "${GREEN}Pomijam pobieranie, przechodzę od razu do rozpakowywania...${NC}"
    POTRZEBA_POBRANIA=false
fi

if [ "$POTRZEBA_POBRANIA" = true ]; then
    echo -e "\n${YELLOW}[3/5] Pobieranie instalatora z serwera JetBrains...${NC}"
    # Zastąpiono flagę cichą pełnym, standardowym paskiem postępu curl z logami na żywo
    if curl -L --progress-bar "$DOWNLOAD_URL" -o "$ARCHIVE_PATH"; then
        echo -e "\n${GREEN}[SUKCES] Plik został pomyślnie zapisany w: $ARCHIVE_PATH${NC}"
    else
        echo -e "\n${RED}BŁĄD: Pobieranie nie powiodło się. Sprawdź internet.${NC}"
        exit 1
    fi
fi

# KROK 5: Rozpakowanie i elastyczna instalacja plików struktury JetBrains
echo -e "\n${YELLOW}[4/5] Rozpakowywanie archiwum i instalacja plików...${NC}"
TEMP_DIR="/tmp/jetbrains-toolbox-unpack"
mkdir -p "$TEMP_DIR"

tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR"

# Czyszczenie starego folderu docelowego przed wgraniem nowej wersji
rm -rf "$TARGET_DIR"/*

EXTRACTED_FOLDER=$(find "$TEMP_DIR" -maxdepth 1 -type d -name "jetbrains-toolbox-*" | head -n 1)
EXTRACTED_FILE=$(find "$TEMP_DIR" -type f -name "jetbrains-toolbox*" | head -n 1)

if [ -n "$EXTRACTED_FOLDER" ] && [ -d "$EXTRACTED_FOLDER" ]; then
    cp -r "$EXTRACTED_FOLDER/"* "$TARGET_DIR/"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
    echo -e "${GREEN}[SUKCES] Pliki binarne z podfolderu zostały poprawnie wdrożone.${NC}"
elif [ -n "$EXTRACTED_FILE" ] && [ -f "$EXTRACTED_FILE" ]; then
    cp "$EXTRACTED_FILE" "$TARGET_DIR/jetbrains-toolbox"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
    echo -e "${GREEN}[SUKCES] Pojedynczy plik wykonywalny został pomyślnie wdrożony.${NC}"
else
    echo -e "${RED}BŁĄD: Nie znaleziono prawidłowej struktury ani plików wykonywalnych po rozpakowaniu.${NC}"
    rm -rf "$TEMP_DIR"
    exit 1
fi

rm -rf "$TEMP_DIR"

# KROK 6: Generowanie ikony oraz wpisu w menu GNOME
echo -e "\n${YELLOW}[5/5] Rejestracja JetBrains Toolbox w menu GNOME...${NC}"
APPS_DIR="$HOME/.local/share/applications"
mkdir -p "$APPS_DIR"

ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$ICON_DIR"
curl -sL "https://githubusercontent.com" -o "$ICON_DIR/jetbrains-toolbox.svg"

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

# WYDRUK KOŃCOWY
echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}SUKCES! Operacja na JetBrains Toolbox została zakończona.${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e " 📁  ${GREEN}Lokalizacja programu:${NC} $TARGET_DIR/jetbrains-toolbox"
echo -e " 📦  ${GREEN}Plik instalatora (kopia):${NC} $ARCHIVE_PATH"
echo -e "----------------------------------------------------------------------"
echo -e "Program jest gotowy. Szukaj go w menu GNOME (Klawisz Super/Cmd -> JetBrains)"
echo -e "${BLUE}======================================================================${NC}"
