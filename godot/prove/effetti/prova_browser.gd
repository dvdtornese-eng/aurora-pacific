extends Prova
## Gli effetti nel browser (renderer Compatibility, il solo che c'è su iPhone dentro Safari). Tre cose lì sono diverse e tutte e tre
## hanno già rotto gli effetti una volta: colore e trasparenza passano dalla curva dello schermo prima di sommarsi (esplosioni nere),
## i dati liberi di un MultiMesh arrivano a 16 bit (la scia di un aereo colpito spariva), i limiti devono essere quelli del telefono.

const ORE: Array[float] = [0.0, 3.21, 100.37, 1999.996, 7200.123, 16000.5]


func _shader(cartella: String = "res://effetti") -> PackedStringArray:
	var trovati: PackedStringArray = []
	for f: String in DirAccess.get_files_at(cartella):
		if f.ends_with(".gdshader"):
			trovati.append(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		trovati.append_array(_shader(cartella.path_join(d)))
	return trovati


# il testo di uno shader con dentro i pezzi che include, senza commenti
func _testo(via: String) -> String:
	var testo: String = RegEx.create_from_string("//[^\\n]*").sub(FileAccess.get_file_as_string(via), "", true)
	for m: RegExMatch in RegEx.create_from_string("#include \"(res://effetti/[^\"]+)\"").search_all(testo):
		if not m.get_string(1).ends_with("uscita.gdshaderinc"):
			testo += _testo(m.get_string(1))
	return testo


func prova_ogni_effetto_sa_uscire_nel_browser() -> void:
	var tutti: PackedStringArray = _shader()
	verifica(tutti.size() >= 12, "trovati %d shader" % tutti.size())
	for via: String in tutti:
		var t: String = _testo(via)
		var nome: String = via.get_file()
		verifica(t.contains("al_motore(") or t.contains("uscita_mista("), "%s: il colore finale passa da al_motore o uscita_mista, se no nel browser è troppo scuro" % nome)
		if t.contains("blend_premul_alpha") or t.contains("blend_add"):
			var modi: PackedStringArray = []
			for m: RegExMatch in RegEx.create_from_string("render_mode [^;]*").search_all(t):
				modi.append(m.get_string())
			verifica(t.contains("#if CURRENT_RENDERER == RENDERER_COMPATIBILITY") and modi.size() == 2 and modi[0].contains("blend_mix"),
				"%s: nel browser le trasparenze sono blend_mix, se no escono nere o con gli orli colorati" % nome)
			verifica(t.contains("uscita_mista("), "%s: quanto copre lo dice uscita_mista" % nome)
		for m: RegExMatch in RegEx.create_from_string("uniform sampler2D (\\w+) : source_color").search_all(t):
			verifica(t.contains("da_foto("), "%s: «%s» si legge con da_foto, se no nel browser i colori sono slavati" % [nome, m.get_string(1)])
		verifica(RegEx.create_from_string("tempo_mondo\\s*-\\s*(INSTANCE_CUSTOM|COLOR)\\b").search(t) == null,
			"%s: un'ora scritta in un numero a 16 bit va a scatti di un secondo; vedi effetti/sedici_bit.gd" % nome)


func prova_le_ore_a_sedici_bit() -> void:
	for t: float in ORE + ([-2.5] as Array[float]):
		var ora: Vector2 = SediciBit.ora(t)
		var letta: Color = SediciBit.arriva(Color(ora.x, ora.y, 0.0, 0.0))
		vicino(letta.r * SediciBit.PASSO + letta.g, t, 1.0 / SediciBit.FINEZZA + 1e-4, "l'ora %.3f arriva giusta" % t)
		verifica(absf(SediciBit.arriva(Color(t, 0.0, 0.0, 0.0)).r - t) < 0.6 or t > 1024.0, "la conversione di prova è quella vera")
	verifica(absf(SediciBit.arriva(Color(7200.123, 0.0, 0.0, 0.0)).r - 7200.123) > 0.1, "scritta com'è, invece, a due ore di gioco sbaglia")


# quello che si scrive in colore e dati liberi deve arrivare uguale: qui non c'è niente che possa perdere cifre
func _esatti(c: Color, cosa: String) -> void:
	var a: Color = SediciBit.arriva(c)
	for i: int in 4:
		vicino(a[i], c[i], 0.0, "%s: il numero %d arriva intero" % [cosa, i])


func prova_scie_chiazze_e_rottami_arrivano_interi() -> void:
	for t: float in ORE:
		var dove: String = "all'ora %.0f" % t
		_esatti(ScieMare.ore(t, t + 31.7), "scia di siluro " + dove)
		_esatti(ScieMare.ore(t, ScieMare.MAI), "siluro ancora in corsa " + dove)
		_esatti(Chiazze.liberi(t, 90.0, 0.5), "chiazza " + dove)
		var w := Rottami.Volo.new()
		w.nato = t
		w.pezzi = 0x2BCDEF
		w.seme = 63
		w.spinta = 1.55
		w.vel = Vector3(96.0, -3.5, 120.0)
		for insieme: bool in [false, true]:
			w.insieme = insieme
			_esatti(w.colore(), "rottami " + dove)
			_esatti(w.liberi(), "rottami " + dove)
			var caso: int = absi(int(SediciBit.arriva(w.liberi()).a))
			uguale(caso >> 5, w.seme, "il seme si rilegge")
			vicino((caso & 31) / 20.0, w.spinta, 1e-6, "la spinta si rilegge")
			uguale(w.liberi().a < 0.0, insieme, "e si capisce se volano insieme")
			uguale(int(w.colore().b) | (int(w.colore().a) << 11), w.pezzi, "i pezzi scelti si rileggono")


func prova_i_nastri_arrivano_interi() -> void:
	for t: float in ORE:
		Mondo.tempo = t
		var n := Nastri.new()
		radice.add_child(n)
		var pos := Vector3(9000.0, 800.0, -7000.0)
		for i: int in 40:
			Mondo.tempo += 1.0 / 30.0
			pos += Vector3(70.0, -12.0, -90.0 + i * 3.0) / 30.0
			n.punto(7, &"caduta", pos, 0.8, 2.5)
		uguale(n.vive(), 1, "una scia sola")
		var s: Nastri.Scia = n._scie.values()[0]
		var posa: Transform3D = s.posa()
		var colore: Color = SediciBit.arriva(s.colore())
		var liberi: Color = SediciBit.arriva(s.liberi())
		vicino(posa.basis.y.x + colore.a, s.b_t, 1.0 / SediciBit.FINEZZA + 1e-3, "l'ora del capo nuovo si rilegge")
		vicino(liberi.a, s.stile + s.seme, 0.0, "stile e caso arrivano interi")
		for i: int in 3:
			vicino(colore[i], s.a_v[i], absf(s.a_v[i]) / 1000.0, "la velocità arriva quasi uguale")
		var vecchio: int = int(posa.origin.y)
		vicino((vecchio & 1023) / 1023.0, 0.8, 0.001, "la forza si rilegge")
		vicino(((vecchio >> 10) & 4095) / 256.0, 2.5, 0.001, "la larghezza si rilegge")
		uguale(vecchio >> 22, int(s.inizio) + 2 * int(s.fine), "i capi si rileggono")
		uguale(int(posa.origin.x), int(s.b_k), "il capo nuovo è intero anche a 32 bit")
		uguale(int(posa.basis.y.z), int(s.a_c), "la curva è intera anche a 32 bit")
		n.queue_free()
	Mondo.tempo = 0.0


## il browser è un telefono: stessi limiti, stesse immagini piccole. Il pacchetto del browser non porta neanche quelle grandi
func prova_nel_browser_i_limiti_sono_quelli_del_telefono() -> void:
	var misure: Array[Dictionary] = []
	for nome: String in ["mobile", "web", "high"]:
		var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
		radice.add_child(e)
		e.imposta_profilo(load("res://profili/%s.tres" % nome) as ProfiloGrafico)
		misure.append({"rottami": e.rottami.posti, "maglie": e.rottami.telefono, "nastri": e.nastri._posti, "mare": e.chiazze.mare.mm.instance_count,
			"terra": e.chiazze.terra.mm.instance_count, "scie": e.scie._mm.instance_count, "fogli": e.scoppi._telefono})
		e.queue_free()
	for cosa: String in misure[0]:
		uguale(misure[1][cosa], misure[0][cosa], "%s: nel browser come sul telefono" % cosa)
		verifica(misure[2][cosa] != misure[0][cosa], "%s: su un computer è diverso" % cosa)


func prova_le_maglie_dei_rottami_che_ci_sono() -> void:
	var piccola: String = Rottami.MAGLIE % ["f6f", "_telefono"]
	var grande: String = Rottami.MAGLIE % ["f6f", ""]
	uguale(Rottami.via_maglia(&"f6f", true, func(_v: String) -> bool: return true), piccola, "sul telefono la piccola")
	uguale(Rottami.via_maglia(&"f6f", false, func(_v: String) -> bool: return true), grande, "sul computer la grande")
	uguale(Rottami.via_maglia(&"f6f", false, func(v: String) -> bool: return v == piccola), piccola, "se il pacchetto porta solo la piccola, quella")
	uguale(Rottami.via_maglia(&"f6f", true, func(v: String) -> bool: return v == grande), grande, "un aereo senza versione piccola usa la grande")


## la prima fiammata di un aereo che scoppia usciva rosata: l'alone, che nel browser copre invece di sommarsi, le stava davanti
func prova_l_alone_sta_dietro_alla_fiammata() -> void:
	var strati: Array = Scoppi.new()._completa(RicetteScoppi.TUTTE[&"aereo"]["strati"], RicetteScoppi.TUTTE[&"aereo"]["fogli"])
	var web: Array = Scoppi._in_ordine(strati, true)
	uguale(web.size(), strati.size(), "gli strati ci sono tutti")
	verifica((web[0]["celle"] as Array).has(RicetteScoppi.BAGLIORE), "nel browser l'alone si disegna per primo")
	verifica(Scoppi._in_ordine(strati, false) == strati, "altrove l'ordine è quello della ricetta")


## i pezzi scelti viaggiano in due numeri da undici bit
func prova_nessun_aereo_ha_troppi_pezzi() -> void:
	for f: String in DirAccess.get_files_at("res://effetti/rottami/maglie"):
		if f.ends_with(".res"):
			var nomi: PackedStringArray = load("res://effetti/rottami/maglie/" + f).get_meta(&"nomi")
			verifica(nomi.size() <= Rottami.PRIMI * 2, "%s: %d pezzi" % [f, nomi.size()])
