#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Automatyczny instalator najnowszej wersji JetBrains Toolbox dla Linuxa.
# NAPRAWIONO: Przywrócono prawidłowy adres URL do API JSON JetBrains.
# METODA: Pobiera informacje przez API, instaluje lokalnie dla użytkownika,
#         tworzy wpis w menu programów GNOME (.desktop) oraz dodaje ikonę.
# ARCHITEKTURA: x86_64 (Standardowy Mac Intel / PC)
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
echo -e "${BLUE}         AUTOMATYCZNY INSTALATOR JETBRAINS TOOLBOX (LOCAL USER)       ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# KROK 1: Sprawdzenie wymaganych narzędzi systemowych do parsowania i pobierania
echo -e "${YELLOW}[1/5] Sprawdzanie wymaganych pakietów systemowych...${NC}"
for cmd in curl jq tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        echo -e "${RED}BŁĄD: Brak zainstalowanego narzędzia '$cmd'.${NC}"
        echo "Zainstaluj je komendą: sudo apt install curl jq tar"
        exit 1
    fi
done
echo -e "${GREEN}[OK] Wszystkie niezbędne narzędzia są obecne w systemie.${NC}"

# KROK 2: Sprawdzenie najnowszej wersji JetBrains Toolbox poprzez oficjalne API
echo -e "\n${YELLOW}[2/5] Sprawdzanie najnowszej wersji JetBrains Toolbox...${NC}"

# POPRAWKA: Przywrócono właściwy punkt końcowy API dostarczający strumień JSON
API_URL="https://jetbrains.com"

JSON_DATA=$(curl -s "$API_URL")

# Wyciągamy dane z pierwszego elementu tablicy (.TBA[0])
DOWNLOAD_URL=$(echo "$JSON_DATA" | jq -r '.TBA[0].downloads.linux.link')
VERSION=$(echo "$JSON_DATA" | jq -r '.TBA[0].version')

if [ -z "$DOWNLOAD_URL" ] || [ "$DOWNLOAD_URL" == "null" ]; then
    echo -e "${RED}BŁĄD: Nie udało się pobrać adresu URL z API JetBrains.${NC}"
    echo "Upewnij się, że masz połączenie z internetem."
    exit 1
fi

echo -e "${GREEN}[SUKCES] Wykryto najnowszą wersję: $VERSION${NC}"
echo -e "Link do pobrania: $DOWNLOAD_URL"

# KROK 3: Pobieranie archiwum tar.gz do katalogu tymczasowego /tmp
TEMP_DIR="/tmp/jetbrains-toolbox-install"
mkdir -p "$TEMP_DIR"
ARCHIVE_NAME="jetbrains-toolbox-$VERSION.tar.gz"

echo -e "\n${YELLOW}[3/5] Pobieranie archiwum instalacyjnego (w tle)...${NC}"
curl -L "$DOWNLOAD_URL" -o "$TEMP_DIR/$ARCHIVE_NAME"
echo -e "${GREEN}[SUKCES] Plik został pomyślnie pobrany.${NC}"

# KROK 4: Rozpakowanie i lokalna instalacja struktury plików
echo -e "\n${YELLOW}[4/5] Rozpakowywanie i instalacja plików w katalogu domowym...${NC}"

# Definiujemy oficjalne, zalecane przez JetBrains ścieżki lokalne dla użytkownika
TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
mkdir -p "$TARGET_DIR"

# Rozpakowujemy archiwum bezpośrednio do katalogu tymczasowego
tar -xzf "$TEMP_DIR/$ARCHIVE_NAME" -C "$TEMP_DIR"

# Szukamy rozpakowanego pliku binarnego
EXTRACTED_FOLDER=$(find "$TEMP_DIR" -maxdepth 1 -type d -name "jetbrains-toolbox-*" | head -n 1)

if [ -d "$EXTRACTED_FOLDER" ]; then
    # Czyszczenie starej instalacji binarnej, jeśli istniała, aby zapobiec konfliktom
    rm -rf "$TARGET_DIR"/*
    # Przenosimy cały katalog binarny do docelowego miejsca
    cp -r "$EXTRACTED_FOLDER/"* "$TARGET_DIR/"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
else
    echo -e "${RED}BŁĄD: Nie znaleziono rozpakowanych plików instalatora.${NC}"
    exit 1
fi

# KROK 5: Rejestracja w menu aplikacji GNOME oraz pobranie oficjalnej ikony
echo -e "\n${YELLOW}[5/5] Rejestracja aplikacji w menu systemowym GNOME...${NC}"

APPS_DIR="$HOME/.local/share/applications"
mkdir -p "$APPS_DIR"
DESKTOP_FILE="$APPS_DIR/jetbrains-toolbox.desktop"

# Pobieramy oficjalną ikonę SVG ze sprawdzonego zewnętrznego repozytorium
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$ICON_DIR"
curl -sL "https://githubusercontent.com" -o "$ICON_DIR/jetbrains-toolbox.svg"

# Tworzymy plik wejściowy .desktop dla środowiska GNOME
cat <<EOF > "$DESKTOP_FILE"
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

# Wymuszamy na środowisku GNOME natychmiastowe odświeżenie bazy skrótów menu
update-desktop-database "$APPS_DIR" || true

# KROK 6: Czyszczenie plików tymczasowych z dysku
rm -rf "$TEMP_DIR"

# WYDRUK KOŃCOWY - PODSUMOWANIE DLA JETBRAINS TOOLBOX
echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}ZAKOŃCZONO SUKCESEM! JetBrains Toolbox został zainstalowany.${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e " 💎  ${GREEN}Wersja aplikacji:${NC} $VERSION"
echo -e " 📁  ${GREEN}Lokalizacja binarna:${NC} $TARGET_DIR/jetbrains-toolbox"
echo -e " 🎨  ${GREEN}Ikona aplikacji:${NC} Zarejestrowano pomyślnie w menu GNOME"
echo -e "----------------------------------------------------------------------"
echo -e "Program jest już w pełni gotowy. Otwórz wyszukiwarkę aplikacji GNOME"
echo -e "(wciśnij klawisz Super/Cmd) i zacznij pisać: ${YELLOW}JetBrains${NC}"
echo -e "Możesz też uruchomić go ręcznie z terminala za pomocą komendy:"
echo -e "${YELLOW}~/.local/share/JetBrains/Toolbox/bin/jetbrains-toolbox &${NC}"
echo -e "${BLUE}======================================================================${NC}"
