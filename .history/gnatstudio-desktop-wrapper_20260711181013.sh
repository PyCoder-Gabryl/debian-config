sudo tee /opt/gnatstudio/gnatstudio-desktop-wrapper.sh >/dev/null <<'EOF'
#!/bin/bash

# Wrapper do uruchamiania GNAT Studio z menu GNOME (wersja naprawiona)

INSTALL_DIR="/opt/gnatstudio"
LAUNCHER="$INSTALL_DIR/gnatstudio-launcher.sh"

# Wymuszamy znany, stabilny motyw GTK
export GTK_THEME=Adwaita

# Jeśli istnieje bundlowany loaders.cache dla gdk-pixbuf, użyj go
if [ -f "$INSTALL_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" ]; then
    export GDK_PIXBUF_MODULE_FILE="$INSTALL_DIR/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
fi

# Opcjonalnie: wymuszenie XDG_DATA_DIRS, jeśli w instalacji jest share
if [ -d "$INSTALL_DIR/share" ]; then
    export XDG_DATA_DIRS="$INSTALL_DIR/share:$XDG_DATA_DIRS"
fi

# Uruchom launcher
exec "$LAUNCHER"
EOF

sudo chmod +x /opt/gnatstudio/gnatstudio-desktop-wrapper.sh