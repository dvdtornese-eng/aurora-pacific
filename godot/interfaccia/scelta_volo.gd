class_name SceltaVolo
extends RefCounted
## Il volo scelto nel menu: lo riempie il menu prima di chiedere «gioca», lo legge chi prepara la partita.
## Resta in memoria fra un menu e l'altro, così tornando dal volo si ritrova la stessa scelta.

const MODALITA: Array[StringName] = [&"campagna", &"atollo", &"scuola", &"dogfight", &"bombardieri", &"sopravvivenza", &"libera", &"giorno"]
## i razzi tornano nella lista quando il motore li saprà sparare (nucleo/missione/ordigno.gd non li ha)
const CARICHI: Array[StringName] = [&"pulito", &"bombe"]
## la frase inglese di ogni carico (è anche la chiave di traduzione)
const NOMI_CARICHI: Dictionary[StringName, String] = {&"pulito": "CLEAN", &"bombe": "BOMBS"}
const NOMI_MODALITA: Dictionary[StringName, String] = {&"campagna": "CAMPAIGN", &"atollo": "OPEN BATTLE", &"scuola": "FLIGHT SCHOOL", &"dogfight": "DOGFIGHT", &"sopravvivenza": "SURVIVAL", &"libera": "FREE BATTLE", &"giorno": "DAILY CHALLENGE", &"bombardieri": "BOMBER FORMATION"}
## che cosa si fa in un volo libero (chiavi di traduzione). Una riga sola: su un iPhone di lato i voli devono starci tutti
const SPIEGA: Dictionary[StringName, String] = {
	&"atollo": "The whole battle: go where you like.",
	&"scuola": "Nine easy steps, two minutes.",
	&"dogfight": "Three waves and an ace.",
	&"sopravvivenza": "Keep your carrier afloat.",
	&"libera": "Sink the enemy carrier.",
	&"bombardieri": "Man the guns of your bomber.",
}
## la sfida del giorno è una sopravvivenza: la stessa per tutti fino a mezzanotte (UTC), e ogni giorno con una difficoltà diversa
const SPIEGA_GIORNO: Dictionary[String, String] = {"notte": "Today: survive the night.", "tempesta": "Today: survive the storm.", "assi": "Today: survive the aces."}

static var modalita: StringName = &"atollo"   ## di partenza la battaglia aperta: è la carta in primo piano
static var missione: StringName = &"atollo"   ## chiave in dati/campagna/missioni/: opN-mN, oppure un volo libero (Modi.TUTTI). La sfida del giorno vola in «sopravvivenza»
static var aereo: StringName = &""             ## chiave in mezzi/aerei/; vuota = lo decide chi prepara la partita
static var livrea: StringName = &""            ## id di una livrea della scheda; vuota = quella di fabbrica
static var carico: StringName = &"pulito"
static var missione_campagna: StringName = &""   ## l'ultima scelta in campagna, anche mentre si fa altro; vuota = la prossima da volare
static var _pronte: Array[StringName] = []
static var _proposto: bool = false             ## l'aereo della battaglia aperta si propone una volta: poi vale quello che si è scelto
static var _aperto: bool = false               ## il menu è già stato aperto una volta


## gli aerei propri, e nella battaglia aperta anche quello della battaglia (`aereo` dello scenario): lo presta la portaerei, come in campagna
static func si_puo_volare(id: StringName) -> bool:
	return RegoleOfficina.posseduto(Archivio.officina(), String(id)) or (modalita == &"atollo" and id != &"" and id == aereo_della_battaglia())


static func aereo_della_battaglia() -> StringName:
	return StringName(ModoAtollo.scenario(ModoAtollo.di_oggi()).get("aereo", ""))


## un volo libero si vola con l'aereo dell'hangar. Quelli senza ancora i dati di volo, o non ancora propri (officina),
## lasciano il posto al caccia della loro parte
static func aereo_libero(id: StringName) -> StringName:
	if FileAccess.file_exists("res://dati/aerei/%s.json" % id) and si_puo_volare(id):
		return id
	return &"a6m" if ScritturaModi.parte_di(id) == "giappone" else StringName(Modi.RISERVA)


## i voli che si possono scegliere: la scuola di volo compare quando il gioco ce l'ha
static func voli() -> Array[StringName]:
	return MODALITA.filter(func(m: StringName) -> bool: return m != &"scuola" or Modi.ha(m))


## la riga sotto il nome di un volo libero. La battaglia aperta, quando c'è un'occasione, ha la sua, già nella lingua di chi gioca
static func spiega(m: StringName) -> String:
	var sua: String = ModoAtollo.riga_del_menu(Traduzioni.lingua) if m == &"atollo" else ""
	if sua != "":
		return sua
	return SPIEGA_GIORNO[ModoSopravvivenza.sfida_di(ModoSopravvivenza.oggi())] if m == &"giorno" else SPIEGA[m]


## che cosa si chiede a chi prepara la partita: la missione, e per un volo libero anche con che cosa si va
static func richiesta() -> Dictionary:
	var r: Dictionary = {"missione": String(missione), "difficolta": Impostazioni.leggi("gioco/difficolta")}
	if modalita != &"campagna":
		r["aereo"] = String(aereo_libero(aereo))
		r["livrea"] = String(livrea) if aereo_libero(aereo) == aereo else ""
		r["carico"] = String(carico)
	if modalita == &"giorno":
		r["giorno"] = ModoSopravvivenza.oggi()
	return r


## nel browser ciò che serve alla missione scelta comincia a scendere subito, mentre si è ancora nel menu o al rapporto: a «Vola» si
## aspetta meno. I voli liberi no: il posto si tira a sorte alla partenza
static func anticipa() -> void:
	if modalita == &"campagna" and Pacchetti.a_pezzi():
		Pacchetti.anticipa(Pacchetti.in_ordine(Campagna.missione(missione)))


## le missioni della campagna che si possono giocare davvero, in ordine. Si cercano una volta sola: leggono tutti i dati
static func campagna() -> Array[StringName]:
	if _pronte.is_empty():
		_pronte = AmbienteMissione.giocabili().filter(func(id: StringName) -> bool: return String(id).begins_with("op"))
	return _pronte


## titolo e luogo nella lingua di chi gioca (la campagna li ha in inglese e italiano)
static func missioni() -> Array[Dictionary]:
	var elenco: Array[Dictionary] = []
	for id: StringName in campagna():
		var giocatore: Dictionary = Campagna.missione(id).get("giocatore", {})
		elenco.append({"id": id, "nome": TestiMissione.testo(id + ".titolo"), "luogo": TestiMissione.testo(id + ".luogo"), "attacco": giocatore.has("carico")})
	return elenco


static func dati_missione(id: StringName) -> Dictionary:
	var tutte: Array[Dictionary] = missioni()
	for m: Dictionary in tutte:
		if m["id"] == id:
			return m
	return tutte[0] if not tutte.is_empty() else {"id": &"", "nome": "", "luogo": "", "attacco": false}


static func scegli(nuova_modalita: StringName, id_missione: StringName = &"") -> void:
	assert(MODALITA.has(nuova_modalita), "modalità sconosciuta: " + nuova_modalita)
	modalita = nuova_modalita
	if id_missione != &"":
		missione_campagna = id_missione
	if not StatoCampagna.si_gioca(missione_campagna):
		missione_campagna = StatoCampagna.prossima()
	missione = dati_missione(missione_campagna)["id"] if modalita == &"campagna" else (&"sopravvivenza" if modalita == &"giorno" else modalita)
	if modalita == &"campagna":
		missione_campagna = missione
	if not carico_previsto():
		carico = &"pulito"


## scelta la battaglia aperta si parte con le bombe, e la prima volta con l'aereo di quella battaglia (`aereo` dello scenario): è da lì che si
## affonda una portaerei. Torna l'aereo da portare in sala, vuoto se resta quello che c'è. Dall'hangar si cambia tutto
static func proposta() -> StringName:
	if modalita != &"atollo":
		return &""
	carico = &"bombe"
	var suo: StringName = aereo_della_battaglia()
	if _proposto or suo == &"" or aereo_libero(suo) != suo:
		return &""
	_proposto = true
	return suo


## alla prima apertura, se è ancora la battaglia aperta, il suo aereo e il suo carico valgono senza doverla scegliere. Poi mai più: chi
## torna da un volo ritrova ciò che aveva
static func all_apertura() -> StringName:
	if _aperto:
		return &""
	_aperto = true
	return proposta()


## razzi e bombe: solo nelle missioni d'attacco della campagna, nella battaglia libera e in quella infinita, mai nel dogfight
static func carico_previsto() -> bool:
	return modalita in [&"libera", &"atollo"] or (modalita == &"campagna" and bool(dati_missione(missione_campagna)["attacco"]))


## la parola sul tasto: con certi caccia «bombe» vuol dire razzi (Hellcat, Corsair, Thunderbolt), e il tasto deve dirlo
static func nome_carico() -> String:
	if carico == &"bombe" and modalita in [&"libera", &"atollo"]:
		var tipi: Array = Ordigno.CARICHI.get(StringName(ModoLibera.CARICHI.get(String(aereo_libero(aereo)), ModoLibera.CARICHI[""])), [])
		if not tipi.is_empty() and Ordigno.RAZZI.has(tipi[0]):
			return "ROCKETS"
	return NOMI_CARICHI[carico]


static func prossimo_carico() -> void:
	if carico_previsto():
		carico = CARICHI[(CARICHI.find(carico) + 1) % CARICHI.size()]
