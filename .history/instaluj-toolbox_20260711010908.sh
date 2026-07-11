#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Automatyczny instalator najnowszej wersji JetBrains Toolbox dla Linuxa.
# METODA: Pobiera precyzyjny link bezpośrednio przez oficjalny JSON wydań.
# SYSTEM: Debian 14 (Forky) - instalacja w przestrzeni użytkownika (bez sudo).
# ==============================================================================

clear

set -euo pipefail # Bezpieczne zatrzymanie w razie jakichkolwiek błędów

# Kolory dla komunikatów
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}         KULOODPORNY INSTALATOR JETBRAINS TOOLBOX (API RELEASES)     ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# Ścieżki instalacji i pobierania
TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
DOWNLOAD_DIR="$HOME/Pobrane"
mkdir -p "$TARGET_DIR" "$DOWNLOAD_DIR"

# KROK 1: Sprawdzenie wymaganych narzędzi systemowych
echo -e "${YELLOW}[1/5] Sprawdzanie wymaganych pakietów systemowych...${NC}"
for cmd in curl jq tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        echo -e "${RED}BŁĄD: Brak zainstalowanego narzędzia '$cmd'.${NC}"
        echo "Zainstaluj je komendą: sudo apt install curl jq tar"
        exit 1
    fi
done
echo -e "${GREEN}[OK] Wszystkie niezbędne narzędzia są obecne w systemie.${NC}"

# KROK 2: Pobranie poprawnego adresu URL bezpośrednio z bazy wydań JetBrains
echo -e "\n${YELLOW}[2/5] Odczytywanie aktualnego pliku z bazy wydań JetBrains...${NC}"

# Oficjalne i stabilne API zwracające strukturę JSON dla Toolboxa (kod: TBA)
API_URL="https://jetbrains.com"

# Pobieramy JSON i parsujemy precyzyjny link oraz wersję za pomocą jq
JSON_DATA=$(curl -sL "$API_URL")
DOWNLOAD_URL=$(echo "$JSON_DATA" | jq -r '.TBA[0].downloads.linux.link')
VERSION=$(echo "$JSON_DATA" | jq -r '.TBA[0].version')

# Weryfikacja, czy link został poprawnie odnaleziony
if [ -z "$DOWNLOAD_URL" ] || [ "$DOWNLOAD_URL" == "null" ]; then
    echo -e "${RED}BŁĄD: Serwer JetBrains nie zwrócił adresu URL. Przełączam na link awaryjny...${NC}"
    VERSION="latest"
    DOWNLOAD_URL="https://jetbrains.com"
fi

# Definiujemy unikalną nazwę pliku na dysku na podstawie wersji
NAZWA_PLIKU="jetbrains-toolbox-$VERSION.tar.gz"
echo -e "${GREEN}[SUKCES] Wykryto najnowszą wersję: $VERSION${NC}"
echo -e "Link docelowy: $DOWNLOAD_URL"

# KROK 3: Sprawdzenie, czy wersja z sieci nie jest już zainstalowana na dysku
if [ -f "$TARGET_DIR/jetbrains-toolbox" ] && [ "$VERSION" != "latest" ]; then
    ZAINSTALOWANA_WERSJA=$("$TARGET_DIR/jetbrains-toolbox" --version 2>/dev/null | awk '{print $2}' || echo "brak")
    if [ "$ZAINSTALOWANA_WERSJA" == "$VERSION" ]; then
        echo -e "${GREEN}➔ JetBrains Toolbox w wersji $ZAINSTALOWANA_WERSJA jest już zainstalowany. Przerywam!${NC}"
        exit 0
    fi
fi

# KROK 4: Pobieranie z pełnym, głośnym paskiem postępu curl (bez wyciszania)
ARCHIVE_PATH="$DOWNLOAD_DIR/$NAZWA_PLIKU"
POTRZEBA_POBRANIA=true

if [ -f "$ARCHIVE_PATH" ]; then
    if tar -tzf "$ARCHIVE_PATH" &>/dev/null; then
        echo -e "${GREEN}➔ Plik $NAZWA_PLIKU leży już w folderze Pobrane i jest poprawny.${NC}"
        echo -e "${GREEN}Pomijam pobieranie, przechodzę bezpośrednio do instalacji...${NC}"
        POTRZEBA_POBRANIA=false
    else
        echo -e "${YELLOW}[!] Wykryto uszkodzony plik archiwum na dysku. Pobieram na nowo...${NC}"
        rm -f "$ARCHIVE_PATH"
    fi
fi

if [ "$POTRZEBA_POBRANIA" = true ]; then
    echo -e "\n${YELLOW}[3/5] Pobieranie oficjalnego archiwum (Logi na żywo):${NC}"
    # Pobieramy z jawnym paskiem postępu, pokazując rzeczywisty przesył danych tar.gz
    if curl -L --progress-bar "$DOWNLOAD_URL" -o "$ARCHIVE_PATH"; then
        echo -e "\n${GREEN}[SUKCES] Czyste archiwum zapisano pomyślnie: $ARCHIVE_PATH${NC}"
    else
        echo -e "\n${RED}BŁĄD: Pobieranie nie powiodło się. Sprawdź połączenie z internetem.${NC}"
        exit 1
    fi
fi

# KROK 5: Rozpakowanie i pewna instalacja binarnego pliku AppImage
echo -e "\n${YELLOW}[4/5] Rozpakowywanie formatu tar.gz i instalacja...${NC}"
TEMP_DIR="/tmp/jetbrains-toolbox-unpack"
mkdir -p "$TEMP_DIR"

# Rozpakowujemy pobrane archiwum tar.gz do katalogu tymczasowego
tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR"

# Czyścimy stary folder przed wgraniem nowej wersji aplikacji
rm -rf "$TARGET_DIR"/*

# Szukamy JAKIEGOKOLWIEK pliku wykonywalnego w rozpakowanej paczce (niezależnie od nazwy)
URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -executable | head -n 1)

if [ -z "$URUCHOMIALNY_PLIK" ]; then
    URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -name "*jetbrains-toolbox*" | head -n 1)
fi

if [ -n "$URUCHOMIALNY_PLIK" ] && [ -f "$URUCHOMIALNY_PLIK" ]; then
    # Kopiujemy właściwą binarkę nadając jej czystą nazwę docelową
    cp "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
    echo -e "${GREEN}[SUKCES] Program został pomyślnie zainstalowany w katalogu użytkownika.${NC}"
else
    echo -e "${RED}BŁĄD: Nie odnaleziono poprawnego pliku wykonywalnego po rozpakowaniu paczki.${NC}"
    rm -rf "$TEMP_DIR"
    exit 1
fi

rm -rf "$TEMP_DIR"

# KROK 6: Konfiguracja ikony i skrótu .desktop dla menu aplikacji GNOME
echo -e "\n${YELLOW}[5/5] Tworzenie ikony i wpisu w menu programów GNOME...${NC}"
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
echo -e " 📦  ${GREEN}Kopia instalatora w bezpiecznym folderze:${NC} $ARCHIVE_PATH"
echo -e "----------------------------------------------------------------------"
echo -e "Program został zarejestrowany. Znajdziesz go w wyszukiwarce GNOME."
echo -e "${BLUE}======================================================================${NC}"
