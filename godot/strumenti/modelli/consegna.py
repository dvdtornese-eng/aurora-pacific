"""Gli ultimi file di un mezzo: <id>.tscn, RISORSE.json e gli .import delle texture già compresse per la scheda grafica.

  python consegna.py cartella-del-mezzo ricetta.json     (non serve Blender)

Vale per navi e aerei. In RISORSE.json l'autore e la licenza vengono dalla ricetta («risorse»), mai inventati qui.
Gli .import nascono con i soli valori che contano; al primo --import Godot aggiunge il resto e l'uid, e quel file va in git.
"""
import json
import os
import sys

TSCN = '''[gd_scene load_steps=3 format=3]

[ext_resource type="PackedScene" path="{r}/{i}.glb" id="1"]
[ext_resource type="PackedScene" path="{r}/{i}_lontano.glb" id="2"]

[node name="{i}" type="Node3D"]

[node name="Vicino" parent="." instance=ExtResource("1")]

[node name="Lontano" parent="." instance=ExtResource("2")]
'''

IMPORT = '''[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="{r}/{f}"

[params]

compress/mode=2
compress/high_quality={q}
compress/normal_map={n}
mipmaps/generate=true
detect_3d/compress_to=0
'''


def consegna(cartella, ricetta):
    i = ricetta['id']
    dove = os.path.abspath(cartella)
    res = 'res://mezzi/' + dove.split('/mezzi/')[-1] if '/mezzi/' in dove else f'res://mezzi/aerei/{i}'
    with open(f'{dove}/{i}.tscn', 'w', encoding='utf-8') as f:
        f.write(TSCN.format(r=res, i=i))
    for n in sorted(os.listdir(dove)):
        if n.endswith('.webp') and not os.path.exists(f'{dove}/{n}.import'):
            with open(f'{dove}/{n}.import', 'w', encoding='utf-8') as f:
                f.write(IMPORT.format(r=res, f=n, n=1 if '_normali' in n else 0, q='true' if '_orm' in n else 'false'))
    with open(f'{dove}/RISORSE.json', 'w', encoding='utf-8') as f:
        f.write(json.dumps({'risorse': ricetta['risorse']}, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    consegna(sys.argv[1], json.load(open(sys.argv[2], encoding='utf-8')))
