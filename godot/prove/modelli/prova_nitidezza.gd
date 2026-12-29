extends Prova
## La Yorktown si guarda da vicino (ci si decolla e ci si atterra): da lì non deve sembrare di plastilina. Due controlli su ciò che la
## rendeva molle: gli spigoli tutti arrotondati dalla luce e le tavole del ponte che non si leggevano.

const CARTELLA: String = "res://mezzi/navi/yorktown/"


func prova_spigoli_netti() -> void:
	var n: Node3D = (load(CARTELLA + "yorktown.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(n)
	var nave: MeshInstance3D = n.get_node("Vicino").find_child("Nave", true, false) as MeshInstance3D
	var dati: Array = nave.mesh.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var prima: Dictionary[Vector3i, Vector3] = {}
	var netti: Dictionary[Vector3i, bool] = {}
	for i: int in punti.size():
		var qui: Vector3i = Vector3i((punti[i] * 1000.0).round())
		if not prima.has(qui):
			prima[qui] = normali[i]
		elif prima[qui].dot(normali[i]) < 0.85:                          # due facce con la stessa punta e la luce che gira: uno spigolo vivo
			netti[qui] = true
	nota("yorktown: %d punti su uno spigolo netto, su %d" % [netti.size(), prima.size()])
	verifica(netti.size() > prima.size() / 10, "yorktown: spigoli arrotondati (%d netti su %d punti)" % [netti.size(), prima.size()])


func prova_tavole_del_ponte() -> void:
	for coda: String in ["", "_telefono"]:
		var i: Image = Image.load_from_file(ProjectSettings.globalize_path("%syorktown_ponte_colore%s.webp" % [CARTELLA, coda]))
		i.convert(Image.FORMAT_L8)
		var d: PackedByteArray = i.get_data()
		var largo: int = i.get_width()
		var somma: int = 0
		for k: int in range(largo, d.size()):
			somma += absi(d[k] - d[k - largo])
		var stacco: float = float(somma) / (d.size() - largo)             # quanto cambia il grigio da una riga alla successiva
		nota("yorktown: stacco fra le righe del ponte%s %.2f" % [coda, stacco])
		verifica(stacco > 3.0, "yorktown: il ponte%s è una tinta liscia (%.2f)" % [coda, stacco])
