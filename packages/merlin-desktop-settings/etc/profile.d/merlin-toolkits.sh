# Merlin Linux: Qt 5 and Qt 6 programs (VLC, the installer…) take their colours,
# fonts and file dialogs from the GTK settings, like GTK programs do.
if [ -z "${QT_QPA_PLATFORMTHEME:-}" ]; then
    export QT_QPA_PLATFORMTHEME=gtk3
fi
