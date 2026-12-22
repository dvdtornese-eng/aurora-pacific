extends Prova
## I volti parlano: forme presenti, bocca chiusa quando serve, voce e bocca a tempo, inquadratura giusta su ogni schermo.

const CHI: Array[StringName] = [&"pilota-usa", &"pilota-giap"]
const FORME: Array[String] = ["jawOpen", "mouthClose", "mouthFunnel", "mouthPucker", "mouthStretch", "mouthSmile", "mouthUpperUp", "mouthLowerDown", "mouthRollLower", "browInnerUp", "browDown", "eyeBlink"]
const LINGUE: Array[String] = ["en", "it", "es", "fr", "de", "ja", "pt"]
const SCHERMI: Dictionary[String, Vector2i] = {
	"iPhone in piedi": Vector2i(390, 844), "iPhone di lato": Vector2i(844, 390),
	"iPad in piedi": Vector2i(820, 1180), "iPad di lato": Vector2i(1180, 820), "Mac": Vector2i(1440, 900),
}


func prova_forme_e_peso() -> void:
	for chi: StringName in CHI:
		var p: Personaggio = _personaggio(chi)
		var maglia: ArrayMesh = _volto(p).mesh as ArrayMesh
		var panni: ArrayMesh = _panni(p).mesh as ArrayMesh
		var nomi: Array[String] = []
		for i: int in maglia.get_blend_shape_count():
			nomi.append(String(maglia.get_blend_shape_name(i)))
		for f: String in FORME:
			verifica(f in nomi, "%s: manca la forma %s" % [chi, f])
		uguale(panni.get_blend_shape_count(), 0, "%s: casco e giubbotto non hanno forme (peserebbero quattro volte tanto)" % chi)
		var viso: int = _triangoli(maglia)
		var tutto: int = viso + _triangoli(panni)
		verifica(viso <= 7000 and tutto <= 36000, "%s: %d triangoli, %d col volto che si muove: tetti 36000 e 7000" % [chi, tutto, viso])
		var memoria: int = _memoria_texture([maglia, panni])
		nota("%s: %d triangoli (%d si muovono), texture %.1f MB in memoria" % [chi, tutto, viso, memoria / 1048576.0])
		verifica(memoria <= 24 * 1048576, "%s: texture non compresse per la scheda grafica (%.1f MB)" % [chi, memoria / 1048576.0])
		_mandibola(maglia, chi)
		p.queue_free()


## aprire la bocca muove il mento e non tocca casco e occhi
func _mandibola(maglia: ArrayMesh, di_chi: String) -> void:
	var punti: PackedVector3Array = maglia.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var aperta: PackedVector3Array = maglia.surface_get_blend_shape_arrays(0)[_indice(maglia, "jawOpen")][Mesh.ARRAY_VERTEX]
	var relativa: bool = maglia.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	var massimo: float = 0.0
	var fuori: float = 0.0
	for i: int in punti.size():
		var d: float = (aperta[i] if relativa else aperta[i] - punti[i]).length()
		massimo = maxf(massimo, d)
		if punti[i].y > -0.14:
			fuori = maxf(fuori, d)
	verifica(massimo > 0.008 and massimo < 0.04, "%s: la mandibola si muove di %.1f mm" % [di_chi, massimo * 1000.0])
	verifica(fuori < 0.0005, "%s: aprendo la bocca si muove anche la fronte (%.1f mm)" % [di_chi, fuori * 1000.0])


## nel browser ogni volto ha il suo pacchetto: ci devono stare il modello e tutte le sue immagini, e lo chiede ogni missione in cui parla
func prova_il_volto_arriva_dappertutto() -> void:
	for chi: StringName in CHI:
		var p: Personaggio = _personaggio(chi)
		var immagini: int = 0
		for da: String in ResourceLoader.get_dependencies(p.modello):
			var via: String = da.get_slice("::", 2) if "::" in da else da
			verifica(ResourceLoader.exists(via), "%s: manca %s" % [chi, via])
			verifica(Taglio.di(via) in [Taglio.PARTENZA, Taglio.VOLO, Taglio.VOLTI[String(chi)]], "%s arriva col suo volto" % via)
			immagini += int(via.ends_with(".webp"))
		uguale(immagini, 8, "%s: immagini del modello" % chi)
		uguale(Taglio.di(p.modello), Taglio.VOLTI[String(chi)], "%s: il pacchetto del modello" % chi)
		p.queue_free()
	for file: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if file.get_extension() != "json":
			continue
		var id: String = file.get_basename()
		var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + file)) as Dictionary
		var suoi: Array[StringName] = Pacchetti.della_missione(dati.merged({"id": id}))
		for pezzo: String in ["briefing", "debriefing_vittoria", "debriefing_sconfitta"]:
			var chiave: StringName = StringName("%s_%s" % [id, pezzo])
			if Battuta.lingua_di(chiave) == "":
				continue
			var b: Battuta = Battuta.carica(chiave)
			if b.movimenti != null:
				verifica(Taglio.VOLTI[String(b.chi)] in suoi, "%s: parla %s, ma il suo pacchetto non lo chiede nessuno" % [chiave, b.chi])


## la luce è già nei colori: niente luci sul palco (nel browser una luce con l'ombra si somma due volte e brucia la pelle), shader che non ne
## chiedono, e colori né neri né bruciati
func prova_luce_nei_colori() -> void:
	var palco: PalcoBriefing = _palco()
	uguale(palco.find_children("*", "Light3D", true, false).size(), 0, "luci sul palco")
	for chi: StringName in CHI:
		palco.metti(chi)
		var pezzi: Array[MeshInstance3D] = [_volto(palco.personaggio), _panni(palco.personaggio)]
		for m: MeshInstance3D in pezzi:
			for i: int in m.mesh.get_surface_count():
				var veste: ShaderMaterial = m.get_surface_override_material(i) as ShaderMaterial
				verifica(veste != null and "unshaded" in veste.shader.code, "%s %s: la superficie %d aspetta una luce che non c'è" % [chi, m.name, i])
				verifica(veste.get_shader_parameter(&"colore") is Texture2D, "%s %s: la superficie %d non ha colore" % [chi, m.name, i])
			var foglio: Image = ((m.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"colore") as Texture2D).get_image()
			foglio.decompress()
			foglio.resize(64, 64, Image.INTERPOLATE_BILINEAR)
			var media: float = 0.0
			var bruciati: int = 0
			for q: int in 4096:
				var luce: float = 2.0 * pow(foglio.get_pixel(q % 64, q / 64).get_luminance(), 2.2)
				media += luce / 4096.0
				bruciati += int(luce > 1.6)
			verifica(media > 0.04 and media < 0.6 and bruciati < 80, "%s %s: luce media %.2f, punti bruciati %d su 4096" % [chi, m.name, media, bruciati])
	palco.queue_free()


## il bordo delle labbra guarda avanti come la pelle attorno (contando anche le pareti della bocca guardava in su e brillava bianco) e lì il
## cielo non arriva (a bocca chiusa fra le labbra correva un filo di luce)
func prova_labbra_senza_filo_bianco() -> void:
	for chi: StringName in CHI:
		var p: Personaggio = _personaggio(chi)
		var maglia: ArrayMesh = _volto(p).mesh as ArrayMesh
		var pelle: Array = maglia.surface_get_arrays(0)
		var punti: PackedVector3Array = pelle[Mesh.ARRAY_VERTEX]
		var indici: PackedInt32Array = pelle[Mesh.ARRAY_INDEX]
		var normali: PackedVector3Array = pelle[Mesh.ARRAY_NORMAL]
		var vere: Dictionary[Vector3i, Vector3] = {}      # la normale della sola pelle, rifatta dai triangoli
		for t: int in range(0, indici.size(), 3):
			var n: Vector3 = (punti[indici[t + 2]] - punti[indici[t]]).cross(punti[indici[t + 1]] - punti[indici[t]])
			for k: int in 3:
				var q: Vector3i = Vector3i(punti[indici[t + k]] * 1e5)
				vere[q] = vere.get(q, Vector3.ZERO) + n
		var bordo: Dictionary[Vector3i, bool] = {}
		for i: int in range(1, maglia.get_surface_count()):
			for v: Vector3 in (maglia.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				bordo[Vector3i(v * 1e5)] = true
		var dove: PackedVector2Array = pelle[Mesh.ARRAY_TEX_UV]
		var ombre: Image = ((_volto(p).get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"orm") as Texture2D).get_image()
		ombre.decompress()
		var visti: int = 0
		var storti: int = 0
		var chiari: int = 0
		for i: int in punti.size():
			var q: Vector3i = Vector3i(punti[i] * 1e5)
			if bordo.has(q):
				visti += 1
				storti += int(normali[i].dot(vere[q].normalized()) < 0.85)
				chiari += int(ombre.get_pixelv(Vector2i(dove[i].posmod(1.0) * Vector2(ombre.get_size()))).r > 0.3)
		verifica(visti > 40 and storti <= visti / 4, "%s: %d punti del bordo delle labbra su %d guardano altrove" % [chi, storti, visti])
		verifica(chiari <= visti / 10, "%s: in %d punti del bordo delle labbra su %d arriva la luce del cielo" % [chi, chiari, visti])
		p.queue_free()


## parlando la testa e il busto si muovono come quelli di una persona: si vede, ma il volto resta nel suo riquadro su ogni schermo
func prova_si_muove_e_resta_inquadrato() -> void:
	const PASSO: float = 1.0 / 30.0
	for schermo: String in ["iPhone in piedi", "iPhone di lato"]:
		for quale: StringName in [&"op3-m1_briefing", &"op1-g1_briefing"]:
			var finestra: SubViewport = SubViewport.new()
			finestra.size = SCHERMI[schermo]
			radice.add_child(finestra)
			var palco: PalcoBriefing = (load("res://personaggi/palco/palco.tscn") as PackedScene).instantiate() as PalcoBriefing
			finestra.add_child(palco)
			palco.presenta(quale)
			var p: Personaggio = palco.personaggio
			p.set_process(false)
			palco.set_process(false)
			(p.get_node(^"Voce") as AudioStreamPlayer).stop()
			var ossa: Skeleton3D = p.get_node(^"Modello/Scheletro/Skeleton3D") as Skeleton3D
			var camera: Camera3D = palco.get_node(^"Camera") as Camera3D
			var riquadro: Rect2 = Rect2(Vector2.ZERO, Vector2(finestra.size))
			var testa: AABB = AABB()
			var busto: AABB = AABB()
			var palpebre: float = 0.0
			var scatto: float = 0.0
			var prima: Vector3 = Vector3.INF
			var fuori: bool = false
			for i: int in 20 * 30:
				p._process(PASSO)
				palco._process(PASSO)
				var giri: Vector3 = _giri(ossa, &"Testa")
				testa = AABB(giri, Vector3.ZERO) if i == 0 else testa.expand(giri)
				busto = AABB(_giri(ossa, &"Busto"), Vector3.ZERO) if i == 0 else busto.expand(_giri(ossa, &"Busto"))
				if i > 0:
					scatto = maxf(scatto, (giri - prima).length() / PASSO)
				prima = giri
				palpebre = maxf(palpebre, _volto(p).get_blend_shape_value(_indice(_volto(p).mesh as ArrayMesh, "eyeBlink")))
				var osso: int = ossa.find_bone("Testa")
				var porta: Transform3D = ossa.global_transform * ossa.get_bone_global_pose(osso) * ossa.get_bone_global_rest(osso).affine_inverse()
				for v: Vector3 in [Vector3(0, -0.01, -0.02), Vector3(-0.1, -0.12, 0), Vector3(0.1, -0.12, 0), Vector3(0, -0.24, 0.08)]:
					var q: Vector2 = camera.unproject_position(porta * v)
					if not fuori and not riquadro.has_point(q):
						fuori = true
						verifica(false, "%s, %s: a %.1f s il punto %s della testa esce dallo schermo (%s)" % [schermo, quale, i * PASSO, v, q])
			nota("%s: in 20 s la testa gira di %s gradi, il busto di %s" % [quale, testa.size.snappedf(0.1), busto.size.snappedf(0.1)])
			verifica(testa.size.x > 3.0 and testa.size.y > 4.0 and testa.size.x < 16.0 and testa.size.y < 22.0, "%s: la testa si muove di %s gradi" % [quale, testa.size])
			verifica(busto.size.length() > 1.0 and busto.size.length() < 10.0, "%s: il busto si muove di %s gradi" % [quale, busto.size])
			verifica(scatto < 60.0, "%s: la testa scatta (%.0f gradi al secondo)" % [quale, scatto])
			verifica(palpebre > 0.95, "%s: in 20 secondi non batte mai le palpebre (%.2f)" % [quale, palpebre])
			finestra.queue_free()


## l'iride sta in mezzo alle palpebre (una volta la pupilla era finita dipinta sopra la palpebra) e gli occhi seguono chi hanno davanti
func prova_occhi() -> void:
	for chi: StringName in CHI:
		var p: Personaggio = _personaggio(chi)
		_iride_al_suo_posto(p, chi)
		p.set_process(false)
		p.set(&"_cambia_a", INF)       # niente occhiate altrove mentre si misura
		p.set(&"_tremito_a", INF)
		p.guarda = Node3D.new()
		radice.add_child(p.guarda)
		var ossa: Skeleton3D = p.get_node(^"Modello/Scheletro/Skeleton3D") as Skeleton3D
		var testa: int = ossa.find_bone("Testa")
		var riposo: Quaternion = ossa.get_bone_rest(testa).basis.get_rotation_quaternion()
		for gradi: Vector2 in [Vector2.ZERO, Vector2(15, 0), Vector2(-15, 0), Vector2(0, 9), Vector2(-10, -9), Vector2(70, 0)]:
			for girata: float in [0.0, 6.0]:
				ossa.set_bone_pose_rotation(testa, riposo * Quaternion(Vector3.UP, deg_to_rad(girata)))
				var verso: Vector3 = Basis.from_euler(Vector3(-deg_to_rad(gradi.y), deg_to_rad(gradi.x), 0.0)) * Vector3.BACK
				p.guarda.global_position = p.to_global(p.fra_gli_occhi + verso * 40.0)
				for i: int in 12:
					p.call(&"_guarda_intorno", 0.03)
				var atteso: Vector2 = Vector2(minf(gradi.x - girata, rad_to_deg(Personaggio.SGUARDO_LARGO)), gradi.y)
				var letto: Vector2 = Vector2(rad_to_deg(p.sguardo.x), rad_to_deg(p.sguardo.y))
				verifica(letto.distance_to(atteso) < 1.0, "%s: guarda a %s con la testa girata di %d gradi, gli occhi stanno a %s" % [chi, gradi, girata, letto])
		p.guarda.queue_free()
		p.queue_free()


func _iride_al_suo_posto(p: Personaggio, di_chi: String) -> void:
	var pezzi: Array = _volto(p).mesh.surface_get_arrays(0)
	var punti: PackedVector3Array = pezzi[Mesh.ARRAY_VERTEX]
	var riquadro: PackedVector2Array = pezzi[Mesh.ARRAY_TEX_UV2]
	uguale(riquadro.size(), punti.size(), di_chi + ": il volto ha la mappa degli occhi")
	var mappa: Image = p.mappa_occhi.get_image()
	mappa.decompress()
	for centro: Vector2 in [Vector2(p.centri.x, p.centri.y), Vector2(p.centri.z, p.centri.w)]:
		var quale: int = 0
		for i: int in riquadro.size():
			if (riquadro[i] * Vector2(104, 36)).distance_to(centro) < (riquadro[quale] * Vector2(104, 36)).distance_to(centro):
				quale = i
		var v: Vector3 = punti[quale]
		verifica(absf(v.y - p.fra_gli_occhi.y) < 0.004 and absf(absf(v.x) - 0.0325) < 0.006 and v.z > 0.04, "%s: l'iride cade a %s, non nell'occhio" % [di_chi, v])
		for spostata: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 2), Vector2(0, -2)]:
			var q: Vector2 = (centro + spostata) / Vector2(104, 36)
			var dentro: float = mappa.get_pixel(int(q.x * mappa.get_width()), int(q.y * mappa.get_height())).r
			verifica(dentro > 0.9, "%s: a %s mm dal centro l'occhio è già coperto (%.2f)" % [di_chi, spostata, dentro])


## ogni battuta dell'elenco esiste nelle sue lingue, è lunga quanto la voce e muove cose che ci sono davvero
func prova_battute_complete() -> void:
	var elenco: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Battuta.CARTELLA + "/battute.json")) as Dictionary)["battute"]
	for chiave: String in elenco:
		var scheda: Dictionary = elenco[chiave]
		var quante: int = (scheda["frasi"] as Array).size()
		for lingua: String in (scheda["voci"] as Dictionary):
			var dove: String = "%s %s" % [chiave, lingua]
			verifica(ResourceLoader.exists("%s/%s/%s.res" % [Battuta.CARTELLA, lingua, chiave]), dove + ": non è cotta")
			var b: Battuta = Battuta.carica(StringName(chiave), lingua)
			uguale(b.lingua, lingua, dove + ": lingua")
			uguale(b.frasi.size(), quante, dove + ": numero di frasi")
			for f: Dictionary in (scheda["frasi"] as Array):
				verifica((f.get(lingua, "") as String) != "", dove + ": una frase non ha il testo")
			for i: int in range(1, b.frasi.size()):
				verifica(b.frasi[i] > b.frasi[i - 1] + 0.5, dove + ": frasi non in ordine")
			if scheda.has("tipo"):
				verifica(scheda["tipo"] in ["radio", "voce"], dove + ": tipo sconosciuto")
				verifica(b.movimenti == null, dove + ": se non si vede chi parla non servono movimenti")
				vicino(b.durata, b.voce.get_length(), 0.01, dove + ": durata")
				uguale(b.priorita, int(scheda.get("priorita", 1)), dove + ": priorità")
				continue
			verifica(b.durata >= b.voce.get_length() + 0.3 and b.durata < b.voce.get_length() + 2.0, dove + ": durata diversa dalla voce, va ricotta")
			vicino(b.movimenti.length, b.durata, 0.01, dove + ": lunghezza dei movimenti")
			var p: Personaggio = _personaggio(b.chi)
			for t: int in b.movimenti.get_track_count():
				var via: NodePath = b.movimenti.track_get_path(t)
				var nodo: Node = p.get_node_or_null(NodePath(String(via.get_concatenated_names())))
				verifica(nodo != null, "%s: la traccia %s non trova il nodo" % [dove, via])
				if nodo is MeshInstance3D:
					verifica((nodo as MeshInstance3D).find_blend_shape_by_name(via.get_concatenated_subnames()) >= 0, "%s: la traccia %s non trova la forma" % [dove, via])
			p.queue_free()
			_bocca_chiusa(b, dove)


## ognuno parla la sua lingua qualunque sia quella del telefono: gli americani inglese, i giapponesi giapponese
func prova_ognuno_parla_la_sua_lingua() -> void:
	var elenco: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Battuta.CARTELLA + "/battute.json")) as Dictionary)["battute"]
	for chiave: String in elenco:
		var voci: Dictionary = (elenco[chiave] as Dictionary)["voci"]
		# gregari e avvisi sono gli stessi in ogni missione: a chi vola con i giapponesi rispondono in giapponese
		var di_tutte: bool = chiave.begins_with("radio_") or chiave.begins_with("comune_")
		uguale(voci.size(), 2 if di_tutte else 1, chiave + ": in quante lingue è recitata")
		for parte: int in [Mezzo.USA, Mezzo.GIAPPONE]:
			var sua: String = Battuta.lingua_della_parte(parte)
			uguale(Battuta.lingua_di(StringName(chiave), sua), sua if di_tutte else voci.keys()[0], "%s: lingua della voce per chi vola con la parte %d" % [chiave, parte])
		if (elenco[chiave] as Dictionary)["chi"] == "pilota-giap":
			uguale(voci.keys()[0], "ja", chiave + ": il pilota giapponese parla giapponese")
	var prima: String = Traduzioni.lingua
	for l: String in LINGUE:
		Traduzioni.imposta(l)
		for quale: StringName in [&"op3-m1_briefing", &"op1-g1_briefing", &"op1-g1_radio_nemici"]:
			var b: Battuta = Battuta.carica(quale)
			uguale(b.lingua, "ja" if String(quale).begins_with("op1-g1") else "en", "%s con il gioco in «%s»" % [quale, l])
			for i: int in b.frasi.size():
				verifica(String(TranslationServer.translate(b.chiave_frase(i))) != String(b.chiave_frase(i)), "%s: manca il sottotitolo %d in «%s»" % [quale, i + 1, l])
	Traduzioni.imposta(prima)
	uguale(Battuta.lingua_di(&"non_registrata"), "", "una battuta che manca non ha lingua")
	# nessuna voce avanzata: un file in un'altra lingua si sentirebbe al posto di quello giusto
	for cartella: String in ResourceLoader.list_directory(Battuta.CARTELLA):
		if not cartella.ends_with("/"):
			continue
		for nome: String in ResourceLoader.list_directory(Battuta.CARTELLA.path_join(cartella)):
			var suo: Dictionary = elenco.get(nome.get_basename(), {})
			verifica((suo.get("voci", {}) as Dictionary).has(cartella.trim_suffix("/")), "%s%s: voce che nessuno dice" % [cartella, nome])


## ogni voce dice i suoi sottotitoli, in tutte le lingue. Una missione nuova o riscritta non ferma nessuno: le sue battute senza voce si
## leggono e basta, e quelle cambiate dicono il testo di prima, sottotitoli compresi. Qui si elencano; le registra strumenti/personaggi/missioni.py.
func prova_testi_e_voci_uguali() -> void:
	var elenco: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(Battuta.CARTELLA + "/battute.json")) as Dictionary)["battute"]
	var con_la_voce: Dictionary[String, String] = {}   # chiave della campagna → battuta
	var capo_sbagliato: RegEx = RegEx.create_from_string("\\bFührers?\\b")
	for chiave: String in elenco:
		var scheda: Dictionary = elenco[chiave]
		var frasi: Array = scheda["frasi"]
		for f: Dictionary in frasi:
			for l: String in LINGUE:
				verifica((f.get(l, "") as String).strip_edges() != "", "%s: manca il testo in «%s»" % [chiave, l])
			# il capopattuglia in tedesco è «Chef», «Vordermann» o «Leader»: quell'altra parola, nel 1942, vuol dire una persona sola
			verifica(capo_sbagliato.search(f.get("de", "") as String) == null, "%s: in tedesco il capopattuglia non si chiama «Führer»" % chiave)
		for l: String in (scheda["voci"] as Dictionary):
			var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/personaggi/movimenti/%s/%s.json" % [l, chiave])) as Dictionary
			uguale(dati["testo"], frasi.map(func(f: Dictionary) -> String: return f[l]), "%s %s: la voce dice un testo vecchio, va rifatta con missioni.py --fai" % [chiave, l])
		if scheda.has("testo"):
			con_la_voce[scheda["testo"]] = chiave
			uguale((scheda["testo"] as String).replace(".", "_"), chiave, "il nome della battuta è la chiave della campagna con _ al posto dei punti")
	var nel_menu: Array[StringName] = AmbienteMissione.giocabili()
	var mute: PackedStringArray = []
	for file: String in ResourceLoader.list_directory("res://dati/campagna/testi"):
		var missione: String = file.get_basename()
		var testi: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/testi/" + file)) as Dictionary)["testi"]
		var senza: int = 0
		var cambiate: int = 0
		for chiave: String in testi:
			if not (".radio." in chiave or ".debriefing." in chiave or chiave.ends_with(".briefing")):
				continue
			if not con_la_voce.has(chiave):
				senza += 1
				continue
			var scheda: Dictionary = elenco[con_la_voce[chiave]]
			var suo: Dictionary = testi[chiave]
			if scheda.has("tipo"):
				uguale(scheda["chi"], suo.get("voce", ""), chiave + ": chi parla")
			var scritte: Array = (suo.get("frasi", [suo]) as Array).map(func(f: Dictionary) -> Array: return [f["en"], f["it"]])
			cambiate += int(scritte != (scheda["frasi"] as Array).map(func(f: Dictionary) -> Array: return [f["en"], f["it"]]))
		if senza + cambiate == 0:
			continue
		nota("%s: %d battute senza voce, %d con il testo cambiato%s" % [missione, senza, cambiate, "" if StringName(missione) in nel_menu else " (non ancora nel menu)"])
		if StringName(missione) in nel_menu:
			mute.append(missione)
	if not mute.is_empty():
		nota("NEL MENU SENZA TUTTE LE VOCI: %s" % ", ".join(mute))


## M, B e P chiudono le labbra; nelle pause e alla fine la bocca è chiusa; nessuna forma esce dai limiti
func _bocca_chiusa(b: Battuta, dove: String) -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/personaggi/movimenti/%s/%s.json" % [b.lingua, b.chiave])) as Dictionary
	var mandibola: int = _traccia(b.movimenti, "jawOpen")
	var labbra: int = _traccia(b.movimenti, "mouthClose")
	var chiusure: int = 0
	for c: Array in (dati["bocca"] as Array):
		if c[2] != "A" or (c[1] as float) - (c[0] as float) < 0.06:
			continue
		chiusure += 1
		var q: float = ((c[0] as float) + (c[1] as float)) * 0.5 - 0.045
		verifica(b.movimenti.blend_shape_track_interpolate(labbra, q) > 0.6 and b.movimenti.blend_shape_track_interpolate(mandibola, q) < 0.12, "%s: a %.2f s le labbra dovevano chiudersi" % [dove, q])
	# Quante ne servono lo dice il testo: cinque, o tutte se la battuta ha meno di cinque M, B e P («ph» suona F)
	# (in giapponese lo dicono i suoni, scritti da voci.py)
	var chiuse: RegEx = RegEx.create_from_string("(?i)(m|b|p(?!h))+")
	var attese: int = mini(5, chiuse.search_all(" ".join(dati.get("suoni", dati["testo"]) as Array)).size())
	verifica(attese > 0 and chiusure >= attese, "%s: %d chiusure di labbra riconosciute, dovevano essere almeno %d" % [dove, chiusure, attese])
	for t: int in b.movimenti.get_track_count():
		if b.movimenti.track_get_type(t) != Animation.TYPE_BLEND_SHAPE:
			continue
		vicino(b.movimenti.blend_shape_track_interpolate(t, b.durata), 0.0, 0.001, "%s: %s alla fine" % [dove, b.movimenti.track_get_path(t)])
		for i: int in int(b.durata / 0.05):
			var v: float = b.movimenti.blend_shape_track_interpolate(t, i * 0.05)
			if v < -0.001 or v > 1.001:
				verifica(false, "%s: %s vale %.2f a %.2f s" % [dove, b.movimenti.track_get_path(t), v, i * 0.05])
				break


## recita tutto il briefing, otto volte più in fretta
func prova_parla_fino_in_fondo() -> void:
	const FRETTA: float = 8.0
	var p: Personaggio = _personaggio(&"pilota-usa")
	var chiavi: Array[StringName] = []
	var fini: Array[int] = [0]
	p.frase.connect(func(c: StringName) -> void: chiavi.append(c))
	p.finito.connect(func() -> void: fini[0] += 1)
	Engine.time_scale = FRETTA
	(p.get_node(^"Voce") as AudioStreamPlayer).pitch_scale = FRETTA
	p.parla(&"op3-m1_briefing")
	var mandibola: int = _volto(p).find_blend_shape_by_name(&"jawOpen")
	var massima: float = 0.0
	var quando: int = Time.get_ticks_msec()
	while p.sta_parlando() and Time.get_ticks_msec() - quando < 15000:
		await fotogrammi(1)
		massima = maxf(massima, _volto(p).get_blend_shape_value(mandibola))
	Engine.time_scale = 1.0
	uguale(fini[0], 1, "il segnale finito arriva una volta sola")
	uguale(chiavi, [&"op3-m1_briefing_1", &"op3-m1_briefing_2", &"op3-m1_briefing_3", &"op3-m1_briefing_4", &"op3-m1_briefing_5", &"op3-m1_briefing_6"] as Array[StringName], "le frasi arrivano tutte e in ordine")
	verifica(massima > 0.3, "la bocca si apre (%.2f)" % massima)
	vicino(_volto(p).get_blend_shape_value(mandibola), 0.0, 0.001, "alla fine la bocca è chiusa")


## a velocità vera la bocca sta sulla voce anche dopo che il gioco si è fermato per un terzo di secondo
func prova_bocca_a_tempo() -> void:
	var p: Personaggio = _personaggio(&"pilota-usa")
	p.parla(&"op3-m1_briefing")
	var scarti: Array[float] = []
	var quando: int = Time.get_ticks_msec()
	var fermato: bool = false
	while Time.get_ticks_msec() - quando < 3000:
		await fotogrammi(1)
		var ms: int = Time.get_ticks_msec() - quando
		if not fermato and ms > 1500:
			fermato = true
			OS.delay_msec(330)
		elif ms > 500 and (ms < 1500 or ms > 2000):
			scarti.append(absf(p.scarto))
	scarti.sort()
	verifica(scarti.size() > 30, "troppi pochi fotogrammi per giudicare (%d)" % scarti.size())
	var quasi_tutti: float = scarti[int(scarti.size() * 0.95)]
	verifica(quasi_tutti < 0.045, "la bocca si stacca dalla voce di %.0f ms" % (quasi_tutti * 1000.0))
	nota("scarto fra bocca e voce: %.0f ms a metà classifica, %.0f ms nel 95%% dei fotogrammi" % [scarti[scarti.size() / 2] * 1000.0, quasi_tutti * 1000.0])


func prova_interrompere() -> void:
	var palco: PalcoBriefing = (load("res://personaggi/palco/palco.tscn") as PackedScene).instantiate() as PalcoBriefing
	radice.add_child(palco)
	var fini: Array[int] = [0]
	palco.finito.connect(func() -> void: fini[0] += 1)
	palco.presenta(&"op3-m1_briefing")
	await fotogrammi(20)
	verifica(palco.personaggio.sta_parlando(), "sta parlando")
	palco.salta()
	palco.salta()
	uguale(fini[0], 1, "saltare chiude una volta sola")
	verifica(not (palco.personaggio.get_node(^"Voce") as AudioStreamPlayer).playing, "saltare spegne la voce")
	for i: int in _volto(palco.personaggio).get_blend_shape_count():
		if i != _volto(palco.personaggio).find_blend_shape_by_name(&"eyeBlink"):
			vicino(_volto(palco.personaggio).get_blend_shape_value(i), 0.0, 0.001, "dopo il salto il volto torna a riposo")
	palco.presenta(&"op3-m1_briefing")
	await fotogrammi(3)
	verifica(palco.personaggio.sta_parlando(), "si può ricominciare")


## Alle spalle di chi parla c'è il posto da cui si parte: chi decolla da una pista non spiega la missione sul ponte di una nave
const DA_UNA_PISTA: Array[String] = ["p40", "p38", "b25", "g3m", "g4m", "ki21", "ki43", "j2m"]
const DAL_PONTE_LO_STESSO: Array[String] = ["op2-m1"]   # i B-25 di Doolittle partono dalla Hornet


func prova_sfondo_da_dove_si_parte() -> void:
	var palco: PalcoBriefing = _palco()
	var campi: int = 0
	for file: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		var id: String = file.get_basename()
		if file.get_extension() != "json" or Battuta.lingua_di(StringName(id + "_briefing")) == "":
			continue
		var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + file)) as Dictionary
		var tipo: String = (dati["giocatore"] as Dictionary)["tipo"] as String
		var visti: Dictionary[StringName, bool] = {}
		for pezzo: String in ["briefing", "debriefing_vittoria", "debriefing_sconfitta"]:
			var chiave: StringName = StringName("%s_%s" % [id, pezzo])
			if Battuta.lingua_di(chiave) == "":
				continue
			var b: Battuta = Battuta.carica(chiave)
			visti[b.sfondo] = true
			verifica(pezzo != "briefing" or b.movimenti != null, "%s: chi spiega la missione non si vede, la voce parla a schermo vuoto" % chiave)
			for di_chi: String in ["usa", "giap"]:
				verifica(ResourceLoader.exists(PalcoBriefing.SFONDO % [b.sfondo, di_chi]), "%s: manca l'immagine alle spalle «%s»" % [chiave, b.sfondo])
		uguale(visti.size(), 1, "%s: prima e dopo la missione alle spalle c'è lo stesso posto" % id)
		campi += 1 if visti.has(&"campo") else 0
		if DA_UNA_PISTA.has(tipo) and not DAL_PONTE_LO_STESSO.has(id):
			verifica(visti.has(&"campo"), "%s: il %s parte da una pista, ma chi parla è sul ponte di una nave" % [id, tipo])
	verifica(campi >= 19, "missioni con il campo di volo alle spalle: %d" % campi)
	# e il palco lo mostra davvero
	var immagini: Dictionary[String, bool] = {}
	for quale: StringName in [&"op1-m1_briefing", &"op3-m3_briefing"]:
		palco.presenta(quale)
		immagini[palco.immagine_alle_spalle()] = true
	uguale(immagini.size(), 2, "la missione da terra e quella dalla portaerei mostrano due posti diversi: %s" % [immagini.keys()])
	palco.queue_free()


## chi non ha un volto si sente e basta: il palco resta vuoto, le frasi arrivano in ordine, finisce una volta sola
func prova_voce_senza_volto() -> void:
	var palco: PalcoBriefing = (load("res://personaggi/palco/palco.tscn") as PackedScene).instantiate() as PalcoBriefing
	radice.add_child(palco)
	var sentite: Array[StringName] = []
	var fini: Array[int] = [0]
	palco.frase.connect(func(chiave: StringName) -> void: sentite.append(chiave))
	palco.finito.connect(func() -> void: fini[0] += 1)
	palco.presenta(&"op3-m1_briefing")
	await fotogrammi(3)
	palco.presenta(&"op3-m2_debriefing_vittoria")
	uguale(fini[0], 1, "la battuta di prima è chiusa")
	verifica(palco.personaggio == null, "il mitragliere non ha un volto: sul palco non c'è nessuno")
	sentite.clear()
	var voce: VoceFuoriCampo = palco.find_children("*", "VoceFuoriCampo", false, false)[0] as VoceFuoriCampo
	verifica(voce != null and voce.sta_parlando(), "la voce fuori campo parla")
	await fotogrammi(3)
	uguale(sentite, [&"op3-m2_debriefing_vittoria_1"] as Array[StringName], "la prima frase arriva subito")
	voce.seek(voce.battuta.frasi[2] + 0.05)
	await fotogrammi(6)
	uguale(sentite.size(), 3, "le frasi seguono la voce")
	voce.seek(voce.battuta.durata - 0.05)
	for i: int in 40:
		if fini[0] == 2:
			break
		await fotogrammi(3)
	uguale(fini[0], 2, "la voce finita chiude la battuta")
	uguale(sentite.size(), 4, "tutte le frasi, una volta sola")
	palco.presenta(&"op3-m2_debriefing_sconfitta")
	palco.salta()
	palco.salta()
	uguale(fini[0], 3, "saltare chiude una volta sola")
	palco.presenta(&"op3-m1_briefing")
	verifica(palco.personaggio != null and palco.personaggio.sta_parlando(), "dopo la voce torna il volto")


## su ogni schermo il volto è intero e lascia libero il posto del testo
func prova_inquadratura() -> void:
	for schermo: String in SCHERMI:
		var finestra: SubViewport = SubViewport.new()
		finestra.size = SCHERMI[schermo]
		radice.add_child(finestra)
		var palco: PalcoBriefing = (load("res://personaggi/palco/palco.tscn") as PackedScene).instantiate() as PalcoBriefing
		finestra.add_child(palco)
		for chi: StringName in CHI:
			palco.metti(chi)
			await fotogrammi(1)
			var camera: Camera3D = palco.get_node(^"Camera") as Camera3D
			var riquadro: Rect2 = Rect2(Vector2.ZERO, Vector2(finestra.size))
			var mento: float = -0.24 if chi == &"pilota-usa" else -0.262
			for p: Vector3 in [Vector3(0, 0, -0.02), Vector3(-0.1, -0.12, 0), Vector3(0.1, -0.12, 0), Vector3(0, mento, 0.08)]:
				var q: Vector2 = camera.unproject_position(palco.personaggio.to_global(p))
				verifica(riquadro.has_point(q), "%s, %s: il punto %s del volto esce dallo schermo (%s)" % [schermo, chi, p, q])
			var bocca: Vector2 = camera.unproject_position(palco.personaggio.to_global(Vector3(0, mento, 0.08))) / Vector2(finestra.size)
			if finestra.size.x < finestra.size.y:
				verifica(bocca.y < 0.7, "%s, %s: il mento finisce sotto il testo (%.2f)" % [schermo, chi, bocca.y])
			else:
				var sinistra: float = camera.unproject_position(palco.personaggio.to_global(Vector3(-0.1, -0.12, 0))).x / finestra.size.x
				verifica(sinistra > 0.5, "%s, %s: il volto copre la metà del testo (%.2f)" % [schermo, chi, sinistra])
		finestra.queue_free()


func _palco() -> PalcoBriefing:
	var palco: PalcoBriefing = (load("res://personaggi/palco/palco.tscn") as PackedScene).instantiate() as PalcoBriefing
	radice.add_child(palco)
	return palco


## di quanti gradi un osso è girato rispetto al riposo: mento in giù, di lato, piegato
func _giri(ossa: Skeleton3D, osso: String) -> Vector3:
	var quale: int = ossa.find_bone(osso)
	return (ossa.get_bone_rest(quale).basis.get_rotation_quaternion().inverse() * ossa.get_bone_pose_rotation(quale)).get_euler() * (180.0 / PI)


func _personaggio(chi: StringName) -> Personaggio:
	var p: Personaggio = (load("res://personaggi/%s/%s.tscn" % [chi, chi]) as PackedScene).instantiate() as Personaggio
	radice.add_child(p)
	return p


func _volto(p: Personaggio) -> MeshInstance3D:
	return p.get_node(^"Modello/Scheletro/Skeleton3D/Volto") as MeshInstance3D


func _panni(p: Personaggio) -> MeshInstance3D:
	return p.get_node(^"Modello/Scheletro/Skeleton3D/Panni") as MeshInstance3D


func _triangoli(maglia: ArrayMesh) -> int:
	var quanti: int = 0
	for i: int in maglia.get_surface_count():
		quanti += maglia.surface_get_array_index_len(i) / 3
	return quanti


func _indice(maglia: ArrayMesh, forma: String) -> int:
	for i: int in maglia.get_blend_shape_count():
		if String(maglia.get_blend_shape_name(i)) == forma:
			return i
	return 0


func _traccia(a: Animation, forma: String) -> int:
	return a.find_track(NodePath("Modello/Scheletro/Skeleton3D/Volto:" + forma), Animation.TYPE_BLEND_SHAPE)


func _memoria_texture(maglie: Array[ArrayMesh]) -> int:
	var viste: Dictionary[Texture2D, bool] = {}
	var totale: int = 0
	for maglia: ArrayMesh in maglie:
		for i: int in maglia.get_surface_count():
			var m: StandardMaterial3D = maglia.surface_get_material(i) as StandardMaterial3D
			for t: Texture2D in [m.albedo_texture, m.normal_texture, m.roughness_texture, m.metallic_texture]:
				if t != null and not viste.has(t):
					viste[t] = true
					totale += t.get_image().get_data_size()
	return totale
