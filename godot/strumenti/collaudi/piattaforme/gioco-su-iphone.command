#!/bin/bash
# Doppio clic sul Mac: prende l'ultima versione del gioco e la mette sull'iPhone o iPad collegato col cavo.
# Sta accanto alla cartella godot-collaudi (la copia del progetto). L'app dura 7 giorni: poi si rifà doppio clic.
cd "$(dirname "$0")/godot-collaudi" || { echo "Non trovo la cartella godot-collaudi accanto a questo file."; read -r -p "Premi Invio per chiudere."; exit 1; }
echo "Prendo l'ultima versione del gioco…"
git fetch -q --depth 1 origin main && git checkout -q --detach FETCH_HEAD || echo "Niente rete: uso la versione che c'è già."
echo "Preparo e installo: la prima volta servono alcuni minuti."
if godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh "$@"; then echo; echo "Fatto: il gioco è sul telefono."; else echo; echo "Non è finita: leggi la riga qui sopra, sistema e rifai doppio clic."; fi
read -r -p "Premi Invio per chiudere."
