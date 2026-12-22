extends Prova
## I voli liberi: si scrivono da soli, quindi qui si controlla che siano sempre giocabili, con qualunque seme e qualunque aereo.

const PAGINA: GDScript = preload("res://prove/base/prova_pacchetti.gd")

const AEREI: Array[String] = ["f6f", "f4u", "p38", "p40", "sbd", "tbf", "b25", "a6m", "b5n", "g4m", "p47", "b26", "ki43", "b6n", "d4y", "a5m", "pby"]


## ogni nome di gruppo, innesco e testo citato da qualche parte esiste, e ogni testo c'è nelle sette lingue
func prova_ogni_volo_sta_in_piedi() -> void:
	for id: StringName in Modi.TUTTI:
		for seme: int in range(1, 18):
			var s: Dictionary = {"aereo": AEREI[seme % AEREI.size()], "seme": seme, "carico": "bombe", "difficolta": ["facile", "medio", "difficile"][seme % 3]}
			var m: Dictionary = Modi.missione(id, s)
			var chi: String = "%s con seme %d (%s)" % [id, seme, s["aereo"]]
			uguale(AmbienteMissione.manca(m), PackedStringArray(), chi + ": ogni mezzo e ogni mappa ci sono")
			_testi(m, chi)
			var g: Dictionary = m["giocatore"]
			var centro: Array = m["area"]["centro"]
			verifica(Vector2(g["pos"][0] - centro[0], g["pos"][2] - centro[1]).length() < float(m["area"]["raggio_m"]) - 2500.0, chi + ": si comincia dentro l'area")
			for x: Dictionary in m["gruppi"]:
				verifica(x["parte"] == g["parte"] or not x["tipo"] == g["tipo"], chi + ": nessuno combatte contro il proprio aereo")
				if x.get("carico", "") != "":
					verifica(Ordigno.CARICHI.has(StringName(x["carico"])), chi + ": il carico %s esiste" % x["carico"])


func _testi(m: Dictionary, chi: String) -> void:
	var chiavi: Array[String] = ["%s.titolo" % m["id"], "%s.luogo" % m["id"]]
	_raccogli(m, chiavi)
	for k: String in chiavi:
		if not Campagna.ha_testo(StringName(k)):
			verifica(false, "%s: manca il testo %s" % [chi, k])
			continue
		for l: String in Traduzioni.LINGUE:
			if l != "en":
				verifica(Campagna.testo(StringName(k), StringName(l)) != "", "%s: %s in %s" % [chi, k, l])


func _raccogli(x: Variant, chiavi: Array[String]) -> void:
	if x is Array:
		for y: Variant in x as Array:
			_raccogli(y, chiavi)
	elif x is Dictionary:
		for k: Variant in x as Dictionary:
			if k in ["testo", "battuta", "richiamo"]:
				chiavi.append(x[k])
			else:
				_raccogli(x[k], chiavi)


## visto in foto il 22/12: un dogfight cominciava dentro una nuvola, a schermo solo bianco. Nei primi secondi davanti al muso si vede
func prova_non_si_comincia_in_una_nuvola() -> void:
	var tempo: int = 0
	for id: StringName in Modi.TUTTI:
		var chiusi: PackedInt32Array = []
		for seme: int in range(1, 25):
			var prima: int = Time.get_ticks_msec()
			var m: Dictionary = Modi.missione(id, {"aereo": "f4u", "seme": seme})
			tempo = maxi(tempo, Time.get_ticks_msec() - prima)
			var b: Battaglia = Battaglia.new()
			b.prepara(m, seme)
			var p: Array = m["giocatore"]["pos"]
			if ScritturaModi.nubi_davanti(b.mondo, Vector3(p[0], p[1], p[2]), Campagna.verso(m["giocatore"]["rotta"])) > 0.0:
				chiusi.append(seme)
		verifica(chiusi.size() == 0, "%s: si comincia nel cielo aperto (semi nelle nuvole: %s)" % [id, chiusi])
	print("  il volo più lento da scrivere: %d ms" % tempo)
	verifica(tempo < 1500, "scrivere un volo non fa aspettare (%d ms)" % tempo)


func prova_stesso_seme_stesso_volo() -> void:
	for id: StringName in Modi.TUTTI:
		var s: Dictionary = {"aereo": "f4u", "seme": 9}
		uguale(JSON.stringify(Modi.missione(id, s)), JSON.stringify(Modi.missione(id, s)), "%s: stesso seme, stesso volo" % id)
		var diversi: Dictionary = {}
		for seme: int in range(1, 9):
			diversi[JSON.stringify(Modi.missione(id, {"aereo": "f4u", "seme": seme}))] = true
		uguale(diversi.size(), 8, "%s: con un altro seme è un altro volo" % id)
	verifica(int(Modi.missione(&"dogfight")["scelte"]["seme"]) > 0, "senza seme ne prende uno a caso, e lo ricorda")
	uguale(Modi.missione(&"dogfight", {"aereo": "aereo_inventato"})["giocatore"]["tipo"], Modi.RISERVA, "un aereo senza dati di volo non parte: al suo posto quello di riserva")


## Prima del 22/12 chi non era nell'elenco prendeva le bombe americane da 500 libbre, anche con l'Oscar
func prova_ogni_aereo_porta_le_bombe_di_casa_sua() -> void:
	var nostre: Array[StringName] = [&"bomba_100", &"bomba_500", &"bomba_1000", &"siluro_mk13", &"razzo_127"]
	for f: String in DirAccess.get_files_at("res://dati/aerei"):
		var id: String = f.get_basename()
		var usa: bool = ScritturaModi.parte_di(id) == "usa"
		for t: StringName in Ordigno.CARICHI[StringName(ModoLibera.CARICHI.get(id, ModoLibera.CARICHI[""]))]:
			verifica(nostre.has(t) == usa, "%s porta %s" % [id, t])


## regola di Davide: nel duello niente carichi e niente terra; i carichi solo in battaglia libera e solo se chiesti
func prova_carichi() -> void:
	for id: StringName in Modi.TUTTI:
		var m: Dictionary = Modi.missione(id, {"aereo": "f6f", "carico": "bombe", "seme": 3})
		uguale((m["giocatore"] as Dictionary).has("carico"), id == &"libera", "%s: carico di chi gioca" % id)
	verifica(not (Modi.missione(&"libera", {"aereo": "f6f", "carico": "pulito", "seme": 3})["giocatore"] as Dictionary).has("carico"), "libera: pulito vuol dire pulito")
	verifica((Modi.missione(&"dogfight", {"seme": 3})["bersagli"] as Array).is_empty(), "dogfight: niente bersagli a terra")


## chi arriva compare alla distanza chiesta, dentro l'area, sopra il terreno e rivolto verso chi gioca
func prova_arrivano_dove_serve() -> void:
	for seme: int in range(1, 9):
		var b: Battaglia = _apri(&"dogfight", seme)
		b.abbatti(&"ondata1", 99, false)
		var visti: Array[StringName] = []
		while b.secondi() < 40.0 and visti.size() < 1:
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
			if b.gruppi[&"ondata2"].in_volo:
				visti.append(&"ondata2")
				var a: Aereo = b.gruppi[&"ondata2"].membri[0]
				var d: Vector3 = b.giocatore.pos - a.pos
				vicino(Vector2(d.x, d.z).length(), 3300.0, 60.0, "seme %d: la seconda ondata è alla distanza giusta" % seme)
				verifica(a.avanti().dot(d.normalized()) > 0.9, "seme %d: e viene verso di noi" % seme)
				verifica(a.pos.y > b.mondo.quota_suolo(a.pos.x, a.pos.z) + 300.0, "seme %d: sopra il terreno" % seme)
		uguale(visti.size(), 1, "seme %d: finita la prima, arriva la seconda" % seme)


## 22/12: l'hangar offre ogni aereo che ha il modello e i dati di volo, e un volo libero comincia per tutti a 88 m/s. Quindici secondi
## a mani ferme e manetta avanti: anche un idrovolante grosso come il PBY deve restare su, sopra il suo stallo
func prova_ogni_aereo_dell_hangar_sa_partire() -> void:
	for tipo: StringName in DatiAerei.tipi():
		if not DirAccess.dir_exists_absolute("res://mezzi/aerei/%s" % tipo):
			continue
		var b: Battaglia = _apri(&"dogfight", 5, String(tipo))
		uguale(b.giocatore.tipo, tipo, "%s: si vola con l'aereo scelto" % tipo)
		var da: float = b.giocatore.pos.y
		var c: ComandiVolo = ComandiVolo.new()
		c.manetta = 1.0
		while b.secondi() < 15.0:
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
		var v: float = b.giocatore.vel.length()
		nota("%s: dopo 15 s a %.0f m/s, quota %+.0f m" % [tipo, v, b.giocatore.pos.y - da])
		verifica(v > 1.15 * SchedeVolo.scheda(tipo).stallo_v, "%s: dopo 15 s è a %.0f m/s, quasi in stallo" % [tipo, v])
		verifica(b.giocatore.pos.y > da - 250.0, "%s: a mani ferme cade di %.0f m" % [tipo, da - b.giocatore.pos.y])


## fra un'ondata e l'altra l'aereo torna nuovo e la nave perde i segni; chi è già caduto no
func prova_ripara() -> void:
	var b: Battaglia = _apri(&"sopravvivenza", 2)
	var d: Danni = b.giocatore.danni as Danni
	d.integ[0] = d.pieni[0] * 0.2
	d.fuoco = 0.6
	b.giocatore.menomazioni.spinta = 0.4
	var sconto: float = d.sconto
	for i: int in 4:
		b.colpisci(&"portaerei", -1)
	verifica(b.salute(&"portaerei") < 0.7, "la nave è ferita")
	b.ripara(&"giocatore")
	b.ripara(&"portaerei")
	var n: Danni = b.giocatore.danni as Danni
	vicino(n.integ[0], n.pieni[0], 0.001, "la parte colpita è nuova")
	uguale(n.fuoco, 0.0, "l'incendio è spento")
	uguale(n.sconto, sconto, "le regole della difficoltà restano")
	verifica(n.pilota_tenace, "il pilota di chi gioca resta tenace")
	uguale(b.giocatore.menomazioni.spinta, 1.0, "il motore spinge di nuovo")
	uguale(b.salute(&"portaerei"), 1.0, "la nave è come nuova")
	for i: int in ModoSopravvivenza.REGGE:
		b.colpisci(&"portaerei", -1)
	b.ripara(&"portaerei")
	uguale(b.vivi(&"portaerei"), 0, "guasto voluto: una nave che affonda non si ripara")


func prova_ondate() -> void:
	uguale([1, 2, 3, 4, 5, 6, 10].map(ModoSopravvivenza.tema), ["caccia", "siluranti", "bombardieri", "assi", "capo", "caccia", "capo"], "i temi girano e ogni quinta è un capo")
	for n: int in range(1, ModoSopravvivenza.ONDATE):
		verifica(ModoSopravvivenza.quanti("caccia", n + 1, "medio") >= ModoSopravvivenza.quanti("caccia", n, "medio"), "l'ondata %d non è più piccola della precedente" % (n + 1))
	uguale(ModoSopravvivenza.vinte({"fine1": 10.0, "fine2": 50.0, "onda3": 60.0}), 2, "ondate vinte")
	uguale(ModoSopravvivenza.vinte({}), 0, "nessuna ondata vinta")


## la sfida del giorno è la stessa battaglia per tutti, qualunque difficoltà abbiano scelto, e cambia ogni giorno
func prova_la_sfida_del_giorno() -> void:
	var uno: Dictionary = Modi.missione(&"sopravvivenza", {"aereo": "f4u", "giorno": "2026-12-22", "difficolta": "facile"})
	var altro: Dictionary = Modi.missione(&"sopravvivenza", {"aereo": "f4u", "giorno": "2026-12-22", "difficolta": "difficile", "seme": 99})
	uguale(JSON.stringify(uno), JSON.stringify(altro), "stesso giorno, stessa battaglia")
	uguale(String(Campagna.testo(&"sopravvivenza.titolo", &"it")), "Sfida del giorno", "e si chiama così")
	verifica(JSON.stringify(uno) != JSON.stringify(Modi.missione(&"sopravvivenza", {"aereo": "f4u", "giorno": "2026-12-23"})), "guasto voluto: domani è un'altra")
	Modi.missione(&"sopravvivenza", {"aereo": "f4u", "seme": 3})
	uguale(String(Campagna.testo(&"sopravvivenza.titolo", &"it")), "Sopravvivenza", "la sopravvivenza di sempre tiene il suo nome")
	var viste: Dictionary[String, int] = {}
	for g: int in range(1, 32):
		var data: String = "2027-01-%02d" % g
		var sfida: String = ModoSopravvivenza.sfida_di(data)
		viste[sfida] = viste.get(sfida, 0) + 1
	for sfida: String in ModoSopravvivenza.SFIDE:
		verifica(viste.get(sfida, 0) >= 4, "in un mese «%s» capita più volte (%s)" % [sfida, viste])
		verifica(SceltaVolo.SPIEGA_GIORNO.has(sfida) and Carriera.MODI_SFIDA.has(sfida), "«%s» ha la sua riga nel menu e il suo posto in classifica" % sfida)
	uguale([ModoSopravvivenza.esperienza(1), ModoSopravvivenza.esperienza(1, "assi"), ModoSopravvivenza.esperienza(7, "assi")], ["novellino", "veterano", "asso"], "con gli assi si comincia già in salita")
	uguale([ModoSopravvivenza.punti({"abbattuti": 4}, 2), ModoSopravvivenza.punti({"abbattuti": 4}, 2, "notte"), ModoSopravvivenza.punti({"abbattuti": 4}, 2, "assi")], [1000, 1250, 1500], "e vale di più")


func _apri(id: StringName, seme: int, aereo: String = "f6f", difficolta: String = "medio") -> Battaglia:
	var m: Dictionary = Modi.missione(id, {"aereo": aereo, "seme": seme, "difficolta": difficolta})
	m["difficolta"] = difficolta
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


## 22/12, nel browser: il volo si scriveva prima che le nuvole fossero scaricate. Un errore, si poteva partire nel bianco, e il cielo
## della simulazione restava vuoto per tutta la seduta
func prova_nel_browser_si_aspettano_le_nuvole() -> void:
	var via: String = "user://prova_modi_cielo.pck"
	var p: PCKPacker = PCKPacker.new()
	p.pck_start(via)
	p.add_file_from_buffer("res://prova_modi_cielo.txt", "cielo".to_utf8_buffer())
	p.flush()
	var giuste: Dictionary[StringName, String] = {}
	for id: StringName in Modi.TUTTI:
		giuste[id] = JSON.stringify(Modi.missione(id, {"aereo": "f4u", "seme": 9}))
	var cielo: RefCounted = MondoSim._nuvole
	MondoSim._nuvole = null
	Pacchetti.usa(PAGINA.PaginaFinta.new([Taglio.di(ScritturaModi.NUVOLE)] as Array[StringName], via))
	var presto: Dictionary[StringName, Dictionary] = {}
	for id: StringName in Modi.TUTTI:
		presto[id] = Modi.missione(id, {"aereo": "f4u", "seme": 9})
	verifica(MondoSim._nuvole == null, "nessuno legge le nuvole prima che arrivino")
	verifica(await Pacchetti.prendi([Taglio.di(ScritturaModi.NUVOLE)] as Array[StringName]), "arrivano")
	for id: StringName in Modi.TUTTI:
		uguale(JSON.stringify(Modi.col_cielo(presto[id])), giuste[id], "%s: e il volo è quello che sarebbe stato subito" % id)
	var campagna: Dictionary = Campagna.missione(&"op3-m1")
	uguale(Modi.col_cielo(campagna), campagna, "una missione della campagna non si tocca")
	Pacchetti.usa(null)
	MondoSim._nuvole = cielo
	DirAccess.remove_absolute(via)
