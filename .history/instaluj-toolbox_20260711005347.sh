#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Automatyczny instalator najnowszej wersji JetBrains Toolbox dla Linuxa.
# METODA: Pobiera zawsze najnowszy instalator przez oficjalny link przekierowujący.
# INSTALACJA: Bezpieczna, lokalna dla użytkownika (nie wymaga sudo).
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

# KROK 1: Sprawdzenie podstawowych narzędzi systemowych
echo -e "${YELLOW}[1/4] Sprawdzanie wymaganych pakietów systemowych...${NC}"
for cmd in curl tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        echo -e "${RED}BŁĄD: Brak zainstalowanego narzędzia '$cmd'.${NC}"
        echo "Zainstaluj je komendą: sudo apt install curl tar"
        exit 1
    fi
done
echo -e "${GREEN}[OK] Wszystkie niezbędne narzędzia są obecne w systemie.${NC}"

# KROK 2: Pobieranie najnowszego archiwum z oficjalnego linku przekierowania JetBrains
TEMP_DIR="/tmp/jetbrains-toolbox-install"
mkdir -p "$TEMP_DIR"
ARCHIVE_PATH="$TEMP_DIR/jetbrains-toolbox.tar.gz"

echo -e "\n${YELLOW}[2/4] Pobieranie najnowszej stabilnej wersji JetBrains Toolbox (w tle)...${NC}"
# Oficjalny punkt pobierania, który serwer JetBrains zawsze przekierowuje do najnowszej wersji .tar.gz
DIRECT_URL="https://data.services.jetbrains.com/products/download?platform=linux&code=TBA"

if curl -sL "$DIRECT_URL" -o "$ARCHIVE_PATH"; then
    echo -e "${GREEN}[SUKCES] Najnowszy plik instalacyjny został pobrany.${NC}"
else
    echo -e "${RED}BŁĄD: Pobieranie nie powiodło się. Sprawdź połączenie internetowe.${NC}"
    exit 1
fi

# KROK 3: Rozpakowanie i lokalna instalacja struktury plików dla użytkownika
echo -e "\n${YELLOW}[3/4] Rozpakowywanie i instalacja plików w katalogu domowym...${NC}"

TARGET_DIR="$HOME/.local/share/JetBrains/Toolbox/bin"
mkdir -p "$TARGET_DIR"

# Rozpakowujemy pliki do katalogu tymczasowego
tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR"

# Lokalizujemy automatycznie rozpakowany folder (niezależnie od jego numeru wersji)
EXTRACTED_FOLDER=$(find "$TEMP_DIR" -maxdepth 1 -type d -name "jetbrains-toolbox-*" | head -n 1)

if [ -d "$EXTRACTED_FOLDER" ]; then
    # Czyszczenie poprzedniej instalacji binarnej, aby uniknąć konfliktów
    rm -rf "$TARGET_DIR"/*
    # Przenoszenie zawartości i nadanie flagi wykonywalności
    cp -r "$EXTRACTED_FOLDER/"* "$TARGET_DIR/"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
else
    echo -e "${RED}BŁĄD: Nie znaleziono struktury plików instalatora.${NC}"
    exit 1
fi

# KROK 4: Rejestracja w menu aplikacji GNOME oraz pobranie ikony o wysokiej rozdzielczości
echo -e "\n${YELLOW}[4/4] Rejestracja aplikacji w menu systemowym GNOME...${NC}"

APPS_DIR="$HOME/.local/share/applications"
mkdir -p "$APPS_DIR"
DESKTOP_FILE="$APPS_DIR/jetbrains-toolbox.desktop"

# Pobieranie oficjalnej ikony wektorowej SVG ze stabilnego repozytorium projektu
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
mkdir -p "$ICON_DIR"
curl -sL "https://githubusercontent.com" -o "$ICON_DIR/jetbrains-toolbox.svg"

# Generowanie pliku wejściowego .desktop dla środowiska graficznego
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

# Wymuszenie odświeżenia menu w środowisku GNOME
update-desktop-database "$APPS_DIR" || true

# KROK 5: Czyszczenie śmieci z katalogu /tmp
rm -rf "$TEMP_DIR"

# WYDRUK KOŃCOWY - CZYSTE PODSUMOWANIE
echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}SUKCES! Najnowszy JetBrains Toolbox został w pełni zainstalowany.${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e " 📁  ${GREEN}Ścieżka programu:${NC} $TARGET_DIR/jetbrains-toolbox"
echo -e " 🎨  ${GREEN}Ikona menu:${NC} Zarejestrowano poprawnie"
echo -e "----------------------------------------------------------------------"
echo -e "Otwórz wyszukiwarkę programów (klawisz Super/Cmd) i wpisz: ${YELLOW}JetBrains${NC}"
echo -e "Możesz też odpalić go z terminala za pomocą komendy:"
echo -e "${YELLOW}~/.local/share/JetBrains/Toolbox/bin/jetbrains-toolbox &${NC}"
echo -e "${BLUE}======================================================================${NC}"
