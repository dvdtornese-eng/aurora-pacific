class_name Pacchetti
extends RefCounted
## Nel browser il gioco arriva a pezzi: il pacchetto di partenza (menu, hangar, dati e schede di tutto) e, prima di ogni missione, solo
## ciò che le serve: il volo (mare, cielo, scoppi, suoni), il volto di chi parla, la mappa, i suoi aerei con le loro livree, navi, edifici e voci. Mentre si
## guarda il menu ciò che servirà alla prossima scende già sul dispositivo (`anticipa`). Dove il gioco è intero (app, editor, prove)
## qui non succede niente.
##
## In quale pacchetto sta un file lo dice Taglio.di: la stessa regola con cui strumenti/pacchetti/dividi.gd taglia l'esportazione.
## La prova prova_pacchetti controlla che a nessuna missione manchi un file.
##
## Chi li porta è `fonte`: nel browser la pagina (window.auroraPagina, strumenti/web/), fuori dal browser una cartella, per provare
## (--pacchetti=CARTELLA). Un pacchetto arrivato occupa memoria: scelta una missione si lasciano quelli che non le servono (`lascia`).

const RESPIRO: float = 0.1                 ## secondi fra una domanda e l'altra alla fonte

static var fonte: Object = null
static var elenco: Dictionary = {}         ## nome → {scaricare, disco}, in byte
static var montati: Dictionary[StringName, bool] = {}
## lo dice la fonte: sul telefono dei mezzi degli altri arrivano le immagini ridotte (Taglio.RIDOTTE) e il modello intero può arrivare
## a volo cominciato. Computer e tablet hanno tutto pieno, prima del decollo
static var sul_telefono: bool = false
## ciò che la missione scelta può aspettare: arriva a volo cominciato (avvio/rifornimento.gd), e intanto quei mezzi hanno la sagoma
static var dopo: Array[StringName] = []
static var _cercata: bool = false


## fuori dal browser: una cartella con i pacchetti tagliati da dividi.gd. Stesse domande che si fanno alla pagina
class Cartella:
	extends RefCounted
	var dove: String = ""

	func _init(cartella: String) -> void:
		dove = cartella

	func telefono() -> bool:
		return "--telefono" in OS.get_cmdline_user_args()

	func pacchetti() -> String:
		var t: Dictionary = {}
		for f: String in DirAccess.get_files_at(dove):
			if f.ends_with(".pck"):
				var peso: int = FileAccess.open(dove.path_join(f), FileAccess.READ).get_length()
				t[f.trim_suffix(".pck")] = {"scaricare": peso, "disco": peso}
		return JSON.stringify(t)

	func chiediPacchetto(_nome: String) -> void:
		pass

	func anticipaPacchetti(_nomi: String) -> void:
		pass

	func daScaricare(nome: String) -> int:
		return FileAccess.open(viaPacchetto(nome), FileAccess.READ).get_length() if FileAccess.file_exists(viaPacchetto(nome)) else 0

	func statoPacchetto(nome: String) -> float:
		return 2.0 if FileAccess.file_exists(viaPacchetto(nome)) else -1.0

	func lasciaPacchetto(_nome: String) -> void:
		pass

	func viaPacchetto(nome: String) -> String:
		return dove.path_join(nome + ".pck")


## tutti i pacchetti che una missione usa, montati o no
static func della_missione(missione: Dictionary) -> Array[StringName]:
	_cerca()                              # prima di tutto: se si è su un telefono lo dice la fonte
	var vie: PackedStringArray = Scorta.modelli(missione) + Scorta.livree(missione)
	var mappa: String = AmbienteMissione.mappa(missione)
	if mappa != "":
		vie.append(MondoSim.MAPPE % [mappa, "bin"])
		# le città del Giappone sono fatte di case vere, che stanno in un pacchetto loro (lo usano più mappe)
		var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MondoSim.MAPPE % [mappa, "json"]))
		vie.append_array(PackedStringArray(dati.get("case", [])))
	var attorno: String = AmbienteMissione.contorno(missione)
	if attorno != "":
		vie.append(MondoSim.MAPPE % [attorno, "bin"])
	vie.append(Scorta.VOLTO % [Scorta.volto(missione), Scorta.volto(missione)])
	var nomi: Array[StringName] = Taglio.PARTI_DEL_VOLO.duplicate()
	nomi.append_array([StringName("voci-%s" % missione.get("id", "")), _sottotitoli()])
	# in battaglia libera si sente solo chi sta dalla propria parte; in campagna si prendono tutte e due, per sicurezza
	var parte: String = "ja" if str((missione.get("giocatore", {}) as Dictionary).get("parte", "usa")) == "giappone" else "en"
	nomi.append(StringName("comuni-" + parte))
	if not Modi.ha(StringName(missione.get("id", ""))):
		nomi.append(StringName("comuni-" + ("en" if parte == "ja" else "ja")))
		nomi.append(Taglio.CAMPAGNA)
	for v: String in vie:
		var n: StringName = Taglio.di(v)
		if n != Taglio.PARTENZA and not n in nomi:
			nomi.append(n)
	# le immagini di ogni mezzo: ridotte sul telefono, tranne quelle dell'aereo di chi gioca e delle sue livree
	var mio: StringName = Scorta.aereo_di_chi_gioca(missione)
	var tutti: Array[StringName] = []
	for n: StringName in nomi:
		var suo: bool = n == &"aerei-%s" % mio or String(n).begins_with("livrea-%s_" % mio)
		for x: StringName in Taglio.con_immagini(n, sul_telefono and not suo):
			if not x in tutti:
				tutti.append(x)
	return tutti


## la missione in due tempi: prima del decollo il minimo per volare e per vedere e colpire tutto (il proprio aereo intero, degli altri
## la sagoma), il resto intanto che si vola. Ciò che è già sul dispositivo si monta subito: non costa niente. Restituisce [subito, dopo]
static func in_due_tempi(missione: Dictionary) -> Array[Array]:
	var tutti: Array[StringName] = della_missione(missione)
	# ciò che serve intero per forza: l'aereo di chi gioca e, se si parte dal ponte, quella portaerei
	var interi: Array[StringName] = [StringName("aerei-%s" % Scorta.aereo_di_chi_gioca(missione))]
	var ponte: String = str((missione.get("giocatore", {}) as Dictionary).get("sul_ponte", {}).get("nave", ""))
	for n: Dictionary in missione.get("navi", []):
		if ponte != "" and (str(n.get("id", "")) == ponte or str(n["tipo"]) == ponte):
			for v: String in Scorta.vie_di(SchedaMezzo.di(StringName(n["tipo"]), &"nave")):
				interi.append(Taglio.di(v))
	var subito: Array[StringName] = []
	var poi: Array[StringName] = []
	if not sul_telefono:
		return [tutti, poi]
	# nelle battaglie libere ciò che al via è lontano o non è ancora in volo non ha fretta nemmeno per la sagoma
	var libera_dopo: Array[StringName] = _sagome_che_possono_aspettare(missione)
	# nelle battaglie libere non c'è il briefing: il volto del pilota serve solo al rapporto finale
	var libera: bool = Modi.ha(StringName(missione.get("id", "")))
	for n: StringName in tutti:
		if (_puo_aspettare(n, interi) or n in libera_dopo or libera and String(n).begins_with("volti-")) and not mancano([n]).is_empty() and int(fonte.call(&"daScaricare", String(n))) > 0:
			poi.append(n)
		else:
			subito.append(n)
	return [subito, poi]


## tutto ciò che serve alla missione, prima ciò che serve al decollo: l'ordine in cui farlo scendere in anticipo
static func in_ordine(missione: Dictionary) -> Array[StringName]:
	var t: Array[Array] = in_due_tempi(missione)
	var nomi: Array[StringName] = []
	nomi.assign(t[0] + t[1])
	return nomi


## oltre questa distanza dal via, in metri, navi edifici e cannoni sono pochi punti sullo schermo: la sagoma può arrivare in volo
const LONTANI: float = 3800.0


## le sagome che in una battaglia libera al via non servono: gli aerei di cui nessuno è in volo, e navi, edifici e cannoni che stanno
## tutti oltre LONTANI. Si chiedono per prime appena si vola: chi ha poca rete decolla prima e le vede comparire da lontano
static func _sagome_che_possono_aspettare(missione: Dictionary) -> Array[StringName]:
	var t: Array[StringName] = []
	if not Modi.ha(StringName(missione.get("id", ""))):
		return t
	var giocatore: Dictionary = missione.get("giocatore", {})
	var subito: Array[String] = [String(Scorta.aereo_di_chi_gioca(missione))]
	for g: Dictionary in missione.get("gruppi", []):
		if not g.get("in_attesa", false):
			subito.append(str(g.get("tipo", "")))
	for g: Dictionary in missione.get("gruppi", []):
		var s: SchedaMezzo = SchedaMezzo.di(StringName(g.get("tipo", "")))
		if s != null and g.get("in_attesa", false) and not String(s.id) in subito:
			t.append(StringName("aerei-%s%s" % [s.id, Taglio.LONTANO]))
	var via: Array = giocatore.get("pos", [])
	if via.size() != 3:
		return t
	var vicini: Dictionary[String, bool] = {}
	var lontani: Dictionary[String, bool] = {}
	for elenco: String in ["navi", "bersagli", "contraerea"]:
		for x: Dictionary in missione.get(elenco, []):
			var q: Array = x.get("pos", [])
			var lontano: bool = q.size() >= 2 and Vector2(float(q[0]) - float(via[0]), float(q[-1]) - float(via[2])).length() > LONTANI
			(lontani if lontano else vicini)[str(x.get("tipo", ""))] = true
	for id: String in lontani:
		if not vicini.has(id):
			for famiglia: String in ["navi", "edifici", "terra"]:
				t.append(StringName("%s-%s%s" % [famiglia, id, Taglio.LONTANO]))
	return t


## il modello intero e le immagini di un mezzo degli altri: la sagoma, le livree e tutto il resto servono prima
static func _puo_aspettare(n: StringName, interi: Array[StringName]) -> bool:
	var s: String = n
	if s.ends_with(Taglio.LONTANO) or not Taglio.CON_IMMAGINI.any(func(c: String) -> bool: return s.begins_with(c + "-")):
		return false
	return not StringName(s.trim_suffix(Taglio.PIENE).trim_suffix(Taglio.RIDOTTE)) in interi


## uno di questi sta fra quelli che arrivano a volo cominciato e non è ancora montato
static func in_attesa(nomi: Array[StringName]) -> bool:
	if dopo.is_empty():
		return false
	var attesa: Array[StringName] = mancano(dopo)
	return nomi.any(func(n: StringName) -> bool: return n in attesa)


## chiede alla fonte un pacchetto senza aspettarlo
static func chiedi(n: StringName) -> void:
	if not mancano([n]).is_empty():
		fonte.call(&"chiediPacchetto", String(n))


## monta un pacchetto chiesto con `chiedi`, se è arrivato: 1 montato, 0 ancora in viaggio, -1 non riuscito
static func monta(n: StringName) -> int:
	if mancano([n]).is_empty():
		return 1
	var s: float = float(fonte.call(&"statoPacchetto", String(n)))
	if s < 0.0:
		return -1
	if s < 2.0:
		return 0
	if not ProjectSettings.load_resource_pack(String(fonte.call(&"viaPacchetto", String(n)))):
		push_error("pacchetto illeggibile: " + n)
		return -1
	montati[n] = true
	if String(n).begins_with("lingua-"):
		Traduzioni.voci()
	return 1


## fra questi, quelli da far arrivare. Vuoto dove il gioco è intero
static func mancano(nomi: Array[StringName]) -> Array[StringName]:
	_cerca()
	return nomi.filter(func(n: StringName) -> bool: return elenco.has(String(n)) and not montati.has(n))


## questo file sta in un pacchetto che non è ancora montato: non c'è, ma non è un difetto
static func deve_arrivare(via: String) -> bool:
	return not mancano([Taglio.di(via)]).is_empty()


## byte che devono ancora passare dalla rete, per dirlo prima: ciò che è sceso in anticipo non conta
static func da_scaricare(nomi: Array[StringName]) -> int:
	var t: int = 0
	for n: StringName in mancano(nomi):
		t += int(fonte.call(&"daScaricare", String(n)))
	return t


## quanto pesano, già scesi o no
static func peso(nomi: Array[StringName]) -> int:
	var t: int = 0
	for n: StringName in nomi:
		t += int((elenco.get(String(n), {}) as Dictionary).get("scaricare", 0))
	return t


## fa arrivare e monta i pacchetti che mancano. `avanza` riceve la parte fatta, da 0 a 1. Falso se uno non è arrivato: richiamarla
## riprova solo quelli
static func prendi(nomi: Array[StringName], avanza: Callable = Callable()) -> bool:
	var da_fare: Array[StringName] = mancano(nomi)
	var pesi: Dictionary[StringName, float] = {}
	var totale: float = 0.0
	for n: StringName in da_fare:
		pesi[n] = maxf(1.0, peso([n]))
		totale += pesi[n]
		fonte.call(&"chiediPacchetto", String(n))
	var fatto: float = 0.0
	while not da_fare.is_empty():
		var in_arrivo: float = 0.0
		for n: StringName in da_fare.duplicate() as Array[StringName]:
			var s: float = float(fonte.call(&"statoPacchetto", String(n)))
			if s < 0.0:
				return false
			if s < 2.0:
				in_arrivo += pesi[n] * minf(s, 1.0)
				continue
			if not ProjectSettings.load_resource_pack(String(fonte.call(&"viaPacchetto", String(n)))):
				push_error("pacchetto illeggibile: " + n)
				return false
			montati[n] = true
			if String(n).begins_with("lingua-"):
				Traduzioni.voci()
			fatto += pesi[n]
			da_fare.erase(n)
		if avanza.is_valid():
			avanza.call((fatto + in_arrivo) / totale)
		if not da_fare.is_empty():
			await (Engine.get_main_loop() as SceneTree).create_timer(RESPIRO, true, false, true).timeout
	return true


## li fa scendere sul dispositivo senza montarli e senza fretta: quando si chiederanno saranno già lì. In memoria non resta niente
static func anticipa(nomi: Array[StringName]) -> void:
	var da_fare: Array[StringName] = mancano(nomi)
	if not da_fare.is_empty():
		fonte.call(&"anticipaPacchetti", ",".join(da_fare))


## ciò che scende mentre si guarda il menu: solo quello che serve a qualunque volo. Quale battaglia si giocherà non si sa ancora, e con
## poca rete i file di una missione non scelta rubavano banda a quella scelta dopo (Davide, 25/12)
static func anticipa_dal_menu() -> void:
	var nomi: Array[StringName] = Taglio.PARTI_DEL_VOLO.duplicate()
	nomi.append(_sottotitoli())
	anticipa(nomi)


static func _sottotitoli() -> StringName:
	Traduzioni.prepara()
	return StringName("lingua-" + Traduzioni.lingua)


## toglie dalla memoria tutto ciò che non sta in `tranne`: sull'iPhone è lei che finisce per prima. Un pacchetto lasciato torna fra
## quelli che mancano; Godot ne ricorda ancora i file ma non li può più leggere, quindi prima di usarli si chiede `mancano`
static func lascia(tranne: Array[StringName]) -> void:
	for n: StringName in montati.keys():
		if not n in tranne:
			fonte.call(&"lasciaPacchetto", String(n))
			montati.erase(n)


## vero dove il gioco non è intero: una parte arriva mentre si gioca
static func a_pezzi() -> bool:
	_cerca()
	return not elenco.is_empty()


static func _cerca() -> void:
	if _cercata:
		return
	_cercata = true
	if fonte == null and OS.has_feature("web"):
		fonte = JavaScriptBridge.get_interface("auroraPagina")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--pacchetti="):
			fonte = Cartella.new(a.get_slice("=", 1))
	if fonte != null:
		usa(fonte)


## da qui in poi i pacchetti li porta `f` (null: il gioco è intero)
static func usa(f: Object) -> void:
	_cercata = true
	fonte = f
	elenco = {}
	montati.clear()
	dopo.clear()
	sul_telefono = f != null and (f is JavaScriptObject or f.has_method(&"telefono")) and bool(f.call(&"telefono"))
	if f != null:
		var d: Variant = JSON.parse_string(String(f.call(&"pacchetti")))
		if d is Dictionary:
			elenco = d
		else:
			push_error("la pagina non dice quali pacchetti ci sono")
