class_name CodaRadio
extends RefCounted
## La radio che racconta la battaglia: una voce per volta. Riceve le chiavi delle battute (eventi RADIO, filmato,
## frasi di sistema), decide chi parla e quando, e lo fa suonare a RadioAudio. Numeri in audio/suoni.json, «radio».
##  - priorità 0 (urgenze) passa subito e taglia chi non è urgente; poi la 1, poi la 2; a parità, chi è arrivato prima
##  - chi aspetta più di «attesa_massima_s» si scarta; la stessa frase non si ripete subito
##  - il tempo è quello dei fotogrammi del volo: in pausa la coda è ferma


class Chiamata extends RefCounted:
	var chiave: StringName = &""       ## il nome della battuta (con _); vuoto = un flusso dato da fuori
	var testo: StringName = &""        ## la chiave nella campagna, se c'è: serve quando manca la voce
	var chi: StringName = &""
	var battuta: Battuta = null        ## null = non registrata
	var voce: AudioStream = null
	var priorita: int = 1
	var durata: float = 0.0
	var arrivata: float = 0.0
	var tempo: float = 0.0             ## da quando sta suonando
	var del_filmato: bool = false
	var di_sistema: bool = false


var parlato: RadioAudio
var missione: StringName = &"":        ## da qui le urgenze: le dice la missione
	set(v):
		if v != missione:
			missione = v
			_urgenti = _urgenze(v)
var attesa: Array[Chiamata] = []
var in_corso: Chiamata = null
var radio_accesa: bool = true          ## lo strumento «radio»: spento, restano solo le voci di bordo
var finita: bool = false               ## la missione è chiusa: non si accettano altre chiamate
var ora: float = 0.0                   ## secondi di coda, senza le pause

var _cfg: Dictionary
var _urgenti: Dictionary[StringName, bool] = {}
var _dette: Dictionary[StringName, float] = {}   ## chiave -> quando ha finito
var _copione: float = -100.0           ## quando è arrivata l'ultima battuta della missione
var _libera_da: float = 0.0
var _urgenti_da: float = 0.0
var _stacco: float = -1.0              ## s che mancano a chiudere chi viene interrotto; < 0 = nessuno


func _init(t: TabellaSuoni, p: RadioAudio) -> void:
	_cfg = t.grezza["radio"]
	parlato = p


## una battuta per nome: &"op3-m1.radio.aiuto" o &"radio_in_coda". Falso se non entra in coda
func chiama(nome: StringName, del_filmato: bool = false, di_sistema: bool = false) -> bool:
	var chiave: StringName = StringName(String(nome).replace(".", "_"))
	if finita or chiave == &"" or _gia_detta(chiave):
		return false
	var c: Chiamata = Chiamata.new()
	c.chiave = chiave
	c.del_filmato = del_filmato
	c.di_sistema = di_sistema
	c.battuta = _registrata(chiave)
	if _nella_campagna(nome):
		c.testo = nome
	if c.battuta != null:
		c.chi = c.battuta.chi
		c.voce = c.battuta.voce
		c.priorita = c.battuta.priorita
	elif c.testo != &"":
		c.chi = Campagna.voce_di(c.testo)
	if _urgenti.has(chiave):
		c.priorita = 0
	c.durata = c.voce.get_length() if c.voce != null else _stima(c.testo)
	if not di_sistema:
		_copione = ora
	return _accoda(c)


## un flusso dato da un altro pezzo del gioco: passa per la stessa coda, col timbro della radio di terra
func chiama_flusso(voce: AudioStream, sec: float = 0.0) -> bool:
	if finita:
		return false
	var c: Chiamata = Chiamata.new()
	c.voce = voce
	c.chi = &"controllo"
	c.durata = sec if sec > 0.0 else (voce.get_length() if voce != null else _stima(&""))
	return _accoda(c)


func _accoda(c: Chiamata) -> bool:
	if not radio_accesa and per_radio(c):
		return false
	c.arrivata = ora
	attesa.append(c)
	return true


## una volta per fotogramma, con i secondi veri: la radio non rallenta col rallentatore
func aggiorna(delta: float) -> void:
	ora += delta
	var massima: float = _cfg["attesa_massima_s"]
	attesa = attesa.filter(func(c: Chiamata) -> bool: return ora - c.arrivata <= massima)
	if in_corso != null:
		in_corso.tempo += delta
		if _stacco >= 0.0:
			_stacco -= delta
			parlato.sfuma(_stacco / float(_cfg["stacco_s"]))
			if _stacco < 0.0:
				_chiudi_chiamata()
		elif in_corso.tempo >= in_corso.durata:
			_chiudi_chiamata()
		elif in_corso.priorita > 0 and attesa.any(func(c: Chiamata) -> bool: return c.priorita == 0):
			_taglia()
	if in_corso != null or parlato.lettore.playing:
		return
	var prossima: Chiamata = _prossima()
	if prossima == null or ora < (_urgenti_da if prossima.priorita == 0 else _libera_da):
		return
	attesa.erase(prossima)
	in_corso = prossima
	_stacco = -1.0
	parlato.apri(timbro_di(prossima), prossima.voce)


## la più urgente, e fra pari la prima arrivata. Una notizia di sistema aspetta un momento: se intanto la missione
## dice la sua, tace («il Due ha abbattuto il primo» non si sente due volte)
func _prossima() -> Chiamata:
	var migliore: Chiamata = null
	for c: Chiamata in attesa.duplicate():
		if c.di_sistema and c.priorita >= 2:
			if absf(c.arrivata - _copione) <= float(_cfg["gia_detto_s"]):
				attesa.erase(c)
				continue
			if ora - c.arrivata < float(_cfg["sistema_aspetta_s"]):
				continue
		if migliore == null or c.priorita < migliore.priorita:
			migliore = c
	return migliore


func _taglia() -> void:
	if _stacco < 0.0:
		_stacco = _cfg["stacco_s"]


func _chiudi_chiamata() -> void:
	if in_corso.chiave != &"":
		_dette[in_corso.chiave] = ora
	in_corso = null
	_stacco = -1.0
	parlato.chiudi()
	_libera_da = ora + float(_cfg["respiro_s"])
	_urgenti_da = ora + float(_cfg["respiro_urgente_s"])


## strumento «radio»: spento, le voci via radio non arrivano (e quelle in coda si perdono); l'interfono sì
func accendi_radio(si: bool) -> void:
	radio_accesa = si
	if si:
		return
	attesa = attesa.filter(func(c: Chiamata) -> bool: return not per_radio(c))
	if in_corso != null and per_radio(in_corso):
		_taglia()


## la scena del filmato è stata saltata: le sue battute non servono più
func scarta_filmato() -> void:
	attesa = attesa.filter(func(c: Chiamata) -> bool: return not c.del_filmato)
	if in_corso != null and in_corso.del_filmato:
		_taglia()


## un personaggio in scena prende la parola: chi parlava smette, gli altri aspettano
func interrompi() -> void:
	if in_corso != null:
		_chiudi_chiamata()


## fine della missione: la coda si svuota, chi sta parlando finisce
func chiudi_missione() -> void:
	attesa.clear()
	finita = true


## partita chiusa o ricominciata
func ferma() -> void:
	attesa.clear()
	in_corso = null
	_dette.clear()
	radio_accesa = true
	finita = false
	ora = 0.0
	_copione = -100.0
	_libera_da = 0.0
	_urgenti_da = 0.0
	_stacco = -1.0
	parlato.ferma()


# ---------------------------------------------------------------- chi parla e che cosa dice

func timbro_di(c: Chiamata) -> StringName:
	if c.chi == &"":
		return &"terra"
	if String(c.testo) in _qui("via_radio", []):
		return StringName(_cfg["altre"])
	return StringName((_cfg["voci"] as Dictionary).get(String(c.chi), _cfg["altre"]))


## ciò che in questa missione è diverso dal solito («missioni» in suoni.json)
func _qui(campo: String, senza: Variant) -> Variant:
	return ((_cfg["missioni"] as Dictionary).get(String(missione), {}) as Dictionary).get(campo, senza)


func per_radio(c: Chiamata) -> bool:
	return (_cfg["timbri"] as Dictionary)[String(timbro_di(c))]["radio"]


## la frase che si sta dicendo, per i sottotitoli: {nome, testo, avanti (0..1 dentro la frase)}. Vuoto se nessuno
## parla o se non c'è un testo
func sottotitolo() -> Dictionary:
	var c: Chiamata = in_corso
	if c == null or _stacco >= 0.0:
		return {}
	var da: float = 0.0
	var a: float = c.durata
	var testo: String = ""
	if c.battuta != null:
		var n: int = 0
		var frasi: PackedFloat32Array = c.battuta.frasi
		for i: int in frasi.size():
			if c.tempo >= frasi[i]:
				n = i
		if n < frasi.size():
			da = frasi[n]
			a = frasi[n + 1] if n + 1 < frasi.size() else c.durata
		var chiave: StringName = c.battuta.chiave_frase(n)
		testo = TranslationServer.translate(chiave)
		if testo == String(chiave):
			testo = ""
	if testo == "" and c.testo != &"":
		testo = Campagna.testo(c.testo, StringName(Traduzioni.lingua))
	if testo == "":
		return {}
	var nome: String = (_qui("nomi", _cfg["nomi"]) as Dictionary).get(String(c.chi), (_cfg["nomi"] as Dictionary).get(String(c.chi), ""))
	return {"nome": Traduzioni.t(nome) if nome != "" else "", "testo": testo,
			"avanti": clampf((c.tempo - da) / maxf(a - da, 0.1), 0.0, 1.0)}


func _gia_detta(chiave: StringName) -> bool:
	if in_corso != null and in_corso.chiave == chiave:
		return true
	if attesa.any(func(c: Chiamata) -> bool: return c.chiave == chiave):
		return true
	return ora - _dette.get(chiave, -1000.0) < float(_cfg["ripeti_dopo_s"])


## la battuta recitata, o null senza far rumore: una missione nuova può avere battute non ancora registrate
static func _registrata(chiave: StringName) -> Battuta:
	for l: String in [TranslationServer.get_locale().left(2), Battuta.LINGUA_DI_RISERVA]:
		if ResourceLoader.exists("%s/%s/%s.res" % [Battuta.CARTELLA, l, chiave]):
			return Battuta.carica(chiave, l)
	return null


static func _nella_campagna(nome: StringName) -> bool:
	if not String(nome).contains("."):
		return false
	var testi: Dictionary = Campagna._leggi("testi/%s.json" % String(nome).get_slice(".", 0)).get("testi", {})
	return testi.has(String(nome))


## quanto tiene il canale una battuta senza voce: il passo della radio, contato sul testo inglese
func _stima(testo: StringName) -> float:
	var d: Dictionary = _cfg["senza_voce"]
	if testo == &"":
		return d["minimo_s"]
	var parole: int = Campagna.testo(testo).split(" ", false).size()
	return maxf(d["minimo_s"], float(d["base_s"]) + parole / float(d["parole_al_secondo"]))


## le battute che la missione segna «urgente» nei suoi inneschi
static func _urgenze(quale: StringName) -> Dictionary[StringName, bool]:
	var fuori: Dictionary[StringName, bool] = {}
	if quale == &"":
		return fuori
	for innesco: Dictionary in Campagna.missione(quale).get("inneschi", []):
		for azione: Dictionary in innesco.get("allora", []):
			if azione.get("tipo") == "radio" and azione.get("urgente", false):
				for k: StringName in Campagna.battute(azione):
					fuori[StringName(String(k).replace(".", "_"))] = true
	return fuori
