#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-toolbox.sh
# OPIS: Dynamiczny instalator pobierający unikalny link prosto ze strony JetBrains.
# SYSTEM: Debian GNOME
# FUNKCJE: Czyta kod strony, pobiera na żywo, instaluje, sprawdza duplikaty.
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
echo -e "${BLUE}         INTELIGENTNY INSTALATOR JETBRAINS TOOLBOX (Z KODU STRONY)   ${NC}"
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

# KROK 2: Odczytywanie autentycznego linku bezpośrednio ze strony JetBrains
echo -e "\n${YELLOW}[2/5] Odczytywanie aktualnego pliku ze strony www.jetbrains.com...${NC}"

# Pobieramy strukturę kodu strony głównej Toolboxa
STRONA_HTML=$(curl -sL -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36" "https://www.jetbrains.com/toolbox-app/")

# Wyciągamy z kodu bezpośredni link do najnowszej stabilnej paczki tar.gz dla Linuxa
DOWNLOAD_URL=$(echo "$STRONA_HTML" | grep -oP 'https://download[^"]+\.tar\.gz' | grep -i 'linux' | head -n 1 || true)

# Jeśli strona główna nie miała bezpośredniego linku, pytamy oficjalny system przekierowań pobierania
if [ -z "$DOWNLOAD_URL" ]; then
    DOWNLOAD_URL="https://jetbrains.com"
fi

# Wyciągamy rzeczywistą nazwę pliku z linku (np. jetbrains-toolbox-2.4.1.tar.gz)
NAZWA_PLIKU=$(basename "$DOWNLOAD_URL" | cut -d'?' -f1)

# Jeśli nazwa jest pusta lub domyślna, nadajemy jej czytelny znacznik
if [ -z "$NAZWA_PLIKU" ] || [ "$NAZWA_PLIKU" == "download" ]; then
    NAZWA_PLIKU="jetbrains-toolbox-latest.tar.gz"
fi

echo -e "${GREEN}[SUKCES] Znaleziono oficjalny plik: $NAZWA_PLIKU${NC}"

# KROK 3: Sprawdzenie, czy ta wersja nie jest już zainstalowana
if [ -f "$TARGET_DIR/jetbrains-toolbox" ] && [ "$NAZWA_PLIKU" != "jetbrains-toolbox-latest.tar.gz" ]; then
    # Wyciągamy czysty numer wersji z nazwy pliku za pomocą grep
    WERSJA_Z_SIECI=$(echo "$NAZWA_PLIKU" | grep -oP '\d+\.\d+\.\d+(\.\d+)?' || echo "nowa")
    ZAINSTALOWANA_WERSJA=$("$TARGET_DIR/jetbrains-toolbox" --version 2>/dev/null | awk '{print $2}' || echo "brak")
    
    if [ "$ZAINSTALOWANA_WERSJA" == "$WERSJA_Z_SIECI" ]; then
        echo -e "${GREEN}➔ JetBrains Toolbox w aktualnej wersji ($ZAINSTALOWANA_WERSJA) jest już zainstalowany. Przerywam!${NC}"
        exit 0
    fi
fi

# KROK 4: Pobieranie z pełnym, głośnym paskiem postępu curl
ARCHIVE_PATH="$DOWNLOAD_DIR/$NAZWA_PLIKU"
POTRZEBA_POBRANIA=true

# Sprawdzamy czy identyczny plik już leży w Pobrane i czy nie jest uszkodzony
if [ -f "$ARCHIVE_PATH" ]; then
    if tar -tzf "$ARCHIVE_PATH" &>/dev/null; then
        echo -e "${GREEN}➔ Plik $NAZWA_PLIKU został już wcześniej pobrany i jest poprawny.${NC}"
        echo -e "${GREEN}Pomijam sieć, przechodzę od razu do instalacji...${NC}"
        POTRZEBA_POBRANIA=false
    else
        echo -e "${YELLOW}[!] Wykryto uszkodzone archiwum na dysku. Usuwam i pobieram na nowo...${NC}"
        rm -f "$ARCHIVE_PATH"
    fi
fi

if [ "$POTRZEBA_POBRANIA" = true ]; then
    echo -e "\n${YELLOW}[3/5] Pobieranie oficjalnego archiwum (Widoczne logi i status pobierania):${NC}"
    # Pobieramy bez flagi cichej, z pełnym paskiem postępu i nagłówkiem przeglądarki Mac/Linux
    if curl -L --progress-bar -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36" "$DOWNLOAD_URL" -o "$ARCHIVE_PATH"; then
        echo -e "\n${GREEN}[SUKCES] Archiwum zapisano pomyślnie: $ARCHIVE_PATH${NC}"
    else
        echo -e "\n${RED}BŁĄD: Pobieranie nie powiodło się. Sprawdź internet.${NC}"
        exit 1
    fi
fi

# KROK 5: Rozpakowanie i pewna instalacja binarnego pliku AppImage
echo -e "\n${YELLOW}[4/5] Rozpakowywanie czystego formatu tar.gz i instalacja...${NC}"
TEMP_DIR="/tmp/jetbrains-toolbox-unpack"
mkdir -p "$TEMP_DIR"

# Rozpakowujemy archiwum
tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR"

# Czyścimy stary folder binarny przed wgraniem nowego pliku
rm -rf "$TARGET_DIR"/*

# Przeszukujemy rozpakowane pliki w poszukiwaniu JAKIEGOKOLWIEK pliku wykonywalnego
URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -executable | head -n 1)

if [ -z "$URUCHOMIALNY_PLIK" ]; then
    URUCHOMIALNY_PLIK=$(find "$TEMP_DIR" -type f -name "*jetbrains-toolbox*" | head -n 1)
fi

if [ -n "$URUCHOMIALNY_PLIK" ] && [ -f "$URUCHOMIALNY_PLIK" ]; then
    # Kopiujemy plik i wymuszamy stałą, czystą nazwę docelową
    cp "$URUCHOMIALNY_PLIK" "$TARGET_DIR/jetbrains-toolbox"
    chmod +x "$TARGET_DIR/jetbrains-toolbox"
    echo -e "${GREEN}[SUKCES] Program został pomyślnie zainstalowany w katalogu użytkownika.${NC}"
else
    echo -e "${RED}BŁĄD: Nie odnaleziono poprawnego programu wewnątrz pobranej paczki.${NC}"
    rm -rf "$TEMP_DIR"
    exit 1
fi

rm -rf "$TEMP_DIR"

# KROK 6: Konfiguracja ikony i skrótu .desktop dla GNOME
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
