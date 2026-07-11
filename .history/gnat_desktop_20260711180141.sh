sudo tee /opt/gnatstudio/gnatstudio-desktop-wrapper.sh >/dev/null <<'EOF'
#!/bin/bash

# Wrapper do uruchamiania GNAT Studio z menu GNOME
# - zapisuje środowisko
# - zapisuje stdout/stderr programu
# - uruchamia właściwy launcher

LAUNCHER="/opt/gnatstudio/gnatstudio-launcher.sh"
ENV_LOG="/tmp/gnatstudio-env.txt"
RUN_LOG="/tmp/gnatstudio-run.log"

# Zapisz środowisko
env > "$ENV_LOG"

# Uruchom launcher z logowaniem
"$LAUNCHER" > "$RUN_LOG" 2>&1
EOF