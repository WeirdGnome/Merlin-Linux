# /etc/bash.bashrc – Merlin Linux
#
# Oryginalny plik Devuan/Debian został przeniesiony (dpkg-divert) do
# /etc/bash.bashrc.devuan i jest wczytywany jako pierwszy, więc aktualizacje
# pakietu bash nadal działają. Dodatki Merlin Linux: /etc/bash.bashrc.d/*.sh

[ -r /etc/bash.bashrc.devuan ] && . /etc/bash.bashrc.devuan

if [ -n "$PS1" ] && [ -d /etc/bash.bashrc.d ]; then
    for _merlin_rc in /etc/bash.bashrc.d/*.sh; do
        [ -r "$_merlin_rc" ] && . "$_merlin_rc"
    done
    unset _merlin_rc
fi
