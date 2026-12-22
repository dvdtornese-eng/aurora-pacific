"""Gli ultimi file di un mezzo: <id>.tscn, RISORSE.json e gli .import delle texture già compresse per la scheda grafica.

  python consegna.py cartella-del-mezzo ricetta.json     (non serve Blender)

Vale per navi, aerei ed edifici. In RISORSE.json l'autore e la licenza vengono dalla ricetta («risorse»), mai inventati qui.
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
compress/high_quality=false
compress/normal_map={n}
mipmaps/generate=true
detect_3d/compress_to=0
'''


# un edificio ha anche la rovina: la mostra mezzi/viste/vista_terra.gd quando la simulazione lo dà per distrutto
ROVINA = ('''[ext_resource type="PackedScene" path="{r}/{i}_rovina.glb" id="3"]
''', '''
[node name="Rovina" parent="." instance=ExtResource("3")]
''')


def scena(res, i, con_rovina):
    t = TSCN
    if con_rovina:
        t = t.replace('load_steps=3', 'load_steps=4').replace('id="2"]\n', 'id="2"]\n' + ROVINA[0]) + ROVINA[1]
    return t.format(r=res, i=i)


def consegna(cartella, ricetta):
    i = ricetta['id']
    dove = os.path.abspath(cartella)
    res = 'res://mezzi/' + dove.split('/mezzi/')[-1] if '/mezzi/' in dove else f"res://mezzi/{'navi' if ricetta.get('categoria') == 'nave' else 'aerei'}/{i}"
    with open(f'{dove}/{i}.tscn', 'w', encoding='utf-8') as f:
        f.write(scena(res, i, os.path.exists(f'{dove}/{i}_rovina.glb')))
    for n in sorted(os.listdir(dove)):
        if n.endswith('.webp') and not os.path.exists(f'{dove}/{n}.import'):
            with open(f'{dove}/{n}.import', 'w', encoding='utf-8') as f:
                f.write(IMPORT.format(r=res, f=n, n=1 if '_normali' in n else 0))
    with open(f'{dove}/RISORSE.json', 'w', encoding='utf-8') as f:
        f.write(json.dumps({'risorse': ricetta['risorse']}, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    consegna(sys.argv[1], json.load(open(sys.argv[2], encoding='utf-8')))
