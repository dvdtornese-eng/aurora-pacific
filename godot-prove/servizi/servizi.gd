# Autoload «Servizi»: la carriera nell'account di tornil.it (port di PAC/src/sincro.js).
# Stati: "controllo", "ospite", "account", "attesa", "errore", "uscito" (stesso significato di sincro.js).
# Nelle app native HTTPRequest non tiene i cookie: li tiene questo nodo, solo per l'origine configurata,
# solo in memoria, mai scritti su disco né nei messaggi. Nell'export web li tiene il browser.
# La password non si conserva: serve solo alla chiamata di accesso.
extends Node

const Carriera = preload("res://carriera.gd")
const Salvataggio = preload("res://salvataggio.gd")

const APP: String = "aurora-pacifico"
const PERCORSO: String = "/apps/aurora-squadron/pacifico/"

signal stato_cambiato(stato: String, carriera_cambiata: bool)
signal _avvio_finito
signal _spinta_finita

# tempi di sincro.js, in secondi (le prove li accorciano)
var attesa_s: float = 2.0      # le modifiche vicine partono insieme
var riprova_s: float = 30.0    # dopo un errore di rete
var riguarda_s: float = 5.0    # tornando nell'app
var scadenza_s: float = 10.0   # quanto si aspetta una risposta

var stato: String = "controllo"
var deposito: Salvataggio = null

var _base: String = ""
var _web: bool = OS.has_feature("web")
var _pubblico: bool = false
var _biscotti: Dictionary = {}   # nome → valore
var _csrf: String = ""
var _giro: int = 0
var _pronto: bool = false
var _entrato: bool = false
var _in_avvio: bool = false
var _in_spinta: bool = false
var _ancora: bool = false
var _ultimo_tentativo: int = -1000000
var _allineata: String = ""
var _epoca: int = 0              # esci() la alza: le risposte rimaste per strada si ignorano
var _timer_invio: Timer
var _timer_riprova: Timer


func _init() -> void:
	_timer_invio = Timer.new()
	_timer_invio.one_shot = true
	_timer_invio.timeout.connect(spingi)
	add_child(_timer_invio)
	_timer_riprova = Timer.new()
	_timer_riprova.timeout.connect(_riprova)
	add_child(_timer_riprova)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # la rete non si ferma col gioco in pausa
	if deposito == null and get_parent() == get_tree().root and name == "Servizi":
		configura(String(ProjectSettings.get_setting("tornil/server", "")))


# https sempre; http solo verso questo stesso computer. Solo origine: niente percorso, utente o parametri.
static func indirizzo_ammesso(indirizzo: String) -> bool:
	var r: RegEx = RegEx.create_from_string("\\A(https?)://(\\[::1\\]|[A-Za-z0-9.-]+)(:[0-9]{1,5})?\\z")
	var m: RegExMatch = r.search(indirizzo)
	if m == null:
		return false
	return m.get_string(1) == "https" or m.get_string(2) in ["localhost", "127.0.0.1", "[::1]"]


func configura(indirizzo: String, cartella: String = "user://") -> bool:
	deposito = Salvataggio.new(cartella)
	deposito.cambiata.connect(_modificata)
	_timer_riprova.wait_time = riprova_s
	if _web:
		# nel browser il gioco parla solo col sito da cui è servito
		var posto: JavaScriptObject = JavaScriptBridge.get_interface("location")
		_base = String(posto.origin)
		_pubblico = String(posto.pathname).split("/")[1] == "p"
	elif indirizzo_ammesso(indirizzo.trim_suffix("/")):
		_base = indirizzo.trim_suffix("/")
	else:
		_base = ""
		if indirizzo != "":
			push_warning("[sincro] indirizzo del server non ammesso (serve https)")
	if _pubblico or _base == "":
		stato = "ospite"
		deposito.modo_ospite(true)
		return false
	return true


func conto_noto() -> bool:
	return deposito != null and deposito.conto() != ""


func campagna_aperta() -> bool:
	return stato in ["account", "attesa", "uscito"] or (stato == "errore" and conto_noto())


func indirizzo_accesso() -> String:
	return _base + "/?torna=" + PERCORSO.uri_encode()


# ---- accesso e uscita (solo app native: nel web si entra dalla pagina del sito) ----

# → { "ok": bool, "codice": int (0 = rete assente), "errore": String }
func accedi(utente: String, password: String) -> Dictionary:
	if _base == "" or _pubblico:
		return {"ok": false, "codice": 0, "errore": "Server non configurato."}
	var s: Dictionary = await _chiama("/api/sessione.php")
	if s["codice"] != 200:
		return {"ok": false, "codice": s["codice"], "errore": "Il sito non risponde."}
	var gettone: String = String(s["json"].get("csrf", ""))
	var r: Dictionary = {}
	for tentativo: int in 2:
		r = await _chiama("/api/accesso.php", JSON.stringify({"utente": utente, "password": password, "csrf": gettone}))
		if r["codice"] != 419:
			break
		gettone = String(r["json"].get("csrf", ""))
	if r["codice"] != 200:
		return {"ok": false, "codice": r["codice"], "errore": String(r["json"].get("errore", "Il sito non risponde."))}
	_csrf = String(r["json"].get("csrf", ""))
	await avvia_sincro()
	return {"ok": true, "codice": 200, "errore": ""}


func esci() -> void:
	_epoca += 1
	_timer_invio.stop()
	_timer_riprova.stop()
	if _csrf != "":
		await _chiama("/api/esci.php", JSON.stringify({"csrf": _csrf}))
	_biscotti.clear()
	_csrf = ""
	_pronto = false
	_entrato = false
	stato = "ospite"
	deposito.modo_ospite(true)
	stato_cambiato.emit(stato, true)


# ---- la sincronizzazione ----

func avvia_sincro() -> void:
	if _pubblico or _base == "":
		stato_cambiato.emit(stato, false)
		return
	if _in_avvio:
		await _avvio_finito
		return
	_in_avvio = true
	await _avvia()
	_in_avvio = false
	_avvio_finito.emit()


func _avvia() -> void:
	var epoca: int = _epoca
	_ultimo_tentativo = Time.get_ticks_msec()
	if stato == "errore" and not conto_noto():
		_annuncia("controllo", false)
	var s: Dictionary = await _sessione()
	if epoca != _epoca:
		return
	if s.has("errore"):
		_fallito(s)
		return
	if s.is_empty():
		_senza_accesso()
		return
	_csrf = s["csrf"]
	var sv: Dictionary = await _scarica()
	if epoca != _epoca:
		return
	if sv.has("errore"):
		_fallito(sv)
		return
	var era_ospite: bool = stato == "ospite"
	deposito.modo_ospite(false)
	var prima: String = deposito.conto()
	var cambiata: bool = false
	if prima != "" and s["conto"] != "" and prima != s["conto"]:
		# la carriera di questo dispositivo è di un altro account: si prende quella di questo
		var sua: Variant = Carriera.pulisci(sv["dati"])
		deposito.sostituisci(sua if sua != null else Carriera.carriera_vuota(), true)
		_giro = sv["giro"]
		cambiata = true
		_allineata = Carriera.testo_json(deposito.leggi()) if sv["dati"] != null else ""
	else:
		var a: Dictionary = await _allinea(sv["dati"], sv["giro"], epoca)
		if epoca != _epoca:
			return
		if a.has("errore"):
			_fallito(a)
			return
		cambiata = a["cambiata"] or era_ospite
	if s["conto"] != "":
		deposito.segna_conto(s["conto"])
	_pronto = true
	_entrato = true
	_timer_riprova.stop()
	_annuncia("account", cambiata)
	if Carriera.testo_json(deposito.leggi()) != _allineata:
		stato = "attesa"
		spingi()


func _fallito(e: Dictionary) -> void:
	push_warning("[sincro] account non raggiungibile: " + String(e["errore"]))
	if e.get("uscito", false):
		_senza_accesso()
		return
	_pronto = false
	_in_errore()
	_annuncia("errore", false)


func _in_errore() -> void:
	# nel browser c'è l'evento «online»; qui si riprova a tempo
	if _timer_riprova.is_inside_tree():
		_timer_riprova.start(riprova_s)


func _senza_accesso() -> void:
	_pronto = false
	_timer_riprova.stop()
	if _entrato:
		_annuncia("uscito", false)
		return
	deposito.modo_ospite(true)
	_annuncia("ospite", true)


func _annuncia(nuovo: String, cambiata: bool) -> void:
	stato = nuovo
	stato_cambiato.emit(stato, cambiata)


# manda subito ciò che è già scritto qui
func spingi() -> void:
	_timer_invio.stop()
	if _in_spinta:
		_ancora = true
		await _spinta_finita
		return
	_in_spinta = true
	var epoca: int = _epoca
	var a: Dictionary = await _allinea(null, _giro, epoca)
	_in_spinta = false
	if epoca == _epoca:
		if a.has("errore"):
			push_warning("[sincro] carriera non mandata: " + String(a["errore"]))
			if a.get("uscito", false):
				_pronto = false
				_annuncia("uscito", false)
			else:
				_in_errore()
				_annuncia("errore", false)
		else:
			_timer_riprova.stop()
			_annuncia("account", a["cambiata"])
		if _pronto and (_ancora or (stato == "account" and Carriera.testo_json(deposito.leggi()) != _allineata)):
			_ancora = false
			stato = "attesa"
			spingi()
	_spinta_finita.emit()


func _modificata(_c: Dictionary) -> void:
	if _pronto:
		stato = "attesa"
		_timer_invio.start(maxf(0.001, attesa_s))
		stato_cambiato.emit(stato, false)
	elif (stato == "errore" or stato == "uscito") and _passati(riprova_s):
		avvia_sincro()


func _passati(secondi: float) -> bool:
	return Time.get_ticks_msec() - _ultimo_tentativo > int(secondi * 1000.0)


func _riprova() -> void:
	if stato != "errore":
		_timer_riprova.stop()
	elif _pronto:
		spingi()
	else:
		avvia_sincro()


func _notification(cosa: int) -> void:
	if deposito == null:
		return
	if cosa == NOTIFICATION_APPLICATION_PAUSED or cosa == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if stato == "attesa" and not _timer_invio.is_stopped():
			spingi()
	elif cosa == NOTIFICATION_APPLICATION_RESUMED or cosa == NOTIFICATION_APPLICATION_FOCUS_IN:
		if stato in ["ospite", "uscito", "errore"] and not _pubblico and _passati(riguarda_s):
			avvia_sincro()


# ---- le chiamate al sito ----

# {} = nessun accesso; {csrf, conto}; {errore} = il sito non risponde
func _sessione() -> Dictionary:
	var r: Dictionary = await _chiama("/api/sessione.php")
	if r["codice"] != 200 or not r["json"].has("autenticato"):
		return {"errore": "sessione %d" % r["codice"]}
	var j: Dictionary = r["json"]
	if not Carriera.vero(j.get("autenticato")) or not Carriera.vero(j.get("csrf")):
		return {}
	return {"csrf": String(j["csrf"]), "conto": Carriera.stringa(j.get("utente"))}


func _scarica() -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=giochi.salvataggio&app=" + APP)
	if r["codice"] == 401:
		return {"errore": "senza accesso", "uscito": true}
	if r["codice"] != 200 or not r["json"].has("giro"):
		return {"errore": "lettura %d" % r["codice"]}
	return {"dati": r["json"].get("dati"), "giro": int(r["json"]["giro"])}


func _manda(c: Dictionary, g: int, rifatto: bool = false) -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=giochi.salva",
		Carriera.testo_json({"app": APP, "dati": c, "giro": g}), PackedStringArray(["X-CSRF-Token: " + _csrf]))
	if r["codice"] == 401:
		return {"errore": "senza accesso", "uscito": true}
	if r["codice"] == 419 and not rifatto:   # sessione rinnovata nel frattempo: nuovo gettone
		var s: Dictionary = await _sessione()
		if s.has("errore"):
			return s
		if s.is_empty():
			return {"errore": "senza accesso", "uscito": true}
		_csrf = s["csrf"]
		return await _manda(c, g, true)
	if r["codice"] != 200 or not r["json"].has("giro"):
		return {"errore": "scrittura %d" % r["codice"]}
	return r["json"]


# la carriera di qui e quella dell'account diventano una → {cambiata} oppure {errore}
func _allinea(remota: Variant, g: int, epoca: int) -> Dictionary:
	var cambiata: bool = false
	for i: int in 4:
		var locale: Dictionary = deposito.leggi()
		var r: Variant = Carriera.pulisci(remota) if remota != null else null
		var unita: Dictionary = Carriera.unisci(locale, r) if r != null else locale
		var testo: String = Carriera.testo_json(unita)
		if testo != Carriera.testo_json(locale):
			deposito.sostituisci(unita, true)
			cambiata = true
		if r != null and testo == Carriera.testo_json(r):
			_giro = g
			_allineata = testo
			return {"cambiata": cambiata}
		var esito: Dictionary = await _manda(unita, g)
		if epoca != _epoca:
			return {"errore": "uscita richiesta"}
		if esito.has("errore"):
			return esito
		if Carriera.vero(esito.get("salvato")):
			_giro = int(esito["giro"])
			_allineata = testo
			return {"cambiata": cambiata}
		remota = esito.get("dati")
		g = int(esito["giro"])
	return {"errore": "troppi tentativi"}


# → { codice (0 = nessuna risposta), json (Dictionary, vuoto se non lo è), esito (HTTPRequest.Result) }
func _chiama(percorso: String, corpo: String = "", altre: PackedStringArray = PackedStringArray()) -> Dictionary:
	var h: HTTPRequest = HTTPRequest.new()
	h.timeout = scadenza_s
	h.max_redirects = 0   # mai seguire altrove: i cookie restano su questa origine
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(h)
	var intestazioni: PackedStringArray = PackedStringArray(["Accept: application/json", "Cache-Control: no-store"]) + altre
	if corpo != "":
		intestazioni.append("Content-Type: application/json")
	if not _web and not _biscotti.is_empty():
		var coppie: PackedStringArray = []
		for nome: String in _biscotti:
			coppie.append(nome + "=" + String(_biscotti[nome]))
		intestazioni.append("Cookie: " + "; ".join(coppie))
	var metodo: HTTPClient.Method = HTTPClient.METHOD_POST if corpo != "" else HTTPClient.METHOD_GET
	# niente set_tls_options: il certificato si controlla sempre
	if h.request(_base + percorso, intestazioni, metodo, corpo) != OK:
		h.queue_free()
		return {"codice": 0, "json": {}, "esito": HTTPRequest.RESULT_REQUEST_FAILED}
	var risposta: Array = await h.request_completed
	h.queue_free()
	var esito: int = risposta[0]
	if not _web:
		_leggi_biscotti(risposta[2])
	if esito != HTTPRequest.RESULT_SUCCESS:
		return {"codice": 0, "json": {}, "esito": esito}
	var j: JSON = JSON.new()
	var dati: Dictionary = {}
	if j.parse((risposta[3] as PackedByteArray).get_string_from_utf8()) == OK and typeof(j.data) == TYPE_DICTIONARY:
		dati = j.data
	return {"codice": int(risposta[1]), "json": dati, "esito": esito}


func _leggi_biscotti(intestazioni: PackedStringArray) -> void:
	for riga: String in intestazioni:
		if riga.get_slice(":", 0).to_lower() != "set-cookie":
			continue
		var parti: PackedStringArray = riga.substr(riga.find(":") + 1).split(";")
		var uguale: int = parti[0].find("=")
		if uguale < 1:
			continue
		var nome: String = parti[0].substr(0, uguale).strip_edges()
		var valore: String = parti[0].substr(uguale + 1).strip_edges()
		var altrove: bool = false
		var scaduto: bool = valore == "" or valore == "deleted"
		for i: int in range(1, parti.size()):
			var a: String = parti[i].strip_edges().to_lower()
			if a.begins_with("domain="):
				var dominio: String = a.substr(7).trim_prefix(".")
				altrove = _base.get_slice("://", 1).get_slice(":", 0).to_lower() != dominio
			elif a == "max-age=0":
				scaduto = true
			elif a == "secure" and not _base.begins_with("https://"):
				altrove = true
		if altrove:
			continue
		if scaduto:
			_biscotti.erase(nome)
		else:
			_biscotti[nome] = valore
