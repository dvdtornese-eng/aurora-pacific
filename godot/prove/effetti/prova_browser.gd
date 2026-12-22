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


# ---- la formula che sceglie quanto coprono fumo e fuoco nel browser (effetti/uscita.gdshaderinc), rifatta qui riga per riga ----
const IMPRONTA_USCITA := "de33a28ad68649da9e096bb543cdf38d"


func _curva(luce: Vector3) -> Vector3:
	var x := Vector3(pow(luce.x, 1.25), pow(luce.y, 1.25), pow(luce.z, 1.25)) * 9.6
	return x / (x + Vector3.ONE)


func _luce(schermo: Vector3) -> Vector3:
	var x: Vector3 = schermo / (Vector3.ONE - schermo) / 9.6
	return Vector3(pow(x.x, 0.8), pow(x.y, 0.8), pow(x.z, 0.8))


# come uscita_mista (di giorno), ma rende il colore come si vede: xyz il colore pieno, w quanto copre
func _mista(c: Vector3, a: float, fondo: Vector3) -> Vector4:
	const PIENA := 0.985
	var prima: Vector3 = _curva(fondo)
	var cambia: Vector3 = _curva(c + fondo * (1.0 - a)) - prima
	var proprio: Vector3 = _curva(c / maxf(a, 0.002)).minf(PIENA)
	var passo: Vector3 = proprio - prima
	var peso: Vector3 = passo * passo + Vector3.ONE * 0.002
	var quote: Vector3 = ((cambia * passo + Vector3.ONE * a * 0.002) / peso).max((cambia / (Vector3.ONE * PIENA - prima).maxf(0.05)).max(-cambia / prima))
	var esatta: float = clampf(maxf(maxf(quote.x, quote.y), quote.z), 1e-3, 1.0)
	var col_fondo: Vector3 = (prima + cambia / esatta).clampf(0.0, PIENA)
	var propria: float = clampf((cambia.dot(passo) + a * 0.002) / (passo.dot(passo) + 0.002), 1e-3, 1.0)
	var corpo: float = clampf(2.0 * a / (a + maxf(maxf(c.x, c.y), c.z) + 1e-6), 0.0, 1.0) * minf(a / 0.3, 1.0)
	var copre: float = lerpf(esatta, propria, corpo)
	var pieno: Vector3 = (col_fondo * esatta).lerp(proprio * propria, corpo) / copre
	return Vector4(pieno.x, pieno.y, pieno.z, copre)


func prova_la_formula_e_quella_dello_shader() -> void:
	var t: String = RegEx.create_from_string("//[^\\n]*").sub(FileAccess.get_file_as_string("res://effetti/uscita.gdshaderinc"), "", true)
	t = RegEx.create_from_string("\\s+").sub(t.substr(t.find("vec3 uscita_schermo")), "", true)
	uguale(t.md5_text(), IMPRONTA_USCITA, "uscita_schermo o uscita_mista sono cambiate: si rifà uguale `_mista` qui sopra, poi si aggiorna l'impronta")


# Tanti sbuffi uno sull'altro devono dare il colore che si vedrebbe nell'app. Il 22/12 un fumo nero contro il cielo diventava viola.
func prova_tanti_strati_non_cambiano_tinta() -> void:
	var fondi: Dictionary[String, Vector3] = {"cielo": Vector3(95, 148, 212), "orizzonte": Vector3(190, 210, 230), "mare": Vector3(30, 75, 130), "notte": Vector3(12, 20, 45)}
	var corpi: Dictionary[String, Vector3] = {"fumo nero": Vector3(0.05, 0.047, 0.045), "fumo grigio": Vector3(0.16, 0.155, 0.15),
		"fumo chiaro": Vector3(0.42, 0.42, 0.43), "schiuma": Vector3(0.7, 0.72, 0.75), "fuoco rosso": Vector3(0.72, 0.085, 0.008),
		"arancio": Vector3(1.45, 0.42, 0.045), "giallo": Vector3(1.95, 0.98, 0.24), "cuore": Vector3(2.0, 1.75, 1.1)}
	var somma: float = 0.0
	var quanti: int = 0
	for f: String in fondi:
		var fondo: Vector3 = _luce(fondi[f] / 255.0)
		for k: String in corpi:
			for a: float in [0.15, 0.35, 0.6, 0.85] as Array[float]:
				var c: Vector3 = corpi[k] * a
				var e: Vector4 = _mista(c, a, fondo)
				var vero: Vector3 = fondo
				var visto: Vector3 = _curva(fondo)
				for strato: int in 8:
					vero = c + vero * (1.0 - a)
					visto = visto * (1.0 - e.w) + Vector3(e.x, e.y, e.z) * e.w
					var scarto: Vector3 = (visto - _curva(vero)).abs()
					somma += (scarto.x + scarto.y + scarto.z) / 3.0
					quanti += 1
					if k.begins_with("fumo"):
						# la tinta: quanto più blu che rosso
						var tinta: float = (visto.z - visto.x) - (_curva(vero).z - _curva(vero).x)
						verifica(absf(tinta) < 0.15, "%s contro %s, %d strati coperti %.2f: la tinta è spostata di %+.2f" % [k, f, strato + 1, a, tinta])
	verifica(somma / quanti < 0.025, "errore medio %.4f" % (somma / quanti))


## Un materiale va compilato la prima volta che si disegna, e nel browser il gioco intanto è fermo. Il 22/12 in 12 scene di combattimento ne
## nascevano 57 mentre si sparava. Qui girano i passi veri dell'attesa: ogni shader di effetti/ deve essersi visto. Contati davvero, nel
## browser, li conta strumenti/effetti/prova-browser.mjs --prepara si
func prova_in_battaglia_non_nasce_nessuno_shader() -> void:
	var p := Preparazione.new()
	radice.add_child(p)
	p.elenca(&"op3-m1", true, true)
	var visti: Dictionary[String, String] = {}
	var aerei: int = 0
	for passo: Dictionary in p.passi:
		var chiave: String = passo["chiave"]
		if chiave.begins_with("mezzo:"):
			aerei += 1
		if not (passo["gruppo"] == &"armi" or chiave in ["volo:partita", "volo:effetti"] or (chiave.begins_with("mezzo:") and aerei <= 2)):
			continue
		var da: int = Time.get_ticks_msec()
		(passo["fai"] as Callable).call()
		if chiave.begins_with("effetto:"):
			verifica(Time.get_ticks_msec() - da < 1000, "«%s» è un passo corto (%d ms)" % [chiave, Time.get_ticks_msec() - da])
		await fotogrammi(2)
		for n: Node in p.find_children("*", "GeometryInstance3D", true, false):
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh if n is MultiMeshInstance3D else null
			if (n as Node3D).is_visible_in_tree() and (mm == null or (mm.instance_count > 0 and mm.visible_instance_count != 0)):
				for m: Material in Preparazione.materiali_di(n):
					if m is ShaderMaterial and not visti.has((m as ShaderMaterial).shader.resource_path):
						visti[(m as ShaderMaterial).shader.resource_path] = chiave
		p._togli_di_mezzo()          # come in `esegui`: da qui in poi quell'aereo non si vede più, e con lui la sua pelle ferita
	for via: String in _shader():
		verifica(visti.has(via), "%s si vede la prima volta in battaglia: va aggiunto a Effetti.DA_MOSTRARE" % via)
	nota("chi li mostra: %s" % ", ".join(Array(_shader()).map(func(v: String) -> String: return "%s %s" % [v.get_file().get_basename(), visti.get(v, "NESSUNO")])))
	p.queue_free()


func prova_nel_browser_nessuna_luce_vera() -> void:
	verifica(LuciLampo.vere, "qui non è il browser: le luci si accendono")
	LuciLampo.vere = false
	var luci := LuciLampo.new()
	radice.add_child(luci)
	luci.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	luci.accendi(Vector3(0.0, 50.0, 0.0), Color.ORANGE, 9.0, 130.0, 1.0)
	luci.fotogramma()
	uguale(luci.accesi_ora(), 1, "il lampo c'è, e il mare lo specchia")
	for l: Node in luci.get_children():
		verifica(not (l as OmniLight3D).visible, "ma nessuna luce vera, che farebbe ricompilare ciò che tocca")
	LuciLampo.vere = true
	luci.queue_free()
