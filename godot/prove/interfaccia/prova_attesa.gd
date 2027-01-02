extends AiutoMenu
## La schermata d'attesa: l'elenco di ciò che si prepara esce dai dati e non lascia fuori scene; la preparazione vera arriva in
## fondo con una barra che non torna indietro e rimette a posto ciò che tocca; la posa degli aerei calcolata in un altro filo è
## identica a quella di prima; la schermata sta nei cinque formati e nelle sette lingue.

const LINGUE_TUTTE: Array[String] = ["en", "it", "es", "fr", "de", "ja", "pt"]
const FILE_PROVA: String = "user://prova_attesa.cfg"


func _nuova(dove: Node, file: String = "user://mai-scritto.cfg") -> Attesa:
	var a: Attesa = (load("res://interfaccia/attesa/attesa.tscn") as PackedScene).instantiate() as Attesa
	a.parte_da_sola = false
	a.file = file
	dove.add_child(a)
	return a


func prova_l_elenco_viene_dai_dati_e_non_lascia_fuori_scene() -> void:
	var missione: Dictionary = Campagna.missione(&"op3-m1")
	var p: Partita = Preparazione.partita_di(missione)
	verifica(p != null, "la partita della missione si prepara")
	var elenco: PackedStringArray = Preparazione.risorse(missione, p)
	for nome: StringName in ScenaVolo.PEZZI_MONDO + ScenaVolo.PEZZI_ALTRI:
		verifica(elenco.has("res://%s/%s.tscn" % [nome, nome]), "nel volo c'è %s" % nome)
	for via: String in Principale.SCENE.values():
		verifica(elenco.has(via), "c'è la schermata " + via)
	for id: StringName in CatalogoHangar.aerei():
		verifica(elenco.has(CatalogoHangar.scheda(id).scena), "c'è l'aereo dell'hangar " + id)
	var shader: PackedStringArray = Preparazione.shader_del_gioco()
	verifica(shader.size() >= 15 and shader.has("res://oceano/mare.gdshader"), "gli shader si trovano da soli (%d)" % shader.size())
	for via: String in shader:
		verifica(elenco.has(via) and ResourceLoader.exists(via), "shader nell'elenco e che esiste: " + via)
	verifica(Preparazione.mezzi_da_preparare(p).size() >= 8, "i mezzi della missione, uno per tipo e livrea")
	var siluri: Dictionary = Campagna.missione(&"op3-m2")
	verifica(Preparazione.risorse(siluri, Preparazione.partita_di(siluri)).has(SchedaMezzo.di(&"siluro_mk13", &"ordigno").scena),
		"nella missione dei siluri c'è anche il siluro che esce dalla stiva")
	# si prepara la missione che sta per partire: ogni scena del gioco deve però stare nell'elenco di almeno una missione
	var tutto: PackedStringArray = elenco.duplicate()
	var missioni: PackedStringArray = Preparazione.file_del_gioco(".json", Campagna.CARTELLA + "missioni/")
	verifica(missioni.size() >= 8, "le missioni della campagna e dei modi (%d)" % missioni.size())
	var tutte: Array = Array(missioni).map(func(via: String) -> Dictionary: return Campagna.missione(StringName(via.get_file().get_basename())))
	tutte.append(Modi.missione(&"libera", {"aereo": "f4u", "carico": "bombe", "seme": 3}))      # i razzi li porta solo la battaglia libera
	# i sommergibili stanno solo nella Battaglia aperta: la sua attesa li deve preparare
	var aperta: Dictionary = Modi.missione(&"atollo", {"aereo": "f4u", "seme": 3})
	var sue: PackedStringArray = Preparazione.risorse(aperta, Preparazione.partita_di(aperta))
	for tipo: StringName in Nave.PERISCOPIO_M:
		verifica(sue.has(SchedaMezzo.di(tipo, &"nave").scena), "nella Battaglia aperta si prepara " + tipo)
	tutte.append(aperta)
	for altra: Dictionary in tutte:
		for via: String in Preparazione.risorse(altra, Preparazione.partita_di(altra)):
			if not tutto.has(via):
				tutto.append(via)
	var scene: PackedStringArray = Preparazione.file_del_gioco(".tscn")
	var fuori: PackedStringArray = Preparazione.scoperte(scene, tutto)
	verifica(fuori.is_empty(), "scene che l'attesa non prepara (aggiungile a Preparazione o a ESCLUSE col motivo): %s" % ", ".join(fuori))
	scene.append("res://effetti/scoppio_nuovo.tscn")
	uguale(Preparazione.scoperte(scene, tutto), PackedStringArray(["res://effetti/scoppio_nuovo.tscn"]), "guasto voluto: una scena nuova resta fuori")
	for via: String in Preparazione.ESCLUSE:
		verifica(ResourceLoader.exists(via) and not str(Preparazione.ESCLUSE[via]).is_empty(), "un'esclusione ha il suo perché ed esiste ancora: " + via)


## il pilota da vicino si compilava alla prima occhiata da vicino, in volo: ora c'è un passo per squadra, che ne mostra uno di qua e uno
## di là dallo stacco. (Che in volo non nasca più niente lo conta la scheda grafica: giro «volo» di prova-web.mjs)
func prova_il_pilota_da_vicino_e_da_lontano() -> void:
	Preparazione._armi_pronte = false         # sono condivisi: una prova di prima può aver già preparato il pilota
	Preparazione.gia_visti.clear()
	var a: Attesa = _nuova(radice)
	a.preparazione.elenca(&"op3-m1", false, true)
	var chiavi: Array = a.preparazione.passi.map(func(x: Dictionary) -> String: return x["chiave"])
	verifica(chiavi.has("pilota:%d" % Mezzo.USA), "c'è il passo del pilota americano")
	a.preparazione._pilota(Mezzo.USA)
	var vicini: int = 0
	var lontani: int = 0
	for m: MeshInstance3D in a.preparazione.find_children("*", "MeshInstance3D", true, false):
		var d: float = m.global_position.distance_to(Vector3(0.0, 60.0, 0.0))
		if m.is_visible_in_tree() and d >= m.visibility_range_begin and d <= m.visibility_range_end:
			vicini += int(m.skin != null)
			lontani += int(m.skin == null)
	verifica(vicini > 0 and lontani > 0, "si vedono la versione con le ossa (%d) e quella da lontano (%d)" % [vicini, lontani])
	a.queue_free()
	await fotogrammi(1)


## nel browser il menu non aspetta i volti di chi parla al briefing (su Safari 6,5 secondi): ognuno arriva con la prima missione in cui parla
func prova_i_volti_aspettano_la_prima_missione() -> void:
	var prima: Dictionary = Preparazione.gia_visti.duplicate()
	var a: Attesa = _nuova(radice)
	var quali: Callable = func(id: StringName, menu: bool, volo: bool) -> Array:
		a.preparazione.elenca(id, menu, volo)
		var n: Array = [[], []]
		for p: Dictionary in a.preparazione.passi:
			for chi: StringName in Preparazione.personaggi():
				if p["chiave"] == "volto:" + chi:
					n[0].append(chi)
				if p["chiave"] == "carica:res://personaggi/%s/%s.tscn" % [chi, chi]:
					n[1].append(chi)
		n[1].sort()
		return n
	var tutti: Array = Array(Preparazione.personaggi())
	var usa: Array = [&"pilota-usa"]
	verifica(tutti.size() >= 2, "i personaggi ci sono (%d)" % tutti.size())
	Preparazione.gia_visti.clear()
	uguale(quali.call(&"op3-m1", true, false), [[], []], "browser, apertura: nessun volto")
	uguale(quali.call(&"op3-m1", false, true), [usa, usa], "browser, prima missione: solo chi parla lì")
	Preparazione.gia_visti["volto:pilota-usa"] = true
	uguale(quali.call(&"op3-m1", false, true), [[], []], "browser, missioni dopo: già fatto")
	uguale(quali.call(&"op3-m1", true, true)[0], tutti, "dove il gioco è intero: tutti all'apertura")
	Preparazione.gia_visti = Dictionary(prima, TYPE_STRING, &"", null, TYPE_BOOL, &"", null)
	# ogni missione: chi apre il briefing è fra quelli preparati
	var giap: int = 0
	for id: StringName in AmbienteMissione.giocabili():
		var chi: StringName = TestiMissione.chi("%s_briefing" % id)
		var pronti: Array[StringName] = [Scorta.volto(Campagna.missione(id))]
		verifica(chi == &"" or not chi in tutti or chi in pronti, "%s: parla %s, pronti %s" % [id, chi, pronti])
		giap += int(&"pilota-giap" in pronti)
	verifica(giap > 3, "il pilota giapponese si prepara dove parla (%d missioni)" % giap)
	a.queue_free()
	await fotogrammi(1)


## pioggia, notte e rovesci solo a chi li ha: ma chi li ha li deve trovare pronti, se no in battaglia è uno scatto
func prova_il_brutto_tempo_solo_a_chi_ce_l_ha() -> void:
	var quante: Dictionary[StringName, int] = {&"pioggia": 0, &"rovescio": 0, &"notte": 0}
	var mondo: Array = [Mondo.ora, Mondo.livello, Mondo.foschia, Mondo.azimut, Mondo.vento]
	for id: StringName in AmbienteMissione.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var cose: Array[StringName] = Preparazione.tempo_di(m)
		AmbienteMissione.applica(m)
		var rovesci: Rovesci = Rovesci.new()
		var piove: bool = Mondo.livello > 1.35 or Rovesci.per_livello(Mondo.livello) > 0 or (m["ambiente"] as Dictionary).has("rovesci")
		rovesci.free()
		verifica(not piove or (&"pioggia" in cose and &"rovescio" in cose), "%s: lì può piovere" % id)
		verifica(Mondo.buio() == 0.0 or &"notte" in cose, "%s: lì è buio" % id)
		for c: StringName in cose:
			quante[c] += 1
	Mondo.vento = mondo[4]
	Mondo.imposta(mondo[0], mondo[1], mondo[2], mondo[3])
	nota("si prepara in: %s" % quante)
	verifica(quante[&"pioggia"] in range(2, 15), "in poche missioni (%d)" % quante[&"pioggia"])
	uguale(Preparazione.tempo_di({}), Preparazione.COSE_DEL_TEMPO, "chi non dice il suo tempo: tutto")
	var p: Preparazione = Preparazione.new()
	Preparazione._armi_pronte = false
	Preparazione.gia_visti.clear()
	var ha: Callable = func(id: StringName) -> Array:
		p.elenca(id, false)
		var nomi: Array = p.passi.map(func(x: Dictionary) -> String: return x["chiave"])
		return ["volo:pioggia", "effetto:rovescio", "effetto:siluri"].map(func(k: String) -> bool: return nomi.has(k))
	uguale(ha.call(&"op3-m1"), [false, false, true], "Midway col sole: niente pioggia")
	uguale(ha.call(&"op2-m1"), [true, true, true], "nella pioggia sì")
	Preparazione._armi_pronte = true
	uguale(ha.call(&"op2-m1"), [true, true, false], "anche se le armi sono già pronte")
	Preparazione.gia_visti["volo:pioggia"] = true
	Preparazione.gia_visti["effetto:rovescio"] = true
	uguale(ha.call(&"op2-m1"), [false, false, false], "una volta basta")
	Preparazione._armi_pronte = false
	Preparazione.gia_visti.clear()
	p.free()


## ciò che nasce a metà battaglia si disegna prima: la calotta del paracadute si compilava al primo che si lanciava, e di nuovo dopo
func prova_le_ombre_degli_aerei_si_preparano_prima_del_volo() -> void:
	var cielo: Node = (load("res://cielo/cielo.tscn") as PackedScene).instantiate()
	radice.add_child(cielo)
	var ombre: MultiMeshInstance3D = Preparazione.accendi_ombre_aerei(cielo, "gl_compatibility")
	verifica(ombre != null, "nel browser le ombre degli aerei nascono già all'attesa")
	if ombre != null:
		verifica(ombre.visible and ombre.multimesh.visible_instance_count == 1, "e una si disegna, se no il programma nasce in volo")
		verifica(not Preparazione.materiali_di(ombre).filter(func(m: Material) -> bool: return m is ShaderMaterial).is_empty(), "il suo shader si tiene")
	cielo.queue_free()


func prova_il_paracadute_si_prepara_prima_del_volo() -> void:
	var p: Preparazione = Preparazione.new()
	radice.add_child(p)
	Preparazione._armi_pronte = false
	Preparazione.gia_visti.clear()
	p.elenca(&"op3-m1", false)
	var passo: Array = p.passi.filter(func(x: Dictionary) -> bool: return x["chiave"] == "volo:paracadute")
	uguale(passo.size(), 1, "il passo del paracadute c'è")
	if passo.size() == 1:
		(passo[0]["fai"] as Callable).call()
		await fotogrammi(1)
		p._raccogli_tutto()
		verifica(Preparazione.tenute.any(func(r: Resource) -> bool: return r is BaseMaterial3D and (r as BaseMaterial3D).backlight_enabled),
			"la seta della calotta resta viva: il suo programma non si butta e non si rifà")
	p.queue_free()
	await fotogrammi(1)


## nel browser mare, cielo, isole e mezzi arrivano con la missione: l'apertura non li carica, e l'hangar che costruisce è quello che il
## menu mostra (prima se ne costruivano due uguali, uno dopo l'altro)
func prova_nel_browser_l_apertura_prepara_solo_il_menu() -> void:
	var v: Dictionary = prima()
	var a: Attesa = _nuova(radice, FILE_PROVA)
	PaginaWeb.web = true
	await a.avvia()
	PaginaWeb.web = false
	var estranei: Array = []
	var aerei: Array = CatalogoHangar.aerei().map(func(id: StringName) -> String: return CatalogoHangar.scheda(id).scena)
	for p: Dictionary in a.preparazione.passi:
		var via: String = (p["chiave"] as String).trim_prefix("carica:")
		if not (p["chiave"] as String).begins_with("hangar:") and not via.begins_with("res://interfaccia/") and not via in aerei:
			estranei.append(p["chiave"])
	verifica(estranei.is_empty(), "all'apertura niente che serva solo in volo: " + ", ".join(estranei))
	verifica(a.preparazione.passi.size() > aerei.size(), "i passi ci sono (%d)" % a.preparazione.passi.size())
	var suo: HangarScena = HangarScena.pronto
	verifica(is_instance_valid(suo) and suo.aereo != null and suo.get_parent() == null, "l'hangar è pronto, con l'aereo dentro, e aspetta il menu")
	if not is_instance_valid(suo):
		return
	SceltaVolo.aereo = suo.aereo.id
	var vestito: AereoHangar = suo.aereo
	var m: MenuPrincipale = (load(Principale.SCENE[&"menu"]) as PackedScene).instantiate() as MenuPrincipale
	radice.add_child(m)
	await fotogrammi(3)
	verifica(m.hangar == suo and m.hangar.aereo == vestito and HangarScena.pronto == null, "il menu mostra quello, con lo stesso aereo")
	verifica(m.hangar.camera.current and m.hangar.get_viewport() == radice.get_viewport(), "nella finestra vera, con la sua camera")
	uguale(radice.find_children("*", "HangarScena", true, false).size(), 1, "e non ce n'è un altro")
	m.queue_free()
	a.congeda()
	for chiave: String in ["avvio", "schermata", "menu"]:
		verifica(a.preparazione.tempi.has(chiave), "si annota quanto è durata la parte «%s»" % chiave)
	a.queue_free()
	await fotogrammi(1)
	var altro: HangarScena = HangarScena.prendi()
	verifica(altro != suo and altro.aereo == null, "la volta dopo il menu se ne costruisce uno nuovo")
	altro.free()
	dopo(v)


func prova_la_preparazione_arriva_in_fondo_e_rimette_a_posto() -> void:
	DirAccess.remove_absolute(FILE_PROVA)
	Mondo.imposta(9.0, 1.0, 0.0, NAN)
	var ripieghi: Dictionary = SchedaMezzo.ripieghi
	var a: Attesa = _nuova(radice, FILE_PROVA)
	verifica(a.prima_volta, "senza file è la prima volta")
	var frazioni: Array[float] = []
	var gruppi: Array[StringName] = []
	a.preparazione.avanzata.connect(func(f: float, g: StringName) -> void:
		frazioni.append(f)
		if not gruppi.has(g):
			gruppi.append(g))
	var pronta: Array[int] = [0]
	a.pronta.connect(func() -> void: pronta[0] += 1)
	await a.avvia(&"op3-m1")
	uguale(pronta[0], 1, "pronta, una volta")
	var indietro: int = 0
	for i: int in range(1, frazioni.size()):
		indietro += 1 if frazioni[i] < frazioni[i - 1] else 0
	verifica(frazioni.size() > 40 and indietro == 0, "la barra avanza a passi (%d) e non torna mai indietro (%d)" % [frazioni.size(), indietro])
	vicino(frazioni.back(), 1.0, 0.0001, "arriva in fondo")
	verifica(frazioni[0] < 0.1, "e parte dall'inizio: %s" % frazioni[0])
	uguale(gruppi, [&"carica", &"hangar", &"volo", &"armi", &"fine"], "le fasi, in ordine")
	vicino(a.barra.mostrata, 1.0, 0.0001, "la barra mostrata ha raggiunto il lavoro fatto")
	verifica(Preparazione.tenute.size() > 40, "shader e materiali restano vivi (%d): senza, le pipeline si perdono" % Preparazione.tenute.size())
	var pesanti: PackedStringArray = []
	for t: Resource in Preparazione.tenute:
		if t is PackedScene or t is Mesh or t is Texture or (t is BaseMaterial3D and (t as BaseMaterial3D).albedo_texture != null) \
				or (t is ShaderMaterial and (t as ShaderMaterial).get_shader_parameter(&"colore") != null):
			pesanti.append(str(t))
	verifica(pesanti.is_empty(), "ma niente modelli e immagini, che riempirebbero la memoria del volo: " + ", ".join(pesanti))
	uguale(a.preparazione.find_children("*", "SubViewport", true, false).size(), 0, "i mondi di prova sono stati tolti")
	vicino(Mondo.ora, 9.0, 0.001, "l'ora del mondo è quella di prima")
	vicino(Mondo.livello, 1.0, 0.001, "e il tempo")
	uguale(SchedaMezzo.ripieghi, ripieghi, "i ripieghi dei modelli sono quelli di prima")
	a.queue_free()
	var b: Attesa = _nuova(radice, FILE_PROVA)
	verifica(not b.prima_volta and b.preparazione.tempi.size() > 40, "la seconda volta si sa già quanto pesa ogni passo")
	uguale(b.tetto(), Attesa.DI_NUOVO, "e dura poco: gli shader sono già sul disco")
	PaginaWeb.web = true
	uguale(b.tetto(), 0.0, "nel browser no, lì non si salvano: si prepara tutto ogni volta")
	PaginaWeb.web = false
	# dalla seconda apertura in poi c'è un tempo massimo: il menu si prepara sempre, volo e armi solo se ci stanno
	var fatti: Array[StringName] = []
	b.preparazione.avanzata.connect(func(_f: float, g: StringName) -> void:
		if not fatti.has(g):
			fatti.append(g))
	b.preparazione.elenca(&"op3-m1")
	await b.preparazione.esegui(0.001)
	uguale(fatti, [&"carica", &"hangar", &"fine"], "a tempo scaduto si apre il menu")
	vicino(b.preparazione.frazione, 1.0, 0.0001, "con la barra in fondo")
	vicino(Mondo.ora, 9.0, 0.001, "e il mondo com'era")
	b.queue_free()
	var f: ConfigFile = ConfigFile.new()
	f.load(FILE_PROVA)
	f.set_value("attesa", "firma", "un altro motore")
	f.save(FILE_PROVA)
	var c: Attesa = _nuova(radice, FILE_PROVA)
	verifica(c.prima_volta, "guasto voluto: con un motore o una scheda diversi è di nuovo la prima volta")
	c.queue_free()
	await fotogrammi(2)


func prova_la_posa_calcolata_in_un_altro_filo_e_la_stessa() -> void:
	var s: SchedaMezzo = CatalogoHangar.scheda(CatalogoHangar.aerei()[0])
	var scena: PackedScene = load(s.scena) as PackedScene
	var chiave: String = AereoHangar._chiave(s, HangarScena.MUSO)
	var prima: Dictionary = AereoHangar._pose.duplicate()
	AereoHangar._pose.erase(chiave)
	var subito: AereoHangar = AereoHangar.new()
	radice.add_child(subito)
	subito.prepara(s, scena, HangarScena.MUSO)
	var ombra: PackedByteArray = AereoHangar._pose[chiave].ombra_img.get_data()
	AereoHangar._pose.erase(chiave)
	AereoHangar.prepara_posa(radice, s, scena, HangarScena.MUSO)
	for i: int in 2000:
		if AereoHangar.posa_pronta(s, HangarScena.MUSO):
			break
		await fotogrammi(1)
	verifica(AereoHangar._pose.has(chiave), "il lavoro nell'altro filo è finito")
	var dopo_filo: AereoHangar = AereoHangar.new()
	radice.add_child(dopo_filo)
	dopo_filo.prepara(s, scena, HangarScena.MUSO)
	uguale(dopo_filo._posa.transform, subito._posa.transform, "stesso assetto")
	uguale(dopo_filo.ingombro, subito.ingombro, "stesso ingombro")
	uguale(dopo_filo.punti, subito.punti, "stessi punti per inquadrare")
	uguale(dopo_filo.ombra_rett, subito.ombra_rett, "stessa ombra")
	verifica(AereoHangar._pose[chiave].ombra_img.get_data() == ombra, "stessa immagine dell'ombra")
	uguale([dopo_filo.triangoli, dopo_filo.superfici], [subito.triangoli, subito.superfici], "stessi conti")
	verifica(dopo_filo.triangoli > 1000 and not dopo_filo.punti.is_empty(), "un aereo vero")
	AereoHangar._pose.merge(prima, true)
	subito.queue_free()
	dopo_filo.queue_free()


func prova_disposizione_nei_formati_e_nelle_lingue() -> void:
	var v: Dictionary = prima()
	TemaUI.tema().default_font_size = 320    # come lo lascia un briefing aperto in una finestra minuscola: le righe diventavano alte 465
	for formato: String in FORMATI:
		var vista: SubViewport = schermo(formato)
		var telefono: bool = formato == "390x844" or formato == "844x390"
		for lingua: String in LINGUE_TUTTE:
			Impostazioni.scrivi("gioco/lingua", lingua)
			var a: Attesa = _nuova(vista)
			var area: Rect2 = KitMenu.area(vista)
			for gruppo: StringName in Attesa.GRUPPI:
				a._avanzata(1.0, gruppo)
				await fotogrammi(1)
				var male: Array[String] = _difetti(a._radice, area)
				for l: Label in [a._titolo, a._sotto, a._fase, a._percento, a._avviso]:
					if telefono and not l.text.is_empty() and l.get_theme_font_size("font_size") < 13:
						male.append("sotto i 13 punti: %s (%d)" % [l.text, l.get_theme_font_size("font_size")])
				if not area.grow(1.0).encloses(a.barra.get_global_rect()):
					male.append("barra fuori dall'area sicura")
				if a._fase.get_global_rect().end.y > a.barra.get_global_rect().position.y + 1.0 or a._sotto.get_global_rect().end.y > a._fase.get_global_rect().position.y:
					male.append("scritte una sull'altra")
				if a._avviso.get_minimum_size().y > a._avviso.size.y + 1.0:
					male.append("l'avviso non sta nel suo posto")
				verifica(male.is_empty(), "%s %s %s: %s" % [formato, lingua, gruppo, "; ".join(male.slice(0, 3))])
			a.queue_free()
		vista.queue_free()
		await fotogrammi(1)
	var ultima: SubViewport = schermo("390x844")
	var b: Attesa = _nuova(ultima)
	await fotogrammi(1)
	b._titolo.position.y = -200.0
	verifica(not _difetti(b._radice, KitMenu.area(ultima)).is_empty(), "guasto voluto: un titolo fuori dallo schermo si vede")
	dopo(v)


## la riga che la prova su Safari vero legge dal registro della pagina
func prova_il_riassunto_mette_prima_i_passi_piu_lenti() -> void:
	uguale(Preparazione.riassunto({"a": 10.4, "volo:oceano": 3000.2, "c": 500.0}, 2), "3511 ms in 3 passi: volo:oceano 3000, c 500", "totale, quanti, i più lenti")


## 22/12: fra «Vola» e il briefing passavano 41 secondi in Safari; l'hangar dietro alla barra e i pezzi già visti si ridisegnavano a ogni passo
func prova_aspettando_non_si_disegna_quel_che_non_si_vede() -> void:
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(844, 390)
	radice.add_child(v)
	var s: Scarico = Scarico.new("Prova")
	v.add_child(s)
	verifica(v.disable_3d, "la barra copre tutto: dietro il 3D è fermo")
	v.remove_child(s)
	verifica(not v.disable_3d, "e poi torna")
	s.free()
	v.disable_3d = true
	s = Scarico.new("Prova")
	v.add_child(s)
	v.remove_child(s)
	verifica(v.disable_3d, "se era già fermo resta fermo")
	s.free()
	v.queue_free()
	var p: Preparazione = Preparazione.new()
	radice.add_child(p)
	Preparazione._armi_pronte = false
	p.elenca(&"op3-m1", false)
	var peggio: Array[int] = [0]
	var ultimi: Array[int] = [0]
	p.avanzata.connect(func(_f: float, g: StringName) -> void:
		if g == &"armi" and p._viste.has(&"volo"):   # mentre si provano gli scoppi, mare isole e mezzi sono già stati visti
			ultimi[0] += 1
			peggio[0] = maxi(peggio[0], p._viste[&"volo"].get_children().filter(func(n: Node) -> bool: return n is Node3D and (n as Node3D).visible).size()))
	await p.esegui()
	verifica(ultimi[0] > 10 and peggio[0] <= 3, "negli scoppi restano camera, cielo ed effetti: %d cose accese al massimo, in %d passi" % [peggio[0], ultimi[0]])
	p.queue_free()


## dalla seconda missione si prepara solo ciò che non si è ancora visto: mare, nuvole ed effetti hanno già i loro shader in memoria
func prova_la_seconda_missione_aspetta_meno() -> void:
	Preparazione._armi_pronte = false
	Preparazione.gia_visti.clear()
	var prima: Preparazione = Preparazione.new()
	radice.add_child(prima)
	prima.elenca(&"op3-m1", false)
	await prima.esegui()
	prima.queue_free()
	var nomi: Callable = func(p: Preparazione) -> Array: return p.passi.map(func(x: Dictionary) -> String: return x["chiave"]).filter(func(k: String) -> bool: return not k.begins_with("carica:"))
	var dopo: Preparazione = Preparazione.new()
	radice.add_child(dopo)
	dopo.elenca(&"op3-m1", false)
	uguale(nomi.call(dopo), ["volo:partita", "volo:cielo", "volo:isole", "volo:insieme"], "la stessa missione: la luce, la mappa e basta")
	dopo.elenca(&"op1-m4", false)
	var altra: Array = nomi.call(dopo)
	verifica(altra.any(func(k: String) -> bool: return k.begins_with("mezzo:")), "un'altra: anche i mezzi che non si sono mai visti")
	verifica(not altra.has("volo:oceano") and not altra.has("mezzo:a6m|"), "ma non il mare né lo Zero, che c'erano già: %s" % [altra])
	await dopo.esegui()
	verifica(dopo.frazione == 1.0 and dopo.tempi.has("volo:insieme"), "e arriva in fondo")
	dopo.queue_free()


## gli script che Godot legge insieme a questi: quelli che nominano, e quelli che nominano loro
func _si_porta_dietro(partenze: Array, senza: Dictionary = {}) -> Dictionary:
	var classi: Dictionary = {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		classi[c["class"]] = c["path"]
	var note: RegEx = RegEx.create_from_string("(?m)#.*$|&?\"[^\"\\n]*\"")
	var nomi: RegEx = RegEx.create_from_string("\\b[A-Z]\\w+")
	var vie: RegEx = RegEx.create_from_string("(?:preload|extends)\\s*\\(?\\s*\"(res://[^\"]+\\.gd)\"")
	var letti: Dictionary = {}
	var coda: Array = partenze.duplicate()
	while not coda.is_empty():
		var via: String = coda.pop_back()
		if letti.has(via) or senza.has(via):
			continue
		letti[via] = true
		var testo: String = FileAccess.get_file_as_string(via)
		for m: RegExMatch in vie.search_all(testo):
			coda.append(m.get_string(1))
		for m: RegExMatch in nomi.search_all(note.sub(testo, "", true)):
			if classi.has(m.get_string()):
				coda.append(classi[m.get_string()])
	return letti


## 22/12: un solo nome (`Effetti`) scritto nella preparazione faceva leggere tutta la battaglia prima di mostrare la barra, metà del codice del gioco
func prova_all_apertura_non_si_legge_la_battaglia() -> void:
	var primi: Array = ["res://avvio/principale.gd"]
	for p: Dictionary in ProjectSettings.get_property_list():
		if (p["name"] as String).begins_with("autoload/"):
			primi.append((ProjectSettings.get_setting(p["name"]) as String).trim_prefix("*"))
	verifica(primi.size() >= 4, "gli autoload ci sono")
	var apertura: Dictionary = _si_porta_dietro(primi)
	verifica(apertura.has("res://interfaccia/menu.gd") and apertura.has("res://interfaccia/hangar/hangar.gd"), "il conto segue i nomi: il menu c'è")
	for via: String in ["res://effetti/effetti.gd", "res://nucleo/battaglia.gd", Preparazione.RICETTE]:
		verifica(ResourceLoader.exists(via) and not apertura.has(via), "%s non si legge prima della barra: un percorso, non il nome della classe" % via)
	# quelli letti a menu aperto: ognuno porta con sé solo sé stesso, se no il menu si ferma
	for via: String in Preparazione.BATTAGLIA:
		var suoi: Dictionary = _si_porta_dietro(["res://" + via], apertura)
		uguale(suoi.keys(), ["res://" + via], "si legge da solo")
		apertura["res://" + via] = true


func prova_a_menu_aperto_si_legge_un_pezzo_per_volta() -> void:
	Preparazione._letti.clear()
	var albero: SceneTree = radice.get_tree()
	Preparazione.leggi_il_volo(albero)
	for i: int in Preparazione.RESPIRO + 1:
		await albero.process_frame
	verifica(Preparazione._letti.size() <= 2, "uno ogni pochi fotogrammi (%d)" % Preparazione._letti.size())
	for i: int in Preparazione.RESPIRO * (Preparazione.BATTAGLIA.size() + 1):
		await albero.process_frame
	uguale(Preparazione._letti.size(), Preparazione.BATTAGLIA.size(), "e alla fine ci sono tutti")
	verifica(not Preparazione._letti.has(null), "nessuno manca")
