extends Prova
## Quanto costano piante, case e ombre al telefono, a parità di aspetto: le fotografie delle celle vicine stanno in un ordine a
## quartiere (e nessun albero manca o si vede due volte), la canna si spegne in quota, chi non si vede non legge texture e le
## fotografie lontane si disegnano solo dove hanno qualcosa.

## posti bassi su boschi, palmeti e campi; il secondo passo è un volo di 300 m, che butta celle vecchie e ne costruisce di nuove
const POSTI: Dictionary[String, Vector3] = {
	"oahu": Vector3(300, 60, -2600), "luzon": Vector3(500, 80, 700), "guadalcanal": Vector3(-18000, 300, 24000),
}
const CAMPI_DI_CANNA := Vector2(1900, 9500)
const SPECIE: Array[Array] = [[&"albero", &"albero-lontano", [&"albero", &"albero-media"]], [&"palma", &"palma-lontana", [&"palma", &"palma-media"]]]


func _monta(id: String) -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	radice.add_child(n)
	n.set_process(false)
	n.imposta_mappa(id)
	n.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	return n


func _piante(isole: Isole) -> VegetazioneAlta:
	return isole.find_children("*", "VegetazioneAlta", true, false)[-1] as VegetazioneAlta


func _vola(veg: VegetazioneAlta, occhio: Vector3) -> void:
	veg._primo_giro = true
	veg.aggiorna(occhio)


func prova_foto_lontane_a_quartiere() -> void:
	for id: String in POSTI:
		var isole: Isole = _monta(id)
		var veg: VegetazioneAlta = _piante(isole)
		var posto: Vector3 = POSTI[id]
		var occhio := Vector3(posto.x + 300.0, isole.quota(posto.x + 300.0, posto.z) + posto.y, posto.z)
		_vola(veg, Vector3(posto.x, isole.quota(posto.x, posto.z) + posto.y, posto.z))
		_vola(veg, occhio)
		var fino: float = veg._materiali[&"albero-lontano"].get_shader_parameter(&"blocco_fino")
		vicino(fino, float(veg._scelta[1]) + VegetazioneAlta.CELLA * 0.7, 0.01, "%s: le fotografie arrivano dove arrivavano" % id)
		# cella (dal centro scritto nelle fotografie) e specie -> posti delle sue fotografie
		var foto: Dictionary[Vector3i, Dictionary] = {}
		var inizio: Dictionary[Vector3i, float] = {}
		var quota_centro: Dictionary[Vector3i, float] = {}
		var ordini: int = 0
		var persi: int = 0
		for q: Vector2i in veg._blocchi:
			var nodo: Node3D = veg._blocchi[q]
			for m: MultiMeshInstance3D in nodo.get_children():
				ordini += 1
				var specie: int = 0 if m.material_override == veg._materiali[&"albero-lontano"] else 1
				verifica(m.multimesh.use_custom_data and m.material_override == veg._materiali[SPECIE[specie][1]], "%s: ordine del quartiere %s" % [id, q])
				var centro_ordine: Vector3 = nodo.position + m.custom_aabb.get_center()
				var b: PackedFloat32Array = m.multimesh.buffer
				for i: int in range(0, b.size(), 20):
					var p := Vector3(b[i + 3], b[i + 7], b[i + 11]) + nodo.position
					var c := Vector3(p.x + b[i + 16], b[i + 18], p.z + b[i + 17])
					var cella := Vector2i(floori(c.x / VegetazioneAlta.CELLA), floori(c.z / VegetazioneAlta.CELLA))
					var chiave := Vector3i(cella.x, cella.y, specie)
					if not foto.has(chiave):
						foto[chiave] = {}
					foto[chiave][Vector2i(roundi(p.x * 4.0), roundi(p.z * 4.0))] = true
					inizio[chiave] = b[i + 19]
					quota_centro[chiave] = c.y
					# aperta per lo shader = dentro l'ordine per il motore, e dentro la sua scatola
					var d: float = occhio.distance_to(c)
					if d >= b[i + 19] and d <= fino and (occhio.distance_to(centro_ordine) > m.visibility_range_end or not m.custom_aabb.has_point(p - nodo.position)):
						persi += 1
		uguale(persi, 0, "%s: fotografie aperte che il motore scarterebbe" % id)
		var celle_con_foto: int = 0
		var sbagliate: int = 0
		var buchi: int = 0
		var viste: int = 0
		for c: Vector2i in veg._celle:
			var piante: Dictionary[StringName, Array] = veg.piante_della_cella(c)
			var con: bool = false
			for specie: int in 2:
				var attese: Array = piante[SPECIE[specie][0]]
				var chiave := Vector3i(c.x, c.y, specie)
				if attese.is_empty():
					sbagliate += int(foto.has(chiave))
					continue
				con = true
				var posti: Dictionary = foto.get(chiave, {})
				for una: Array in attese:
					var p: Vector3 = una[0]
					sbagliate += int(not posti.has(Vector2i(roundi(p.x * 4.0), roundi(p.z * 4.0))))
				viste += attese.size()
				# il modello finisce dove comincia la fotografia: mai un buco, al più un metro in comune
				var modello: float = 0.0
				var quota: float = 0.0
				for m: MultiMeshInstance3D in veg._celle[c].get_children():
					for nome: StringName in SPECIE[specie][2]:
						if m.material_override == veg._materiali[nome]:
							modello = maxf(modello, m.visibility_range_end)
							quota = m.custom_aabb.get_center().y
				var da: float = inizio.get(chiave, 1e9)
				buchi += int(da > modello or modello - da > 1.5 or absf(quota_centro.get(chiave, 1e9) - quota) > 0.1)
			celle_con_foto += int(con)
		var in_tutto: int = 0
		for chiave: Vector3i in foto:
			in_tutto += foto[chiave].size()
			sbagliate += int(not veg._celle.has(Vector2i(chiave.x, chiave.y)))
		uguale(sbagliate, 0, "%s: ogni albero delle celle accese ha la sua fotografia, e non ne restano di vecchie" % id)
		uguale(buchi, 0, "%s: celle in cui modello e fotografia non si toccano" % id)
		verifica(viste > 200 and in_tutto > 200, "%s: fotografie guardate %d" % [id, viste])
		verifica(ordini > 0 and ordini <= veg._blocchi.size() * 2 and ordini * 3 < celle_con_foto,
				"%s: %d ordini per le fotografie di %d celle" % [id, ordini, celle_con_foto])
		nota("%s: fotografie di %d celle in %d ordini di disegno (erano uno per cella e specie)" % [id, celle_con_foto, ordini])
		# da molto in alto non resta niente
		_vola(veg, Vector3(occhio.x, 9000.0, occhio.z))
		verifica(veg._blocchi.is_empty() and veg._foto_celle.is_empty() and veg._radenti.is_empty(), "%s: da 9.000 m restano %d quartieri di fotografie" % [id, veg._blocchi.size()])
		isole.free()


func prova_canna_spenta_in_quota() -> void:
	var isole: Isole = _monta("oahu")
	var veg: VegetazioneAlta = _piante(isole)
	var suolo: float = isole.quota(CAMPI_DI_CANNA.x, CAMPI_DI_CANNA.y)
	var sfuma: float = veg._materiali[&"canna"].get_shader_parameter(&"sfuma")
	for alto: float in [4.0, 60.0, 400.0]:
		var occhio := Vector3(CAMPI_DI_CANNA.x, suolo + alto, CAMPI_DI_CANNA.y)
		_vola(veg, occhio)
		var accesi: int = 0
		var spenti: int = 0
		var persi: int = 0
		for c: Vector2i in veg._celle:
			for m: MultiMeshInstance3D in veg._celle[c].get_children():
				if m.material_override != veg._materiali[&"canna"]:
					continue
				accesi += int(m.visible)
				spenti += int(not m.visible)
				if m.visible:
					continue
				var b: PackedFloat32Array = m.multimesh.buffer
				for i: int in range(0, b.size(), 16):
					persi += int(occhio.distance_to(Vector3(b[i + 3], b[i + 7], b[i + 11]) + veg._celle[c].position) < sfuma)
		uguale(persi, 0, "da %.0f m: cespi che si vedrebbero in un gruppo spento" % alto)
		if alto < 100.0:
			verifica(accesi > 0, "da %.0f m la canna c'è (%d gruppi)" % [alto, accesi])
		else:
			verifica(accesi == 0 and spenti > 4, "da %.0f m nessun gruppo di canna si disegna (%d accesi, %d spenti)" % [alto, accesi, spenti])
		nota("canna da %.0f m: %d gruppi disegnati, %d spenti" % [alto, accesi, spenti])
	isole.free()


## il rettangolo disegnato di ogni fotografia lontana contiene tutto ciò che supera la soglia dello shader, anche nelle copie piccole
func prova_ritagli_delle_foto() -> void:
	for nome: String in PianteIsole.RITAGLI:
		var foto: Image = _immagine("res://isole/texture/%s.png" % nome)
		var lato: int = foto.get_height()
		for meta: int in 2:
			var r: Vector4 = PianteIsole.RITAGLI[nome][meta]
			var fuori: int = _fuori(foto.get_region(Rect2i(meta * lato, 0, lato, lato)), Rect2(r.x, r.y, r.z - r.x, r.w - r.y), 0.3)
			uguale(fuori, 0, "%s, foto %d: punti pieni fuori dal ritaglio" % [nome, meta])
			var area: float = (r.z - r.x) * (r.w - r.y)
			verifica(area < (0.6 if nome == "palma_lontana" else 0.98), "%s, foto %d: si disegna il %.0f%% del cartoncino" % [nome, meta, area * 100.0])
			nota("%s, foto %d: si disegna il %.0f%% dei pixel di prima" % [nome, meta, area * 100.0])
	var canna: Image = _immagine("res://isole/texture/oahu_canna.png")
	uguale(_fuori(canna, Rect2(0.0, 1.0 - VegetazioneAlta.CIMA_CANNA, 1.0, VegetazioneAlta.CIMA_CANNA), 0.1), 0, "canna: foglie sopra dove si ferma il cartoncino")
	# e il ritaglio arriva ai materiali
	var isole: Isole = _monta("oahu")
	var veg: VegetazioneAlta = _piante(isole)
	for coppia: Array in [[&"albero-lontano", "albero_lontano"], [&"albero-quartiere", "albero_lontano"], [&"palma-lontana", "palma_lontana"],
			[&"palma-quartiere", "palma_lontana"]]:
		uguale(veg._materiali[coppia[0]].get_shader_parameter(&"ritaglio_lato"), PianteIsole.RITAGLI[coppia[1]][0], "%s: ritaglio" % coppia[0])
		uguale(veg._materiali[coppia[0]].get_shader_parameter(&"ritaglio_sopra"), PianteIsole.RITAGLI[coppia[1]][1], "%s: ritaglio da sopra" % coppia[0])
	vicino(veg._materiali[&"canna"].get_shader_parameter(&"cima"), VegetazioneAlta.CIMA_CANNA, 0.001, "la canna si ferma dove finisce la foto")
	isole.free()


func _immagine(via: String) -> Image:
	var i: Image = (load(via) as Texture2D).get_image()
	if i.is_compressed():
		i.decompress()
	i.convert(Image.FORMAT_RGBA8)
	return i


## quanti riquadri della foto (intera e nelle copie fino a 16 volte più piccole) sono più pieni della soglia e stanno fuori da `dentro`
func _fuori(foto: Image, dentro: Rect2, soglia: float) -> int:
	var lato: int = foto.get_width()
	var byte: PackedByteArray = foto.get_data()
	var quanti: int = 0
	for livello: int in 5:
		var passo: int = 1 << livello
		for y: int in lato / passo:
			for x: int in lato / passo:
				var p: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) * passo / lato
				if dentro.has_point(p):
					continue
				var somma: int = 0
				for j: int in passo:
					for i: int in passo:
						somma += byte[((y * passo + j) * lato + x * passo + i) * 4 + 3]
				quanti += int(somma > soglia * 255.0 * passo * passo)
	return quanti


## senza scheda grafica gli shader non girano: si guarda che le letture di texture stiano dopo il controllo di chi è chiuso
func prova_chi_non_si_vede_non_legge() -> void:
	for caso: Array in [["pianta", "if (resta > 0.0) {", ["luce_cielo(", "aria_verso(", "sole_tra_nuvole("]],
			["casa", "if (resta > 0.0) {", ["luce_cielo(", "aria_verso(", "sole_tra_nuvole("]],
			["ombra_terra", "if (dist < sfuma ", ["quota_di(", "aria_verso(", "sole_tra_nuvole("]]]:
		var testo: String = FileAccess.get_file_as_string("res://isole/%s.gdshader" % caso[0])
		var vertice: String = testo.get_slice("void vertex()", 1).get_slice("void fragment()", 0)
		uguale(vertice.count(caso[1]), 1, "%s: il controllo c'è" % caso[0])
		uguale(vertice.count("VERTEX = vec3(0.0);"), 1, "%s: chi è chiuso si riduce a un punto" % caso[0])
		for lettura: String in caso[2]:
			verifica(not vertice.get_slice(caso[1], 0).contains(lettura) and vertice.get_slice(caso[1], 1).count(lettura) == 1,
					"%s: «%s» solo per chi si vede" % [caso[0], lettura])
