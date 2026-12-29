extends Prova
## Le portaerei che da vicino sembravano di plastilina: le pareti piane dello scafo prendevano la luce storta (normali arrotondate
## sulle conche), e lungo il ponte restavano i denti del vecchio piano. Vale per chi ha «rivesti» nella ricetta (rivesti_nave.py).

const NAVI: Array[StringName] = [&"akagi", &"kaga"]


func prova_pareti_piane_e_orlo_pareggiato() -> void:
	for id: StringName in NAVI:
		var s: SchedaMezzo = SchedaMezzo.di(id, &"nave")
		var quota: float = float(s.grezza["ponte"]["quota"])
		var isola: Array = s.grezza["punti"]["occhi"][0]
		var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
		radice.add_child(n)
		var scafo: MeshInstance3D = n.get_node("Vicino").find_child("Nave", true, false) as MeshInstance3D
		if scafo == null:
			scafo = n.get_node("Vicino").find_child("Scafo", true, false) as MeshInstance3D
		if scafo == null:
			errori.append("%s: manca lo scafo" % id)
			continue
		var a: Array = scafo.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var luce: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var pareti: int = 0
		var storte: int = 0
		for i: int in range(0, t.size(), 3):
			var croce: Vector3 = (v[t[i + 2]] - v[t[i]]).cross(v[t[i + 1]] - v[t[i]])      # in Godot le facce girano in senso orario
			var c: Vector3 = (v[t[i]] + v[t[i + 1]] + v[t[i + 2]]) / 3.0
			var f: Vector3 = croce.normalized()
			if croce.length() < 1.0 or absf(f.x) < 0.95 or c.y < 1.5 or c.y > quota - 8.0 or absf(c.x) < 8.0:
				continue
			pareti += 1
			for k: int in 3:
				if luce[t[i + k]].dot(f) < cos(deg_to_rad(15.0)):
					storte += 1
					break
		verifica(pareti > 500, "%s: trovate solo %d facce di fianco" % [id, pareti])
		verifica(storte < pareti / 12, "%s: %d facce di fianco su %d prendono la luce storta" % [id, storte, pareti])
		var denti: int = 0
		for p: Vector3 in v:
			if p.y > quota + 0.05 and p.y < quota + 0.6 and (absf(p.x - float(isola[0])) > 9.0 or absf(p.z - float(isola[2])) > 20.0):
				denti += 1
		uguale(denti, 0, "%s: vertici che sporgono a filo del ponte" % id)
