extends Prova
## La sagoma da lontano (<id>_lontano.glb) deve essere lo stesso aereo del modello intero: stesso ingombro e, visto dall'alto, di fianco
## e di fronte, quasi la stessa superficie. Senza questo controllo quattro aerei restavano con le ali staccate e senza fusoliera.
## Fuori dal confronto ciò che la sagoma non ha apposta: eliche e carrello.

const LATO: int = 160                       ## punti del disegno sul lato lungo dell'aereo
const COPERTO_MIN: float = 0.90             ## quanto della figura intera deve esserci anche nella sagoma
const IN_PIU_MAX: float = 0.12              ## quanta sagoma può sporgere dalla figura intera
const INGOMBRO_SCARTO: float = 0.35         ## metri, per ogni faccia dell'ingombro (più un punto del disegno)
const SPESSO_M: float = 0.5                 ## canne, antenne e ganci più sottili di così non contano per l'ingombro
const VISTE: Array = [["dall'alto", 0, 2], ["di fianco", 2, 1], ["di fronte", 0, 1]]


## i triangoli del modello, a gruppi di tre punti, senza eliche e carrello
func _punti(via: String) -> PackedVector3Array:
	var radice_modello: Node = (load(via) as PackedScene).instantiate()
	var esce: PackedVector3Array = PackedVector3Array()
	_raccogli(radice_modello, Transform3D.IDENTITY, esce)
	radice_modello.free()
	return esce


func _raccogli(n: Node, sopra: Transform3D, esce: PackedVector3Array) -> void:
	if str(n.name).begins_with("Elica") or str(n.name).begins_with("Carrello"):
		return
	var qui: Transform3D = sopra * (n as Node3D).transform if n is Node3D else sopra
	if n is MeshInstance3D:
		esce.append_array(qui * (n as MeshInstance3D).mesh.get_faces())
	for f: Node in n.get_children():
		_raccogli(f, qui, esce)


func _ingombro(p: PackedVector3Array) -> AABB:
	var a: AABB = AABB(p[0], Vector3.ZERO)
	for v: Vector3 in p:
		a = a.expand(v)
	return a


## dove comincia e finisce la figura lungo un asse (0 = le colonne, 1 = le righe), contando solo le linee con abbastanza aereo
func _estremi(f: PackedByteArray, larga: int, asse: int, quanti: int) -> Vector2i:
	var conta: PackedInt32Array = PackedInt32Array()
	conta.resize(larga if asse == 0 else f.size() / larga)
	for i: int in f.size():
		conta[i % larga if asse == 0 else i / larga] += f[i]
	var primo: int = 0
	var ultimo: int = conta.size() - 1
	while primo < ultimo and conta[primo] < quanti:
		primo += 1
	while ultimo > primo and conta[ultimo] < quanti:
		ultimo -= 1
	return Vector2i(primo, ultimo)


## la figura vista lungo un asse: un byte per punto, 1 dove c'è aereo
func _figura(p: PackedVector3Array, u: int, v: int, dove: AABB, passo: float) -> PackedByteArray:
	var larga: int = int(dove.size[u] / passo) + 2
	var alta: int = int(dove.size[v] / passo) + 2
	var f: PackedByteArray = PackedByteArray()
	f.resize(larga * alta)
	for i: int in range(0, p.size(), 3):
		var a: Vector2 = Vector2(p[i][u] - dove.position[u], p[i][v] - dove.position[v]) / passo
		var b: Vector2 = Vector2(p[i + 1][u] - dove.position[u], p[i + 1][v] - dove.position[v]) / passo
		var c: Vector2 = Vector2(p[i + 2][u] - dove.position[u], p[i + 2][v] - dove.position[v]) / passo
		var doppia: float = (b - a).cross(c - a)
		if absf(doppia) < 1e-9:
			continue
		for y: int in range(maxi(0, floori(minf(a.y, minf(b.y, c.y)))), mini(alta, ceili(maxf(a.y, maxf(b.y, c.y))))):
			for x: int in range(maxi(0, floori(minf(a.x, minf(b.x, c.x)))), mini(larga, ceili(maxf(a.x, maxf(b.x, c.x))))):
				var q: Vector2 = Vector2(x + 0.5, y + 0.5)
				var s: float = (b - a).cross(q - a) / doppia
				var t: float = (c - b).cross(q - b) / doppia
				var r: float = (a - c).cross(q - c) / doppia
				if s >= 0.0 and t >= 0.0 and r >= 0.0:
					f[y * larga + x] = 1
	return f


func prova_la_sagoma_da_lontano_e_l_aereo_intero() -> void:
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		var base: String = "res://mezzi/aerei/%s/%s" % [tipo, tipo]
		var intero: PackedVector3Array = _punti(base + ".glb")
		var lontano: PackedVector3Array = _punti(base + "_lontano.glb")
		var dove: AABB = _ingombro(intero).merge(_ingombro(lontano))
		var passo: float = dove.get_longest_axis_size() / LATO
		var spesso: int = maxi(3, ceili(SPESSO_M / passo))
		var scarto: float = 0.0
		var detto: PackedStringArray = []
		for n: int in VISTE.size():
			var vista: Array = VISTE[n]
			var fi: PackedByteArray = _figura(intero, vista[1], vista[2], dove, passo)
			var fl: PackedByteArray = _figura(lontano, vista[1], vista[2], dove, passo)
			var larga: int = int(dove.size[vista[1]] / passo) + 2
			# larghezza e lunghezza si leggono dall'alto, l'altezza di fianco
			for asse: int in ([0, 1] if n == 0 else [1] if n == 1 else []):
				var diff: Vector2i = (_estremi(fi, larga, asse, spesso) - _estremi(fl, larga, asse, spesso)).abs()
				scarto = maxf(scarto, maxi(diff.x, diff.y) * passo)
			var tutti: int = 0
			var comuni: int = 0
			var in_piu: int = 0
			for i: int in fi.size():
				tutti += fi[i]
				comuni += fi[i] & fl[i]
				in_piu += fl[i] & (1 - fi[i])
			var coperto: float = float(comuni) / tutti
			var fuori: float = float(in_piu) / tutti
			detto.append("%s %.2f/%.2f" % [vista[0], coperto, fuori])
			verifica(coperto >= COPERTO_MIN, "%s %s: da lontano resta solo il %d%% dell'aereo" % [tipo, vista[0], coperto * 100])
			verifica(fuori <= IN_PIU_MAX, "%s %s: da lontano sporge il %d%% in più" % [tipo, vista[0], fuori * 100])
		verifica(scarto <= INGOMBRO_SCARTO + passo, "%s: l'ingombro da lontano differisce di %.2f m" % [tipo, scarto])
		print("SAGOMA %s scarto %.2f · %s" % [tipo, scarto, " · ".join(detto)])
