# Merlin Linux: programs of other toolkits follow the Trinity look (merlin-toolkit-theme).
# Qt 5/6 programs take colours, fonts and icons from ~/.config/kdeglobals.
# (KDE_SESSION_VERSION only selects that file's format; KDE_FULL_SESSION stays unset, so
# xdg-open and other programs do not mistake the session for KDE Plasma.)
if [ -z "$QT_QPA_PLATFORMTHEME" ]; then
    export QT_QPA_PLATFORMTHEME=kde
    [ -n "$KDE_SESSION_VERSION" ] || export KDE_SESSION_VERSION=5
fi
# GNOME (libadwaita) programs: light or dark from GSettings, there is no desktop portal
[ -n "$ADW_DISABLE_PORTAL" ] || export ADW_DISABLE_PORTAL=1
