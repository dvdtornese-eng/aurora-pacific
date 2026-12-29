extends Prova
## Audio: bus e volumi, mappa degli eventi, licenze dei file, clic dei menu fuori dal volo.

const DT: float = 1.0 / 60.0


func prova_bus_coi_nomi_dei_contratti() -> void:
	BusAudio.prepara()
	BusAudio.prepara()
	for nome: StringName in [&"Master", &"Musica", &"Motori", &"Armi", &"Effetti", &"Ambiente", &"Voci", &"Interfaccia"]:
		var quanti: int = 0
		for i: int in AudioServer.bus_count:
			quanti += 1 if AudioServer.get_bus_name(i) == nome else 0
		uguale(quanti, 1, "un solo bus «%s»" % nome)
	uguale(AudioServer.bus_count, 8, "nessun bus in più")
	var lim: AudioEffectHardLimiter = BusAudio.effetto(&"Master", "limite") as AudioEffectHardLimiter
	verifica(lim != null and lim.ceiling_db <= -1.0, "limitatore sul Master, sotto -1 dB")
	uguale(AudioServer.get_bus_effect_count(0), 1, "preparare due volte non raddoppia gli effetti")
	verifica(not BusAudio.acceso(&"Voci", "radio_alti"), "il filtro radio è spento finché nessuno trasmette")
	# guasto voluto: un bus che manca si rifà
	AudioServer.set_bus_name(AudioServer.get_bus_index(&"Voci"), "Sbagliato")
	uguale(AudioServer.get_bus_index(&"Voci"), -1, "il bus è sparito")
	BusAudio.prepara()
	verifica(AudioServer.get_bus_index(&"Voci") >= 0, "il bus mancante viene ricreato")
	AudioServer.remove_bus(AudioServer.get_bus_index(&"Sbagliato"))


func prova_volumi_dalle_impostazioni() -> void:
	BusAudio.prepara()
	var db: Callable = func(n: StringName) -> float: return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(n))
	Impostazioni.scrivi("audio/musica", 0.5)
	vicino(db.call(&"Musica"), -6.02, 0.05, "musica a metà: -6 dB, senza chiamare nessuno")
	Impostazioni.scrivi("audio/effetti", 0.25)
	for nome: StringName in [&"Motori", &"Armi", &"Effetti", &"Ambiente", &"Interfaccia"]:
		vicino(db.call(nome), -12.04, 0.05, "effetti a un quarto su %s" % nome)
	vicino(db.call(&"Voci"), 0.0, 0.05, "le voci non seguono gli effetti")
	Impostazioni.scrivi("audio/generale", 0.0)
	verifica(AudioServer.is_bus_mute(0), "generale a zero: tutto muto")
	for voce: String in ["audio/generale", "audio/musica", "audio/effetti"]:
		Impostazioni.scrivi(voce, Impostazioni.PARTENZA[voce])
	verifica(not AudioServer.is_bus_mute(0), "rimesso com'era")


func prova_ogni_tipo_di_evento_ha_una_riga() -> void:
	var t: TabellaSuoni = TabellaSuoni.unica()
	uguale(t.errori, PackedStringArray(), "suoni.json senza righe rotte")
	var tipi: PackedStringArray = PackedStringArray(Evento.Tipo.keys())
	uguale(t.mancanti(tipi), PackedStringArray(), "ogni Evento.Tipo ha un suono o il motivo per non averlo")
	nota("%d tipi: %d con un suono, %d muti apposta" % [tipi.size(), t.eventi.size(), t.muti.size()])
	uguale(t.eventi.size() + t.muti.size(), tipi.size(), "nessuna riga per tipi che non esistono")
	# guasti voluti: un tipo nuovo senza riga, una riga tolta, un suono che non c'è
	var nuovi: PackedStringArray = tipi.duplicate()
	nuovi.append("TIPO_NUOVO")
	uguale(t.mancanti(nuovi), PackedStringArray(["TIPO_NUOVO"]), "un tipo nuovo senza riga si vede")
	var d: Dictionary = t.grezza.duplicate(true)
	(d["eventi"] as Dictionary).erase("SPARO")
	(d["eventi"] as Dictionary)["COLPO_MARE"] = {"suoni": ["non_esiste"]}
	var rotta: TabellaSuoni = TabellaSuoni.da_dizionario(d)
	uguale(rotta.mancanti(tipi), PackedStringArray(["SPARO"]), "la riga tolta si vede")
	uguale(rotta.errori.size(), 1, "il suono inesistente si vede")


## che cosa non va in un elenco di risorse rispetto ai file veri
func _difetti(risorse: Array, file: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dichiarati: Dictionary = {}
	for r: Dictionary in risorse:
		dichiarati[r["file"]] = true
		if not ["CC0", "CC-BY-4.0", "propria"].has(r["licenza"]):
			out.append(r["file"] + ": licenza " + r["licenza"])
		if "pixabay" in JSON.stringify(r).to_lower():
			out.append(r["file"] + ": pixabay")
		if r["licenza"] == "CC-BY-4.0" and str(r.get("autore", "")) == "":
			out.append(r["file"] + ": manca l'autore")
		if not file.has(r["file"]):
			out.append(r["file"] + ": dichiarato ma non c'è")
	for f: String in file:
		if not dichiarati.has(f):
			out.append(f + ": non dichiarato")
	return out


## 22/12: unendo due rami le famiglie dei motori erano rimaste scritte due volte. In un JSON vince l'ultima, e B-26, PBY, B6N, D4Y e A5M
## suonavano come un caccia americano. Ogni famiglia si scrive una volta sola, e ogni aereo del gioco sta in una
func prova_ogni_aereo_ha_il_suo_motore() -> void:
	var testo: String = FileAccess.get_file_as_string("res://audio/suoni.json")
	var famiglie: Dictionary = ((JSON.parse_string(testo) as Dictionary)["motori"] as Dictionary)["famiglie"]
	var quante: Dictionary[String, int] = {}
	for nome: String in famiglie:
		uguale(testo.count("\"%s\": { \"file\"" % nome), 1, "la famiglia «%s» è scritta una volta sola" % nome)
		for id: String in famiglie[nome]["aerei"]:
			quante[id] = quante.get(id, 0) + 1
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		if FileAccess.file_exists("res://mezzi/aerei/%s/scheda.json" % id):
			uguale(quante.get(id, 0), 1, "%s: sta in una famiglia di motori" % id)


func prova_solo_suoni_ripubblicabili() -> void:
	var file: PackedStringArray = PackedStringArray()
	for f: String in DirAccess.get_files_at("res://audio/suoni"):
		if f.get_extension() in ["ogg", "wav", "mp3"]:
			file.append(f)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/suoni/RISORSE.json"))
	uguale(_difetti(d["risorse"], file), PackedStringArray(), "ogni file è dichiarato e ripubblicabile")
	# guasti voluti
	var finti: Array = (d["risorse"] as Array).duplicate(true)
	finti[0]["origine"] = "https://pixabay.com/sound-effects/x/"
	uguale(_difetti(finti, file).size(), 1, "un suono Pixabay si vede")
	var piu: PackedStringArray = file.duplicate()
	piu.append("intruso.ogg")
	uguale(_difetti(d["risorse"], piu), PackedStringArray(["intruso.ogg: non dichiarato"]), "un file non dichiarato si vede")


func prova_clic_dei_menu_fuori_dal_volo() -> void:
	verifica(DirettoreAudio.attivo == null, "nessun direttore: siamo fuori dal volo")
	var albero: SceneTree = radice.get_tree()
	albero.paused = true
	var l: AudioStreamPlayer = SuoniUI.suona(&"conferma")
	await fotogrammi(2)
	verifica(l.is_inside_tree() and l.playing and l.can_process(), "suona, anche in pausa")
	uguale(l.bus, &"Interfaccia", "sul bus Interfaccia")
	uguale(l.playback_type, AudioServer.PLAYBACK_TYPE_DEFAULT, "fuori dal web la riproduzione resta quella di sempre")
	albero.paused = false
	for i: int in 10:
		SuoniUI.suona(&"clic")
	await fotogrammi(2)
	verifica(SuoniUI.vivi.size() <= SuoniUI.INSIEME, "mai più di due clic insieme")
	await albero.create_timer(0.6).timeout
	await fotogrammi(2)
	uguale(albero.root.find_children("*", "AudioStreamPlayer", false, false).size(), 0, "finiti, se ne vanno")
	BusAudio.web = true
	var w: AudioStreamPlayer = SuoniUI.suona(&"clic")
	uguale(w.playback_type, AudioServer.PLAYBACK_TYPE_STREAM, "sul web: riproduzione «Stream»")
	BusAudio.web = false
	await albero.create_timer(0.3).timeout


## nel browser il suono si prepara fra un fotogramma e l'altro. Misurato in Chromium: con la scorta di serie (50 ms) un gioco che lavora
## 33 ms a fotogramma tace per il 36% del tempo, con 100 ms mai
func prova_nel_browser_il_suono_ha_una_scorta() -> void:
	verifica(int(ProjectSettings.get_setting("audio/driver/output_latency.web", 50)) >= 100, "almeno 100 ms, o a 30 fotogrammi il suono si spezza")


func prova_cambiare_un_suono_e_una_riga() -> void:
	var t: TabellaSuoni = TabellaSuoni.unica()
	var d: Dictionary = t.grezza.duplicate(true)
	(d["suoni"]["flak"] as Dictionary)["file"] = ["sirena.ogg"]
	var nuova: TabellaSuoni = TabellaSuoni.da_dizionario(d)
	uguale(nuova.errori, PackedStringArray(), "la riga nuova si legge")
	uguale(nuova.scheda(&"flak").flussi[0].resource_path, "res://audio/suoni/sirena.ogg", "e suona il file nuovo")
	(d["suoni"]["flak"] as Dictionary)["file"] = ["che_non_ce"]
	verifica(not TabellaSuoni.da_dizionario(d).errori.is_empty(), "un file che manca si vede")


## 22/12: le voci alla radio uscivano distorte. La saturazione non si accende e la banda resta larga abbastanza da capire le parole
func prova_radio_senza_distorsione() -> void:
	BusAudio.prepara()
	BusAudio.radio(true)
	verifica(BusAudio.acceso(&"Voci", "radio_alti") and BusAudio.acceso(&"Voci", "radio_bassi"), "la banda della radio si sente")
	verifica(not BusAudio.acceso(&"Voci", "radio_sporco"), "niente OVERDRIVE sulle voci")
	BusAudio.radio(false)
	var timbri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/suoni.json"))["radio"]["timbri"]
	for chi: String in timbri:
		if timbri[chi]["radio"]:
			verifica(float(timbri[chi]["alti_hz"]) <= 250.0 and float(timbri[chi]["bassi_hz"]) >= 3600.0, "%s: banda %s-%s Hz" % [chi, timbri[chi]["alti_hz"], timbri[chi]["bassi_hz"]])


## 23/12 «nessun suono ripetuto a raffica»: con più mitragliere uguali del posto che hanno si rubavano l'anello a ogni
## fotogramma (ripartiva da capo di continuo), e i colpi a segno suonavano più di dieci volte al secondo
func prova_niente_suoni_ripetuti_a_raffica() -> void:
	var t: TabellaSuoni = TabellaSuoni.unica()
	var pool: PoolVoci = PoolVoci.new()
	radice.add_child(pool)
	for nome: StringName in [&"mg77", &"mg50", &"cannone20", &"fuoco"]:
		var strati: Array[StratoAudio] = []
		for i: int in 10:
			strati.append(StratoAudio.new(t.scheda(nome), true))
		var viste: Dictionary = {}
		for passo: int in 120:
			for i: int in 10:
				# dieci sorgenti quasi alla stessa distanza, che si scambiano di posto a ogni passo
				strati[i].regola(pool, 1.0, 1.0, Vector3(300.0 + i * 3.0 + (20.0 if (i + passo) % 2 == 0 else 0.0), 0.0, 0.0))
				if strati[i].suona():
					viste[strati[i].voce.get_instance_id()] = true
			pool.aggiorna(DT)
		uguale(viste.size(), t.scheda(nome).insieme, "%s: ogni anello parte una volta sola, non riparte" % nome)
		# una molto più vicina passa avanti; chi ha perso la voce non la riprende al fotogramma dopo
		var nuovo: StratoAudio = StratoAudio.new(t.scheda(nome), true)
		nuovo.regola(pool, 1.0, 1.0, Vector3(20.0, 0.0, 0.0))
		verifica(nuovo.suona(), "%s: la sorgente vicina si sente" % nome)
		var persa: StratoAudio = null
		for st: StratoAudio in strati:
			if st.voce != null and not st.voce.viva:
				persa = st
		verifica(persa != null, "%s: una delle altre ha perso la voce" % nome)
		nuovo.ferma(pool)
		var ripartiti: int = 0
		for passo: int in 30:
			persa.regola(pool, 1.0, 1.0, Vector3(300.0, 0.0, 0.0))
			ripartiti += 1 if persa.suona() else 0
			pool.aggiorna(DT)
		uguale(ripartiti, 0, "%s: chi ha perso la voce aspetta" % nome)
		pool.ferma_tutto()
	for nome: StringName in [&"lamiera", &"lamiera_mia", &"terra"]:
		var partiti: int = 0
		for passo: int in 120:
			var v: VoceAudio = pool.avvia(t.scheda(nome), 0.0, 1.0, false)
			if v != null:
				partiti += 1
				pool.ferma(v)     # come se fosse cortissimo: a frenare resta solo la pausa
			pool.aggiorna(DT)
		verifica(partiti <= 14, "%s: in due secondi parte %d volte" % [nome, partiti])
	pool.queue_free()


## i suoni delle raffiche e degli incendi cercano i mezzi in un indice fatto una volta a fotogramma: deve dare gli stessi di `mezzo`
func prova_tutti_i_mezzi_per_id_come_uno_per_uno() -> void:
	var p: Partita = Preparazione.partita_di(Campagna.missione(&"op3-m1"))
	var t: Dictionary[int, Mezzo] = p.per_id()
	uguale(t.size(), p.aerei.size() + p.navi.size() + p.altri.size(), "ognuno ha il suo id")
	verifica(not t.is_empty() and t.keys().all(func(id: int) -> bool: return t[id] == p.mezzo(id)), "l'indice dà lo stesso mezzo")
