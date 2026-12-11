# Merlin Linux – zmienne sesji pulpitu
case ":${GTK2_RC_FILES}:" in
    *merlin*) ;;
    *) export GTK2_RC_FILES="$HOME/.gtkrc-2.0:/usr/share/merlin/gtk/gtkrc-2.0${GTK2_RC_FILES:+:$GTK2_RC_FILES}" ;;
esac
