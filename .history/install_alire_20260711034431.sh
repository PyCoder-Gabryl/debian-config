#!/bin/bash

# --- USTAWIENIA ---
API_URL="https://api.github.com/repos/alire-project/alire/releases/latest"
INSTALL_DIR="/usr/local/bin"
TEMP_DIR="/tmp/alire_install"

# --- FUNKCJE POMOCNICZE ---

# Funkcja do zadawania pytań Tak/Nie
ask() {
    local prompt="$1"
    local default="$2"
    local reply

    if [ "$default" = "Y" ]; then
        prompt="$prompt [Y/n] "
    else
        prompt="$prompt [y/N] "
    fi

    while true; do
        read -p "$prompt" reply
        if [ -z "$reply" ]; then
            reply=$default
        fi
        case "$reply" in
            [Yy]* ) return 0 ;;
            [Nn]* ) return 1 ;;
            * ) echo "Odpowiedz Y (Tak) lub N (Nie)." ;;
        esac
    done
}

# --- KROK 1: SPRAWDZENIE ZALEŻNOŚCI ---
echo "Sprawdzanie zależności..."
for cmd in curl unzip grep; do
    if ! command -v $cmd &> /dev/null; then
        echo "Błąd: Brak polecenia '$cmd'. Zainstaluj je używając: sudo apt install $cmd"
        exit 1
    fi
done

# --- KROK 2: WYKRYWANIE ARCHITEKTURY ---
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
elif [ "$ARCH" = "aarch64" ]; then
    ARCH_MATCH="aarch64-linux"
else
    echo "Błąd: Nieobsługiwana architektura: $ARCH"
    exit 1
fi

# --- KROK 3: POBIERANIE LINKU Z GITHUB API ---
echo "Wyszukiwanie najnowszej wersji Alire dla $ARCH..."
DOWNLOAD_URL=$(curl -s $API_URL | grep "browser_download_url.*${ARCH_MATCH}.*\.zip" | cut -d '"' -f 4)
FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$TEMP_DIR/$FILE_NAME"

if [ -z "$DOWNLOAD_URL" ]; then
    echo "Błąd: Nie udało się znaleźć linku do pobrania dla architektury $ARCH."
    exit 1
fi
echo "Znaleziono: $FILE_NAME"

mkdir -p "$TEMP_DIR"

# --- KROK 4: LOGIKA POBIERANIA ---
DO_DOWNLOAD=true
if [ -f "$LOCAL_FILE" ]; then
    if ask "Plik $FILE_NAME jest już pobrany w $TEMP_DIR. Czy chcesz pobrać ponownie?" "N"; then
        rm "$LOCAL_FILE"
    else
        DO_DOWNLOAD=false
    fi
fi

if $DO_DOWNLOAD; then
    echo "Pobieranie Alire..."
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo "Pobrano pomyślnie."
fi

# --- KROK 5: LOGIKA INSTALACJI ---
DO_INSTALL=true
if command -v alr &> /dev/null; then
    CURRENT_VER=$(alr --version | head -n 1)
    if ask "Alire jest już zainstalowane ($CURRENT_VER). Czy chcesz przeinstalować/zaktualizować?" "Y"; then
        DO_INSTALL=true
    else
        DO_INSTALL=false
    fi
fi

if $DO_INSTALL; then
    echo "Rozpakowywanie pliku..."
    unzip -q -o "$LOCAL_FILE" -d "$TEMP_DIR/extracted"
    
    # Znalezienie pliku binarnego (wewnątrz paczki zazwyczaj jest podkatalog 'bin/alr')
    BIN_PATH=$(find "$TEMP_DIR/extracted" -type f -name "alr" | head -n 1)
    
    if [ -n "$BIN_PATH" ]; then
        echo "Kopiowanie pliku 'alr' do $INSTALL_DIR (może wymagać hasła sudo)..."
        sudo cp "$BIN_PATH" "$INSTALL_DIR/alr"
        sudo chmod +x "$INSTALL_DIR/alr"
        echo "Instalacja zakończona sukcesem! (Wersja: $(alr --version | head -n 1))"
    else
        echo "Błąd: Nie znaleziono pliku binarnego 'alr' w pobranym archiwum."
        exit 1
    fi
fi

# --- KROK 6: LOGIKA KONFIGURACJI ---
if command -v alr &> /dev/null; then
    if ask "Czy chcesz teraz skonfigurować domyślny łańcuch narzędziowy (GNAT i gprbuild)?" "Y"; then
        echo "Konfigurowanie toolchainu za pomocą alr..."
        alr toolchain --select
        echo "Konfiguracja zakończona!"
    fi
fi

# Czyszczenie (opcjonalne, zakomentowane by nie tracić pobranego piku jeśli ktoś nie chce)
# rm -rf "$TEMP_DIR/extracted"
