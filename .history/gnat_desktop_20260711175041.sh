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

# Domyślne ścieżki
INSTALL_DIR="${1:-/opt/gnatstudio}"
LAUNCHER="$INSTALL_DIR/gnatstudio-launcher.sh"
DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

# Ikona – domyślnie preferujemy systemową nazwę z hierarchii ikon
# (gnatstudio.png wrzuciliśmy wcześniej do /usr/share/icons/hicolor/256x256/apps/)
ICON_NAME="gnatstudio"

echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo -e "${C_MAGENTA}🔧 Konfiguracja skrótu GNOME dla GNAT Studio${C_RESET}"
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

# Sprawdzenie, czy ikona w hierarchii istnieje (opcjonalne)
ICON_PATH_SYSTEM="/usr/share/icons/hicolor/256x256/apps/${ICON_NAME}.png"
if [ -f "$ICON_PATH_SYSTEM" ]; then
    echo -e "${C_GREEN}✔ Ikona systemowa znaleziona: $ICON_PATH_SYSTEM${C_RESET}"
    ICON_USE="$ICON_NAME"
else
    # fallback: użyj pliku splash z instalacji
    ICON_FALLBACK="$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png"
    if [ -f "$ICON_FALLBACK" ]; then
        echo -e "${C_YELLOW}⚠ Ikona systemowa nieznaleziona, używam fallback: $ICON_FALLBACK${C_RESET}"
        ICON_USE="$ICON_FALLBACK"
    else
        echo -e "${C_YELLOW}⚠ Brak ikony, używam domyślnej ikony aplikacji.${C_RESET}"
        ICON_USE="application-x-executable"
    fi
fi

echo ""
echo -e "${C_CYAN}Tworzenie pliku .desktop: $DESKTOP_FILE${C_RESET}"

# Budujemy komendę Exec:
# - wymuszamy GTK_THEME=Adwaita (znane z bugów GNAT Studio przy innych motywach) [1]
# - jeśli istnieje bundlowany loaders.cache dla gdk-pixbuf, wymuszamy go w Exec
# - launcher ustawia resztę (LD_LIBRARY_PATH, XDG_DATA_DIRS, itd.)

GDK_PIXBUF_CACHE=""
if [ -f "$INSTALL_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" ]; then
    GDK_PIXBUF_CACHE="$INSTALL_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
    echo "Wykryto bundlowany loaders.cache: $GDK_PIXBUF_CACHE"
fi

# Budujemy linię Exec
if [ -n "$GDK_PIXBUF_CACHE" ]; then
    EXEC_LINE="env GTK_THEME=Adwaita GDK_PIXBUF_MODULE_FILE=$GDK_PIXBUF_CACHE $LAUNCHER"
else
    EXEC_LINE="env GTK_THEME=Adwaita $LAUNCHER"
fi

echo "Linia Exec w .desktop:"
echo "  $EXEC_LINE"
echo ""

# Tworzenie pliku .desktop
sudo tee "$DESKTOP_FILE" >/dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio
Comment=Zintegrowane środowisko programistyczne Ada
Exec=$EXEC_LINE
Icon=$ICON_USE
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF

echo -e "${C_GREEN}✔ Plik .desktop utworzony: $DESKTOP_FILE${C_RESET}"

# Odświeżenie bazy desktopów i ikon
if command -v update-desktop-database &> /dev/null; then
    echo "Odświeżam bazę .desktop..."
    sudo update-desktop-database /usr/share/applications/ || true
fi

if command -v gtk-update-icon-cache &> /dev/null; then
    echo "Odświeżam cache ikon (hicolor)..."
    sudo gtk-update-icon-cache /usr/share/icons/hicolor || true
fi

echo ""
echo -e "${C_MAGENTA}✅ Konfiguracja skrótu GNOME zakończona.${C_RESET}"
echo ""
echo "Teraz:"
echo "  - wyloguj się i zaloguj ponownie LUB"
echo "  - przynajmniej zrestartuj GNOME Shell (Alt+F2 → 'r' → Enter, jeśli używasz X11)"
echo ""
echo "Po tym GNAT Studio powinien być widoczny w menu i uruchamialny bez crasha."
echo "Jeśli nadal będzie się wywalał, daj znać – przygotujemy wersję testową .desktop, która zapisze środowisko i log błędu."