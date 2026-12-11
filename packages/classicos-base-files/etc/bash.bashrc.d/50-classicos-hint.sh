# classicOS – podpowiedź wyświetlana po otwarciu terminala.
# Wyłączenie: touch ~/.config/classicos/no-terminal-hint
#         lub: export CLASSICOS_NO_HINT=1
case $- in *i*) ;; *) return 0 ;; esac
[ -t 1 ] || return 0
[ -n "$CLASSICOS_HINT_SHOWN" ] && return 0
[ -n "$CLASSICOS_NO_HINT" ] && return 0
[ -e "${XDG_CONFIG_HOME:-$HOME/.config}/classicos/no-terminal-hint" ] && return 0
export CLASSICOS_HINT_SHOWN=1
[ -x /usr/bin/classicos-hint ] && /usr/bin/classicos-hint
