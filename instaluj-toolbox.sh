#!/bin/bash
# ======================================================================
# JetBrains Toolbox Installer v4 - Dedykowany dla wersji v3.6+ i nowszych
# ======================================================================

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
echo -e "${BLUE}         JETBRAINS TOOLBOX - INSTALATOR V4                            ${NC}"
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

# 3. Instalacja nowej struktury katalogów (v3.6+)
if [ "${SKIP_INSTALL:-false}" != true ]; then
    echo -e "${YELLOW}Rozpakowywanie i instalacja nowoczesnej struktury...${NC}"
    TEMP_DIR=$(mktemp -d)
    tar -xzf "$ARCHIVE_PATH" -C "$TEMP_DIR" --strip-components=1
    
    # Sprawdzenie czy nowa struktura zawiera folder bin (dla v3.6+)
    if [ -d "$TEMP_DIR/bin" ]; then
        rm -rf "$TARGET_DIR"
        mkdir -p "$TARGET_DIR"
        # Kopiujemy całą zawartość /bin, w tym /lib i środowisko JVM
        cp -r "$TEMP_DIR"/bin/* "$TARGET_DIR/"
    else
        # Fallback dla starszych wersji, jeśli struktura by się zmieniła wstecznie
        BIN=$(find "$TEMP_DIR" -name "jetbrains-toolbox" -executable | head -n1)
        if [ -z "$BIN" ]; then
            echo -e "${RED}BŁĄD: Nie znaleziono plików wykonywalnych!${NC}"
            exit 1
        fi
        rm -rf "$TARGET_DIR"/*
        mkdir -p "$TARGET_DIR"
        cp "$BIN" "$TARGET_DIR/jetbrains-toolbox"
    fi

    # Upewnienie się, że główna binarka ma prawa wykonywania
    chmod +x "$TARGET_DIR/jetbrains-toolbox"

    # Czysty, poprawny skrót desktop bez flag AppImage
    mkdir -p "$HOME/.local/share/applications"
    cat > "$HOME/.local/share/applications/jetbrains-toolbox.desktop" << EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=JetBrains Toolbox
Exec=$TARGET_DIR/jetbrains-toolbox
Icon=jetbrains-toolbox
Terminal=false
Categories=Development;IDE;
EOF

    # Czyszczenie katalogu tymczasowego
    rm -rf "$TEMP_DIR"
    echo -e "${GREEN}✓ Instalacja zakończona pomyślnie!${NC}"
fi

# Komunikat o skalowaniu okna dla nowej wersji
    echo -e "${YELLOW}ℹ Wskazówka dotycząca wyświetlania:${NC}"
    echo -e "Jeśli okno programu będzie za małe, zmień jego rozmiar bezpośrednio"
    echo -e "w aplikacji: Kliknij ${BLUE}Ikone Koła Zębatego (Ustawienia) -> Appearance & behavior -> Zoom${NC}"
    echo -e "i wybierz wartość ${GREEN}150%${NC} lub ${GREEN}200%${NC}."
    echo

# 4. Zawsze pytaj o uruchomienie
echo
read -p "Uruchomić JetBrains Toolbox teraz? (t/n): " -n 1 -r
echo

if [[ $REPLY =~ ^[Tt]$ ]]; then
    echo -e "${YELLOW}Uruchamianie Toolbox...${NC}"
    nohup "$TARGET_DIR/jetbrains-toolbox" > /dev/null 2>&1 &
    echo -e "${GREEN}✓ Toolbox uruchomiony w tle.${NC}"
else
    echo -e "${BLUE}Uruchom później z menu aplikacji lub komendą: $TARGET_DIR/jetbrains-toolbox${NC}"
fi

echo -e "${BLUE}======================================================================${NC}"