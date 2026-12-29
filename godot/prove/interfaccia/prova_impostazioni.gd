extends AiutoMenu
## Le impostazioni vere: ogni voce si scrive e si rilegge (anche da disco), si chiudono con Esc, B e «×», funzionano a
## gioco in pausa, i riconoscimenti si generano dai RISORSE.json e dalla licenza di Godot.

## voci che non si scelgono qui: gli aiuti del profilo «personalizzata» vivono in dati/volo/, «sblocca tutto» si accende dall'officina,
## «volo/grandangolo» resta solo per le partite che non hanno ancora la vista vicina
const NON_QUI: Array[String] = ["volo/aiuti", "grafica/pixel_3d_trovati", "gioco/tutto_sbloccato", "gioco/mano_battaglia", "volo/grandangolo"]


func _scheda(vista: SubViewport) -> SchedaImpostazioni:
	var s: SchedaImpostazioni = (load("res://interfaccia/impostazioni/impostazioni.tscn") as PackedScene).instantiate() as SchedaImpostazioni
	vista.add_child(s)
	await fotogrammi(3)
	return s


func _bottone(gruppo: Node, valore: Variant) -> Button:
	for b: Node in gruppo.find_children("*", "Button", true, false):
		var v: Variant = b.get_meta(&"valore", null)
		if typeof(v) == typeof(valore) and v == valore:
			return b as Button
	return null


func prova_ogni_voce_si_scrive_e_si_rilegge() -> void:
	var v: Dictionary = prima()
	var file: String = Impostazioni.FILE
	var di_prima: PackedByteArray = FileAccess.get_file_as_bytes(file) if FileAccess.file_exists(file) else PackedByteArray()
	var su_disco: bool = Impostazioni.salva_su_disco
	Impostazioni.salva_su_disco = true
	var s: SchedaImpostazioni = await _scheda(schermo("844x390"))
	var viste: Dictionary = {}
	var scritte: Dictionary = {}
	for sch: Array in SchedaImpostazioni.SCHEDE:
		s.apri_scheda(sch[0])
		await fotogrammi(2)
		for g: Node in s._corpo.find_children("*", "VBoxContainer", true, false):
			if not g.has_meta(&"voce"):
				continue
			var voce: String = g.get_meta(&"voce")
			viste[voce] = true
			var cursori: Array[Node] = g.find_children("*", "HSlider", true, false)
			if not cursori.is_empty():
				var c: HSlider = cursori[0] as HSlider
				for x: float in [c.min_value, c.max_value, (c.min_value + c.max_value) * 0.5]:
					c.value = x
					vicino(Impostazioni.leggi(voce), x, 0.03, voce + " dal cursore")
				scritte[voce] = Impostazioni.leggi(voce)
				continue
			var valori: Array = g.find_children("*", "Button", true, false).map(func(b: Node) -> Variant: return b.get_meta(&"valore"))
			valori.reverse()
			for x: Variant in valori:
				# la lingua rifà la scheda: il gruppo si ritrova ogni volta
				var gruppo: Node = null
				for altro: Node in s._corpo.find_children("*", "VBoxContainer", true, false):
					if str(altro.get_meta(&"voce", "")) == voce:
						gruppo = altro
				_bottone(gruppo, x).pressed.emit()
				uguale(Impostazioni.leggi(voce), x, voce + " dal tasto")
				scritte[voce] = x
				await fotogrammi(2)
			if voce == "gioco/lingua":
				break
	var attese: Array = Impostazioni.PARTENZA.keys().filter(func(k: String) -> bool: return not NON_QUI.has(k))
	for k: String in attese:
		verifica(viste.has(k), "nelle impostazioni manca " + k)
	# riletta da disco, da un oggetto nuovo come al prossimo avvio
	var nuovo: Node = (load("res://comune/impostazioni.gd") as GDScript).new() as Node
	radice.add_child(nuovo)
	for k: String in scritte:
		uguale(nuovo.call(&"leggi", k), scritte[k], k + " riletta da disco")
	Impostazioni.salva_su_disco = su_disco
	if di_prima.is_empty():
		DirAccess.remove_absolute(file)
	else:
		var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
		f.store_buffer(di_prima)
		f.close()
	dopo(v)


## i sottotitoli della radio sono accesi di partenza (scelta di Davide, 22/12), anche per chi aveva già un file con quelli spenti;
## chi li spegne adesso li ritrova spenti
func prova_un_valore_di_partenza_cambiato_arriva_a_tutti() -> void:
	verifica(Impostazioni.PARTENZA["accesso/sottotitoli"], "accesi di partenza")
	var prima: Dictionary = Impostazioni._valori.duplicate(true)
	var vecchio: ConfigFile = ConfigFile.new()
	vecchio.set_value("accesso", "sottotitoli", false)
	vecchio.set_value("audio", "musica", 0.3)
	Impostazioni._valori = Impostazioni.PARTENZA.duplicate(true)
	Impostazioni._prendi(vecchio)
	uguale(Impostazioni.leggi("accesso/sottotitoli"), true, "un file di prima non li tiene spenti")
	uguale(Impostazioni.leggi("audio/musica"), 0.3, "le altre scelte restano")
	vecchio.set_value("file", "versione", Impostazioni.VERSIONE)
	Impostazioni._prendi(vecchio)
	uguale(Impostazioni.leggi("accesso/sottotitoli"), false, "spenti adesso, restano spenti")
	Impostazioni._valori.assign(prima)


## 25/12: il grandangolo di tutti si allarga di 4 gradi, e chi ne aveva scelto uno suo tiene la sua scelta, spostata di tanto
func prova_il_grandangolo_scelto_si_sposta() -> void:
	var prima: Dictionary = Impostazioni._valori.duplicate(true)
	var vecchio: ConfigFile = ConfigFile.new()
	vecchio.set_value("file", "versione", 2)
	for x: Array in [[76.0, 80.0], [82.0, 86.0], [72.0, 76.0]]:
		vecchio.set_value("volo", "grandangolo", x[0])
		Impostazioni._prendi(vecchio)
		uguale(Impostazioni.leggi("volo/grandangolo"), x[1], "da %.0f gradi" % x[0])
	vecchio.set_value("file", "versione", Impostazioni.VERSIONE)
	vecchio.set_value("volo", "grandangolo", 78.0)
	Impostazioni._prendi(vecchio)
	uguale(Impostazioni.leggi("volo/grandangolo"), 78.0, "la scelta fatta adesso non si tocca")
	Impostazioni._valori.assign(prima)


func prova_le_scelte_si_vedono_accese() -> void:
	var v: Dictionary = prima()
	Impostazioni.scrivi("gioco/difficolta", "difficile")
	Impostazioni.scrivi("audio/musica", 0.25)
	var s: SchedaImpostazioni = await _scheda(schermo("390x844"))
	var accesi: Array = s._corpo.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).button_pressed).map(func(b: Node) -> Variant: return b.get_meta(&"valore"))
	verifica(accesi.has("difficile") and accesi.has("arcade"), "le scelte di adesso sono accese: %s" % [accesi])
	s.apri_scheda(&"audio")
	vicino((s._corpo.find_children("*", "HSlider", true, false)[1] as HSlider).value, 0.25, 0.001, "il cursore parte dal valore scritto")
	dopo(v)


func prova_si_chiudono_e_vanno_anche_in_pausa() -> void:
	var v: Dictionary = prima()
	var vista: SubViewport = schermo("844x390")
	var albero: SceneTree = radice.get_tree()
	albero.paused = true
	var s: SchedaImpostazioni = await _scheda(vista)
	var chiusure: Array[String] = []
	s.chiusa.connect(func() -> void: chiusure.append("chiusa"))
	s.chiuso.connect(func() -> void: chiusure.append("chiuso"))
	verifica(s.can_process(), "lavora a gioco fermo")
	verifica(vista.gui_get_focus_owner() == s.tasti_schede[&"volo"], "all'apertura il fuoco è sulla prima linguetta")
	pad(vista, JOY_BUTTON_RIGHT_SHOULDER)
	uguale(s.scheda, &"comandi", "RB va avanti")
	pad(vista, JOY_BUTTON_LEFT_SHOULDER)
	pad(vista, JOY_BUTTON_LEFT_SHOULDER)
	uguale(s.scheda, &"crediti", "LB va indietro e fa il giro")
	uguale(chiusure.size(), 0, "finora aperta")
	escape(vista)
	pad(vista, JOY_BUTTON_B)
	s.tasto_chiudi.pressed.emit()
	uguale(chiusure.count("chiusa"), 3, "Esc, B e «×» emettono chiusa")
	uguale(chiusure.count("chiuso"), 3, "e il nome che aspetta la pausa")
	albero.paused = false
	dopo(v)


func _risorse(cartella: String, trovate: PackedStringArray) -> void:
	if cartella == "res://.godot" or cartella == "res://uscite":
		return
	if FileAccess.file_exists(cartella.path_join("RISORSE.json")):
		trovate.append(cartella.path_join("RISORSE.json"))
	for d: String in DirAccess.get_directories_at(cartella):
		_risorse(cartella.path_join(d), trovate)


## percorsi di file e note di lavoro: nei crediti che legge chi gioca non devono comparire
const NOTE_DI_LAVORO: String = "(?i)res://|godot-prove|strumenti/|provvisori|da verificare|[\\w*-]\\.(png|webp|jpg|ogg|mp3|wav|glb|res|bin|json|gd|gdshader|gdshaderinc|py|mjs|ttf|woff2|md)\\b|(mezzi|audio|effetti|personaggi|cielo|isole|interfaccia|dati|avvio)/"
## i due modelli di mgg8 (CC0) da cui sono presi pezzi di altri aerei: non chiedono credito per titolo
const PARTI_CC0: Array[String] = ["9fcc9141d28b4829a1971a2ff8537798", "d4c7c301d2754e9da0a37e9992886a2a"]


func prova_riconoscimenti_generati() -> void:
	var v: Dictionary = prima()
	var s: SchedaImpostazioni = await _scheda(schermo("390x844"))
	s.apri_scheda(&"crediti")
	await fotogrammi(2)
	var testo: String = (s._corpo as RichTextLabel).text
	var visto: String = (s._corpo as RichTextLabel).get_parsed_text()
	var file: PackedStringArray = []
	_risorse("res://", file)
	verifica(file.size() > 0, "ci sono dei RISORSE.json")

	var pagine: String = ""
	for g: Array in Riconoscimenti.MODELLI_BY:
		verifica(visto.contains(str(g[0])), "manca l'autore %s" % g[0])
		for l: Array in g[1]:
			verifica(visto.contains(str(l[0])), "manca il titolo %s" % l[0])
			verifica(testo.contains("[url=%s]" % l[1]), "manca il collegamento di %s" % l[0])
			pagine += str(l[1]) + " "
	var titoli: PackedStringArray = []
	for b: Array in Riconoscimenti.MUSICHE:
		verifica(visto.contains(str(b[0])), "manca il brano %s" % b[0])
		titoli.append(str(b[0]))

	# ogni voce dei RISORSE.json ha il suo autore nella scheda, e ogni lavoro CC BY il suo titolo
	var uid: RegEx = RegEx.create_from_string("sketchfab\\.com/3d-models/[^ ,;)»«]*?([0-9a-f]{32})")
	var titolo: RegEx = RegEx.create_from_string("Kevin MacLeod «([^»]+)»")
	var voci: int = 0
	for voce: Dictionary in Riconoscimenti.risorse():
		var licenza: String = str(voce.get("licenza", "")).to_lower()
		if licenza == "propria":
			continue
		voci += 1
		var autore: String = str(voce.get("autore", ""))
		var chi: String = str(voce["cartella"]).path_join(str(voce["file"]))
		var trovato: bool = false
		for n: String in Riconoscimenti.nomi():
			trovato = trovato or autore.containsn(n)
		verifica(trovato, "%s: «%s» non è fra gli autori della scheda (riconoscimenti.gd)" % [chi, autore])
		if not licenza.begins_with("cc-by"):
			continue
		for m: RegExMatch in uid.search_all(str(voce.get("origine", ""))):
			verifica(pagine.contains(m.get_string(1)) or m.get_string(1) in PARTI_CC0, "%s: lavoro CC BY senza titolo nella scheda (%s)" % [chi, m.get_string()])
		for m: RegExMatch in titolo.search_all(autore):
			verifica(m.get_string(1) in titoli, "%s: brano senza titolo nella scheda: %s" % [chi, m.get_string(1)])

	var lavoro: RegEx = RegEx.create_from_string(NOTE_DI_LAVORO)
	var nostri: String = visto.get_slice(Traduzioni.t("Game engine").to_upper(), 0)
	var fuori: Array[RegExMatch] = lavoro.search_all(nostri)
	verifica(fuori.is_empty(), "nei crediti ci sono nomi di file o note di lavoro: %s" % ", ".join(PackedStringArray(fuori.map(func(m: RegExMatch) -> String: return m.get_string()))))
	verifica(lavoro.search("audio/suoni/a_segno1.ogg") != null and lavoro.search("banco (provvisoria)") != null, "guasto voluto: il controllo distingue")
	nota("%d RISORSE.json, %d voci di altri, %d caratteri di riconoscimenti nostri" % [file.size(), voci, nostri.length()])
	verifica(nostri.length() < 4000, "la scheda resta leggibile: %d caratteri" % nostri.length())

	verifica(testo.contains("https://creativecommons.org/licenses/by/4.0/"), "il collegamento alla licenza CC BY")
	verifica(visto.contains("Copyright 2017 The Barlow Project Authors"), "la riga di copyright dei caratteri")
	verifica(visto.contains("Paweł Kuna"), "la riga di copyright delle icone")
	verifica(visto.contains("Qwen3-TTS"), "le voci sono accreditate al motore che le ha fatte")
	verifica(visto.contains(Engine.get_license_text().strip_edges().left(200)), "la licenza di Godot per intero")
	dopo(v)
