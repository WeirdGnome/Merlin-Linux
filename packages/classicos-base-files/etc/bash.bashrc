# /etc/bash.bashrc – classicOS
#
# Oryginalny plik Devuan/Debian został przeniesiony (dpkg-divert) do
# /etc/bash.bashrc.devuan i jest wczytywany jako pierwszy, więc aktualizacje
# pakietu bash nadal działają. Dodatki classicOS: /etc/bash.bashrc.d/*.sh

[ -r /etc/bash.bashrc.devuan ] && . /etc/bash.bashrc.devuan

if [ -n "$PS1" ] && [ -d /etc/bash.bashrc.d ]; then
    for _classicos_rc in /etc/bash.bashrc.d/*.sh; do
        [ -r "$_classicos_rc" ] && . "$_classicos_rc"
    done
    unset _classicos_rc
fi
