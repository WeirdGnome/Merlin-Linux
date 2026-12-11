# Merlin Linux – programy instalowane przez AppMan trafiają do ~/.local/bin
_merlin_bin="${XDG_BIN_HOME:-$HOME/.local/bin}"
case ":$PATH:" in
    *":$_merlin_bin:"*) ;;
    *) PATH="$_merlin_bin:$PATH"; export PATH ;;
esac
unset _merlin_bin
