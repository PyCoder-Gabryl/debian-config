#!/bin/bash

set -e

# --- KOLORY ---
C_RED='\e[1;31m'
C_GREEN='\e[1;32m'
C_YELLOW='\e[1;33m'
C_MAGENTA='\e[1;35m'
C_CYAN='\e[1;36m'
C_RESET='\e[0m'

# Domyślne ścieżki
INSTALL_DIR="${1:-/opt/gnatstudio}"
LAUNCHER="$INSTALL_DIR/gnatstudio-launcher.sh"
DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

# Pliki logów
ENV_LOG="/tmp/gnatstudio-env.txt"
RUN_LOG="/tmp/gnatstudio-run.log"

echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo -e "${C_MAGENTA}🔧 Testowa konfiguracja skrótu GNOME (bez ikony)${C_RESET}"
echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo ""

# Sprawdzenie, czy launcher istnieje
if [ ! -x "$LAUNCHER" ]; then
    echo -e "${C_RED}❌ Nie znaleziono pliku launcher: $LAUNCHER${C_RESET}"
    echo "Upewnij się, że główny instalator GNAT Studio został uruchomiony i utworzył ten plik."
    exit 1
fi

echo -e "${C_CYAN}Launcher: $LAUNCHER${C_RESET}"
echo "Istnieje i jest wykonywalny."
echo ""

# Budujemy komendę Exec jako sh -c '...'
# Najpierw zapisujemy środowisko, potem uruchamiamy GNAT Studio z logiem

# Eskapujemy pojedyncze cudzysłowy w ścieżkach dla sh -c '...'
escape_for_single_quotes() {
    # W naszym przypadku ścieżki są proste, ale dla bezpieczeństwa:
    printf '%s' "$1" | sed "s/'/'\\\\''/g"
}

LAUNCHER_ESC=$(escape_for_single_quotes "$LAUNCHER")
ENV_LOG_ESC=$(escape_for_single_quotes "$ENV_LOG")
RUN_LOG_ESC=$(escape_for_single_quotes "$RUN_LOG")

# Komenda wewnątrz sh -c '...'
CMD="env > '$ENV_LOG_ESC' && '$LAUNCHER_ESC' > '$RUN_LOG_ESC' 2>&1"

EXEC_LINE="sh -c \"$CMD\""

echo -e "${C_CYAN}Tworzenie pliku .desktop: $DESKTOP_FILE${C_RESET}"
echo "Linia Exec w .desktop (testowa, z logowaniem):"
echo "  $EXEC_LINE"
echo ""

# Tworzenie pliku .desktop
sudo tee "$DESKTOP_FILE" >/dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio (test)
Comment=Zintegrowane środowisko programistyczne Ada – wersja testowa z logowaniem
Exec=$EXEC_LINE
Icon=application-x-executable
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF

echo -e "${C_GREEN}✔ Plik .desktop utworzony: $DESKTOP_FILE${C_RESET}"

# Odświeżenie bazy desktopów
if command -v update-desktop-database &> /dev/null; then
    echo "Odświeżam bazę .desktop..."
    sudo update-desktop-database /usr/share/applications/ || true
fi

echo ""
echo -e "${C_MAGENTA}✅ Konfiguracja testowa zakończona.${C_RESET}"
echo ""
echo "Teraz:"
echo "  1. Wyloguj się i zaloguj ponownie LUB zrestartuj sesję GNOME."
echo "  2. Uruchom 'GNAT Studio (test)' z menu aplikacji."
echo ""
echo "Po próbie uruchomienia sprawdź:"
echo "  - środowisko:   cat $ENV_LOG"
echo "  - log błędów:   cat $RUN_LOG"
echo ""
echo "Jeśli program się nie uruchomi, wklej zawartość $RUN_LOG – na tej podstawie"
echo "dopasujemy Exec i zmienne środowiskowe tak, żeby działało z menu."