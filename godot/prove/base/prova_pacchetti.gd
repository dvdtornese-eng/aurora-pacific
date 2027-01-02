extends Prova
## I pacchetti del browser: a nessuna missione del menu deve mancare un file, e la rete che cade non deve perdere la partita scelta.


## la pagina del browser, finta: i pacchetti arrivano un po' alla volta, uno la prima volta non arriva
class PaginaFinta:
	extends RefCounted
	var chiesti: Array[String] = []
	var lasciati: Array[String] = []
	var scesi: Array[String] = []          ## già sul dispositivo, scesi mentre si guardava il menu
	var difettoso: String = ""
	var anticipati: String = ""             ## ciò che è stato chiesto di far scendere in anticipo, l'ultima volta
	var _a_che_punto: Dictionary[String, float] = {}
	var _via: String = ""

	func _init(nomi: Array[StringName], via: String) -> void:
		_via = via
		for n: StringName in nomi:
			_a_che_punto[String(n)] = 0.0

	func pacchetti() -> String:
		var t: Dictionary = {}
		for n: String in _a_che_punto:
			t[n] = {"scaricare": 1000, "disco": 2000}
		return JSON.stringify(t)

	func anticipaPacchetti(nomi: String) -> void:
		anticipati = nomi

	func chiediPacchetto(nome: String) -> void:
		chiesti.append(nome)

	func daScaricare(nome: String) -> int:
		return 0 if nome in scesi else 1000000

	func statoPacchetto(nome: String) -> float:
		if nome == difettoso:
			difettoso = ""
			return -1.0
		_a_che_punto[nome] += 0.4
		return 2.0 if _a_che_punto[nome] > 1.0 else _a_che_punto[nome]

	func lasciaPacchetto(nome: String) -> void:
		lasciati.append(nome)
		_a_che_punto[nome] = 0.0

	func viaPacchetto(_nome: String) -> String:
		return _via


func prova_la_regola() -> void:
	uguale(Taglio.di("res://mezzi/aerei/f4f/f4f.glb"), &"aerei-f4f", "un aereo")
	uguale(Taglio.di("res://mezzi/aerei/f4f/f4f_colore_telefono.webp"), &"aerei-f4f-piene", "i colori di serie, piene, a parte dal modello")
	uguale(Taglio.di("res://mezzi/aerei/f4f/f4f_colore_ridotte.webp"), &"aerei-f4f-ridotte", "e il gemello ridotto, per i telefoni")
	uguale(Taglio.di("res://mezzi/aerei/f4f/f4f_lontano_colore.webp"), &"aerei-f4f-lontano", "i colori da lontano stanno con la sagoma")
	uguale(Taglio.di("res://mezzi/aerei/f4f/f4f_lontano.glb"), &"aerei-f4f-lontano", "col suo modello da lontano")
	uguale(Taglio.di("res://mezzi/aerei/f6f/f6f_lontano.glb"), Taglio.PARTENZA, "chi sta in partenza c'è tutto")
	uguale(Taglio.di("res://mezzi/aerei/f6f/f6f_orm_telefono.webp"), Taglio.PARTENZA, "chi sta in partenza ha le sue con sé")
	uguale(Taglio.di("res://mezzi/aerei/f6f/f6f_orm_ridotte.webp"), Taglio.MAI, "e il suo gemello ridotto non serve a nessuno")
	uguale(Taglio.di("res://mezzi/aerei/f4f/f4f_lontano_wake-1941_colore.webp"), &"livrea-f4f_wake-1941", "le livree storiche da sole")
	uguale(Taglio.di("res://mezzi/aerei/f6f/f6f_usmc-midway-1942_colore_telefono.webp"), &"livrea-f6f_usmc-midway-1942-piene", "anche quelle di chi sta in partenza")
	uguale(Taglio.di("mezzi/navi/akagi/akagi_colore.webp"), &"navi-akagi", "una nave, senza res://")
	uguale(Taglio.di("res://mezzi/navi/akagi/scheda.json"), Taglio.PARTENZA, "le schede servono sempre")
	uguale(Taglio.di("res://mezzi/materiali/vernice.gdshader"), Taglio.PARTENZA, "i materiali sono di tutti")
	uguale(Taglio.di("res://mezzi/materiali/interni_usa_orm_telefono.webp"), &"interni-usa", "sedili e comandi arrivano con chi li porta")
	uguale(Taglio.di("res://effetti/rottami/maglie/a6m_telefono.res"), &"aerei-a6m", "i rottami viaggiano col loro aereo")
	uguale(Taglio.di("res://dati/mappe/midway.bin"), &"mappa-midway", "le quote")
	uguale(Taglio.di("res://dati/mappe/midway.json"), Taglio.PARTENZA, "che la mappa c'è lo si sa subito")
	uguale(Taglio.di("res://isole/dati/midway/normali_largo.webp"), &"mappa-midway", "le immagini dell'isola con le sue quote")
	uguale(Taglio.di("res://mezzi/citta/tokyo/tokyo.glb"), &"citta-tokyo", "le case vere")
	uguale(Taglio.di("res://personaggi/voci/en/op3-m1_briefing.res"), &"voci-op3-m1", "le voci di una missione")
	uguale(Taglio.di("res://effetti/rottami/maglie/a6m.res"), Taglio.MAI, "i rottami pieni sono dei computer")
	uguale(Taglio.di("res://personaggi/pilota-usa/pilota-usa_normali.webp"), &"volti-pilota-usa", "chi parla al briefing viaggia da solo")
	uguale(Taglio.di("res://personaggi/pilota-cabina/pilota-cabina.glb"), &"volo-piloti", "chi sta in cabina no")
	uguale(Taglio.di("res://personaggi/voci/en/comune_sei.res"), &"comuni-en", "le voci di tutte le missioni, una lingua per parte")
	uguale(Taglio.di("res://oceano/dati/onde.bin"), &"volo-mare", "il mare")
	uguale(Taglio.di("res://lingue/voci.it.translation"), &"lingua-it", "i sottotitoli, ognuno nella sua lingua")
	uguale(Taglio.di("res://lingue/menu.it.translation"), Taglio.PARTENZA, "i testi del menu no")
	uguale(Taglio.di("res://personaggi/voci/battute.json"), Taglio.CAMPAGNA, "le frasi dei briefing")
	uguale(Taglio.di("res://audio/suoni/radio_honolulu.ogg"), Taglio.CAMPAGNA, "la radio che si sente in una sola missione")
	uguale(Taglio.di("res://oceano/mare.gdshader"), Taglio.PARTENZA, "script e shader si citano dappertutto")
	uguale(Taglio.di("res://audio/suoni/esplosione1.ogg"), &"volo-suoni", "gli scoppi")
	uguale(Taglio.di("res://audio/suoni/musica_menu.ogg"), Taglio.PARTENZA, "la musica del menu")
	uguale(Taglio.di("res://audio/suoni/ui_clic1.ogg"), Taglio.PARTENZA, "i tasti del menu")
	for id: StringName in Taglio.IN_CASA:
		verifica(id in CatalogoHangar.aerei(), "%s sta nella partenza e l'hangar lo sa mostrare" % id)
		uguale(Taglio.di("res://mezzi/aerei/%s/%s.glb" % [id, id]), Taglio.PARTENZA, "%s sta nella partenza" % id)


## battute.json pesa come tutta la mappa di un atollo e lo legge solo il briefing: in una battaglia libera non deve scendere
func prova_le_cose_di_campagna_solo_in_campagna() -> void:
	for id: StringName in Modi.TUTTI:
		verifica(not Taglio.CAMPAGNA in Pacchetti.della_missione(Modi.missione(id, {"seme": 7})), "%s non scarica la campagna" % id)
	verifica(Taglio.CAMPAGNA in Pacchetti.della_missione(Campagna.missione(&"op1-s1")), "op1-s1 sì")


## ciò che la partenza e i pacchetti di ogni missione caricano, dipendenze comprese, deve stare lì dentro
func prova_a_nessuna_missione_manca_un_file() -> void:
	var profilo: ProfiloGrafico = load("res://profili/mobile.tres")
	var tutto: PackedStringArray = []
	for est: String in [".tscn", ".gdshader", ".tres"]:
		tutto.append_array(Preparazione.file_del_gioco(est))
	var di_ogni_volo: Array[StringName] = [Taglio.PARTENZA, &"comuni-en", &"comuni-ja"]
	di_ogni_volo.append_array(Taglio.PARTI_DEL_VOLO)
	_dentro(tutto, di_ogni_volo, "partenza e volo", true)
	for volto: String in Taglio.VOLTI:
		_dentro(tutto, di_ogni_volo + ([StringName("volti-" + volto)] as Array[StringName]), volto, true)
	# il menu si apre con la partenza sola: né le sue scene né gli script che nominano possono pretendere qualcosa del volo
	_dentro(Preparazione.del_menu() + Preparazione.file_del_gioco(".tscn", "res://interfaccia"), [Taglio.PARTENZA], "menu", true)
	_dentro(Preparazione.file_del_gioco(".gd"), [Taglio.PARTENZA], "script", true)
	for id: StringName in AmbienteMissione.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var suoi: Array[StringName] = Pacchetti.della_missione(m)
		suoi.append(Taglio.PARTENZA)
		_dentro(Scorta.elenco(m, profilo), suoi, String(id), false)
		verifica(StringName("voci-%s" % id) in suoi, "%s: chiede le sue voci" % id)
		# e nella partita vera: chi compare in volo ha il suo modello lì dentro
		var prima: Dictionary = SchedaMezzo.ripieghi
		var p: Partita = Preparazione.partita_di(m)
		SchedaMezzo.ripieghi = m.get("ripiego_modelli", {})
		for x: Mezzo in Preparazione.mezzi_da_preparare(p):
			var s: SchedaMezzo = Preparazione._scheda_di(x)
			verifica(s == null or Taglio.di(s.scena) in suoi, "%s: in volo c'è «%s», ma il suo pacchetto non lo chiede nessuno" % [id, x.tipo])
		SchedaMezzo.ripieghi = prima
		var mappa: String = AmbienteMissione.mappa(m)
		verifica(mappa == "" or StringName("mappa-" + mappa) in suoi, "%s: chiede la mappa %s" % [id, mappa])
	# e le mappe con le case vere le fanno arrivare: senza, la città resterebbe dipinta
	var case: Dictionary[String, StringName] = {"tokyo": &"citta-tokyo", "kanoya": &"citta-tokyo", "oahu": &"citta-pacifico", "luzon": &"citta-pacifico"}
	for mappa: String in case:
		var suoi: Array[StringName] = Pacchetti.della_missione({"id": "finta", "ambiente": {"mappa": mappa}})
		verifica(case[mappa] in suoi, "%s: chiede le sue case" % mappa)
		verifica((&"citta-tokyo_centro" in suoi) == (mappa == "tokyo"), "%s: i palazzi in muratura servono solo a Tokyo" % mappa)


## `solo_suoi`: si parte solo dai file di quei pacchetti (nell'elenco ci sono anche quelli degli altri)
func _dentro(vie: PackedStringArray, pacchetti: Array[StringName], chi: String, solo_suoi: bool) -> void:
	var visti: Dictionary[String, bool] = {}
	var coda: Array[String] = []
	for v: String in vie:
		if not solo_suoi or Taglio.di(v) in pacchetti:
			coda.append(v)
	var fuori: PackedStringArray = []
	while not coda.is_empty():
		var v: String = coda.pop_back()
		if visti.has(v):
			continue
		visti[v] = true
		if not Taglio.di(v) in pacchetti:
			fuori.append(v)
			continue
		for d: String in ResourceLoader.get_dependencies(v):
			var dove: String = d.get_slice("::", 2) if d.contains("::") else d
			if dove.begins_with("res://") and not dove.begins_with("res://.godot/"):
				coda.append(dove)
	verifica(fuori.is_empty(), "%s: file che starebbero in un pacchetto non chiesto: %s" % [chi, ", ".join(fuori.slice(0, 5))])


## il clic di un tasto del menu apre la tabella di tutti i suoni quando quelli della battaglia non sono ancora arrivati: niente errori,
## e in volo ci devono essere lo stesso (22/12: la tabella restava vuota e si combatteva in silenzio)
func prova_il_clic_del_menu_non_zittisce_la_battaglia() -> void:
	var via: String = "user://prova_pacchetto5.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto5.txt", "cinque".to_utf8_buffer())
	p.flush()
	var di_prima: TabellaSuoni = TabellaSuoni._unica
	TabellaSuoni._unica = null
	Pacchetti.usa(PaginaFinta.new([&"volo-suoni"] as Array[StringName], via))
	var lettore: AudioStreamPlayer = SuoniUI.suona(&"clic")
	var tab: TabellaSuoni = TabellaSuoni.unica()
	verifica(lettore != null and lettore.stream != null, "il tasto suona")
	uguale(tab.errori, PackedStringArray(), "e nessuno si lamenta di ciò che deve ancora arrivare")
	tab.carica()
	var muti: Array = tab.schede.values().filter(func(s: SchedaSuono) -> bool: return s.flussi.is_empty())
	verifica(muti.size() > 20, "la battaglia non è ancora arrivata (%d suoni)" % muti.size())
	verifica(await Pacchetti.prendi([&"volo-suoni"] as Array[StringName]), "arriva")
	tab.carica()
	uguale(muti.filter(func(s: SchedaSuono) -> bool: return s.flussi.is_empty()).map(func(s: SchedaSuono) -> StringName: return s.chiave), [], "e ogni suono ha il suo file")
	uguale(TabellaSuoni.unica(), tab, "con la stessa tabella")
	Pacchetti.usa(null)
	TabellaSuoni._unica = di_prima
	DirAccess.remove_absolute(via)


## la missione che si sceglie nel menu comincia a scendere subito, non a «Vola»
func prova_la_missione_scelta_scende_in_anticipo() -> void:
	var era: Array = [SceltaVolo.modalita, SceltaVolo.missione, SceltaVolo.missione_campagna]
	SceltaVolo.scegli(&"campagna", SceltaVolo.campagna()[2])
	var suoi: Array[StringName] = Pacchetti.della_missione(Campagna.missione(SceltaVolo.missione))
	var pagina: PaginaFinta = PaginaFinta.new(suoi, "")
	Pacchetti.usa(pagina)
	SceltaVolo.anticipa()
	uguale(pagina.anticipati, ",".join(suoi), "scende ciò che serve a quella scelta")
	pagina.anticipati = ""
	SceltaVolo.scegli(&"dogfight")
	SceltaVolo.anticipa()
	uguale(pagina.anticipati, "", "nei voli liberi il posto non si sa ancora")
	Pacchetti.usa(null)
	SceltaVolo.modalita = era[0]
	SceltaVolo.missione = era[1]
	SceltaVolo.missione_campagna = era[2]


## dal menu non scende la prossima missione di campagna: con poca rete toglieva banda alla battaglia scelta poi
func prova_dal_menu_scende_solo_il_volo() -> void:
	var pagina: PaginaFinta = PaginaFinta.new([Taglio.VOLO] as Array[StringName], "")
	Pacchetti.usa(pagina)
	Pacchetti.anticipa_dal_menu()
	uguale(pagina.anticipati, String(Taglio.VOLO), "solo ciò che serve a ogni volo")
	Pacchetti.usa(null)


## di voci e sottotitoli scende solo ciò che chi gioca sente e legge
func prova_una_lingua_sola() -> void:
	var lingua: String = Traduzioni.lingua
	Traduzioni.imposta("it")
	var suoi: Array[StringName] = Pacchetti.della_missione(Modi.missione(&"atollo", {"seme": 7}))
	verifica(&"lingua-it" in suoi and not &"lingua-fr" in suoi and not &"lingua-en" in suoi, "i sottotitoli in italiano e basta")
	verifica(&"comuni-en" in suoi and not &"comuni-ja" in suoi, "da americani si sentono le voci americane")
	Traduzioni.imposta(lingua)


## in una battaglia libera la sagoma di chi entra dopo non ferma il decollo: chi compare prima che arrivi la riceve appena c'è
func prova_le_sagome_di_chi_entra_dopo() -> void:
	var via: String = "user://prova_pacchetto6.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto6.txt", "sei".to_utf8_buffer())
	p.flush()
	var m: Dictionary = Modi.missione(&"atollo", {"seme": 7})
	Pacchetti.usa(null)
	var tutti: Array[StringName] = Pacchetti.della_missione(m)
	for n: StringName in tutti.duplicate() as Array[StringName]:
		if String(n).ends_with(Taglio.PIENE):
			tutti.append(StringName(String(n).trim_suffix(Taglio.PIENE) + Taglio.RIDOTTE))
	Pacchetti.usa(PaginaTelefono.new(tutti, via))
	var tempi: Array[Array] = Pacchetti.in_due_tempi(m)
	verifica(&"aerei-a6m-lontano" in tempi[1], "gli Zero entrano dopo")
	verifica(&"navi-sims-lontano" in tempi[0] and &"navi-trasporto-lontano" in tempi[0], "le navi vicine si vedono dal primo istante")
	verifica(&"edifici-hangar_idrovolanti-lontano" in tempi[1] and &"navi-akagi-lontano" in tempi[1] and &"navi-mogami-lontano" in tempi[1], "ciò che sta oltre i 3800 m arriva in volo")
	await Pacchetti.prendi(tempi[0])
	Pacchetti.dopo = tempi[1]
	var zero: Aereo = Aereo.new()
	zero.tipo = &"a6m"
	zero.squadra = Mezzo.GIAPPONE
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(zero, load("res://profili/web.tres") as ProfiloGrafico)
	verifica(v.sagoma and v.senza_niente(), "comparso prima dei suoi file: aspetta, senza errori")
	var viste: Dictionary[int, VistaMezzo] = {zero.id: v}
	var r: Rifornimento = Rifornimento.new(viste)
	radice.add_child(r)
	r.set_process(false)
	for i: int in 400:
		if not v.senza_niente():
			break
		r.giro()
	verifica(not v.senza_niente(), "appena arriva la sagoma si vede")
	r.free()
	v.free()
	Pacchetti.dopo = []
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


func prova_dove_il_gioco_e_intero_non_si_aspetta() -> void:
	Pacchetti.usa(null)
	var servono: Array[StringName] = Pacchetti.della_missione(Campagna.missione(&"op3-m1"))
	verifica(servono.size() > 3, "la missione usa diversi pacchetti: %s" % ", ".join(servono))
	verifica(Pacchetti.mancano(servono).is_empty(), "ma qui non ne manca nessuno")
	verifica(await Pacchetti.prendi(servono), "e non c'è niente da prendere")


func prova_la_rete_cade_e_si_riprova() -> void:
	var via: String = "user://prova_pacchetto.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto.txt", "eccomi".to_utf8_buffer())
	p.flush()
	var nomi: Array[StringName] = [&"aerei-finto", &"mappa-finta"]
	var pagina: PaginaFinta = PaginaFinta.new(nomi, via)
	pagina.difettoso = "mappa-finta"
	Pacchetti.usa(pagina)
	uguale(Pacchetti.mancano(nomi + ([&"navi-mai-vista"] as Array[StringName])), nomi, "mancano quelli che la pagina ha")
	uguale(Pacchetti.peso(nomi), 2000, "quanto c'è da scaricare")
	var parti: Array[float] = []
	verifica(not await Pacchetti.prendi(nomi, func(x: float) -> void: parti.append(x)), "uno non arriva: lo dice")
	verifica(await Pacchetti.prendi(nomi, func(x: float) -> void: parti.append(x)), "la seconda volta arrivano")
	vicino(parti[-1], 1.0, 0.001, "la barra finisce piena")
	verifica(Pacchetti.mancano(nomi).is_empty(), "e non mancano più")
	uguale(FileAccess.get_file_as_string("res://prova_pacchetto_finto.txt"), "eccomi", "ciò che c'era dentro si legge")
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


## la schermata di scaricamento: cade la rete, si riprova, arriva; oppure si rinuncia
func prova_la_schermata_di_scaricamento() -> void:
	var via: String = "user://prova_pacchetto2.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto2.txt", "due".to_utf8_buffer())
	p.flush()
	var nomi: Array[StringName] = [&"mappa-finta"]
	var punto_di_prima: float = KitMenu.punto_finto
	KitMenu.punto_finto = 1.0
	for misura: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(820, 1180), Vector2i(1180, 820), Vector2i(1440, 900)]:
		for riprova: bool in [true, false]:
			var pagina: PaginaFinta = PaginaFinta.new(nomi, via)
			pagina.difettoso = "mappa-finta"
			Pacchetti.usa(pagina)
			var vista: SubViewport = SubViewport.new()
			vista.size = misura
			radice.add_child(vista)
			var s: Scarico = Scarico.new("L'ultima portaerei del Mar dei Coralli")
			vista.add_child(s)
			var esito: Array[bool] = []
			var gira: Callable = func() -> void: esito.append(await s.porta(nomi))
			gira.call()
			await fotogrammi(2)
			verifica(s.riprova.visible and s.indietro.visible and not s.barra.visible, "la rete è caduta: si può riprovare o tornare")
			verifica(not s.riprova.get_rect().intersects(s.indietro.get_rect()), "%s: i due pulsanti non si toccano" % misura)
			verifica(Rect2(Vector2.ZERO, misura).encloses(s.riprova.get_rect().merge(s.indietro.get_rect())), "%s: stanno nello schermo" % misura)
			verifica(minf(s.riprova.size.y, s.indietro.size.y) >= 44.0, "%s: si toccano col dito" % misura)
			(s.riprova if riprova else s.indietro).pressed.emit()
			var fine: int = Time.get_ticks_msec() + 4000
			while esito.is_empty() and Time.get_ticks_msec() < fine:
				await fotogrammi(1)
			uguale(esito, [riprova] as Array[bool], "%s: come è finita" % ("riprova" if riprova else "torna al menu"))
			vista.queue_free()
	KitMenu.punto_finto = punto_di_prima
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


## al posto del fondo nero la carta si avvicina al luogo della battaglia: ogni missione ha il suo, e le scritte non ci finiscono sopra
func prova_la_carta_porta_al_posto_della_missione() -> void:
	var punto_di_prima: float = KitMenu.punto_finto
	KitMenu.punto_finto = 1.0
	for id: StringName in AmbienteMissione.giocabili():
		var d: Vector2 = LuoghiMissioni.di(id)
		verifica(d.is_finite() and Rect2(CartaPacifico.OVEST, CartaPacifico.SUD, CartaPacifico.EST - CartaPacifico.OVEST,
				CartaPacifico.NORD - CartaPacifico.SUD).has_point(d), "%s ha il suo posto sulla carta" % id)
	for misura: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(820, 1180), Vector2i(1180, 820), Vector2i(1440, 900)]:
		for id: StringName in [&"op1-m1", &"op1-g1", &"op2-m1", &"op2-m4", &"op3-m2"]:
			var vista: SubViewport = SubViewport.new()
			vista.size = misura
			radice.add_child(vista)
			var s: Scarico = Scarico.new(TestiMissione.testo("%s.titolo" % id), id)
			vista.add_child(s)
			verifica(vista.disable_3d, "l'hangar là sotto intanto non si disegna")
			var qui: Vector2 = s._carta.dove(s._dove, true)
			verifica(Rect2(Vector2.ZERO, Vector2(misura.x, s._titolo.position.y)).grow(-14.0).has_point(qui), "%s, %s: il posto si vede tutto, sopra le scritte (%s)" % [misura, id, qui])
			for c: Control in [s._titolo, s._luogo, s._fase, s.barra]:
				verifica(Rect2(Vector2.ZERO, misura).encloses(c.get_rect()), "%s, %s: «%s» sta nello schermo" % [misura, id, c.name])
			verifica(s._titolo.get_rect().end.y <= s._luogo.position.y + 1.0 and s._luogo.get_rect().end.y <= s._fase.position.y + 1.0, "%s: le righe non si montano (%s, %s, %s)" % [misura, s._titolo.get_rect(), s._luogo.get_rect(), s._fase.get_rect()])
			vista.remove_child(s)
			verifica(not vista.disable_3d, "e poi il mondo torna")
			s.queue_free()
			vista.queue_free()
	KitMenu.punto_finto = punto_di_prima


## una missione scesa mentre si guardava il menu non «si scarica» un'altra volta: chi è in rete col telefono non deve leggere 68 MB
## (22/12: lo diceva lo stesso)
func prova_si_dicono_solo_i_mega_che_mancano() -> void:
	var via: String = "user://prova_pacchetto6.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto6.txt", "sei".to_utf8_buffer())
	p.flush()
	var nomi: Array[StringName] = [&"mappa-finta", &"aerei-finto"]
	for scesi: Array in [[], ["mappa-finta"], ["mappa-finta", "aerei-finto"]]:
		var pagina: PaginaFinta = PaginaFinta.new(nomi, via)
		pagina.scesi.assign(scesi)
		Pacchetti.usa(pagina)
		var s: Scarico = Scarico.new("Midway")
		radice.add_child(s)
		var esito: Array[bool] = []
		(func() -> void: esito.append(await s.porta(nomi))).call()
		var mega: int = 2 - scesi.size()
		if mega > 0:
			verifica(s._fase.text.ends_with(" %d MB" % mega), "mancano %d MB: «%s»" % [mega, s._fase.text])
		else:
			verifica(not s._fase.text.contains("MB"), "è già qui: «%s»" % s._fase.text)
		await _finche(func() -> bool: return not esito.is_empty())
		uguale(esito, [true] as Array[bool], "e arriva")
		s.queue_free()
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


## l'hangar mostra anche gli aerei ancora da scaricare: li fa arrivare quando li si sceglie, e se la linea cade torna quello di prima
func prova_l_hangar_fa_arrivare_l_aereo_scelto() -> void:
	var via: String = "user://prova_pacchetto3.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto3.txt", "tre".to_utf8_buffer())
	p.flush()
	var pagina: PaginaFinta = PaginaFinta.new([&"aerei-a6m", &"aerei-a6m-piene", &"aerei-tbf", &"aerei-tbf-piene"] as Array[StringName], via)
	Pacchetti.usa(pagina)
	var vista: SubViewport = SubViewport.new()
	vista.size = Vector2i(844, 390)
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	radice.add_child(vista)
	var h: HangarScena = (load("res://interfaccia/hangar/hangar.tscn") as PackedScene).instantiate() as HangarScena
	vista.add_child(h)
	h.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	h.elenco = [&"f6f", &"a6m", &"tbf"]
	var parti: Array[float] = []
	h.in_arrivo.connect(func(_id: StringName, x: float) -> void: parti.append(x))
	h.mostra(&"a6m")
	uguale(h.id_aereo(), &"f6f", "si apre sull'aereo che c'è già")
	for difettoso: String in ["aerei-a6m", ""]:
		pagina.difettoso = difettoso
		parti.clear()
		h.cambia(1)
		var fine: int = Time.get_ticks_msec() + 6000
		while (h.fase != 0 or parti.is_empty()) and Time.get_ticks_msec() < fine:
			h.avanza(0.1)
			await fotogrammi(1)
		uguale(h.id_aereo(), &"f6f" if difettoso != "" else &"a6m", "linea caduta: rientra quello di prima" if difettoso != "" else "arrivato: è lui")
		verifica(not parti.is_empty() and is_equal_approx(parti[-1], -1.0 if difettoso != "" else 1.0), "e l'hangar lo dice (%s)" % [parti])
	verifica("aerei-a6m-piene" in pagina.chiesti, "col modello arrivano le sue immagini piene")
	verifica(not "aerei-tbf" in pagina.chiesti, "gli altri non si scaricano da soli")
	vista.queue_free()
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


## una livrea storica arriva quando la si sceglie; finché non c'è l'aereo resta com'era, senza errori
func prova_l_hangar_fa_arrivare_la_livrea_scelta() -> void:
	var via: String = "user://prova_pacchetto7.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto7.txt", "sette".to_utf8_buffer())
	p.flush()
	var suo: StringName = &"livrea-f6f_usmc-midway-1942"
	var pieno: StringName = &"livrea-f6f_usmc-midway-1942-piene"
	var pagina: PaginaFinta = PaginaFinta.new([suo, pieno] as Array[StringName], via)
	Pacchetti.usa(pagina)
	var vista: SubViewport = SubViewport.new()
	vista.size = Vector2i(844, 390)
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	radice.add_child(vista)
	var h: HangarScena = (load("res://interfaccia/hangar/hangar.tscn") as PackedScene).instantiate() as HangarScena
	vista.add_child(h)
	h.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	h.mostra(&"f6f")
	var profilo: ProfiloGrafico = load("res://profili/web.tres")
	var colori: Callable = func() -> String: return Vestito.immagini(h.aereo.scheda, profilo, "usmc-midway-1942")[0]
	verifica(not suo in pagina.chiesti, "aprire l'hangar non la scarica")
	verifica(not colori.call().contains("usmc"), "non c'è ancora: si veste quella di serie")
	h.vesti(&"usmc-midway-1942")
	await _finche(func() -> bool: return Pacchetti.montati.has(pieno))
	uguale(pagina.chiesti, [String(suo), String(pieno)] as Array[String], "si scarica solo lei")
	verifica(colori.call().contains("usmc"), "arrivata: si indossa")
	vista.queue_free()
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


## sul telefono i mezzi degli altri arrivano con le immagini ridotte e il proprio con le piene; su computer e tablet tutto pieno
func prova_sul_telefono_le_immagini_ridotte_tranne_le_proprie() -> void:
	for sul_telefono: bool in [false, true]:
		var pagina: PaginaFinta = PaginaTelefono.new([] as Array[StringName], "") if sul_telefono else PaginaFinta.new([] as Array[StringName], "")
		Pacchetti.usa(pagina)
		for id: StringName in [&"op3-m1", &"op1-m1"]:
			var m: Dictionary = Campagna.missione(id)
			var mio: String = String(Scorta.aereo_di_chi_gioca(m))
			var nomi: Array[StringName] = Pacchetti.della_missione(m)
			verifica(mio != "", "%s: si sa su che aereo si vola" % id)
			var altri: int = 0
			for n: StringName in nomi:
				var s: String = n
				var variante: bool = s.ends_with(Taglio.PIENE) or s.ends_with(Taglio.RIDOTTE)
				if variante:
					var base: StringName = StringName(s.trim_suffix(Taglio.PIENE).trim_suffix(Taglio.RIDOTTE))
					verifica(base in nomi, "%s: «%s» arriva col suo modello" % [id, s])
					var suo: bool = base == StringName("aerei-" + mio) or String(base).begins_with("livrea-%s_" % mio)
					uguale(s.ends_with(Taglio.RIDOTTE), sul_telefono and not suo, "%s: la misura di «%s»" % [id, s])
					altri += 0 if suo else 1
				elif Taglio.con_immagini(n).size() > 1:
					verifica(Taglio.con_immagini(n)[1] in nomi or Taglio.con_immagini(n, true)[1] in nomi, "%s: «%s» porta le sue immagini" % [id, s])
			verifica(altri > 0, "%s: ci sono anche i mezzi degli altri" % id)
	Pacchetti.usa(null)


## sul telefono si decolla col minimo: degli altri solo la sagoma, che in volo diventa il modello intero; su computer e tablet niente
func prova_sul_telefono_prima_la_sagoma_poi_il_modello() -> void:
	var via: String = "user://prova_pacchetto9.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto9.txt", "nove".to_utf8_buffer())
	p.flush()
	var m: Dictionary = Campagna.missione(&"op3-m1")
	Pacchetti.usa(null)
	var tutti: Array[StringName] = Pacchetti.della_missione(m)
	for n: StringName in Pacchetti.della_missione(m):                 # ci sono anche le immagini ridotte, che sul computer non chiede nessuno
		if String(n).ends_with(Taglio.PIENE):
			tutti.append(StringName(String(n).trim_suffix(Taglio.PIENE) + Taglio.RIDOTTE))
	Pacchetti.usa(PaginaFinta.new(tutti, via))
	uguale(Pacchetti.in_due_tempi(m)[1], [], "su computer e tablet arriva tutto prima del decollo")
	Pacchetti.usa(PaginaTelefono.new(tutti, via))
	var tempi: Array[Array] = Pacchetti.in_due_tempi(m)
	var subito: Array = tempi[0]
	var poi: Array = tempi[1]
	var mio: String = String(Scorta.aereo_di_chi_gioca(m))
	verifica(not poi.is_empty(), "sul telefono qualcosa arriva in volo")
	verifica(StringName("aerei-%s" % mio) in subito and StringName("aerei-%s-piene" % mio) in subito, "il proprio aereo parte intero")
	verifica(&"aerei-a6m-lontano" in subito and &"aerei-a6m" in poi and &"aerei-a6m-ridotte" in poi, "degli altri prima la sagoma, poi il resto")
	verifica(not poi.any(func(n: StringName) -> bool: return String(n).begins_with("mappa-") or n in Taglio.PARTI_DEL_VOLO or String(n).ends_with(Taglio.LONTANO)), "mare, terreno e sagome non aspettano")
	await Pacchetti.prendi(tempi[0])
	Pacchetti.dopo = tempi[1]
	var partita: Partita = Preparazione.partita_di(m)
	var zero: Mezzo = partita.aerei.filter(func(x: Aereo) -> bool: return x.tipo == &"a6m")[0]
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(zero, load("res://profili/web.tres") as ProfiloGrafico)
	verifica(v.sagoma and v.has_node(^"Sagoma/Lontano") and v.find_child("Vicino", true, false) == null, "parte con la sagoma")
	var attesa: Preparazione = Preparazione.new()
	radice.add_child(attesa)
	attesa.elenca(&"op3-m1", false, true)
	var chieste: Array = attesa.passi.map(func(x: Dictionary) -> String: return String(x["chiave"])).filter(func(c: String) -> bool: return c.begins_with("carica:"))
	verifica(not chieste.is_empty() and not chieste.any(func(c: String) -> bool: return Pacchetti.deve_arrivare(c.trim_prefix("carica:"))), "la preparazione non chiede prima ciò che arriva in volo (Godot ricorderebbe l'errore)")
	attesa.free()
	verifica(v.find_children("*", "MeshInstance3D", true, false).all(func(x: MeshInstance3D) -> bool: return x.visibility_range_begin == 0.0 and x.visibility_range_end == 0.0), "che si vede a ogni distanza")
	var viste: Dictionary[int, VistaMezzo] = {zero.id: v}
	var r: Rifornimento = Rifornimento.new(viste)
	radice.add_child(r)
	r.set_process(false)
	for i: int in 200:
		if not v.sagoma:
			break
		r.giro()
	verifica(not v.sagoma and v.find_child("Vicino", true, false) != null and not v.has_node(^"Sagoma"), "arrivato il resto, è il modello intero")
	verifica(not v.find_children("Elica*", "Node3D", true, false).is_empty() and v.pilota() != null, "con la sua elica e il suo pilota")
	for i: int in 200:
		r.giro()
	verifica(not Pacchetti.mancano([&"aerei-a6m"]).size() and &"aerei-d3a" in Pacchetti.mancano(Pacchetti.dopo), "ciò che nessuno ha a tiro non si scarica")
	verifica(is_instance_valid(r) and not r.is_queued_for_deletion(), "e resta pronto per chi arriverà")
	# un altro mezzo: lontano non costa dati, avvicinandosi chiede il suo modello intero
	var lontano: Mezzo = partita.aerei.filter(func(x: Aereo) -> bool: return x.tipo == &"d3a")[0]
	var w: VistaAereo = VistaAereo.new()
	radice.add_child(w)
	w.prepara(lontano, load("res://profili/web.tres") as ProfiloGrafico)
	viste[lontano.id] = w
	Sessione.partita = partita
	var posto: Vector3 = lontano.pos
	lontano.pos = partita.giocatore.pos + Vector3(Rifornimento.ENTRO[&"aereo"] + 500.0, 0.0, 0.0)
	for i: int in 50:
		r.giro()
	verifica(w.sagoma and &"aerei-d3a" in Pacchetti.mancano(Pacchetti.dopo), "lontano resta una sagoma e non si chiede niente")
	lontano.pos = partita.giocatore.pos + Vector3(Rifornimento.ENTRO[&"aereo"] - 500.0, 0.0, 0.0)
	for i: int in 200:
		if not w.sagoma:
			break
		r.giro()
	verifica(not w.sagoma, "avvicinandosi arriva il modello intero")
	lontano.pos = posto
	Sessione.partita = null
	w.queue_free()
	r.queue_free()
	v.queue_free()
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


func prova_sul_telefono_nelle_battaglie_libere_il_volto_arriva_dopo() -> void:
	Pacchetti.usa(null)
	var libera: Dictionary = Modi.missione(&"atollo")
	var campagna: Dictionary = Campagna.missione(&"op3-m1")
	var nomi: Array[StringName] = []
	for m: Dictionary in [libera, campagna]:
		nomi.append_array(Pacchetti.della_missione(m))
	var via: String = "user://prova_pacchetto10.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_pacchetto_finto10.txt", "dieci".to_utf8_buffer())
	p.flush()
	Pacchetti.usa(PaginaTelefono.new(nomi, via))
	var volto: StringName = StringName("volti-%s" % Scorta.volto(libera))
	verifica(volto in (Pacchetti.in_due_tempi(libera)[1] as Array), "nelle battaglie libere il volto serve solo al rapporto: scende in volo")
	var suo: StringName = StringName("volti-%s" % Scorta.volto(campagna))
	verifica(suo in (Pacchetti.in_due_tempi(campagna)[0] as Array), "in campagna il volto apre il briefing: arriva prima")
	var palco: PalcoBriefing = (load(SchermataPalco.PALCO) as PackedScene).instantiate() as PalcoBriefing
	radice.add_child(palco)
	palco.accogli(libera)
	verifica(palco.personaggio == null, "non ancora arrivato: niente errore, il posto resta vuoto")
	for i: int in 60:
		if palco.personaggio != null:
			break
		await radice.get_tree().process_frame
	verifica(palco.personaggio != null, "appena arriva entra in scena")
	palco.free()
	Pacchetti.usa(null)


class PaginaTelefono:
	extends PaginaFinta
	func telefono() -> bool:
		return true


## a pacchetti l'apertura prepara solo il menu, e il volo di una missione si prepara quando la sua mappa e i suoi mezzi ci sono
## (22/12: si preparava prima, senza quote né modelli, e terreno e navi si compilavano in battaglia)
func prova_il_volo_si_prepara_quando_e_arrivato() -> void:
	var missione: Dictionary = Campagna.missione(&"op3-m1")
	var pagina: PaginaFinta = PaginaFinta.new(Pacchetti.della_missione(missione), "")
	Pacchetti.usa(pagina)
	var a: Attesa = Attesa.new()
	a.parte_da_sola = false
	a.file = "user://prova_pacchetti_attesa.cfg"
	radice.add_child(a)
	uguale(await _fasi(a.preparazione, a.avvia.bind(&"op3-m1")), [&"carica", &"hangar", &"fine"], "all'apertura solo il menu")
	verifica(not a.preparazione.passi.any(func(x: Dictionary) -> bool: return String(x["chiave"]).begins_with("mezzo:")), "nessun mezzo che non c'è ancora")
	a.queue_free()
	DirAccess.remove_absolute("user://prova_pacchetti_attesa.cfg")
	for volta: int in 2:
		var p: Preparazione = Preparazione.new()
		radice.add_child(p)
		p.elenca(&"op3-m1", false)
		var chiavi: Array = p.passi.map(func(x: Dictionary) -> String: return x["chiave"])
		var mezzi: bool = chiavi.any(func(x: String) -> bool: return x.begins_with("mezzo:"))
		verifica(chiavi.has("volo:isole") and mezzi == (volta == 0), "poi terreno e mezzi della missione" if volta == 0 else "la seconda volta i mezzi già visti no")
		uguale(await _fasi(p, p.esegui), [&"carica", &"volo", &"armi", &"fine"] if volta == 0 else [&"carica", &"volo", &"fine"],
				"e le armi, che bastano una volta" if volta == 0 else "alla seconda missione le armi sono già pronte")
		p.queue_free()
	Pacchetti.usa(null)


## una missione che non ha niente da scaricare (i suoi pacchetti sono già qui per un'altra) va preparata lo stesso: l'apertura nel
## browser prepara solo il menu, e terreno e navi si compilerebbero in battaglia
func prova_nel_browser_si_prepara_anche_chi_non_ha_niente_da_scaricare() -> void:
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	radice.add_child(g)
	await fotogrammi(2)
	g.scegli(&"op3-m1")
	verifica(await g._fai_arrivare() and g._preparate.is_empty(), "dove il gioco è intero ci ha già pensato l'apertura")
	PaginaWeb.web = true
	var esito: Array[bool] = []
	(func() -> void: esito.append(await g._fai_arrivare())).call()
	verifica(g._scarico != null and is_zero_approx(g._scarico.arrivo), "nel browser si prepara adesso, e la barra è tutta della preparazione")
	await _finche(func() -> bool: return not esito.is_empty(), 60)
	verifica(esito == [true] and g._preparate.has(&"op3-m1") and g._scarico == null, "fatto: ci si ricorda che è pronta")
	verifica(await g._fai_arrivare() and g._scarico == null, "e la seconda volta non si aspetta niente")
	PaginaWeb.web = false
	g.queue_free()


func _fasi(p: Preparazione, fai: Callable) -> Array:
	var viste: Array = []
	p.avanzata.connect(func(_f: float, g: StringName) -> void:
		if not viste.has(g):
			viste.append(g))
	await fai.call()
	return viste


## una missione dopo l'altra la memoria del telefono non deve riempirsi: ciò che non serve più si lascia, e se serve di nuovo ritorna
func prova_scelta_un_altra_missione_si_lascia_quella_di_prima() -> void:
	var via: String = "user://prova_pacchetto4.pck"
	var k: PCKPacker = PCKPacker.new()
	k.pck_start(via)
	k.add_file_from_buffer("res://prova_pacchetto_finto4.txt", "quattro".to_utf8_buffer())
	k.flush()
	var a: Array[StringName] = Pacchetti.della_missione(Campagna.missione(&"op3-m1"))
	var b: Array[StringName] = Pacchetti.della_missione(Campagna.missione(&"op1-m1"))
	var comuni: Array = a.filter(func(n: StringName) -> bool: return n in b)
	var solo_a: Array = a.filter(func(n: StringName) -> bool: return not n in b)
	var solo_b: Array = b.filter(func(n: StringName) -> bool: return not n in a)
	verifica(not comuni.is_empty() and not solo_a.is_empty(), "le due missioni hanno qualcosa in comune e qualcosa no")
	var pagina: PaginaFinta = PaginaFinta.new(a + (solo_b as Array[StringName]), via)
	Pacchetti.usa(pagina)
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	g.nuova_partita = func() -> Partita: return PartitaFinta.new()
	g.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	g._preparate = {&"op3-m1": true, &"op1-m1": true}      # la preparazione del volo ha la sua prova
	radice.add_child(g)
	await fotogrammi(2)
	g.scegli(&"op3-m1")
	verifica(await g._fai_arrivare(), "la prima arriva")
	uguale(pagina.lasciati, [] as Array[String], "e non c'è niente da lasciare")
	g.scegli(&"op1-m1")
	verifica(await g._fai_arrivare(), "la seconda anche")
	var lasciati: Array = pagina.lasciati.map(func(n: String) -> StringName: return StringName(n))
	lasciati.sort()
	solo_a.sort()
	uguale(lasciati, solo_a, "si lascia ciò che serviva solo alla prima")
	uguale(Pacchetti.montati.size(), b.size(), "in memoria resta solo ciò che serve")
	# scelta la prima di nuovo cade la linea e si torna indietro: la missione di adesso resta la seconda, e per riprovarla si rifà arrivare
	pagina.difettoso = String(solo_a[0])
	g._chiede(&"gioca", {"missione": "op3-m1"})
	await _finche(func() -> bool: return g._scarico != null and g._scarico.indietro.visible)
	g._scarico.indietro.pressed.emit()
	await _finche(func() -> bool: return g._scarico == null)
	uguale(g.missione.get("id"), "op1-m1", "chi ci ripensa resta sulla missione di prima")
	verifica(not Pacchetti.mancano(b).is_empty(), "i cui pacchetti intanto erano andati via")
	g._chiede(&"riprova")
	await _finche(func() -> bool: return Pacchetti.mancano(b).is_empty() and g._scarico == null)
	verifica(Pacchetti.mancano(b).is_empty(), "riprovando ritornano prima di decollare")
	await _finche(func() -> bool: return g.scena == &"volo")
	Sessione.chiudi()
	g.queue_free()
	Pacchetti.usa(null)
	DirAccess.remove_absolute(via)


func _finche(vero: Callable, secondi: int = 8) -> void:
	var fine: int = Time.get_ticks_msec() + secondi * 1000
	while not vero.call() and Time.get_ticks_msec() < fine:
		await fotogrammi(1)
	verifica(vero.call(), "succede entro %d secondi" % secondi)
