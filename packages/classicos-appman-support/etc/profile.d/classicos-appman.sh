# classicOS – programy instalowane przez AppMan trafiają do ~/.local/bin
_classicos_bin="${XDG_BIN_HOME:-$HOME/.local/bin}"
case ":$PATH:" in
    *":$_classicos_bin:"*) ;;
    *) PATH="$_classicos_bin:$PATH"; export PATH ;;
esac
unset _classicos_bin
