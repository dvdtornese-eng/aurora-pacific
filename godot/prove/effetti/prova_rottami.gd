extends Prova
## I pezzi degli aerei e i danni che si vedono addosso: le maglie tagliate sono quelle dei modelli di oggi, chi perde un'ala resta senza,
## la pelle ferita è la stessa vernice di prima. Com'è bello lo dicono le foto (inquadrature «scoppia», «ala», «ferito»).

const POSTO: Vector3 = Vector3(9000.0, 500.0, -7000.0)
const MODELLI: Array[StringName] = [&"a6m", &"f6f", &"b5n", &"sbd", &"tbf", &"b25", &"f4u", &"p38", &"g4m", &"j2m", &"g3m", &"ki21", &"p40", &"ki43", &"pby", &"f4f", &"tbd", &"p51", &"b6n", &"d4y", &"a5m", &"b26", &"c47", &"d3a", &"p47", &"pb4y", &"b29", &"j7w", &"t28"]
const PEZZI: PackedStringArray = ["motore_sx", "motore_dx", "muso", "abitacolo", "ventre", "fusoliera_dietro", "tronco_di_coda", "deriva", "piano_sx", "piano_dx",
	"radice_sx", "ala_sx", "punta_sx", "radice_dx", "ala_dx", "punta_dx", "alettone_sx", "alettone_dx", "timone", "equilibratore_sx", "equilibratore_dx", "elica"]
const TETTO_TRIANGOLI_TELEFONO: int = 20000

var _palco: Node3D
var _viste: Dictionary[int, VistaMezzo] = {}


func _effetti(profilo: String = "mobile") -> Effetti:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	_viste.clear()
	_palco = Node3D.new()
	_palco.position = -Mondo.origine
	radice.add_child(_palco)
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	e.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	e.metti_viste(_viste)
	return e


func _aereo(id: int, tipo: StringName = &"a6m") -> VistaMezzo:
	var a := Aereo.new()
	a.id = id
	a.tipo = tipo
	a.metti(POSTO, Vector3(0.0, 0.0, -110.0), 110.0)
	var v := VistaAereo.new()
	_palco.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	_viste[id] = v
	return v


## un evento in un punto del modello (gli eventi veri parlano in metri dalla sagoma dei conti)
func _evento(tipo: Evento.Tipo, v: VistaMezzo, locale: Vector3, nome: StringName = &"", forza: float = 1.0) -> Evento:
	var e := Evento.new(tipo, v.mezzo.pos + v.mezzo.assetto * (locale - SulModello.scarto(v)))
	e.chi = v.mezzo.id
	e.da = 2
	e.nome = nome
	e.forza = forza
	e.verso = Vector3(0.0, 0.0, -1.0)
	e.vel = v.mezzo.vel
	return e


## se un modello cambia e non si rifanno i pezzi, l'aereo che perde un'ala diventa quello vecchio
func prova_i_pezzi_sono_dei_modelli_di_oggi() -> void:
	for id: StringName in MODELLI:
		var impronta: String = FileAccess.get_sha256("res://mezzi/aerei/%s/%s.glb" % [id, id])
		for quale: String in ["", "_telefono"]:
			var via: String = Rottami.MAGLIE % [id, quale]
			var m: ArrayMesh = load(via) as ArrayMesh
			verifica(m != null, "%s c'è" % via)
			if m == null:
				continue
			uguale(m.get_meta(&"modello"), impronta, "%s%s: il modello è cambiato, rifare con strumenti/effetti/frantuma.gd" % [id, quale])
			uguale(m.get_meta(&"nomi"), PEZZI, "%s%s: i pezzi hanno i nomi giusti" % [id, quale])
			var perni: PackedVector3Array = m.get_meta(&"perni")
			verifica(perni[PEZZI.find("ala_sx")].x < -1.0 and perni[PEZZI.find("ala_dx")].x > 1.0, "%s%s: sinistra e destra al loro posto" % [id, quale])
			if DatiAerei.di(id).get("canard", false):      # J7W: il motore spinge da dietro, i piani di quota stanno davanti
				verifica(perni[PEZZI.find("piano_sx")].z < -3.0 and perni[PEZZI.find("motore_sx")].z > 0.5, "%s%s: piani davanti, motore dietro" % [id, quale])
			else:
				verifica(perni[PEZZI.find("deriva")].z > 3.0 and perni[PEZZI.find("motore_sx")].z < -1.0, "%s%s: motore davanti, coda dietro" % [id, quale])
			var pelle: Vector2 = _pelle_ai_lati(m)
			verifica(absf(pelle.x / pelle.y - 1.0) < 0.06, "%s%s: %.1f m² a sinistra e %.1f a destra, manca un pezzo (una deriva gemella?)" % [id, quale, pelle.x, pelle.y])
			if quale != "":
				var triangoli: int = m.surface_get_array_index_len(0) / 3
				verifica(triangoli <= TETTO_TRIANGOLI_TELEFONO, "%s: %d triangoli sul telefono" % [id, triangoli])
				var pieni: int = (load(Rottami.MAGLIE % [id, ""]) as ArrayMesh).surface_get_array_index_len(0) / 3
				verifica(triangoli >= pieni * 0.22, "%s: %d triangoli contro %d, troppo pochi: perso un pezzo, l'aereo cambierebbe riflessi" % [id, triangoli, pieni])


## quanta pelle c'è a sinistra e a destra della fusoliera, in m²
func _pelle_ai_lati(m: ArrayMesh) -> Vector2:
	var a: Array = m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var area: Vector2 = Vector2.ZERO
	for f: int in ind.size() / 3:
		var p: Vector3 = v[ind[f * 3]]
		var q: Vector3 = v[ind[f * 3 + 1]]
		var r: Vector3 = v[ind[f * 3 + 2]]
		var x: float = (p.x + q.x + r.x) / 3.0
		if absf(x) > 1.0:
			var quanta: float = (q - p).cross(r - p).length() * 0.5
			area += Vector2(quanta, 0.0) if x < 0.0 else Vector2(0.0, quanta)
	return area


## ogni aereo della simulazione che ha un modello suo deve saper andare in pezzi
func prova_ogni_aereo_col_modello_sa_andare_in_pezzi() -> void:
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		verifica(ResourceLoader.exists(Rottami.MAGLIE % [id, ""]) and ResourceLoader.exists(Rottami.MAGLIE % [id, "_telefono"]),
			"%s: manca la ricetta in strumenti/effetti/frantuma.gd" % id)


## un aereo che nessuno ha tagliato (un modello nuovo, o uno rotto) non va in pezzi: la partita però si chiude e ricomincia lo stesso.
## Prima il suo «niente» restava fra i tipi, e chiudere la missione dava un errore (op5-m2 col C-47, 22/12)
func prova_chi_non_e_tagliato_non_ferma_la_partita_nuova() -> void:
	var e: Effetti = _effetti()
	var v: VistaAereo = _aereo(1) as VistaAereo
	var intero: SchedaMezzo = SchedaMezzo.new()
	intero.id = &"mai_tagliato"
	v.scheda = intero
	verifica(e.rottami.tipo_di(v) == null, "nessuna maglia tagliata: nessun tipo")
	verifica(e.rottami._tipi.values().all(func(t: Rottami.Tipo) -> bool: return t != null), "fra i tipi non resta un posto vuoto")
	e.svuota()
	e.rottami.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	uguale(e.rottami.vivi(), 0, "partita nuova, senza errori")


func prova_quali_pezzi_se_ne_vanno() -> void:
	uguale(Effetti.pezzi_di(&"ala_sx", Vector3(-4.5, 0.0, 0.0), 12.0), PackedStringArray(["ala_sx", "punta_sx", "alettone_sx"]), "mezza ala")
	uguale(Effetti.pezzi_di(&"ala_dx", Vector3(2.0, 0.0, 0.0), 12.0), PackedStringArray(["ala_dx", "punta_dx", "alettone_dx", "radice_dx", "motore_dx"]), "tutta l'ala, dalla radice; nei bimotori col motore")
	uguale(Effetti.pezzi_di(&"coda", Vector3(0.05, 1.0, 5.0), 12.0), PackedStringArray(["deriva", "timone"]), "la deriva")
	uguale(Effetti.pezzi_di(&"coda", Vector3(-1.2, 0.2, 5.0), 12.0), PackedStringArray(["piano_sx", "equilibratore_sx"]), "mezzo piano di coda")
	uguale(Effetti.pezzi_di(&"timone", Vector3(0.0, 1.0, 5.5), 12.0), PackedStringArray(["timone"]), "un comando da solo")
	uguale(Effetti.pezzi_di(&"timone", Vector3(-2.0, 1.0, 5.5), 12.0, true), PackedStringArray(["piano_sx", "equilibratore_sx"]), "con due derive il timone se ne va col suo mezzo piano")


## il B-25 senza mezza coda teneva per aria il timone di quella deriva: era un nodo a sé, e nessuno lo spegneva
func prova_chi_perde_un_pezzo_non_lascia_niente_per_aria() -> void:
	var e: Effetti = _effetti()
	var id: int = 0
	for tipo: StringName in MODELLI:
		id += 1
		var v: VistaMezzo = _aereo(id, tipo)
		e.danni.perdi(v, e.rottami.tipo_di(v), ["piano_sx", "equilibratore_sx"])
		var restano: PackedStringArray = []
		for n: Node in v.find_child("Vicino", true, false).find_children("*", "MeshInstance3D", true, false):
			if (String(n.name).get_slice("_", 0) in ["Corpo", "Alettone", "Flap", "Freno", "Equilibratore", "Timone", "Canne", "Vano", "Vano2"] or String(n.name).ends_with("_ferro")) and (n as MeshInstance3D).visible:
				restano.append(n.name)
		uguale(restano, PackedStringArray(), "%s: quello che c'era nella maglia tagliata non si disegna due volte" % tipo)
		e.svuota()
		_viste.erase(id)
		v.queue_free()


## chi ha due derive ha il pezzo «timone» vuoto: staccarlo da solo faceva zero diviso zero, e il pezzo partiva da nessuna parte
func prova_ogni_pezzo_perso_parte_da_un_posto_vero() -> void:
	var e: Effetti = _effetti()
	var id: int = 0
	var sagome := Sagome.new()
	for tipo: StringName in MODELLI:
		if not sagome.ha(tipo):
			continue               # il PBY non combatte: nessuno gli stacca niente
		var persi: Array = [[&"timone", Vector3(-1.0, 1.0, 5.0)], [&"coda", Vector3(0.1, 1.0, 5.0)], [&"coda", Vector3(1.5, 0.3, 5.0)], [&"ala_sx", Vector3(-2.0, 0.0, 0.0)]]
		if DatiAerei.di(tipo).get("canard", false):
			persi.remove_at(1)              # al centro non ha deriva: le sue stanno sulle ali e se ne vanno con quelle
		for perso: Array in persi:
			id += 1
			var v: VistaMezzo = _aereo(id, tipo)
			var prima: int = e.rottami._prossimo
			e.evento(_evento(Evento.Tipo.PEZZO_PERSO, v, perso[1], perso[0]))
			verifica(e.rottami._prossimo == prima + 1, "%s, %s: qualcosa si stacca" % [tipo, perso[0]])
			var d: Array = e.rottami._dati(e.rottami._voli[prima], 0) if e.rottami._voli.has(prima) else [Vector3.INF, INF]
			verifica((d[0] as Vector3).is_finite() and d[1] > 0.2 and d[1] < 12.0, "%s, %s: perno %s, raggio %s" % [tipo, perso[0], d[0], d[1]])
			verifica(e.rottami.dove(prima, 0, Mondo.tempo + 1.0).distance_to(v.mezzo.pos) < 200.0, "%s, %s: dopo un secondo è lì vicino" % [tipo, perso[0]])
			e.svuota()               # i feriti seguiti insieme sono 64: qui gli aerei sono di più
			_viste.erase(id)
			v.queue_free()
		e.danni.svuota()          # i posti dei feriti sono 64: in battaglia li libera chi cade, qui nessuno


func prova_chi_perde_l_ala_resta_senza() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1)
	e.evento(_evento(Evento.Tipo.PEZZO_PERSO, v, Vector3(4.5, 0.0, 0.3), &"ala_dx"))
	var t: Rottami.Tipo = e.rottami.tipo_di(v)
	uguale(t.tutti() & ~e.danni.restano(1, t), t.maschera(["ala_dx", "punta_dx", "alettone_dx", "elica"]), "manca solo la metà destra (l'elica che gira è quella del modello)")
	var monco: MeshInstance3D = v.find_child("Monco", true, false) as MeshInstance3D
	verifica(v.get_node_or_null(^"Monco") != null or monco == null, "il corpo intero lascia il posto a quello senz'ala")
	verifica(not (v.find_child("Corpo", true, false) as Node3D).visible, "l'ala intera non si vede più")
	uguale(e.rottami.vivi(), 1, "e quella vera sta cadendo")
	# la stessa ala non si perde due volte
	var prima: int = e.rottami._voli.size()
	e.evento(_evento(Evento.Tipo.PEZZO_PERSO, v, Vector3(4.5, 0.0, 0.3), &"ala_dx"))
	uguale(e.rottami._voli.size(), prima, "un pezzo già perso non vola di nuovo")
	# poi esplode: volano gli altri pezzi, non un'altra ala
	e.evento(_evento(Evento.Tipo.ESPLOSIONE, v, Vector3.ZERO, &"aereo"))
	var ultimo: Rottami.Volo = e.rottami._voli[e.rottami._voli.keys().max()]
	uguale(ultimo.pezzi & t.maschera(["ala_dx", "punta_dx"]), 0, "nello scoppio non c'è l'ala che mancava")
	verifica(ultimo.pezzi & t.maschera(["ala_sx", "deriva", "elica"]) == t.maschera(["ala_sx", "deriva", "elica"]), "tutto il resto sì")
	e.svuota()
	verifica((v.find_child("Corpo", true, false) as Node3D).visible, "partita nuova: aereo intero")
	uguale(e.rottami.vivi(), 0, "partita nuova: niente pezzi in aria")


## la simulazione toglie l'aereo nel passo in cui esplode: i pezzi devono volare lo stesso
func prova_esplode_anche_se_non_c_e_piu() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1, &"b5n")
	e.fotogramma(0.016)
	var ev: Evento = _evento(Evento.Tipo.ESPLOSIONE, v, Vector3.ZERO, &"aereo")
	_viste.erase(1)
	v.queue_free()
	e.evento(ev)
	uguale(e.rottami.vivi(), 1, "i pezzi volano anche senza la vista")
	Mondo.tempo += Rottami.VITA + 0.1
	e.fotogramma(0.016)
	uguale(e.rottami.vivi(), 0, "dopo %d secondi non costano più niente" % Rottami.VITA)


func prova_i_posti_non_finiscono() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1)
	var t: Rottami.Tipo = e.rottami.tipo_di(v)
	for i: int in 20:
		Mondo.tempo += 0.2
		e.rottami.esplodi(t, Transform3D(Basis.IDENTITY, POSTO), Vector3(0.0, 0.0, -100.0), i)
	uguale(e.rottami._voli.size(), Rottami.POSTI_TELEFONO, "sul telefono al massimo %d scoppi dello stesso modello" % Rottami.POSTI_TELEFONO)
	uguale(e.rottami.vivi(), 1, "tutti in una chiamata di disegno")
	uguale(e.rottami.esplodi(t, Transform3D(Basis.IDENTITY, POSTO), Vector3(INF, 0.0, 0.0), 1), -1, "numeri rotti: niente")


## dove il pezzo tocca l'acqua lo dicono i conti in GDScript: lo spruzzo deve nascere lì
func prova_lo_spruzzo_nasce_dove_cade_il_pezzo() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1)
	var t: Rottami.Tipo = e.rottami.tipo_di(v)
	var id: int = e.rottami.esplodi(t, Transform3D(Basis.IDENTITY, Vector3(9000.0, 60.0, -7000.0)), Vector3(0.0, 0.0, -100.0), 5)
	var arrivi: Array[Array] = e.rottami.arrivi(id, 0.0)
	uguale(arrivi.size(), Rottami.QUANTI_TOCCANO, "i pezzi più grossi arrivano tutti")
	var grandi: Array = range(t.raggi.size())
	grandi.sort_custom(func(a: int, b: int) -> bool: return t.raggi[a] > t.raggi[b])
	for i: int in arrivi.size():
		var p: Vector3 = e.rottami.dove(id, grandi[i], arrivi[i][0])
		verifica(absf(p.y) < 0.6 and Vector2(p.x - arrivi[i][1].x, p.z - arrivi[i][1].z).length() < 0.1, "%s tocca l'acqua dove si alza lo spruzzo (quota %.2f)" % [t.nomi[grandi[i]], p.y])


func prova_i_fori_cadono_sulla_pelle() -> void:
	var e: Effetti = _effetti()
	for id: StringName in MODELLI:
		var v: VistaMezzo = _aereo(10 + MODELLI.find(id), id)
		var t: Rottami.Tipo = e.rottami.tipo_di(v)
		var largo: float = v.scheda.misure.x * 0.5
		var dietro: float = 2.39 if id == &"p38" else 0.0          # nel P-38 dietro l'ala in mezzo c'è aria: la fusoliera sono le due travi
		for locale: Vector3 in [Vector3(largo * 0.4, 0.0, 0.4), Vector3(-largo * 0.6, 0.0, 0.3), Vector3(dietro, 0.3, 2.5)]:
			for verso: Vector3 in [Vector3(0.0, 0.0, -1.0), Vector3(0.3, -0.8, -0.5).normalized()]:
				var preso: Dictionary = e.danni.trova_pelle(t, locale, verso)
				if verso.y < -0.5:
					verifica(not preso.is_empty(), "%s: un colpo dall'alto in %s trova la pelle" % [id, locale])
				if not preso.is_empty():
					verifica((preso["normale"] as Vector3).dot(verso) <= 0.0, "%s: la lamiera guarda chi spara" % id)


func prova_un_colpo_lascia_il_segno_e_basta() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1)
	var altro: VistaMezzo = _aereo(2)
	var corpo: MeshInstance3D = v.find_child("Corpo", true, false) as MeshInstance3D
	var prima: Material = corpo.get_surface_override_material(0)
	var colpo: Evento = _evento(Evento.Tipo.COLPO_AEREO, v, Vector3(2.0, 0.0, 0.4), &"ala_radice", 0.8)
	colpo.verso = Vector3(0.0, -0.8, -0.6)
	e.evento(colpo)
	uguale(e.danni.quanti(), 1, "un aereo ferito")
	verifica(corpo.get_surface_override_material(0) != prima, "l'aereo colpito prende la pelle ferita")
	verifica((altro.find_child("Corpo", true, false) as MeshInstance3D).get_surface_override_material(0) == prima, "quello accanto resta com'era")
	for i: int in 60:
		e.evento(colpo)
	verifica(e.danni._feriti[1].colpi.size() <= DanniVisibili.COLPI_MAX, "i fori hanno un tetto")
	e.svuota()
	verifica(corpo.get_surface_override_material(0) == prima, "partita nuova: torna la vernice di prima")


## Difetto del 22/12 (giro sui simulatori): con un'immagine a virgola mobile lunga, sui telefoni con OpenGL i danni si fermavano al primo aggiornamento.
## Ora l'immagine è a 16 bit e tutto quello che ci si scrive deve sopravvivere a 16 bit: maschere dei colpi, tipo dei colpi, tempi del fuoco.
func prova_i_numeri_dei_danni_stanno_in_sedici_bit() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1)
	Mondo.tempo = 5003.25
	e.evento(_evento(Evento.Tipo.INCENDIO, v, Vector3(1.6, 0.0, 0.4), &"serbatoio", 1.0))
	for i: int in 40:
		var colpo: Evento = _evento(Evento.Tipo.COLPO_AEREO, v, Vector3(1.4 + 0.05 * float(i), 0.0, 0.4), &"ala_radice", 0.3 if i % 3 > 0 else 0.9)
		colpo.verso = Vector3(0.0, -0.8, -0.6)
		e.evento(colpo)
	e.danni.fotogramma()
	var f: DanniVisibili.Ferito = e.danni._feriti[1]
	uguale(e.danni._immagine.get_format(), Image.FORMAT_RGBAH, "l'immagine dei danni è a 16 bit")
	uguale(e.danni._tessitura.get_format(), Image.FORMAT_RGBAH, "e la tessitura pure")
	uguale(f.colpi.size(), DanniVisibili.COLPI_MAX, "la prova riempie tutti i posti dei colpi")
	var toccati: int = 0
	for cella: int in 32:
		var c: Color = e.danni._immagine.get_pixel(DanniVisibili.CELLE + cella, f.riga)
		for pezzo: float in [c.r, c.g, c.b]:
			verifica(pezzo >= 0.0 and pezzo <= 255.0 and is_equal_approx(pezzo, roundf(pezzo)), "cella %d: pezzo di maschera intero (%f)" % [cella, pezzo])
		toccati |= int(c.r) | int(c.g) << 8 | int(c.b) << 16
	uguale(toccati, (1 << DanniVisibili.COLPI_MAX) - 1, "ogni colpo sta in almeno una cella, anche l'ultimo")
	for i: int in f.colpi.size():
		uguale(int(e.danni._immagine.get_pixel(i * 2 + 1, f.riga).a), int(f.colpi[i]["tipo"]), "colpo %d: il tipo resta quello" % i)
	var zona: int = DanniVisibili.ZONE.find(&"ala_dx")
	var letto: float = e.danni._immagine.get_pixel(DanniVisibili.ZONE_DA + 2, f.riga)[zona] * DanniVisibili.GIRO + e.danni._immagine.get_pixel(DanniVisibili.ZONE_DA + 4, f.riga)[zona]
	vicino(letto, 5003.25, 0.02, "dopo un'ora e mezza il fuoco parte ancora dal secondo giusto")
	var guscio: String = FileAccess.get_file_as_string("res://effetti/danni/danni.gdshaderinc")
	verifica(guscio.contains("const float GIRO = %.1f;" % DanniVisibili.GIRO) and guscio.contains("ivec2(%d + cz * 8 + cx" % DanniVisibili.CELLE)
		and guscio.contains("ivec2(%d, riga_dati)" % (DanniVisibili.ZONE_DA + 7)) and DanniVisibili.ZONE_DA + 8 == DanniVisibili.LARGO, "lo shader legge negli stessi posti")


## nessun effetto riscrive immagini a virgola mobile lunga: vedi sopra
func prova_niente_immagini_a_trentadue_bit() -> void:
	for via: String in _sorgenti("res://effetti"):
		var testo: String = FileAccess.get_file_as_string(via)
		for formato: String in ["FORMAT_RF", "FORMAT_RGF", "FORMAT_RGBF", "FORMAT_RGBAF"]:
			verifica(not testo.contains(formato), "%s: %s si blocca su OpenGL, usare il formato corto" % [via, formato])


func _sorgenti(cartella: String) -> PackedStringArray:
	var via: PackedStringArray = []
	for nome: String in DirAccess.get_files_at(cartella):
		if nome.ends_with(".gd"):
			via.append(cartella.path_join(nome))
	for sotto: String in DirAccess.get_directories_at(cartella):
		via.append_array(_sorgenti(cartella.path_join(sotto)))
	return via


func prova_la_bruciatura_cresce_e_si_ferma() -> void:
	var e: Effetti = _effetti()
	var v: VistaMezzo = _aereo(1)
	e.evento(_evento(Evento.Tipo.INCENDIO, v, Vector3(1.6, 0.0, 0.4), &"serbatoio", 1.0))
	verifica(e.danni.bruciato(1, &"ala_dx") < 0.05, "appena preso fuoco non è già nero")
	Mondo.tempo += DanniVisibili.BRUCIA_IN * 0.5
	var mezzo: float = e.danni.bruciato(1, &"ala_dx")
	verifica(mezzo > 0.2 and mezzo < 0.8, "a metà strada è a metà (%.2f)" % mezzo)
	uguale(e.danni.bruciato(1, &"ala_sx"), 0.0, "l'altra ala è sana")
	e.evento(_evento(Evento.Tipo.INCENDIO, v, Vector3(1.6, 0.0, 0.4), &"serbatoio", 0.0))
	Mondo.tempo += 30.0
	vicino(e.danni.bruciato(1, &"ala_dx"), mezzo, 0.01, "spento il fuoco non si allarga più, ma il nero resta")


## la pelle ferita rifà i conti della vernice dei mezzi: se una cambia e l'altra no, l'aereo cambia colore al primo colpo
func prova_la_pelle_ferita_e_la_stessa_vernice() -> void:
	var vernice: String = FileAccess.get_file_as_string("res://mezzi/materiali/vernice.gdshader")
	# ciò che vale solo nell'hangar («#ifdef AL_CHIUSO») non riguarda chi vola: là non ci sono ferite
	vernice = RegEx.create_from_string("(?s)#ifdef AL_CHIUSO\\n.*?#endif\\n").sub(vernice, "", true)
	var pelle: String = FileAccess.get_file_as_string("res://effetti/danni/pelle.gdshaderinc")
	for nome: String in ["colore", "orm", "normali", "rilievo", "ruvidita_minima", "nitido"]:
		uguale(_uniforme(pelle, nome), _uniforme(vernice, nome), "l'uniforme «%s» è uguale" % nome)
	for riga: String in ["texture(orm, UV, -nitido).rgb", "ALBEDO = texture(colore, UV, -nitido).rgb;", "ROUGHNESS = max(m.g, ruvidita_minima);", "METALLIC = m.b;", "AO = m.r;", "AO_LIGHT_AFFECT = 0.15;", "FOG = v_aria;", "NORMAL_MAP_DEPTH = rilievo;", "BROWSER_VERTICE(MODEL_NORMAL_MATRIX * NORMAL)", "BROWSER_RIEMPI(rilievo)", "BROWSER_SOLE"]:
		verifica(vernice.contains(riga), "la vernice fa ancora «%s»: se no va cambiata anche effetti/danni/pelle.gdshaderinc" % riga)
	# la «velatura» (schiarire o annerire gli aerei fermi) vale 1 per chi vola: la pelle ferita non ne ha bisogno, se resta così di partenza
	verifica(vernice.contains("uniform vec3 velatura = vec3(1.0);"), "di partenza la velatura non cambia il colore")
	var righe: int = vernice.count(";\n") - vernice.count("ALBEDO *= velatura;\n")
	verifica(righe == 17, "la vernice non ha righe nuove (%d): se servono, vanno anche nella pelle ferita" % righe)
	for via: String in ["res://effetti/danni/ferita.gdshader", "res://effetti/rottami/monco.gdshader"]:
		var testo: String = FileAccess.get_file_as_string(via)
		verifica(testo.contains("diffuse_burley") and testo.contains("specular_schlick_ggx"), "%s: la stessa luce della vernice" % via)
		verifica(testo.contains("BROWSER_RIEMPI(s.fn)") and testo.contains("BROWSER_SOLE"), "%s: la stessa luce della vernice anche nel browser" % via)
	for via: String in ["res://mezzi/materiali/vernice.gdshader", "res://effetti/danni/ferita.gdshader", "res://effetti/rottami/monco.gdshader"]:
		var testo: String = FileAccess.get_file_as_string(via)      # colpiti, la cabina e le lancette restano
		for pezzo: String in ["ABITACOLO_VERTICE", "ABITACOLO_FRAMMENTO(UV)", "ABITACOLO_LUCE_BROWSER", "ABITACOLO_LUCE\n"]:
			verifica(testo.contains(pezzo), "%s: manca %s" % [via, pezzo.strip_edges()])


## l'aereo di chi gioca legge le mappe più fitte (Nitido): colpito deve restare così, la pelle ferita non torna molle
func prova_la_pelle_ferita_resta_nitida() -> void:
	var pelle: String = FileAccess.get_file_as_string("res://effetti/danni/pelle.gdshaderinc")
	verifica(pelle.contains("texture(orm, uv, -nitido)") and pelle.contains("texture(colore, uv, -nitido)"), "la pelle ferita non usa la correzione")
	for via: String in ["res://effetti/danni/ferita.gdshader", "res://effetti/rottami/monco.gdshader"]:
		verifica(FileAccess.get_file_as_string(via).contains("texture(normali, UV, -nitido)"), "%s: le normali non usano la correzione" % via)
	var da := ShaderMaterial.new()
	da.shader = Nitido.VERNICE
	da.set_shader_parameter(&"nitido", Nitido.ATOLLO)
	var a := ShaderMaterial.new()
	a.shader = load("res://effetti/danni/ferita.gdshader")
	Rottami.copia_vernice(da, a)
	uguale(a.get_shader_parameter(&"nitido"), Nitido.ATOLLO, "la correzione passa al materiale ferito")


func _uniforme(testo: String, nome: String) -> String:
	for riga: String in testo.split("\n"):
		if riga.begins_with("uniform") and riga.contains(" %s " % nome):
			return riga.get_slice(";", 0)
	return "manca"


## con «fix_alpha_border» Godot colora i punti trasparenti, e nei fogli che si sommano alla luce attorno ai lampi compaiono riquadri rosa
func prova_niente_riquadri_attorno_ai_lampi() -> void:
	var guardati: int = 0
	for f: String in DirAccess.get_files_at("res://effetti/fogli"):
		if f.ends_with(".webp.import") and not f.contains("_moto"):          # quelli del moto non hanno trasparenza
			guardati += 1
			verifica(not FileAccess.get_file_as_string("res://effetti/fogli/" + f).contains("process/fix_alpha_border=true"), "%s: fix_alpha_border va spento" % f)
	verifica(guardati >= 9, "i fogli sono stati guardati (%d)" % guardati)


## le app da telefono portano solo i fogli piccoli, e lì si può scegliere il profilo alto
func prova_gli_scoppi_ci_sono_anche_senza_i_fogli_grandi() -> void:
	var solo_piccoli: Callable = func(via: String) -> bool: return ResourceLoader.exists(via) and (via.ends_with("_telefono.webp") or not ResourceLoader.exists(via.trim_suffix(".webp") + "_telefono.webp"))
	var solo_grandi: Callable = func(via: String) -> bool: return ResourceLoader.exists(via) and not via.ends_with("_telefono.webp")
	for nome: String in ["fiamma", "fumo", "acqua", "scoppio", "flak", "terra", "minuti", "fumo_moto", "fiamma_moto"]:
		for piccolo: bool in [false, true]:
			for manca: Callable in [solo_piccoli, solo_grandi]:
				var via: String = Scoppi.via_foglio(nome, piccolo, manca)
				verifica(ResourceLoader.exists(via) and manca.call(via), "%s: con metà dei fogli si usa quello che c'è (%s)" % [nome, via])
			verifica(Scoppi.via_foglio(nome, piccolo, ResourceLoader.exists).ends_with("_telefono.webp") == piccolo or not ResourceLoader.exists("res://effetti/fogli/%s_telefono.webp" % nome),
				"%s: con tutti e due si usa quello giusto" % nome)
