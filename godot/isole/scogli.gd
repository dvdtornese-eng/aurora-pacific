class_name ScogliIsole
extends Node3D
## I faraglioni e i loro scogli: blocchi di pietra veri (quelli di modelli/piante.glb) posati dove dice la mappa, in
## `scogli`, righe [x, y, z, giro, largo, alto, fondo, tipo] (misure in volte il modello; tipo 1 = scoglio in acqua). Un
## ordine di disegno per gruppo e per tipo, così chi non è inquadrato non pesa. Ciò che si urta sotto è già nelle quote
## (cuoci_midway_isole.py, `_nocciolo`). Si posano in coordinate vere.

const MAGLIE: Array[StringName] = [&"roccia", &"roccia-media"]
const GRUPPO := 2500.0                     ## lato dei riquadri in cui si raccolgono i blocchi vicini, metri


static func di(righe: Array) -> ScogliIsole:
	var nodo := ScogliIsole.new()
	nodo.name = "Scogli"
	var maglie: Array[Mesh] = [null, null]
	var radice: Node = (load("res://isole/modelli/piante.glb") as PackedScene).instantiate()
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var k: int = MAGLIE.find(StringName(f.name))
		if k >= 0:
			maglie[k] = (f as MeshInstance3D).mesh
	radice.free()
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://isole/scoglio.gdshader")
	materiale.set_shader_parameter(&"foto", load("res://isole/modelli/piante_roccia.jpg"))
	var gruppi: Dictionary[Vector3i, Array] = {}
	for r: Array in righe:
		var chiave := Vector3i(floori(r[0] / GRUPPO), floori(r[2] / GRUPPO), int(r[7]))
		if not gruppi.has(chiave):
			gruppi[chiave] = []
		gruppi[chiave].append(r)
	for chiave: Vector3i in gruppi:
		var elenco: Array = gruppi[chiave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = maglie[chiave.z]
		mm.instance_count = elenco.size()
		var centro := Vector3((chiave.x + 0.5) * GRUPPO, 0.0, (chiave.y + 0.5) * GRUPPO)
		var scatola := AABB()
		for i: int in elenco.size():
			var t: Transform3D = posa(elenco[i])
			t.origin -= centro
			mm.set_instance_transform(i, t)
			var sua: AABB = t * maglie[chiave.z].get_aabb()
			scatola = sua if i == 0 else scatola.merge(sua)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = materiale
		m.position = centro
		# da alta quota lo shader li alza insieme al mare lontano: il riquadro li contiene lo stesso
		m.custom_aabb = scatola.expand(Vector3(scatola.position.x, scatola.end.y + 900.0, scatola.position.z))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if chiave.z == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(m)
	return nodo


## dove sta un blocco: prima le misure, poi il giro, poi il posto (lo stesso conto del cuoco)
static func posa(r: Array) -> Transform3D:
	var base := Basis(Vector3.UP, r[3]) * Basis.from_scale(Vector3(r[4], r[5], r[6]))
	return Transform3D(base, Vector3(r[0], r[1], r[2]))
