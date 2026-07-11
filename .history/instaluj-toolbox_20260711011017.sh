#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Automatyczny instalator najnowszej wersji JetBrains Toolbox dla Linuxa.
# METODA: Używa oficjalnego, bezpośredniego linku pobierania (omija API i błędy jq).
# SYSTEM: Debian 14 (Forky) - instalacja w przestrzeni użytkownika (bez sudo).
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
echo -e "${BLUE}         BEZBŁĘDNY INSTALATOR JETBRAINS TOOLBOX (KULOODPORNY)        ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# Ścieżki instalacji i pobierania
TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
DOWNLOAD_DIR="$HOME/Pobrane"
mkdir -p "$TARGET_DIR" "$DOWNLOAD_DIR"

# KROK 1: Sprawdzenie wymaganych narzędzi systemowych
echo -e "${YELLOW}[1/4] Sprawdzanie wymaganych pakietów systemowych...${NC}"
for cmd in curl tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        echo -e "${RED}BŁĄD: Brak zainstalowanego narzędzia '$cmd'.${NC}"
        echo "Zainstaluj je komendą: sudo apt install curl tar"
        exit 1
    fi
done
echo -e "${GREEN}[OK] Wszystkie niezbędne narzędzia są obecne w systemie.${NC}"

# KROK 2: Pobieranie z pełnym, głośnym paskiem postępu curl (oficjalny Direct Link)
ARCHIVE_PATH="$DOWNLOAD_DIR/jetbrains-toolbox-latest.tar.gz"

echo -e "\n${YELLOW}[2/4] Pobieranie oficjalnego archiwum z serwerów JetBrains (Logi na żywo):${NC}"
# Oficjalny stały punkt pobierania JetBrains dla Linuxa (zawsze najnowsza wersja)
DOWNLOAD_URL="https://jetbrains.com"

# Pobieramy, podając nagłówek przeglądarki, aby serwer nie odrzucił połączenia
if curl -L --progress-bar -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36" "$DOWNLOAD_URL" -o "$ARCHIVE_PATH"; then
    echo -e "\n${GREEN}[SUKCES] Archiwum tar.gz zostało poprawnie zapisane.${NC}"
else
    echo -e "\n${RED}BŁĄD: Pobieranie nie powiodło się. Sprawdź połączenie z internetem.${NC}"
    exit 1
fi

# KROK 3: Rozpakowanie i instalacja binarnego pliku AppImage
echo -e "\n${YELLOW}[3/4] Rozpakowywanie formatu tar.gz i weryfikacja plików...${NC}"
TEMP_DIR="/tmp/jetbrains-toolbox-unpack"
mkdir -p "$TEMP_DIR"

# Rozpakowujemy pobrane archiwum tar.gz
if ! tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR"; then
    echo -e "${RED}BŁĄD: Pobrany plik nie jest prawidłowym archiwum tar.gz (serwer zwrócił błąd).${NC}"
    rm -rf "$TEMP_DIR" "$ARCHIVE_PATH"
    exit 1
fi

# Szukamy jakiegokolwiek pliku wykonywalnego w rozpakowanej paczce
URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -executable | head -n 1)

if [ -z "$URUCHOMIALNY_PLIK" ]; then
    URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -name "*jetbrains-toolbox*" | head -n 1)
fi

if [ -n "$URUCHOMIALNY_PLIK" ] && [ -f "$URUCHOMIALNY_PLIK" ]; then
    # Porównujemy nowo pobrany plik z aktualnie zainstalowanym (jeśli istnieje)
    if [ -f "$TARGET_DIR/jetbrains-toolbox" ]; then
        if cmp -s "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"; then
            echo -e "${GREEN}➔ Masz już zainstalowaną najnowszą wersję programu. Nic nie zmieniam!${NC}"
            rm -rf "$TEMP_DIR"
            exit 0
        fi
    fi

    # Jeśli pliki się różnią lub program nie był zainstalowany – wgrywamy nową wersję
    rm -rf "$TARGET_DIR"/*
    cp "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
    echo -e "${GREEN}[SUKCES] Program został pomyślnie wdrożony pod ścieżką docelową.${NC}"
else
    echo -e "${RED}BŁĄD: Nie odnaleziono pliku wykonywalnego po rozpakowaniu paczki.${NC}"
    rm -rf "$TEMP_DIR"
    exit 1
fi

rm -rf "$TEMP_DIR"

# KROK 4: Konfiguracja ikony i skrótu .desktop dla menu aplikacji GNOME
echo -e "\n${YELLOW}[4/4] Tworzenie ikony i wpisu w menu programów GNOME...${NC}"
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
echo -e "${GREEN}SUKCES! JetBrains Toolbox został poprawnie zainstalowany.${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e " 📁  ${GREEN}Lokalizacja pliku wykonywalnego:${NC} $TARGET_DIR/jetbrains-toolbox"
echo -e " 📦  ${GREEN}Plik instalatora (kopia):${NC} $ARCHIVE_PATH"
echo -e "----------------------------------------------------------------------"
echo -e "Program został zarejestrowany. Znajdziesz go w wyszukiwarce GNOME."
echo -e "${BLUE}======================================================================${NC}"
