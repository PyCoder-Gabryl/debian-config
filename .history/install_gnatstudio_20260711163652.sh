#!/bin/bash

clear
set -e

# --- KOLORY ---
C_RED='\e[1;31m'
C_GREEN='\e[1;32m'
C_YELLOW='\e[1;33m'
C_BLUE='\e[1;34m'
C_MAGENTA='\e[1;35m'
C_CYAN='\e[1;36m'
C_RESET='\e[0m'

API_URL="https://api.github.com/repos/AdaCore/gnatstudio/releases/latest"
INSTALL_DIR="/opt/gnatstudio"

# Preferowany katalog pobrań
if [ -d "$HOME/Pobrane" ]; then
    DOWNLOADS_DIR="$HOME/Pobrane"
elif [ -d "$HOME/Downloads" ]; then
    DOWNLOADS_DIR="$HOME/Downloads"
else
    DOWNLOADS_DIR="$HOME"
fi

echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v12 🚀${C_RESET}"
echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo ""

ask() {
    local prompt="$1"
    local default="$2"
    local reply
    if [ "$default" = "Y" ]; then
        prompt="${C_YELLOW}$prompt [Y/n] ${C_RESET}"
    else
        prompt="${C_YELLOW}$prompt [y/N] ${C_RESET}"
    fi
    while true; do
        echo -ne "$prompt"
        read -r reply
        if [ -z "$reply" ]; then reply=$default; fi
        case "$reply" in
            [Yy]* ) return 0 ;;
            [Nn]* ) return 1 ;;
            * ) echo -e "${C_RED}Odpowiedz Y lub N.${C_RESET}" ;;
        esac
    done
}

# --- KROK 1: NARZĘDZIA ---
echo -e "${C_CYAN}[1/8] Sprawdzanie narzędzi...${C_RESET}"
MISSING_DEPS=()
for cmd in curl tar grep find sudo file ldd; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        MISSING_DEPS+=("$cmd")
    fi
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${C_YELLOW}Brakuje: ${MISSING_DEPS[*]}${C_RESET}"
    if ask "Zainstalować brakujące pakiety przez apt? (wymaga sudo)" "N"; then
        sudo apt-get update -qq
        sudo apt-get install -y "${MISSING_DEPS[@]}"
    else
        echo -e "${C_BLUE}Pominięto instalację brakujących pakietów. Niektóre funkcje diagnostyczne mogą nie działać.${C_RESET}"
    fi
fi
echo -e "${C_GREEN}✔ Narzędzia OK (lub pominięte).${C_RESET}"

# --- KROK 2: ARCHITEKTURA ---
echo -e "${C_CYAN}[2/8] Architektura...${C_RESET}"
ARCH=$(uname -m)
echo "uname -m → $ARCH"
if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
elif [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    ARCH_MATCH="aarch64-linux"
else
    echo -e "${C_RED}Nieobsługiwana architektura: $ARCH${C_RESET}"
    exit 1
fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE URL ---
echo -e "${C_CYAN}[3/8] Pobieram informacje z GitHub...${C_RESET}"
RAW_JSON=$(curl -s "$API_URL")
DOWNLOAD_URL=$(echo "$RAW_JSON" | grep -i "browser_download_url" | grep "${ARCH_MATCH}" | grep -i "\.tar\.gz" | head -n 1 | cut -d '"' -f 4 || true)

if [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${C_RED}Nie znaleziono paczki dla architektury ${ARCH_MATCH}.${C_RESET}"
    exit 1
fi

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$DOWNLOADS_DIR/$FILE_NAME"
EXTRACT_DIR="$DOWNLOADS_DIR/${FILE_NAME%.tar.gz}_extracted"

echo -e "${C_GREEN}✔ Paczka: $FILE_NAME${C_RESET}"
echo "Plik lokalny: $LOCAL_FILE"
echo "Katalog rozpakowania: $EXTRACT_DIR"

# --- KROK 4: POBIERANIE I ROZPAKOWANIE ---
echo -e "${C_CYAN}[4/8] Pobieranie i rozpakowanie...${C_RESET}"

if [ -f "$LOCAL_FILE" ]; then
    echo "Plik istnieje: $LOCAL_FILE"
    if ask "Pobrać ponownie?" "N"; then
        echo "Usuwam stary plik i pobieram ponownie..."
        rm -f "$LOCAL_FILE"
        curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
        echo -e "${C_GREEN}✔ Pobieranie zakończone${C_RESET}"
    else
        echo -e "${C_BLUE}Używam istniejącego pliku.${C_RESET}"
    fi
else
    echo "Pobieram..."
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo -e "${C_GREEN}✔ Pobieranie zakończone${C_RESET}"
fi

if [ -d "$EXTRACT_DIR" ]; then
    echo "Katalog rozpakowania istnieje: $EXTRACT_DIR"
    if ask "Rozpakować ponownie?" "N"; then
        echo "Usuwam katalog rozpakowania i rozpakowuję ponownie..."
        rm -rf "$EXTRACT_DIR"
        mkdir -p "$EXTRACT_DIR"
        tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
        echo -e "${C_GREEN}✔ Rozpakowano ponownie${C_RESET}"
    else
        echo -e "${C_BLUE}Używam istniejącego katalogu rozpakowania.${C_RESET}"
    fi
else
    mkdir -p "$EXTRACT_DIR"
    echo "Rozpakowuję..."
    tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
    echo -e "${C_GREEN}✔ Rozpakowano${C_RESET}"
fi

echo ""
echo "Zawartość katalogu rozpakowania (maxdepth 3):"
find "$EXTRACT_DIR" -maxdepth 3 -type d | sed 's/^/   /' || true

# --- KROK 5: WYKRYWANIE KATALOGU GNAT STUDIO ---
echo ""
echo -e "${C_CYAN}[5/8] Wykrywanie katalogu GNAT Studio...${C_RESET}"

BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 3 -type d -name "gnatstudio-*-${ARCH_MATCH}-bin" | head -n 1 || true)
if [ -z "$BASE_DIR" ]; then
    BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 3 -type d -name "gnatstudio-*${ARCH_MATCH}*" | head -n 1 || true)
fi

echo "Znaleziony katalog:"
echo " → $BASE_DIR"

if [ -z "$BASE_DIR" ]; then
    echo -e "${C_RED}❌ NIE ZNALEZIONO katalogu GNAT Studio${C_RESET}"
    echo "Pełna struktura rozpakowania:"
    find "$EXTRACT_DIR" | sed 's/^/   /'
    exit 1
fi

echo -e "${C_GREEN}✔ Katalog GNAT Studio znaleziony${C_RESET}"

echo ""
echo -e "${C_YELLOW}SKRYPT CHCE SKOPIOWAĆ Z:${C_RESET}"
echo "   $BASE_DIR"
echo -e "${C_YELLOW}DO:${C_RESET}"
echo "   $INSTALL_DIR"
echo ""

if ask "Czy skopiować?" "Y"; then
    echo -e "${C_CYAN}Kopiuję (wypisuję pliki)...${C_RESET}"
    sudo rm -rf "$INSTALL_DIR"
    sudo mkdir -p "$INSTALL_DIR"
    sudo cp -av "$BASE_DIR/." "$INSTALL_DIR/"
    echo -e "${C_GREEN}✔ Skopiowano${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto kopiowanie.${C_RESET}"
fi

# --- KROK 6: WYBÓR I KOPIOWANIE IKONY Z POBRANYCH ---
echo ""
echo -e "${C_CYAN}[6/8] Wybór ikony (z $DOWNLOADS_DIR)...${C_RESET}"

ICON_CANDIDATES=()
while IFS= read -r -d $'\0' f; do
    ICON_CANDIDATES+=("$f")
done < <(find "$DOWNLOADS_DIR" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) -print0 | sort -z)

# dodaj domyślne ikony z instalacji (jeśli istnieją)
if [ -f "$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png" ]; then
    ICON_CANDIDATES+=("$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png")
fi
if [ -f "$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png" ]; then
    ICON_CANDIDATES+=("$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png")
fi

if [ ${#ICON_CANDIDATES[@]} -eq 0 ]; then
    echo -e "${C_YELLOW}Nie znaleziono plików PNG/JPG w $DOWNLOADS_DIR ani ikon w instalacji.${C_RESET}"
    USE_ICON="none"
else
    echo "Znalezione pliki (wybierz numer, 0 = pomiń kopiowanie ikony):"
    i=1
    for p in "${ICON_CANDIDATES[@]}"; do
        echo "  $i) $(basename "$p")  —  $p"
        i=$((i+1))
    done
    echo ""
    read -rp "Wybierz numer ikony do skopiowania (0 = pomiń): " choice
    if [ -z "$choice" ]; then choice=0; fi
    if ! [[ "$choice" =~ ^[0-9]+$ ]]; then choice=0; fi
    if [ "$choice" -eq 0 ]; then
        echo -e "${C_BLUE}Pominięto kopiowanie ikony.${C_RESET}"
        USE_ICON="none"
    else
        idx=$((choice-1))
        if [ $idx -ge 0 ] && [ $idx -lt ${#ICON_CANDIDATES[@]} ]; then
            SRC_ICON="${ICON_CANDIDATES[$idx]}"
            DST_DIR="$INSTALL_DIR/share/gnatstudio"
            DST_ICON="$DST_DIR/gnatstudio-splash.png"
            echo "Skopiować ikonę:"
            echo "  źródło: $SRC_ICON"
            echo "  cel   : $DST_ICON"
            if ask "Potwierdzić kopiowanie ikony?" "Y"; then
                sudo mkdir -p "$DST_DIR"
                if [ -f "$DST_ICON" ]; then
                    sudo cp -a "$DST_ICON" "${DST_ICON}.bak.$(date +%s)"
                fi
                sudo cp -a "$SRC_ICON" "$DST_ICON"
                sudo chmod 644 "$DST_ICON" || true
                echo -e "${C_GREEN}✔ Ikona skopiowana do $DST_ICON${C_RESET}"
                USE_ICON="$DST_ICON"
            else
                echo -e "${C_BLUE}Pominięto kopiowanie ikony.${C_RESET}"
                USE_ICON="none"
            fi
        else
            echo -e "${C_RED}Nieprawidłowy wybór. Pomiń kopiowanie.${C_RESET}"
            USE_ICON="none"
        fi
    fi
fi

# --- KROK 7: TWORZENIE LAUNCHER WRAPPER ---
echo ""
echo -e "${C_CYAN}[7/8] Tworzenie launcher wrapper (ustawienia środowiska)...${C_RESET}"

LAUNCHER="$INSTALL_DIR/gnatstudio-launcher.sh"
echo "Tworzę wrapper: $LAUNCHER"

# wykryj potencjalne ścieżki do python site-packages i girepository
PY_SITE=$(find "$INSTALL_DIR" -type d -path "*/python*/lib/python*/*-packages" -print -quit || true)
GI_PATH=$(find "$INSTALL_DIR" -type d -path "*/girepository-1.0" -print -quit || true)
LIB_DIR="$INSTALL_DIR/lib"

sudo tee "$LAUNCHER" >/dev/null <<'EOF'
#!/bin/sh
# Launcher wrapper for GNAT Studio — sets environment so .desktop launch matches terminal launch.

INSTALL_DIR_PLACEHOLDER="__INSTALL_DIR__"

# LD_LIBRARY_PATH: prefer bundled libs
export LD_LIBRARY_PATH="$INSTALL_DIR_PLACEHOLDER/lib:$LD_LIBRARY_PATH"

# GI_TYPELIB_PATH: if present in installation
if [ -d "$INSTALL_DIR_PLACEHOLDER/lib/girepository-1.0" ]; then
    export GI_TYPELIB_PATH="$INSTALL_DIR_PLACEHOLDER/lib/girepository-1.0${GI_TYPELIB_PATH:+:}$GI_TYPELIB_PATH"
fi

# PYTHONPATH: prefer bundled site-packages if present
if [ -d "$INSTALL_DIR_PLACEHOLDER/share/gnatstudio/python/lib" ]; then
    export PYTHONPATH="$INSTALL_DIR_PLACEHOLDER/share/gnatstudio/python/lib/python3.13/site-packages${PYTHONPATH:+:}$PYTHONPATH"
fi

# XDG_DATA_DIRS: include bundled share so icons/resources are found
export XDG_DATA_DIRS="$INSTALL_DIR_PLACEHOLDER/share${XDG_DATA_DIRS:+:}$XDG_DATA_DIRS"

# Optional: point to a bundled gdk-pixbuf loaders.cache if present (avoid system mismatch)
if [ -f "$INSTALL_DIR_PLACEHOLDER/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" ]; then
    export GDK_PIXBUF_MODULE_FILE="$INSTALL_DIR_PLACEHOLDER/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
fi

# Optional: fontconfig config path (avoid "Cannot load default config file")
if [ -f "$INSTALL_DIR_PLACEHOLDER/etc/fonts/fonts.conf" ]; then
    export FONTCONFIG_PATH="$INSTALL_DIR_PLACEHOLDER/etc/fonts"
fi

# Execute real binary (forward args)
exec "$INSTALL_DIR_PLACEHOLDER/bin/gnatstudio_exe" "$@"
EOF

# zastąp placeholder rzeczywistą ścieżką
sudo sed -i "s|__INSTALL_DIR__|$INSTALL_DIR|g" "$LAUNCHER"
sudo chmod 755 "$LAUNCHER"
echo -e "${C_GREEN}✔ Wrapper utworzony: $LAUNCHER${C_RESET}"

# --- KROK 8: TWORZENIE SKRÓTU (.desktop) i URUCHOMIENIE ---
echo ""
echo -e "${C_CYAN}[8/8] Tworzenie skrótu GNOME i uruchomienie...${C_RESET}"

# wybierz ikonę do wpisu .desktop: preferuj skopiowaną, potem splash w instalacji, potem logo, potem domyślna
if [ "$USE_ICON" != "none" ] && [ -f "$USE_ICON" ]; then
    ICON_PATH="$USE_ICON"
elif [ -f "$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png" ]; then
    ICON_PATH="$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png"
elif [ -f "$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png" ]; then
    ICON_PATH="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"
else
    ICON_PATH="application-x-executable"
fi

EXEC_PATH="$LAUNCHER"
echo "Wykryty launcher (Exec):"
echo " → $EXEC_PATH"
echo "Wybrana ikona do .desktop:"
echo " → $ICON_PATH"

DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

if ask "Stworzyć ikonę programu (plik .desktop)?" "Y"; then
    sudo tee "$DESKTOP_FILE" >/dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio
Comment=Zintegrowane środowisko programistyczne Ada
Exec=$EXEC_PATH
Icon=$ICON_PATH
Terminal=false
Categories=Development;IDE;
EOF
    if command -v update-desktop-database &> /dev/null; then
        sudo update-desktop-database /usr/share/applications/ || true
    fi
    echo -e "${C_GREEN}✔ Skrót utworzony: $DESKTOP_FILE${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto tworzenie skrótu.${C_RESET}"
fi

echo ""
echo -e "${C_MAGENTA}🎉 Instalacja zakończona${C_RESET}"
echo ""

if ask "Uruchomić GNAT Studio teraz w tym terminalu (zobaczysz output)?" "Y"; then
    if [ -x "$EXEC_PATH" ]; then
        echo -e "${C_CYAN}Uruchamiam: $EXEC_PATH${C_RESET}"
        "$EXEC_PATH"
    else
        echo -e "${C_RED}Nie znaleziono pliku wykonywalnego do uruchomienia: $EXEC_PATH${C_RESET}"
    fi
else
    echo -e "${C_BLUE}Pominięto uruchomienie.${C_RESET}"
fi

echo -e "${C_GREEN}Gotowe.${C_RESET}"
