#!/usr/bin/env bash
# Modelli dell'hangar dal gioco web (Meshy), convertiti per Godot.
#   prepara-hangar.sh          il capannone -> interfaccia/hangar/sala/ (sta nel repo)
#   prepara-hangar.sh aerei    anche tre aerei di prova -> uscite/aerei_prova/ (ignorata da git: mai nel repo,
#                              gli aerei veri li consegna l'area modelli in mezzi/aerei/)
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
PROGETTO="$(cd "$QUI/../.." && pwd)"
PAC="${PAC:-$PROGETTO/../app-sorgenti/aurora-squadron/pacifico}"
GT="${GT_DIR:-/tmp/gltf-transform-4.5.1}"
[ -d "$GT/node_modules/@gltf-transform/functions" ] || npm install --prefix "$GT" --no-audit --no-fund @gltf-transform/cli@4.5.1 >/dev/null
converti() { node "$QUI/converti-glb.mjs" "$GT" "$1" "$2" >/dev/null; echo "convertito $(basename "$2")"; }
converti "$PAC/src/modelli/edificio-hangar.glb" "$PROGETTO/interfaccia/hangar/sala/edificio-hangar.glb"
[ "${1:-}" = "aerei" ] || exit 0

# nome | apertura | lunghezza | altezza | dal | al  (misure vere in metri, per la scheda di prova)
DEST="$PROGETTO/uscite/aerei_prova"
for riga in "f4u|F4U-1D Corsair|12.50|10.20|4.50|1943-01-01|1945-09-02" "f6f|F6F-5 Hellcat|13.05|10.24|4.00|1943-09-01|1945-09-02" "a6m|A6M2 Zero|12.00|9.06|3.05|1941-07-01|1945-09-02"; do
  IFS='|' read -r id nome largo lungo alto dal al <<<"$riga"
  mkdir -p "$DEST/$id"
  converti "$PAC/src/modelli/giocatore-$id.glb" "$DEST/$id/$id.glb"
  converti "$PAC/src/modelli/carrello-$id.glb" "$DEST/$id/carrello.glb"
  cat > "$DEST/$id/$id.tscn" <<TSCN
[gd_scene load_steps=5 format=3]

[ext_resource type="PackedScene" path="res://uscite/aerei_prova/$id/$id.glb" id="1"]
[ext_resource type="PackedScene" path="res://uscite/aerei_prova/$id/carrello.glb" id="2"]

[sub_resource type="Animation" id="a"]
resource_name = "carrello"
length = 1.0
tracks/0/type = "position_3d"
tracks/0/path = NodePath("Carrello")
tracks/0/keys = PackedFloat32Array(0, 1, 0, 1.2, 0, 1, 1, 0, 0, 0)

[sub_resource type="AnimationLibrary" id="l"]
_data = {
&"carrello": SubResource("a")
}

[node name="$id" type="Node3D"]

[node name="Corpo" parent="." instance=ExtResource("1")]

[node name="Carrello" parent="." instance=ExtResource("2")]

[node name="Animazioni" type="AnimationPlayer" parent="."]
libraries = {
&"": SubResource("l")
}
TSCN
  cat > "$DEST/$id/scheda.json" <<JSON
{ "id": "$id", "categoria": "aereo", "nome": "$nome", "versione": 0, "misure": [$largo, $alto, $lungo],
  "scena": "res://uscite/aerei_prova/$id/$id.tscn", "dal": "$dal", "al": "$al", "licenza": "meshy",
  "triangoli": {"vicino": 0, "lontano": 0}, "texture_px": 0, "uso": "prova dell'hangar", "punti": {}, "elica_verso": 1,
  "livree": [
    {"id": "std", "nome": "STANDARD", "tinta": "", "campione": "d9d3c1"},
    {"id": "mare", "nome": "GLOSSY SEA BLUE", "tinta": "7d93b8", "campione": "7d93b8"},
    {"id": "notte", "nome": "NIGHT RAIDER", "tinta": "4c5258", "campione": "4c5258"}
  ] }
JSON
done
echo "aerei di prova in $DEST"
