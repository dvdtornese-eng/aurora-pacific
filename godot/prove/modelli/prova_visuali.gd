extends Prova
## 22/12, Davide: «quando facevo cambio visuale si vedevano mesh fatte male». Cinque aerei avevano una visuale dentro la lamiera e
## otto una cabina che non c'era. Qui si guarda da ogni camera attaccata all'aereo, con la maglia vera. Le foto: foto_visuali.gd

const CARTELLA: String = "res://mezzi/aerei/"
## aspettano il modello nuovo (cabina e carrello veri): quando arriva, si tolgono da qui
const SENZA_CRUSCOTTO: Array[String] = []
## fessure trovate il 22/12 e non ancora chiuse, coi raggi che passano oggi: non devono crescere, e chi le chiude toglie il nome da qui
const FIANCATE_DA_CHIUDERE: Dictionary[String, int] = { "sbd": 26, "a5m": 14, "b6n": 91, "d4y": 12 }
## cabine ancora bucate davanti, misurate il 22/12: raggi che passano la lamiera su 1435. Non devono crescere; chi rifà l'aereo toglie il nome
const BUCATE: Dictionary[String, int] = {"f4u": 8, "p51": 13, "a5m": 73, "b6n": 41, "d4y": 28, "ki21": 25, "p40": 15, "b25": 11, "ki43": 10}
## sotto il sedile e sotto le ruote: ciò che resta di altri aerei, misurato il 22/12
const SOTTO_BUCATI: Dictionary[String, int] = {}
const GOMME_CHIARE: Array[String] = ["pby"]          ## ha le ruote nei vani dello scafo: sotto c'è lo sportello
## m fra la pancia e il carico oltre i 10 cm, misurati il 22/12. Lo Zero e l'SBD hanno davvero un braccio in mezzo; gli altri sono da avvicinare nella
## scheda (punti.carichi) [DA VERIFICARE sulle foto dell'epoca]
const CARICO_STACCATO: Dictionary[String, float] = {"a6m": 0.2, "sbd": 0.14, "b6n": 0.42, "f4f": 0.25, "p40": 0.19, "b25": 0.14}
const DA_FUORI: Array[Regia.Vista] = [Regia.Vista.DORSO, Regia.Vista.ALA, Regia.Vista.MUSO, Regia.Vista.CODA]


func prova_camere_fuori_dalla_lamiera() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v)
		for vista: Regia.Vista in DA_FUORI:
			var nome: String = Regia.PUNTO[vista]
			# senza un punto suo la camera va in una posizione di ripiego: su Val e P-51 «muso» mostrava solo cielo (29/12)
			verifica(v.scheda.punti.has(Regia.PUNTO[vista]), "%s, visuale %s: manca il punto nella scheda (prove/modelli/cerca_punti)" % [id, nome])
			var p: Vector3 = v.punto(Regia.PUNTO[vista])
			var q: Dictionary[StringName, float] = campo.schermo(p, vista)
			var aria: float = campo.libero(p)
			nota("%s %s %s aria %.2f addosso %.2f sopra %.2f mezzo %.2f pieno %.2f" % [id, nome, p, aria, q[&"addosso"], q[&"sopra"], q[&"mezzo"], q[&"pieno"]])
			verifica(aria >= 0.3, "%s, visuale %s: la camera tocca la lamiera (%.2f m)" % [id, nome, aria])
			verifica(q[&"addosso"] <= 0.06, "%s, visuale %s: il %d%% dello schermo è coperto da qualcosa a meno di 70 cm" % [id, nome, roundi(q[&"addosso"] * 100)])
			verifica(q[&"sopra"] <= 0.06, "%s, visuale %s: davanti c'è l'aereo, non il cielo (%d%%)" % [id, nome, roundi(q[&"sopra"] * 100)])
			verifica(q[&"mezzo"] <= 0.5, "%s, visuale %s: il centro dello schermo è coperto (%d%%)" % [id, nome, roundi(q[&"mezzo"] * 100)])
			verifica(q[&"pieno"] >= (0.01 if vista == Regia.Vista.MUSO else 0.04), "%s, visuale %s: non si vede di essere sull'aereo" % [id, nome])
		v.free()


## Dagli occhi del pilota: guardando avanti in basso, di lato e dietro in basso c'è sempre l'abitacolo, mai il mare attraverso il pavimento;
## e la testa ha posto. Il vetro non conta come parete
func prova_cabina_chiusa() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var p: Vector3 = v.punto(&"occhi")
		var buchi: int = 0
		var raggi: int = 0
		for giu: int in [-40, -55, -70, -85]:
			for giro: int in 24:
				var dir: Vector3 = Basis(Vector3.UP, giro * TAU / 24.0) * (Basis(Vector3.RIGHT, deg_to_rad(giu)) * Vector3.FORWARD)
				raggi += 1
				buchi += int(campo.distanza(p, dir, 2.5) == INF)
		var aria: float = campo.libero(p)
		var q: Dictionary[StringName, float] = campo.schermo(p, Regia.Vista.CABINA)
		nota("%s cabina %s buchi %d/%d aria %.2f sopra %.2f pieno %.2f" % [id, p, buchi, raggi, aria, q[&"sopra"], q[&"pieno"]])
		verifica(buchi <= raggi * 0.04, "%s, cabina: in basso si vede fuori attraverso l'aereo (%d raggi su %d)" % [id, buchi, raggi])
		verifica(aria >= 0.12, "%s, cabina: qualcosa a %.2f m dagli occhi" % [id, aria])
		verifica(q[&"sopra"] <= 0.6, "%s, cabina: davanti non si vede fuori (%d%% coperto)" % [id, roundi(q[&"sopra"] * 100)])
		v.free()


## Da fuori, accanto al pilota (l'inquadratura del filmato e dell'hangar), oltre il vetro si vede l'altra fiancata da dentro, mai il cielo
## attraverso la lamiera: il 22/12 all'F4U mancava una striscia fra la fiancata e la rotaia del tettuccio
func prova_fiancate_chiuse_da_fuori() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var occhi: Vector3 = v.punto(&"occhi")
		var bucati: int = 0
		var raggi: int = 0
		for lato: float in [-1.0, 1.0]:
			var da: Vector3 = Vector3(occhi.x + lato * 1.9, occhi.y + 0.25, occhi.z)
			for iz: int in 25:
				for iy: int in 17:
					var a: Vector3 = Vector3(occhi.x, occhi.y - 0.5 + iy * 0.04, occhi.z - 0.72 + iz * 0.06)
					raggi += 1
					if campo.bucato(da, (a - da).normalized()):
						bucati += 1
		nota("%s fiancate: %d raggi su %d passano la lamiera" % [id, bucati, raggi])
		verifica(bucati <= FIANCATE_DA_CHIUDERE.get(id, raggi / 100), "%s: da fuori, accanto alla cabina, si guarda attraverso la fiancata (%d raggi su %d)" % [id, bucati, raggi])
		v.free()


## Il pilota ha davanti strumenti che si leggono: il 22/12 i pannelli erano neri e vuoti in tutti gli aerei. Si contano i quadranti che
## stanno nel campo visivo (il disegno comune ne ha sette nella prima fila) e si guarda che niente li copra tutti
func prova_strumenti_davanti_al_pilota() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var occhi: Vector3 = v.punto(&"occhi")
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var visti: Dictionary[int, bool] = {}
		for n: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			for i: int in n.mesh.get_surface_count():
				var m: Material = n.mesh.surface_get_material(i)
				if m == null or m.resource_name != "cruscotto":
					continue
				var a: Array = n.mesh.surface_get_arrays(i)
				var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for t: int in range(0, ind.size(), 3):
					for q: int in 7:                                   # i centri della prima fila, vedi disegna_cruscotto.py
						var c: Vector2 = Vector2([108, 234, 366, 512, 658, 790, 916][q], 100) / 1024.0
						if maxf(uv[ind[t]].y, maxf(uv[ind[t + 1]].y, uv[ind[t + 2]].y)) > 0.505:   # il giapponese sta nella metà di sotto
							c.y += 0.5
						var b: Vector3 = _pesi(c, uv[ind[t]], uv[ind[t + 1]], uv[ind[t + 2]])
						if minf(b.x, minf(b.y, b.z)) < 0.0:
							continue
						var p: Vector3 = v.global_transform.affine_inverse() * n.global_transform * (punti[ind[t]] * b.x + punti[ind[t + 1]] * b.y + punti[ind[t + 2]] * b.z)
						var dir: Vector3 = p - occhi
						if absf(rad_to_deg(atan2(-dir.y, -dir.z))) < 50.0 and campo.distanza(occhi, dir.normalized(), 3.0) > dir.length() - 0.05:
							visti[q] = true
		nota("%s quadranti in vista %d" % [id, visti.size()])
		if id in SENZA_CRUSCOTTO:
			verifica(visti.is_empty(), "%s adesso ha il cruscotto: togliere il nome da SENZA_CRUSCOTTO" % id)
		else:
			verifica(visti.size() >= 4, "%s, cabina: dal posto del pilota si vedono solo %d strumenti (cruscotto.py --cerca)" % [id, visti.size()])
		v.free()


## quanto pesa ogni vertice di un triangolo su un punto del piano: tutti positivi = è dentro
func _pesi(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var d: float = (b - a).cross(c - a)
	if absf(d) < 1e-12:
		return Vector3(-1, -1, -1)
	var y: float = (p - a).cross(c - a) / d
	var z: float = (b - a).cross(p - a) / d
	return Vector3(1.0 - y - z, y, z)


func _monta(id: String, ruote: bool = false) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.giri = 0.8
	a.comandi.carrello = ruote
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	return v


## La bomba appesa tocca l'aereo: sotto il Betty del 22/12 stava a 15 cm dalla pancia e sembrava volare da sola
func prova_carichi_attaccati() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v)
		for p: Vector3 in SchedaMezzo.di(StringName(id)).punti.get(&"carichi", []):
			var aria: float = campo.distanza(p + Vector3.DOWN * 3.0, Vector3.UP, 6.0) - 3.0
			nota("%s carico %s, pancia %.2f m sopra" % [id, p, aria])
			verifica(aria <= CARICO_STACCATO.get(id, 0.1), "%s: il carico appeso in %s sta a %.2f m dalla lamiera" % [id, p, aria])
		v.free()


## Dal posto del pilota, davanti e in basso, la lamiera è chiusa: nel Raiden del 22/12 fra il cruscotto e il parabrezza si vedeva il cielo,
## perché la fodera finiva prima del cofano. Una mappa dei buchi, per rifinire un modello prima di cuocerlo: strumenti/modelli/spiragli.py
func prova_dalla_cabina_non_si_passa_attraverso() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var p: Vector3 = v.punto(&"occhi")
		var buchi: int = 0
		var raggi: int = 0
		for giu: int in range(-48, 21, 2):
			for giro: int in range(-60, 61, 3):
				raggi += 1
				buchi += int(campo.trapassa(p, Basis(Vector3.UP, deg_to_rad(giro)) * (Basis(Vector3.RIGHT, deg_to_rad(giu)) * Vector3.FORWARD)))
		nota("%s cabina, raggi che passano la lamiera %d/%d" % [id, buchi, raggi])
		verifica(buchi <= BUCATE.get(id, roundi(raggi * 0.005)), "%s, cabina: davanti si vede fuori attraverso la lamiera (%d raggi su %d)" % [id, buchi, raggi])
		v.free()


## Sotto il cruscotto niente cielo: in Judy e Jill del 23/12, fra il pannello e il pavimento, si vedeva fuori in avanti (il muso non
## era foderato). Solo i due aerei corretti: negli altri lì sotto ci sono aperture già contate dalla prova qui sopra
func prova_sotto_il_cruscotto_niente_cielo() -> void:
	for id: String in ["b6n", "d4y"]:
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var p: Vector3 = v.punto(&"occhi")
		var buchi: int = 0
		var raggi: int = 0
		for giu: int in range(-46, -27, 2):
			for giro: int in range(-9, 10, 3):
				raggi += 1
				buchi += int(campo.nel_vuoto(p, Basis(Vector3.UP, deg_to_rad(giro)) * (Basis(Vector3.RIGHT, deg_to_rad(giu)) * Vector3.FORWARD)))
		nota("%s sotto il cruscotto, raggi che passano %d/%d" % [id, buchi, raggi])
		verifica(buchi <= roundi(raggi * 0.02), "%s, cabina: sotto il cruscotto si vede fuori (%d raggi su %d)" % [id, buchi, raggi])
		v.free()


## Sotto il sedile niente cielo: nel Corsair del 22/12, guardando giù accanto ai piedi, si vedeva il cassone dell'ala dal rovescio
func prova_sotto_il_sedile_niente_cielo() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var p: Vector3 = v.punto(&"occhi")
		var buchi: int = 0
		var raggi: int = 0
		for giu: int in range(-68, -49, 2):
			for giro: int in range(-45, 46, 3):
				raggi += 1
				buchi += int(campo.trapassa(p, Basis(Vector3.UP, deg_to_rad(giro)) * (Basis(Vector3.RIGHT, deg_to_rad(giu)) * Vector3.FORWARD)))
		nota("%s sotto il sedile, raggi che passano %d/%d" % [id, buchi, raggi])
		verifica(buchi <= SOTTO_BUCATI.get(id, roundi(raggi * 0.01)), "%s, cabina: guardando giù si vede fuori attraverso il fondo (%d raggi su %d)" % [id, buchi, raggi])
		v.free()


## Il pavimento non deve sembrare cielo: nel Val del 23/12 il pavimento era pieno e senza fessure, ma ci era dipinto un finestrino con le
## nuvole, e dalla cabina pareva un buco. Si guarda giù e si legge il colore della vernice colpita: chiaro e azzurrino = cielo
func prova_pavimento_non_sembra_cielo() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var tinta: String = CARTELLA + "%s/%s_colore.webp" % [id, id]
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi") or not ResourceLoader.exists(tinta):
			continue
		var v: VistaAereo = _monta(id)
		var immagini: Dictionary[String, Image] = {"vernice": (load(tinta) as Texture2D).get_image()}
		if v.scheda.grezza.has("interni"):                             # il pavimento sta nei mobili a parte, con le loro immagini
			immagini["interni"] = (load(Vestito.base_immagini(v.scheda, "interni") + "_colore.webp") as Texture2D).get_image()
		for x: Image in immagini.values():
			if x.is_compressed():
				x.decompress()
		var pezzi: Array[Dictionary] = []
		for n: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			if not n.is_visible_in_tree() or n.name in [&"Cloche", &"Manetta"]:      # i comandi sono di metallo chiaro, il pavimento è sotto
				continue
			for i: int in n.mesh.get_surface_count():
				var m: Material = n.mesh.surface_get_material(i)
				if m == null or not immagini.has(m.resource_name):          # solo l'aereo: chi ci sta seduto coprirebbe il pavimento
					continue
				var sola: ArrayMesh = ArrayMesh.new()
				var dati: Array = n.mesh.surface_get_arrays(i)
				sola.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
				pezzi.append({"rete": sola.generate_triangle_mesh(), "facce": sola.get_faces(), "dati": dati, "img": immagini[m.resource_name],
					"posa": (v.global_transform.affine_inverse() * n.global_transform)})
		var occhi: Vector3 = v.punto(&"occhi")
		var cielo: int = 0
		var raggi: int = 0
		for giu: int in range(-74, -49, 2):
			for giro: int in range(-18, 19, 3):
				var dir: Vector3 = Basis(Vector3.UP, deg_to_rad(giro)) * (Basis(Vector3.RIGHT, deg_to_rad(giu)) * Vector3.FORWARD)
				var vicino_a: float = INF
				var colore: Color = Color.BLACK
				for q: Dictionary in pezzi:
					var dentro: Transform3D = (q["posa"] as Transform3D).affine_inverse()
					var u: Dictionary = (q["rete"] as TriangleMesh).intersect_segment(dentro * occhi, dentro * (occhi + dir * 3.0))
					if u.is_empty():
						continue
					var k: int = int(u["face_index"]) * 3
					var f: PackedVector3Array = q["facce"]
					var qui: Vector3 = u["position"]
					var d: float = occhi.distance_to(q["posa"] * qui)
					if d >= vicino_a or Plane(f[k], f[k + 1], f[k + 2]).normal.dot(dentro.basis * dir) >= 0.0:
						continue
					vicino_a = d
					var tre: PackedInt32Array = q["dati"][Mesh.ARRAY_INDEX]
					var uv: PackedVector2Array = q["dati"][Mesh.ARRAY_TEX_UV]
					var b: Vector3 = Geometry3D.get_triangle_barycentric_coords(qui, f[k], f[k + 1], f[k + 2])
					var c: Vector2 = uv[tre[k]] * b.x + uv[tre[k + 1]] * b.y + uv[tre[k + 2]] * b.z
					var img: Image = q["img"]
					colore = img.get_pixel(clampi(int(fposmod(c.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(c.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
				if vicino_a < INF:
					raggi += 1
					cielo += int(colore.get_luminance() > 0.5 and colore.b >= colore.g * 0.93)        # grigio chiaro o azzurrino: le vernici di cabina sono verdi
		nota("%s pavimento color cielo %d/%d" % [id, cielo, raggi])
		verifica(cielo <= raggi * 0.1, "%s, cabina: il pavimento ha il colore del cielo (%d raggi su %d): voce «vernicia» di ritocca.py" % [id, cielo, raggi])
		v.free()


## Gomme nere: il Raiden del 22/12 le aveva grigie chiare come il portello, perché la tinta del portello copriva tutto il carrello.
## Si legge il colore nei punti più bassi delle ruote principali
func prova_pneumatici_scuri() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var tinta: String = CARTELLA + "%s/%s_colore.webp" % [id, id]
		if not ResourceLoader.exists(tinta):
			continue
		var v: VistaAereo = _monta(id, true)      ## ruote giù
		var punti: Array[Vector3] = []          ## x, y: la UV; z: l'altezza
		for n: Node in v.find_children("Carrello_?x*", "Node3D", true, false):
			var maglie: Array[Node] = n.find_children("*", "MeshInstance3D", true, false)
			if n is MeshInstance3D:
				maglie.append(n)
			for m: Node in maglie:
				var mi: MeshInstance3D = m as MeshInstance3D
				for s: int in mi.mesh.get_surface_count():
					var dati: Array = mi.mesh.surface_get_arrays(s)
					var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
					var p: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
					var tre: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
					for t: int in range(0, tre.size(), 3):          ## il centro del triangolo: sui bordi delle isole il colore è di un altro
						var q: Vector3 = mi.global_transform * ((p[tre[t]] + p[tre[t + 1]] + p[tre[t + 2]]) / 3.0)
						var c: Vector2 = (uv[tre[t]] + uv[tre[t + 1]] + uv[tre[t + 2]]) / 3.0
						punti.append(Vector3(c.x, c.y, q.y))
		v.free()
		if punti.is_empty():
			continue
		var fondo: float = INF
		for q: Vector3 in punti:
			fondo = minf(fondo, q.z)
		var img: Image = (load(tinta) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var luci: Array[float] = []
		for q: Vector3 in punti:
			if q.z < fondo + 0.04:
				var c: Color = img.get_pixel(clampi(int(fposmod(q.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(q.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
				luci.append(c.get_luminance())
		luci.sort()
		var mezzo: float = luci[luci.size() / 2]
		nota("%s pneumatici: chiaro di mezzo %.2f su %d punti" % [id, mezzo, luci.size()])
		verifica(mezzo <= 0.35 or GOMME_CHIARE.has(id), "%s: sotto le ruote il colore è chiaro (%.2f), le gomme devono essere nere" % [id, mezzo])
