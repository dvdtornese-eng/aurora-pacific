extends Prova
## La bozza dello studio delle missioni (avvio/bozza.gd): si apre solo se è buona, si vola, e non salva niente.
## `bozza_op3-m1.json` è fatta con le stesse funzioni della pagina dello studio (nave, contraerea, caccia, bombardieri, tempo, ora);
## `bozza_nuova_op3-g1.json` è una missione fatta da zero col tasto «Nuova» (laboratorio/nuova.mjs);
## `bozza_midway.json` è lo scenario della battaglia aperta cambiato con la barra dello studio (AGGIORNA=1 node laboratorio/prova.mjs);
## `scena_nuova.json` è una missione nuova con quattro frasi alla radio e tre riprese d'apertura scelte nello studio.

const FILE: String = "res://prove/base/bozza_op3-m1.json"
const NUOVA: String = "res://prove/base/bozza_nuova_op3-g1.json"
const SCENARIO: String = "res://prove/base/bozza_midway.json"
const SCENA: String = "res://prove/base/scena_nuova.json"
const CARRIERA: String = "user://prova_bozza/"
const Principale := preload("res://avvio/principale.gd")


func _testo(missione: Variant, base: String = "op3-m1") -> String:
	return JSON.stringify({"studio": 1, "base": base, "missione": missione})


func _cambiata(cambia: Callable) -> String:
	var m: Dictionary = Campagna.missione(&"op3-m1")
	cambia.call(m)
	return _testo(m)


func prova_ogni_missione_del_gioco_passa_come_bozza() -> void:
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Bozza.leggi(_testo(Campagna.missione(id), String(id)))
		verifica(m.get("id") == String(id), "%s: rifiutata come bozza, ed è una missione del gioco" % id)


func prova_una_bozza_che_non_va_non_si_apre() -> void:
	var cattive: Dictionary[String, String] = {
		"vuota": "", "rotta": "{\"base\": \"op3-m1\", \"missio", "non un oggetto": "[1, 2]", "senza missione": "{\"base\": \"op3-m1\"}",
		"base che non c'è": _testo({}, "op99-x"), "base che è un percorso": _testo({}, "../../project"),
		"percorso in un tipo": _cambiata(func(m: Dictionary) -> void: m["gruppi"][0]["tipo"] = "../../mezzi/aerei/f4f"),
		"risorsa scelta da chi scrive": _cambiata(func(m: Dictionary) -> void: m["ambiente"]["mappa"] = "res://dati/mappe/midway"),
		"cartella dell'utente": _cambiata(func(m: Dictionary) -> void: m["gruppi"][0]["carico"] = "user://x"),
		"aereo che non c'è": _cambiata(func(m: Dictionary) -> void: m["giocatore"]["tipo"] = "concorde"),
		"nave che non c'è": _cambiata(func(m: Dictionary) -> void: m["navi"] = [{"id": "n", "tipo": "titanic"}]),
		"mappa che non c'è": _cambiata(func(m: Dictionary) -> void: m["ambiente"]["mappa"] = "atlantide"),
		"campo che una missione non ha": _cambiata(func(m: Dictionary) -> void: m["scuola"] = true),
		"campo del tipo sbagliato": _cambiata(func(m: Dictionary) -> void: m["gruppi"] = {}),
		"senza il giocatore": _cambiata(func(m: Dictionary) -> void: m.erase("giocatore")),
		"troppi aerei": _cambiata(func(m: Dictionary) -> void: m["gruppi"][0]["quanti"] = 5000),
		"troppo lunga": "{\"base\": \"op3-m1\", \"x\": \"%s\"}" % "a".repeat(Bozza.LUNGA_AL_MASSIMO),
	}
	for che: String in cattive:
		verifica(Bozza.leggi(cattive[che]).is_empty(), "si apre una bozza cattiva: " + che)
	uguale(Bozza.chiesta({}), "", "senza chiederla non c'è nessuna bozza")
	uguale(Bozza.leggi(Bozza.chiesta({"bozza": "user://non_c_e.json"})), {}, "un file che non c'è")


func prova_le_parole_scritte_nello_studio_prendono_il_posto_di_quelle_del_gioco() -> void:
	var righe: Dictionary = {"op3-m1.titolo": "IL MIO TITOLO", "op3-m1.briefing": ["Prima frase.", "Seconda frase."],
		"op3-m1.obiettivo.difendi": "Salva gli hangar."}
	var scritta: String = JSON.stringify({"base": "op3-m1", "missione": Campagna.missione(&"op3-m1"), "testi": righe})
	verifica(not Bozza.leggi(scritta).is_empty(), "la bozza con le parole non si apre")
	var titolo: String = Campagna.testo(&"op3-m1.titolo", &"it")
	var voce: bool = TestiMissione.recitata(&"op3-m1_briefing")
	Bozza.apri(Bozza.testi(scritta))
	uguale(TestiMissione.testo("op3-m1.titolo"), "IL MIO TITOLO", "titolo")
	uguale(TestiMissione.testo("op3-m1.obiettivo.difendi"), "Salva gli hangar.", "obiettivo")
	uguale(TestiMissione.frasi(&"op3-m1_briefing", "op3-m1.briefing"), PackedStringArray(["Prima frase.", "Seconda frase."]), "briefing")
	uguale(TestiMissione.recitata(&"op3-m1_briefing"), false, "la voce registrata dice le parole di prima")
	Bozza.chiudi()
	uguale(Campagna.testo(&"op3-m1.titolo", &"it"), titolo, "uscendo dalla bozza tornano le parole del gioco")
	uguale(TestiMissione.recitata(&"op3-m1_briefing"), voce, "uscendo dalla bozza torna la voce")
	for cattive: Variant in [{"op3-m1.radio.inventata": "x"}, {"op3-m1.inventata": "x"}, {"op3-m2.titolo": "x"}, {"op3-m1.titolo": ["x"]},
			{"op3-m1.briefing": "x"}, {"op3-m1.titolo": ""}, {"op3-m1.titolo": "a".repeat(Bozza.RIGA_LUNGA + 1)}, ["x"]]:
		var d: Dictionary = {"base": "op3-m1", "missione": Campagna.missione(&"op3-m1"), "testi": cattive}
		verifica(Bozza.leggi(JSON.stringify(d)).is_empty(), "si aprono parole cattive: %s" % str(cattive).left(60))


func prova_la_bozza_dello_studio_si_vola_nel_motore_vero() -> void:
	var m: Dictionary = Bozza.leggi(FileAccess.get_file_as_string(FILE))
	verifica(not m.is_empty(), "la bozza dello studio non si apre")
	var originale: Battaglia = Battaglia.new()
	originale.prepara(Campagna.missione(&"op3-m1"), 3)
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	var comandi: ComandiVolo = ComandiVolo.new()
	for i: int in 600:
		b.passo(comandi)
		b.eventi.clear()
		b.passo_n += 1
	verifica(b.aerei.size() > originale.aerei.size(), "gli aerei aggiunti nello studio non ci sono")


func prova_una_missione_nuova_dello_studio_si_gioca_e_si_vince() -> void:
	var testo: String = FileAccess.get_file_as_string(NUOVA)
	var m: Dictionary = Bozza.leggi(testo)
	verifica(not m.is_empty(), "la missione nuova non si apre")
	Bozza.apri(Bozza.testi(testo))
	uguale(TestiMissione.testo("op3-g1.titolo"), "Caccia sopra Midway", "il titolo scritto")
	uguale(Campagna.voce_di(&"op3-g1.debriefing.vittoria"), &"capo", "nel finale riscritto parla sempre il capo")
	uguale(TestiMissione.testo("op3-g1.debriefing.vittoria"), "Cielo libero. Bel lavoro.", "il finale scritto")
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	uguale(b.aerei.size(), 5, "tu, un gregario e tre nemici")
	var comandi: ComandiVolo = ComandiVolo.new()
	for i: int in 300:
		b.passo(comandi)
		b.eventi.clear()
		b.passo_n += 1
	verifica(b.giocatore.vivo and b.storia.esito == &"", "si perde o si vince da soli nei primi secondi")
	for a: Aereo in b.aerei:
		if a.squadra != b.giocatore.squadra:
			a.vivo = false
	for i: int in 900:
		b.passo(comandi)
		b.eventi.clear()
		b.passo_n += 1
	uguale(b.storia.esito, &"vittoria", "abbattuti tutti i nemici la missione non è vinta")
	Bozza.chiudi()


## lo scenario dell'esemplare dello studio dopo `cambia`, com'è scritto in una bozza
func _scenario(cambia: Callable, base: String = "midway") -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCENARIO))
	cambia.call(d["scenario"])
	d["base"] = base
	return JSON.stringify(d)


func _edifici() -> int:
	return (ModoAtollo.scenario("midway")["edifici"] as Array).size()


## ciò che «Salva» nella Regia tiene (le sole differenze, `regia_midway.json`: AGGIORNA=1 node laboratorio/prova.mjs) cambia la
## Battaglia aperta di chi gioca; ritirato o guasto, vale quella del gioco
func prova_la_scena_salvata_nella_regia_si_gioca_e_si_ritira() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/base/regia_midway.json"))
	SceneSalvate.cambi = {}
	SceneSalvate._letto = true
	SceneSalvate._pronti.clear()
	var del_gioco: Dictionary = ModoAtollo.scenario("midway")
	SceneSalvate.cambi = {"midway": f["cambi"]}
	var q: Dictionary = ModoAtollo.scenario("midway")
	uguale(float(del_gioco["ambiente"]["ora"]), 12.0, "la Battaglia aperta del gioco parte a mezzogiorno")
	uguale(q["ambiente"]["ora"], 9.0, "l'ora salvata")
	uguale(q["flotte"][0]["navi"][0]["posto"], [321.0, 123.0], "la nave spostata")
	verifica(not (q["edifici"] as Array).any(func(e: Dictionary) -> bool: return e["id"] == f["via"]), "l'edificio tolto non c'è più")
	verifica((q["edifici"] as Array).any(func(e: Dictionary) -> bool: return e["id"] == "hangar_caccia"), "manca l'hangar aggiunto")
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3, "scenario": "midway"})
	uguale(float(m["ambiente"]["ora"]), 9.0, "la battaglia non parte con l'ora salvata")
	SceneSalvate.cambi = {"midway": {"flotte": "rotto"}}
	SceneSalvate._pronti.clear()
	var guasta: Dictionary = ModoAtollo.scenario("midway")
	verifica(guasta["flotte"] is Array and guasta["flotte"].size() == (del_gioco["flotte"] as Array).size(), "una modifica guasta non si gioca")
	SceneSalvate.cambi = {}
	SceneSalvate._pronti.clear()
	uguale((ModoAtollo.scenario("midway")["edifici"] as Array).size(), (del_gioco["edifici"] as Array).size(), "torna quella del gioco")


## «Salva» della Regia su una missione di campagna: ora, parole e filmato valgono per chi la gioca; guasta o ritirata, no
func prova_la_missione_salvata_nella_regia_si_gioca_e_si_ritira() -> void:
	SceneSalvate.cambi = {}
	SceneSalvate._letto = true
	SceneSalvate._pronti.clear()
	var ora: float = float(Campagna.missione(&"op3-m1")["ambiente"]["ora"])
	var briefing: String = Campagna.testo(&"op3-m1.briefing", &"it")
	var nuova: float = 9.0 if ora != 9.0 else 10.0
	SceneSalvate.cambi = {"op3-m1": {"missione": {"ambiente": {"ora": nuova}}, "testi": {"op3-m1.briefing": ["Per tutti."]}, "apertura": null}}
	SceneSalvate._pronti.clear()
	uguale(float(Campagna.missione(&"op3-m1")["ambiente"]["ora"]), nuova, "la missione non parte con l'ora salvata")
	uguale(Campagna.testo(&"op3-m1.briefing", &"it"), "Per tutti.", "il briefing salvato non si legge")
	verifica(SceneSalvate.filmato("op3-m1") == {"apertura": null}, "«nessun filmato» si è perso")
	SceneSalvate.cambi = {"op3-m1": {"missione": {"giocatore": "rotto"}}}
	SceneSalvate._pronti.clear()
	Campagna.ripristina()
	uguale(float(Campagna.missione(&"op3-m1")["ambiente"]["ora"]), ora, "una modifica guasta non si gioca")
	SceneSalvate.cambi = {}
	SceneSalvate._pronti.clear()
	uguale(Campagna.testo(&"op3-m1.briefing", &"it"), briefing, "il briefing del gioco non torna")
	verifica(SceneSalvate.filmato("op3-m1").is_empty(), "resta un filmato scelto")


## le file di aerei fermi non hanno una cartella di modello: la Regia le offre su ogni campo, il gioco le accetta anche dove non c'erano
func prova_una_fila_di_aerei_aggiunta_nella_regia_si_accetta() -> void:
	for tipo: StringName in VistaParcheggio.TIPI:
		var m: Dictionary = Campagna.missione(&"op10-m1")
		m["bersagli"][0]["tipo"] = String(tipo)
		verifica(not Bozza.leggi(_testo(m, "op10-m1")).is_empty(), "missione rifiutata con %s" % tipo)


## un aggiornamento del gioco che rende impossibile una delle modifiche salvate non butta via le altre
func prova_un_aggiornamento_non_cancella_cio_che_e_stato_salvato() -> void:
	SceneSalvate._letto = true
	SceneSalvate.cambi = {"midway": {"ambiente": {"ora": 7.0}, "flotte": "di una volta"},
		"op3-m1": {"missione": {"ambiente": {"ora": 7.0}, "giocatore": "di una volta"}, "testi": {"op3-m1.briefing": ["Per tutti."]}, "apertura": null}}
	SceneSalvate._pronti.clear()
	var q: Dictionary = ModoAtollo.scenario("midway")
	uguale(float(q["ambiente"]["ora"]), 7.0, "scenario: l'ora salvata resta")
	verifica(q["flotte"] is Array, "e le flotte tornano quelle del gioco")
	var m: Dictionary = Campagna.missione(&"op3-m1")
	uguale(float(m["ambiente"]["ora"]), 7.0, "missione: l'ora salvata resta")
	verifica(m["giocatore"] is Dictionary, "e chi gioca torna quello del gioco")
	uguale(Campagna.testo(&"op3-m1.briefing", &"it"), "Per tutti.", "con le parole riscritte")
	verifica(SceneSalvate.filmato("op3-m1") == {"apertura": null}, "e il filmato scelto")
	SceneSalvate.cambi = {}
	SceneSalvate._pronti.clear()
	Campagna.ripristina()


## ciò che la Regia ha pubblicato in questa repo (regia/) vale ancora tutto col gioco di adesso: se no la build si ferma
func prova_cio_che_e_pubblicato_regge_col_gioco_di_adesso() -> void:
	var radice_repo: String = ProjectSettings.globalize_path("res://").path_join("../regia")
	verifica(DirAccess.dir_exists_absolute(radice_repo.path_join("scene")), "la cartella delle scene salvate non c'è: questa prova non guarderebbe niente")
	var ultime: Dictionary = {}
	for nome: String in DirAccess.get_files_at(radice_repo.path_join("scene")):       # in ordine di data: vale l'ultima
		if nome.ends_with(".json"):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(radice_repo.path_join("scene").path_join(nome)))
			ultime[d["base"]] = d["cambi"]
	for base: String in ultime:
		var c: Dictionary = ultime[base]
		if c.is_empty():
			continue
		if FileAccess.file_exists(Bozza.SCENARI % base):
			var originale: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Bozza.SCENARI % base))
			verifica(not Bozza.scenario(JSON.stringify({"base": base, "scenario": SceneSalvate.applica(originale, c)})).is_empty(), base + ": la scena salvata regge")
		else:
			var originale: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Bozza.MISSIONI % base))
			verifica(not SceneSalvate._prova_missione(base, originale, c).is_empty(), base + ": la missione salvata regge")
	var missioni: Dictionary = {}
	for nome: String in DirAccess.get_files_at(radice_repo.path_join("missioni")):
		if nome.begins_with("m") and nome.ends_with(".json"):
			missioni[nome.get_slice("-", 0)] = FileAccess.get_file_as_string(radice_repo.path_join("missioni").path_join(nome))
	for chiave: String in missioni:
		var d: Dictionary = JSON.parse_string(missioni[chiave])
		if not d.get("via", false):
			verifica(not Bozza.leggi(missioni[chiave]).is_empty() or not Bozza.scenario(missioni[chiave]).is_empty(), chiave + ": la missione pubblicata regge")


## tolti dalla Regia portaerei, trasporti ed edifici (`regia_tolti.json`), la Battaglia aperta si vola lo stesso: nessun
## attacco, ronda o episodio cerca chi non c'è più
func prova_la_scena_con_le_navi_tolte_si_vola() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/base/regia_tolti.json"))
	SceneSalvate.cambi = {"midway": f["cambi"]}
	SceneSalvate._letto = true
	SceneSalvate._pronti.clear()
	var q: Dictionary = ModoAtollo.scenario("midway")
	verifica(not (q["flotte"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == "nagumo"), "la flotta tolta c'è ancora")
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3, "scenario": "midway"})
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	var dette: Array[String] = []
	_vola(b, 180.0, dette)
	verifica(not dette.is_empty(), "la battaglia non va avanti")
	SceneSalvate.cambi = {}
	SceneSalvate._pronti.clear()


func prova_lo_scenario_dello_studio_schiera_la_battaglia_aperta() -> void:
	var testo: String = FileAccess.get_file_as_string(SCENARIO)
	var q: Dictionary = Bozza.scenario(testo)
	verifica(not q.is_empty(), "lo scenario dello studio non si apre")
	verifica(Bozza.leggi(testo).is_empty(), "uno scenario passa per una missione")
	var del_gioco: int = _edifici()
	Bozza.apri({}, {}, q)
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3, "scenario": "midway"})
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	var comandi: ComandiVolo = ComandiVolo.new()
	for i: int in 600:
		b.passo(comandi)
		b.eventi.clear()
		b.passo_n += 1
	# la bozza è fatta sulla mappa di prima (29/12): si gioca la sua, con ciò che c'era e ciò che si è aggiunto nello studio
	uguale((m["bersagli"] as Array).size(), (q["edifici"] as Array).size(), "gli edifici non sono quelli della bozza")
	verifica((m["bersagli"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == "hangar_caccia"), "manca l'hangar aggiunto nello studio")
	verifica((m["contraerea"] as Array).any(func(c: Dictionary) -> bool: return float(c.get("respiro", 0)) == 2.0), "il respiro della contraerea si è perso")
	Bozza.chiudi()
	uguale(_edifici(), del_gioco, "chiusa la bozza la battaglia del gioco non è tornata")


func prova_uno_scenario_che_non_va_non_si_apre() -> void:
	var cattivi: Dictionary[String, String] = {
		"base senza flotte": _scenario(func(_q: Dictionary) -> void: pass, "scenari"),
		"base che è un percorso": _scenario(func(_q: Dictionary) -> void: pass, "../modi/midway"),
		"campo che uno scenario non ha": _scenario(func(q: Dictionary) -> void: q["scuola"] = true),
		"campo del tipo sbagliato": _scenario(func(q: Dictionary) -> void: q["flotte"] = {}),
		"percorso in un testo": _scenario(func(q: Dictionary) -> void: q["luogo"] = "res://dati/modi"),
		"percorso in un nome": _scenario(func(q: Dictionary) -> void: q["flotte"][0]["nome"] = "../x"),
		"nave che non c'è": _scenario(func(q: Dictionary) -> void: q["flotte"][0]["navi"][0]["tipo"] = "titanic"),
		"edificio che non c'è": _scenario(func(q: Dictionary) -> void: q["edifici"][0]["tipo"] = "castello"),
		"aereo che non c'è": _scenario(func(q: Dictionary) -> void: q["ronde"][0]["tipo"] = "concorde"),
		"troppi aerei": _scenario(func(q: Dictionary) -> void: q["tetto_aerei"] = 5000),
	}
	for che: String in cattivi:
		verifica(Bozza.scenario(cattivi[che]).is_empty(), "si apre uno scenario cattivo: " + che)
	verifica(Bozza.scenario(FileAccess.get_file_as_string(FILE)).is_empty(), "una missione passa per uno scenario")
	var vecchio: Dictionary = Bozza.scenario(_scenario(func(q: Dictionary) -> void:
		q.erase("assi")
		q["flotte"][0]["nome"] = "Convoglio d'invasione"))
	verifica(vecchio.has("assi"), "ciò che la bozza non scrive non resta quello del gioco")


func _impronte(cartella: String, dentro: Dictionary) -> Dictionary:
	for f: String in DirAccess.get_files_at(cartella):
		dentro[cartella.path_join(f)] = FileAccess.get_md5(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		if not d in ["logs", "shader_cache", "vulkan"]:
			_impronte(cartella.path_join(d), dentro)
	return dentro


## la richiesta dell'integratore: con --bozza=<file> si vola, si vince, e sul disco e sull'account non cambia niente
func prova_una_bozza_non_salva_niente() -> void:
	var vera: ServizioLocale = ServizioLocale.new(CARRIERA)
	Archivio.apri(vera)
	Archivio.cambia_pilota("Prova", "UNO")
	var prima_carriera: String = JSON.stringify(vera.leggi_carriera())
	var prima: Dictionary = _impronte("user://", {})
	verifica(prima.has(CARRIERA + "carriera.json"), "la carriera di prova è su disco")

	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	g.argomenti = PackedStringArray(["--bozza=" + FILE])
	g.nuova_partita = func() -> Partita: return PartitaFinta.new()
	g.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	radice.add_child(g)
	if g.scena != &"briefing":
		await g.scena_cambiata
	uguale(g.scena, &"briefing", "la bozza si apre sul suo briefing, senza menu")
	verifica(Bozza.aperta and Archivio.conto() is Bozza.Ospite, "il conto vero è ancora al suo posto")
	verifica(g.find_children("Bozza", "CanvasLayer", false, false).size() == 1, "manca la scritta che dice che è una bozza")
	uguale(float(g.missione["ambiente"]["ora"]), 17.5, "si gioca la missione cambiata, non quella del gioco")

	g._chiede(&"vola")
	while g.scena != &"volo":
		await g.scena_cambiata
	var p: Partita = Sessione.partita
	p.esito = &"vittoria"
	p.finita = true
	Sessione.un_passo()
	while g.scena != &"debriefing":
		await g.scena_cambiata
	await fotogrammi(5)
	var immagine: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	verifica(not Cinegiornale.ricorda(&"op3-m1", 9.0, "aereo", immagine), "la bozza lascia una foto nel cinegiornale")
	uguale(_impronte("user://", {}), prima, "giocando la bozza è cambiato qualcosa sul disco")

	g._chiede(&"menu")
	while g.scena != &"menu":
		await g.scena_cambiata
	verifica(not Bozza.aperta and not Archivio.conto() is Bozza.Ospite, "tornati al menu si è ancora nella bozza")
	verifica(Sessione.ripresa == null and g.find_children("Bozza", "CanvasLayer", false, false).is_empty(), "resta qualcosa della bozza")
	uguale(float(g.missione["ambiente"]["ora"]), float(Campagna.missione(&"op3-m1")["ambiente"]["ora"]), "resta scelta la bozza invece della missione")
	uguale(JSON.stringify(ServizioLocale.new(CARRIERA).leggi_carriera()), prima_carriera, "la carriera vera è cambiata")

	# dal menu, una missione tua pubblicata nello studio: stesso patto, non si salva niente
	Archivio.apri(vera)
	g._chiede(&"mia", {"testo": "rotta"})
	verifica(not Bozza.aperta and g.scena == &"menu", "un testo rotto apre qualcosa")
	g._chiede(&"mia", {"testo": FileAccess.get_file_as_string(NUOVA)})
	while g.scena != &"briefing":
		await g.scena_cambiata
	verifica(Bozza.aperta and Archivio.conto() is Bozza.Ospite, "la missione tua si gioca col conto vero")
	uguale((Campagna.missione(&"op3-g1")["gruppi"] as Array).size(), 2, "HUD e attesa leggono ancora la missione del gioco invece della tua")
	uguale(String(g.missione["id"]), "op3-g1", "non è la missione scelta")
	uguale((g.missione["gruppi"] as Array).size(), 2, "non è la missione scelta")
	uguale(g.find_children("Bozza", "CanvasLayer", false, false).size(), 1, "manca la scritta che dice che non si salva")
	var scritta: Label = g.find_children("Bozza", "CanvasLayer", false, false)[0].get_child(0) as Label
	verifica(scritta.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and scritta.offset_left > 0.0, "la scritta torna al centro, sopra la barra della salute")
	await fotogrammi(3)
	g._chiede(&"menu")
	while g.scena != &"menu":
		await g.scena_cambiata
	verifica(not Bozza.aperta, "tornati al menu si è ancora nella missione tua")
	verifica((Campagna.missione(&"op3-g1")["gruppi"] as Array).size() > 2, "la missione del gioco è rimasta coperta dalla tua")

	# la tua battaglia aperta: va dritta in volo col tuo schieramento
	g._chiede(&"mia", {"testo": FileAccess.get_file_as_string(SCENARIO)})
	while g.scena != &"volo":
		await g.scena_cambiata
	verifica(Bozza.aperta and Archivio.conto() is Bozza.Ospite, "la tua battaglia si gioca col conto vero")
	uguale(String(g.missione["id"]), "atollo", "non è la battaglia aperta")
	verifica((g.missione["contraerea"] as Array).any(func(c: Dictionary) -> bool: return float(c.get("respiro", 0)) == 2.0), "non è il tuo schieramento")
	await fotogrammi(3)
	g._chiede(&"menu")
	while g.scena != &"menu":
		await g.scena_cambiata
	verifica(not Bozza.aperta and ModoAtollo.mio.is_empty(), "tornati al menu resta il tuo schieramento")
	uguale(_impronte("user://", {}), prima, "scegliendo la missione tua è cambiato qualcosa sul disco")
	await fotogrammi(3)                     # si è ancora dentro il segnale del cambio di scena
	g.free()
	Sessione.chiudi()
	Archivio.chiudi()
	Mondo.imposta(12.0, 0.0, 0.0)


func _vola(b: Battaglia, secondi: float, dette: Array[String]) -> void:
	var comandi: ComandiVolo = ComandiVolo.new()
	for i: int in int(secondi / Partita.DT):
		b.passo(comandi)
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.RADIO:
				dette.append(String(e.nome))
		b.eventi.clear()
		b.passo_n += 1


func prova_la_radio_e_il_filmato_scritti_nello_studio() -> void:
	var testo: String = FileAccess.get_file_as_string(SCENA)
	var m: Dictionary = Bozza.leggi(testo)
	verifica(not m.is_empty(), "la missione con radio e filmato non si apre")
	Bozza.apri(Bozza.testi(testo), m, {}, Bozza.filmato(testo))
	uguale(Campagna.testo(&"op3-g1.radio.studio_1", &"ja"), "Eccoli, sotto di noi.", "la frase nuova, in ogni lingua")
	uguale(Campagna.voce_di(&"op3-g1.radio.studio_2"), &"capo", "chi la dice")
	var f: Filmato = Principale.apertura_di("op3-g1")
	verifica(f != null and f.inquadrature.size() == 4 and f.inquadrature[3].get("arrivo") == "gioco", "le tre riprese scelte e l'ultima che passa ai comandi")
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	for q: Dictionary in f.inquadrature:
		verifica(b.cerca(q["chi"]) != null, "il filmato cerca «%s», che nella partita non c'è" % q["chi"])
	var dette: Array[String] = []
	_vola(b, 11.0, dette)
	verifica(dette.has("op3-g1.radio.studio_1"), "dopo dieci secondi la frase non si sente: %s" % str(dette))
	b.abbatti(&"nemici", 1, false)
	_vola(b, 4.0, dette)
	verifica(dette.has("op3-g1.radio.studio_2"), "caduto un nemico la frase non si sente: %s" % str(dette))
	Bozza.chiudi()
	uguale(Bozza.apertura, null, "il filmato della bozza resta dopo averla chiusa")


func _in_coda(chiave: StringName) -> CodaRadio.Chiamata:
	var d: DirettoreAudio = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.coda_radio.chiama(chiave)
	var c: CodaRadio.Chiamata = d.coda_radio.attesa.back() if not d.coda_radio.attesa.is_empty() else null
	d.free()
	return c


func prova_una_frase_riscritta_si_legge_senza_la_voce_di_prima() -> void:
	var testo: String = JSON.stringify({"base": "op3-m1", "missione": Campagna.missione(&"op3-m1"),
		"testi": {"op3-m1.radio.radar": "Radar: arrivano."}, "apertura": "originale"})
	verifica(_in_coda(&"op3-m1.radio.radar").battuta != null, "la frase del gioco ha la sua voce")
	Bozza.apri(Bozza.testi(testo), Bozza.leggi(testo), {}, Bozza.filmato(testo))
	var c: CodaRadio.Chiamata = _in_coda(&"op3-m1.radio.radar")
	verifica(c.battuta == null and c.testo == &"op3-m1.radio.radar", "riscritta, si sente ancora la voce che diceva altro")
	uguale(Campagna.testo(c.testo, &"it"), "Radar: arrivano.", "si leggono le parole scritte")
	verifica(Principale.apertura_di("op3-m1") != null, "«quello della missione» non si vede")
	Bozza.apri({}, Bozza.leggi(testo))
	verifica(Principale.apertura_di("op3-m1") == null, "una bozza senza filmato ne mostra uno")
	Bozza.chiudi()


func prova_radio_e_filmato_che_non_vanno_non_si_aprono() -> void:
	var frase: Dictionary = {"voce": "capo", "testo": "x"}
	var ripresa: Dictionary = {"dura": 3, "camera": "legata", "chi": "giocatore", "da": [8, 2, 8]}
	var bozza := func(altro: Dictionary) -> String:
		return JSON.stringify({"base": "op3-m1", "missione": Campagna.missione(&"op3-m1")}.merged(altro))
	verifica(not Bozza.leggi(bozza.call({"radio": {"op3-m1.radio.studio_1": frase}, "apertura": {"inquadrature": [ripresa]}})).is_empty(), "una buona non si apre")
	var cattive: Array[Dictionary] = [
		{"radio": {"op3-m1.radio.studio_1": {"voce": "nessuno", "testo": "x"}}}, {"radio": {"op3-m1.radio.radar": frase}},
		{"radio": {"op3-m2.radio.studio_1": frase}}, {"radio": {"op3-m1.radio.studio_1": {"voce": "capo", "testo": " "}}}, {"radio": ["x"]},
		{"apertura": "tutti"}, {"apertura": {"inquadrature": []}}, {"apertura": {"inquadrature": [ripresa], "battute": []}}]
	for cambia: Dictionary in [{"dura": 20}, {"chi": "id:1"}, {"chi": "../x"}, {"camera": "ferma"}, {"tempo": 0.2}, {"da": [1, 2]}, {"da": [1, 2, 1e9]},
			{"arrivo": "altrove"}, {"in_piedi": {"chi": "x"}}, {"nota": "x"}]:
		cattive.append({"apertura": {"inquadrature": [ripresa.merged(cambia, true)]}})
	for cattiva: Dictionary in cattive:
		verifica(Bozza.leggi(bozza.call(cattiva)).is_empty(), "si apre: " + str(cattiva).left(90))
	var senza: Dictionary = Campagna.missione(&"op3-m1")
	senza["inneschi"].append({"id": "studio_1", "se": {"tipo": "tempo", "secondi": 1}, "allora": [{"tipo": "radio", "battuta": "op3-m1.radio.studio_1"}]})
	verifica(Bozza.leggi(_testo(senza)).is_empty(), "si apre con una frase senza parole")
