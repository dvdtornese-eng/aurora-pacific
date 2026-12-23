extends Prova
## Oahu (7 dicembre 1941) senza scheda grafica: contratto, quote note, punti delle missioni su terra o mare giusti, piste
## piatte, mappa larga e aree fitte d'accordo, piante solo dove possono stare, triangoli, pesi e memoria liberata.

const DATI := "res://isole/dati/oahu/"
const MISSIONI := "res://dati/campagna/missioni/"


func _monta(profilo: String = "mobile") -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	n.imposta_mappa("oahu")
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


func _json(via: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(via))


func _vegetazione(isole: Isole) -> VegetazioneAlta:
	return isole.find_children("*", "VegetazioneAlta", true, false)[0] as VegetazioneAlta


func _terreno(isole: Isole) -> TerrenoAlto:
	return isole.find_children("*", "TerrenoAlto", true, false)[0] as TerrenoAlto


## la quota più alta entro `raggio` metri
func _cima(isole: Isole, x: float, z: float, raggio: float) -> float:
	var alta: float = -100.0
	var dx: float = -raggio
	while dx <= raggio:
		var dz: float = -raggio
		while dz <= raggio:
			alta = maxf(alta, isole.quota(x + dx, z + dz))
			dz += 16.0
		dx += 16.0
	return alta


func prova_la_mappa_rispetta_il_contratto() -> void:
	var m: Dictionary = _json("res://dati/mappe/oahu.json")
	for campo: String in ["id", "rettangolo", "passo", "quota_min", "quota_max", "file", "piste", "punti", "lati"]:
		verifica(m.has(campo), "in oahu.json manca «%s»" % campo)
	uguale(GrigliaQuote.leggi("res://dati/mappe/" + String(m["file"])).size(), int(m["lati"][0]) * int(m["lati"][1]) * 2,
			"oahu.bin: due byte per campione")
	vicino(float(m["lati"][0]) * float(m["passo"]), m["rettangolo"][2], 0.01, "passo e lati coprono il rettangolo")
	uguale(m["rettangolo"][2], m["rettangolo"][3], "il rettangolo è quadrato (lo vuole la mappa dei frangenti)")
	# simulazione e disegno vedono la stessa terra
	var sim := MondoSim.new()
	sim.apri("oahu")
	var isole: Isole = _monta()
	for p: Vector2 in [Vector2(0, 0), Vector2(-10650, -2580), Vector2(8150, 13300), Vector2(-7000, 9000), Vector2(-20000, 24000)]:
		vicino(sim.quota_suolo(p.x, p.y), maxf(isole.quota(p.x, p.y), 0.0), 0.05, "simulazione e disegno in %s" % p)


func prova_le_quote_note() -> void:
	var isole: Isole = _monta()
	vicino(isole.quota(0.0, 0.0), 255.0, 0.5, "Wheeler Field sta a 255 m")
	vicino(_cima(isole, -10650.0, -2580.0, 500.0), 1220.0, 40.0, "monte Kaala")
	vicino(_cima(isole, 23640.0, 24740.0, 350.0), 215.0, 30.0, "Diamond Head (232 m veri; a 32 m di passo la cresta si smussa)")
	verifica(_cima(isole, 25700.0, 14300.0, 1200.0) > 750.0, "le creste dei Koolau sopra Honolulu passano i 750 m")
	vicino(isole.quota(1630.0, -2150.0), 287.0, 20.0, "Wahiawa, sull'altopiano")
	verifica(isole.quota(-30000.0, 0.0) <= -59.0, "fuori mappa è mare aperto")
	# il bassofondo davanti a Ewa e la scarpata
	var basso: int = 0
	for z: int in range(20900, 22000, 60):
		var q: float = isole.quota(-3000.0, z)
		basso += 1 if q < -0.3 and q > -6.0 else 0
	verifica(basso >= 5, "davanti a Ewa c'è il bassofondo corallino (%d campioni su 19)" % basso)
	verifica(isole.quota(-3000.0, 24000.0) < -30.0, "al largo di Ewa è fondo")


func prova_i_punti_delle_missioni_stanno_al_posto_giusto() -> void:
	var isole: Isole = _monta()
	var uno: Dictionary = _json(MISSIONI + "op1-m1.json")
	var due: Dictionary = _json(MISSIONI + "op1-s1.json")
	for m: Dictionary in [uno, due]:
		for b: Dictionary in m.get("bersagli", []):
			var q: float = isole.quota(b["pos"][0], b["pos"][1])
			if b["tipo"] == "corazzata_in_porto":
				verifica(q < -5.0, "%s: «%s» è una nave, sta in acqua fonda (%.1f m)" % [m["id"], b["id"], q])
			else:
				verifica(q > 0.6, "%s: il bersaglio «%s» sta sulla terra (%.1f m)" % [m["id"], b["id"], q])
		for c: Dictionary in m.get("contraerea", []):
			verifica(c.has("nave") or isole.quota(c["pos"][0], c["pos"][1]) > 0.6, "%s: la batteria «%s» sta sulla terra" % [m["id"], c["id"]])
		for n: Dictionary in m.get("navi", []):
			verifica(isole.quota(n["pos"][0], n["pos"][2]) < -20.0, "%s: la nave «%s» parte in mare" % [m["id"], n["id"]])
	for nome: String in ["wheeler", "wahiawa", "haleiwa", "ewa", "porto", "batteria"]:
		var v: Array = uno["punti"][nome]
		verifica(isole.quota(v[0], v[2]) > 0.6, "op1-m1: il punto «%s» sta sulla terra (%.1f m)" % [nome, isole.quota(v[0], v[2])])
	for nome: String in ["ewa", "ford", "pearlcity"]:
		var v: Array = due["punti"][nome]
		verifica(isole.quota(v[0], v[2]) > 0.6, "op1-s1: il punto «%s» sta sulla terra (%.1f m)" % [nome, isole.quota(v[0], v[2])])
	# «barbers» è un punto di rotta in volo, da coordinate arrotondate: la costa vera (il faro) passa poco più a nord
	var faro: Array = due["punti"]["barbers"]
	verifica(isole.quota(faro[0], faro[2] - 300.0) > 0.6, "op1-s1: il punto «barbers» è a meno di 300 m dalla terra")
	verifica(isole.quota(due["giocatore"]["pos"][0], due["giocatore"]["pos"][2]) < -20.0, "op1-s1 comincia sul mare")
	# i decolli: il giocatore e il capo partono sul prato di Wheeler, pochi metri sopra
	for p: Array in [uno["giocatore"]["pos"], uno["gruppi"][0]["pos"]]:
		var sopra: float = float(p[1]) - isole.quota(p[0], p[2])
		verifica(sopra > 4.0 and sopra < 12.0, "decollo da Wheeler a %.1f m dal prato" % sopra)


func prova_le_piste_sono_piatte() -> void:
	var isole: Isole = _monta()
	var piste: Array = isole.mappa["piste"]
	verifica(piste.size() <= 10, "lo shader disegna al massimo 10 rettangoli (%d)" % piste.size())
	for p: Dictionary in piste:
		var c := Vector2(p["centro"][0], p["centro"][1])
		var d := Vector2(p["direzione"][0], p["direzione"][1])
		var peggio: float = 0.0
		var u: float = -float(p["lunghezza"]) / 2.0
		while u <= float(p["lunghezza"]) / 2.0:
			for v: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				var q: Vector2 = c + d * u + Vector2(-d.y, d.x) * v * float(p["larghezza"])
				peggio = maxf(peggio, absf(isole.quota(q.x, q.y) - float(p["quota"])))
			u += 20.0
		verifica(peggio < 0.6, "«%s» è piatta a %.0f m (scarto massimo %.2f m)" % [p["nome"], p["quota"], peggio])


func prova_le_aree_fitte_continuano_la_mappa_larga() -> void:
	var m: Dictionary = _json("res://dati/mappe/oahu.json")
	var info: Dictionary = _json(DATI + "isole.json")
	var largo := Image.new()
	largo.load_webp_from_buffer(FileAccess.get_file_as_bytes(DATI + "albedo_largo.webp"))
	for nome: String in info["aree"]:
		var a: Dictionary = info["aree"][nome]
		var area := Image.new()
		area.load_webp_from_buffer(FileAccess.get_file_as_bytes(DATI + "albedo_%s.webp" % nome))
		var lato: int = roundi(float(a["lati"][0]) * float(a["passo"]) / float(m["passo"]))
		area.resize(lato, lato, Image.INTERPOLATE_LANCZOS)
		var i0: int = roundi((float(a["x0"]) - float(m["rettangolo"][0])) / float(m["passo"]))
		var j0: int = roundi((float(a["z0"]) - float(m["rettangolo"][1])) / float(m["passo"]))
		var somma: float = 0.0
		var conta: int = 0
		for k: int in range(0, lato, 2):
			for q: Vector2i in [Vector2i(k, 1), Vector2i(k, lato - 2), Vector2i(1, k), Vector2i(lato - 2, k)]:
				var c: Color = area.get_pixel(q.x, q.y)
				var g: Color = largo.get_pixel(i0 + q.x, j0 + q.y)
				somma += absf(c.r - g.r) + absf(c.g - g.g) + absf(c.b - g.b)
				conta += 3
		var scarto: float = somma / conta * 255.0
		verifica(scarto < 9.0, "ai bordi dell'area «%s» i colori sono quelli della mappa larga (scarto medio %.1f su 255)" % [nome, scarto])
		# le aree stanno sui multipli del riquadro più grande che le usa, se no il confine passa dentro una piastrella
		vicino(fposmod(float(a["x0"]) - float(m["rettangolo"][0]), 2048.0), 0.0, 0.1, "«%s» allineata in x" % nome)
		vicino(fposmod(float(a["z0"]) - float(m["rettangolo"][1]), 2048.0), 0.0, 0.1, "«%s» allineata in z" % nome)


func prova_piante_solo_dove_possono_stare() -> void:
	var isole: Isole = _monta("high")
	var veg: VegetazioneAlta = _vegetazione(isole)
	var piste: Array = isole.mappa["piste"]
	var male: Dictionary[String, int] = {"mare": 0, "pista": 0, "canna alta": 0, "gigante": 0}
	var quante: Dictionary[StringName, int] = {}
	# attorno a Wheeler, sul campo di Ewa e le canne vicine, sulle rive del porto, a Haleiwa
	for posto: Vector2 in [Vector2(0, 0), Vector2(400, -250), Vector2(-1100, 17000), Vector2(-3900, 18450), Vector2(8150, 13300),
			Vector2(9600, 17000), Vector2(-6300, -13200), Vector2(1630, -2150), Vector2(-6900, 20500)]:
		var mezzo := Vector2i(floori(posto.x / VegetazioneAlta.CELLA), floori(posto.y / VegetazioneAlta.CELLA))
		for dz: int in range(-2, 3):
			for dx: int in range(-2, 3):
				var cella: Dictionary[StringName, Array] = veg.piante_della_cella(mezzo + Vector2i(dx, dz))
				for nome: StringName in cella:
					quante[nome] = quante.get(nome, 0) + cella[nome].size()
					for pianta: Array in cella[nome]:
						var p: Vector3 = pianta[0]
						if isole.quota(p.x, p.z) < 0.5:
							male["mare"] += 1
						if nome == &"canna" and float(pianta[3]) > VegetazioneAlta.CANNA_MASSIMA:
							male["canna alta"] += 1
						if nome != &"canna" and float(pianta[3]) * 11.2 > 18.0 and nome != &"cesp-media":
							male["gigante"] += 1
						for pista: Dictionary in piste:
							var rel := Vector2(p.x - float(pista["centro"][0]), p.z - float(pista["centro"][1]))
							var d := Vector2(pista["direzione"][0], pista["direzione"][1])
							if absf(rel.dot(d)) < float(pista["lunghezza"]) / 2.0 + 8.0 and absf(rel.dot(Vector2(-d.y, d.x))) < float(pista["larghezza"]) / 2.0 + 8.0:
								male["pista"] += 1
	for voce: String in male:
		uguale(male[voce], 0, "piante: %s" % voce)
	verifica(quante[&"canna"] > 2000 and quante[&"albero"] > 500, "attorno alle basi ci sono canna e alberi (%s)" % quante)
	# stesso posto, stesse piante
	verifica(str(veg.piante_della_cella(Vector2i(-31, 144))) == str(veg.piante_della_cella(Vector2i(-31, 144))), "le piante non cambiano da un volo all'altro")


func prova_il_terreno_sta_nei_triangoli() -> void:
	var camera := Camera3D.new()
	radice.add_child(camera)
	for profilo: String in ["high", "mobile"]:
		var isole: Isole = _monta(profilo)
		isole.imposta_camera(camera)
		var terreno: TerrenoAlto = _terreno(isole)
		var peggio: int = 0
		var piastrelle: int = 0
		for vero: Vector3 in [Vector3(620, 315, -340), Vector3(-300, 1180, -2200), Vector3(6200, 1500, 6200), Vector3(-3950, 36, 18470),
				Vector3(-11500, 460, 22000), Vector3(30500, 420, 7000), Vector3(-10000, 1500, -2000), Vector3(0, 4000, 9000)]:
			Mondo.metti_origine(vero)
			camera.position = Mondo.in_scena(vero)
			terreno.aggiorna(vero)
			var c: Vector2i = terreno.conta()
			peggio = maxi(peggio, c.y)
			piastrelle = maxi(piastrelle, c.x)
			verifica(c.x > 20, "da %s il terreno c'è (%d piastrelle)" % [vero, c.x])
		# tutto attorno: la camera ne inquadra meno di metà
		var tetto: int = 800000 if profilo == "high" else 300000
		verifica(peggio < tetto, "terreno %s: %d triangoli tutto attorno, tetto %d" % [profilo, peggio, tetto])
		verifica(piastrelle < 700, "terreno %s: %d piastrelle (chiamate di disegno)" % [profilo, piastrelle])
		nota("Oahu, terreno %s: al massimo %d triangoli e %d piastrelle tutto attorno" % [profilo, peggio, piastrelle])
		isole.free()
		await fotogrammi(2)
	Mondo.metti_origine(Vector3.ZERO)


## il telefono non può saltare i pixel coperti di uno shader che ha `discard`: le piastrelle tutte sopra il mare usano il
## gemello senza. L'immagine resta quella, perché lì lo scarto non scatterebbe mai: si controlla sulle quote vere
func prova_le_piastrelle_tutte_a_terra_non_scartano() -> void:
	var camera := Camera3D.new()
	radice.add_child(camera)
	var isole: Isole = _monta("mobile")
	isole.imposta_camera(camera)
	var terreno: TerrenoAlto = _terreno(isole)
	var codice: String = FileAccess.get_file_as_string("res://isole/oahu.gdshader")
	uguale(codice.count("discard;"), 1, "un solo scarto")
	var ramo: String = codice.get_slice("#ifdef ASCIUTTO", 1).get_slice("#endif", 0)
	verifica(ramo.get_slice("#else", 1).contains("discard;") and ramo.get_slice("#else", 0).contains("h = max(h, %.1f);" % TerrenoAlto.ASCIUTTA),
			"lo scarto manca solo nel gemello, che tiene la quota sopra %.1f m" % TerrenoAlto.ASCIUTTA)
	var originali: Array = isole._materiali
	for vero: Vector3 in [Vector3(620, 315, -340), Vector3(1630, 330, -2150), Vector3(-3950, 36, 18470), Vector3(9600, 120, 15000)]:
		Mondo.metti_origine(vero)
		camera.position = Mondo.in_scena(vero)
		terreno.aggiorna(vero)
		var asciutte: int = 0
		var bagnate: int = 0
		var basse: int = 0
		for chiave: Vector3i in terreno._usate:
			var m: MeshInstance3D = terreno._usate[chiave]
			var mat := m.material_override as ShaderMaterial
			if originali.has(mat):
				bagnate += 1
				continue
			asciutte += 1
			verifica(mat.shader.code.contains("#define ASCIUTTO") and terreno._gemelli.values().has(mat), "è il gemello senza scarto")
			# fin dove lo shader può leggere: la piastrella più una cella
			var oltre: float = m.scale.x / terreno._celle * 1.01 + 0.01
			var passo: float = minf((m.scale.x + oltre * 2.0) / 24.0, 64.0)
			var x: float = m.position.x - oltre
			while x <= m.position.x + m.scale.x + oltre:
				var z: float = m.position.z - oltre
				while z <= m.position.z + m.scale.x + oltre:
					basse += int(isole.quota(x, z) < TerrenoAlto.ASCIUTTA)
					z += passo
				x += passo
		uguale(basse, 0, "da %s: sotto le piastrelle senza scarto non c'è un punto sotto %.1f m" % [vero, TerrenoAlto.ASCIUTTA])
		# nell'interno sono i due terzi, sulla costa meno: lì il mare c'è davvero
		var almeno: float = 0.66 if vero.z < 0.0 else 0.2
		verifica(asciutte > (asciutte + bagnate) * almeno, "da %s non scartano %d piastrelle su %d" % [vero, asciutte, asciutte + bagnate])
		nota("Oahu da %s: %d piastrelle su %d senza scarto" % [vero, asciutte, asciutte + bagnate])
	# il gemello vede le stesse cose dell'originale
	verifica(not terreno._gemelli.is_empty(), "c'è almeno un gemello")
	for m: ShaderMaterial in terreno._gemelli:
		var g: ShaderMaterial = terreno._gemelli[m]
		uguale(g.shader.get_shader_uniform_list().size(), m.shader.get_shader_uniform_list().size(), "il gemello si compila")
		for u: Dictionary in m.shader.get_shader_uniform_list():
			verifica(g.get_shader_parameter(u["name"]) == m.get_shader_parameter(u["name"]), "gemello: «%s» uguale" % u["name"])
	isole.free()
	Mondo.metti_origine(Vector3.ZERO)


## il giro sulle piste conta solo quelle dell'area del materiale: nessuna che ci passi può restare fuori
func prova_ogni_area_conta_solo_le_sue_piste() -> void:
	var isole: Isole = _monta("mobile")
	var piste: Array = isole.mappa["piste"]
	var giri: Array[int] = []
	for m: ShaderMaterial in isole._materiali:
		var a: Vector4 = m.get_shader_parameter(&"area")
		var da: int = m.get_shader_parameter(&"piste_da")
		var fino: int = m.get_shader_parameter(&"piste_a")
		verifica(da >= 0 and da <= fino and fino <= piste.size(), "giro da %d a %d" % [da, fino])
		giri.append(fino - da)
		for i: int in piste.size():
			if i >= da and i < fino:
				continue
			var p: Dictionary = piste[i]
			var c := Vector2(p["centro"][0], p["centro"][1])
			var d := Vector2(p["direzione"][0], p["direzione"][1])
			# lo shader disegna fino a 12 m fuori dalla pista
			var dentro: int = 0
			for u: int in range(-20, 21):
				for v: int in range(-4, 5):
					var q: Vector2 = c + d * (u / 20.0) * (float(p["lunghezza"]) / 2.0 + 12.0) \
							+ Vector2(-d.y, d.x) * (v / 4.0) * (float(p["larghezza"]) / 2.0 + 12.0)
					dentro += int(Rect2(a.x, a.y, a.z, a.w).has_point(q))
			uguale(dentro, 0, "«%s» passa in un'area che non la conta" % p["nome"])
	var shader: String = FileAccess.get_file_as_string("res://isole/oahu.gdshader")
	verifica(shader.contains("for (int i = piste_da; i < piste_a; i++)"), "il giro si ferma alle piste dell'area")
	giri.sort()
	verifica(giri[0] == 0 and giri[-2] <= 4, "solo la mappa larga le conta tutte (%s)" % str(giri))
	nota("Oahu, piste contate per pixel dai materiali: %s (prima %d ciascuno)" % [giri, Isole.PISTE_ALTE])


func prova_cambiando_mappa_oahu_si_libera() -> void:
	var isole: Isole = _monta("mobile")
	var r: Vector4 = isole.fondale_rettangolo
	uguale(r, Vector4(-28672, -28672, 65536, 65536), "rettangolo del fondale di Oahu")
	var terreno: WeakRef = weakref(_terreno(isole))
	var colori: WeakRef = weakref(load(DATI + "albedo_largo.webp"))
	var quote_fondo: WeakRef = weakref(Mondo._mappe[&"fondale_mappa"])
	await fotogrammi(1)
	isole.imposta_mappa("midway")
	await fotogrammi(3)
	verifica(terreno.get_ref() == null, "il terreno di Oahu non c'è più")
	verifica(colori.get_ref() == null, "la mappa dei colori di Oahu è fuori dalla memoria")
	verifica(quote_fondo.get_ref() == null, "il fondale di Oahu è stato sostituito")
	uguale(isole.fondale_rettangolo, Vector4(-7300, -9500, 12800, 12800), "torna il fondale di Midway")
	verifica(isole.find_children("*", "VegetazioneAlta", true, false).is_empty(), "niente vegetazione di Oahu a Midway")


func prova_i_dati_pesano_poco() -> void:
	var peso: int = 0
	var grosso: int = 0
	var file: Array = Array(DirAccess.get_files_at(DATI)).map(func(n: String) -> String: return DATI + n)
	file.append_array(["res://dati/mappe/oahu.bin", "res://dati/mappe/oahu.json", "res://isole/texture/oahu_dettagli.png", "res://isole/texture/oahu_canna.png"])
	for via: String in file:
		var n: int = FileAccess.get_file_as_bytes(via).size()
		peso += n
		grosso = maxi(grosso, n)
	verifica(peso < 20 * 1048576, "dati di Oahu: %.1f MB, tetto 20" % (peso / 1048576.0))
	verifica(grosso < 25 * 1048576, "nessun file sopra 25 MB")
	nota("Oahu: %.1f MB di dati in git" % (peso / 1048576.0))
	var shader: String = FileAccess.get_file_as_string("res://isole/oahu.gdshader")
	var corpo: String = shader.substr(shader.find("void fragment"))
	var sempre: int = 0
	for riga: String in corpo.split("\n"):
		sempre += riga.count("texture(") if riga.begins_with("\t") and not riga.begins_with("\t\t") else 0
	verifica(sempre <= 5, "ogni pixel del terreno di Oahu legge al massimo 5 texture (%d): le altre stanno dietro una distanza" % sempre)
	verifica(corpo.count("texture(") <= 10, "da vicino e sulle pareti al massimo 10 (%d)" % corpo.count("texture("))


## il difetto: un orlo bianco di risacca tutto attorno a Pearl Harbor. La mappa del fondale dice quanto ogni acqua è
## aperta all'onda (A): nei porti niente, davanti alla costa di fuori molto
func prova_la_risacca_solo_dove_arriva_l_onda() -> void:
	var lati: Array = _json(DATI + "isole.json")["fondale"]["lati"]
	var r: Array = _json("res://dati/mappe/oahu.json")["rettangolo"]
	var byte: PackedByteArray = GrigliaQuote.apri_gz(DATI + "fondale.bin")
	uguale(byte.size(), int(lati[0]) * int(lati[1]) * 4, "fondale: quattro byte per punto")
	var leggi := func(x: float, z: float, canale: int) -> float:
		var i: int = int((x - float(r[0])) / float(r[2]) * int(lati[0]))
		var j: int = int((z - float(r[1])) / float(r[3]) * int(lati[1]))
		return byte[(j * int(lati[0]) + i) * 4 + canale] / 255.0
	# la corazzata in fiamme di op1-s1 sta in mezzo al porto
	verifica(leggi.call(9290.0, 13190.0, 3) < 0.05, "a Pearl Harbor l'onda non arriva (%.2f)" % leggi.call(9290.0, 13190.0, 3))
	for p: Vector2 in [Vector2(-3000, 23500), Vector2(-12000, -17000), Vector2(27000, 27000)]:
		verifica(leggi.call(p.x, p.y, 3) > 0.45, "al largo in %s il mare è aperto (%.2f)" % [p, leggi.call(p.x, p.y, 3)])
		verifica(leggi.call(p.x, p.y, 1) > 0.5, "in %s la mappa dice mare" % p)
	verifica(leggi.call(0.0, 0.0, 1) < 0.5, "Wheeler è terra")


## il difetto: la riva lontana a scalini. Le piastrelle di costa con celle più larghe delle quote hanno la maglia doppia
func prova_la_riva_lontana_ha_la_maglia_fitta() -> void:
	var camera := Camera3D.new()
	radice.add_child(camera)
	var isole: Isole = _monta("mobile")
	isole.imposta_camera(camera)
	var terreno: TerrenoAlto = _terreno(isole)
	var vero := Vector3(6200, 1500, 6200)
	Mondo.metti_origine(vero)
	camera.position = Mondo.in_scena(vero)
	terreno.aggiorna(vero)
	var fitte: int = 0
	var rade: int = 0
	for chiave: Vector3i in terreno._usate:
		var m: MeshInstance3D = terreno._usate[chiave]
		var n: Vector3 = terreno._nodo(chiave.x, chiave.y, chiave.z)
		if n.x < 0.0 and n.y > 0.0 and m.scale.x / terreno._celle > TerrenoAlto.CELLA_COSTA:
			fitte += int(m.mesh == terreno._maglia_costa)
			rade += int(m.mesh != terreno._maglia_costa)
	verifica(fitte > 10 and rade == 0, "le piastrelle di costa larghe hanno la maglia fitta (%d sì, %d no)" % [fitte, rade])
	isole.free()
	Mondo.metti_origine(Vector3.ZERO)


## il difetto: dall'alto le pianure erano tutte marroni. La canna da zucchero è verde chiara
func prova_la_canna_e_verde() -> void:
	for area: String in ["ewa", "wheeler"]:
		var colori := Image.new()
		colori.load_webp_from_buffer(FileAccess.get_file_as_bytes(DATI + "albedo_%s.webp" % area))
		var maschere := Image.new()
		maschere.load_webp_from_buffer(FileAccess.get_file_as_bytes(DATI + "maschera_%s.webp" % area))
		var somma := Vector3.ZERO
		var quanti: int = 0
		for y: int in range(0, maschere.get_height(), 7):
			for x: int in range(0, maschere.get_width(), 7):
				if maschere.get_pixel(x, y).b > 0.85:        # canna (l'ananas sta a metà)
					var c: Color = colori.get_pixel(x * colori.get_width() / maschere.get_width(), y * colori.get_height() / maschere.get_height())
					somma += Vector3(c.r, c.g, c.b)
					quanti += 1
		verifica(quanti > 200, "%s: ci sono campi di canna (%d campioni)" % [area, quanti])
		if quanti > 0:
			var m: Vector3 = somma / quanti
			verifica(m.y > m.x * 1.08 and m.y > 0.45, "%s: la canna è verde chiara (rosso %.2f, verde %.2f)" % [area, m.x, m.y])
