# Merlin Linux – podpowiedź wyświetlana po otwarciu terminala.
# Wyłączenie: touch ~/.config/merlin/no-terminal-hint
#         lub: export MERLIN_NO_HINT=1
case $- in *i*) ;; *) return 0 ;; esac
[ -t 1 ] || return 0
[ -n "$MERLIN_HINT_SHOWN" ] && return 0
[ -n "$MERLIN_NO_HINT" ] && return 0
[ -e "${XDG_CONFIG_HOME:-$HOME/.config}/merlin/no-terminal-hint" ] && return 0
export MERLIN_HINT_SHOWN=1
[ -x /usr/bin/merlin-hint ] && /usr/bin/merlin-hint
