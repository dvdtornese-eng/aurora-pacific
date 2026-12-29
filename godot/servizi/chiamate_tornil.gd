class_name ChiamateTornil
extends RefCounted
## Le chiamate all'account di tornil.it. Nelle app native HTTPRequest non tiene i cookie: li tiene questo oggetto, solo
## per quell'origine e solo in memoria. Nel browser (export web, stesso sito) li tiene il browser, con la sessione già aperta.
## La password passa di qui una volta, nella chiamata di accesso: non si conserva e non finisce in nessun messaggio.

const INDIRIZZO: String = "https://www.tornil.it"
const APP: String = "aurora-pacifico"
const NOME_IN_CLASSIFICA: int = 24
const STUDIO: String = "/apps/aurora-pacific-3d/studio/"      ## lo studio delle missioni (laboratorio/, docs/godot/STUDIO.md): solo amministratore
const REGIA: String = "/apps/aurora-pacific-3d/regia/"        ## la stessa pagina, aperta a chi apre il gioco col suo account
const SCENE: String = "/apps/aurora-pacific-3d/scene/scene.txt"  ## le scene salvate per chi gioca (.github/workflows/regia-scene.yml)

## l'app è tornata in primo piano / sta per andare sotto
signal sveglia
signal sonno
## il telefono ha ritrovato la linea
signal linea


class Rete extends Node:
	var chiamate: WeakRef

	func _notification(cosa: int) -> void:
		# la notifica di nascita arriva prima di sapere di chi è il nodo
		var c: ChiamateTornil = chiamate.get_ref() as ChiamateTornil if chiamate != null else null
		if c == null:
			return
		if cosa == NOTIFICATION_APPLICATION_RESUMED or cosa == NOTIFICATION_APPLICATION_FOCUS_IN:
			c.sveglia.emit()
		elif cosa == NOTIFICATION_APPLICATION_PAUSED or cosa == NOTIFICATION_APPLICATION_FOCUS_OUT:
			c.sonno.emit()


var web: bool = OS.has_feature("web")
## il link pubblico del sito (/p/…): lì non c'è un account
var pubblico: bool = false
var base: String = INDIRIZZO
var utente: String = ""          ## chi è collegato, "" nessuno
var scadenza_s: float = 10.0

var _biscotti: Dictionary = {}
var _csrf: String = ""
var _epoca: int = 0              # dimentica() la alza: le risposte rimaste per strada non rimettono cookie
var _rete: Rete = null


## `indirizzo_di_prova` serve solo alle prove e vale solo verso questo computer; se non è ammesso non si chiama nessuno
func _init(indirizzo_di_prova: String = "") -> void:
	if web:
		var posto: JavaScriptObject = JavaScriptBridge.get_interface("location")
		base = String(posto.origin)
		pubblico = String(posto.pathname).split("/")[1] == "p"
	elif indirizzo_di_prova != "":
		base = indirizzo_di_prova if indirizzo_ammesso_in_prova(indirizzo_di_prova) else ""
	# nel browser Godot non manda le notifiche dell'app (primo piano, pausa): lo dice la pagina, che sa anche quando torna la linea
	PaginaWeb.ascolta(_in_vista)
	PaginaWeb.ascolta_linea(_in_linea)


func _in_vista(si: bool) -> void:
	if si:
		sveglia.emit()
	else:
		sonno.emit()


func _in_linea() -> void:
	linea.emit()


static func indirizzo_ammesso_in_prova(indirizzo: String) -> bool:
	return RegEx.create_from_string("\\Ahttps?://(localhost|127\\.0\\.0\\.1|\\[::1\\])(:[0-9]{1,5})?\\z").search(indirizzo) != null


## → { codice, utente }: utente "" se il sito dice che non c'è accesso
func sessione() -> Dictionary:
	var epoca: int = _epoca
	var r: Dictionary = await _chiama("/api/sessione.php")
	# nel frattempo si è entrati o usciti: questa risposta parla di prima, non tocca niente
	if epoca != _epoca:
		return {"codice": 0, "utente": ""}
	if r["codice"] != 200 or not r["json"].has("autenticato"):
		return {"codice": _strana(r["codice"]), "utente": ""}
	var j: Dictionary = r["json"]
	_csrf = str(j.get("csrf", ""))
	var chi: String = str(j.get("utente", "")) if Carriera.vero(j.get("autenticato")) and _csrf != "" else ""
	if chi != "":
		utente = chi
	return {"codice": 200, "utente": chi}


## → { codice }. 401 nome o password sbagliati, 429 troppi tentativi: non si ritenta mai da soli
func accedi(chi: String, password: String) -> Dictionary:
	var s: Dictionary = await _chiama("/api/sessione.php")
	if s["codice"] != 200:
		return {"codice": s["codice"]}
	var gettone: String = str(s["json"].get("csrf", ""))
	var r: Dictionary = {}
	for tentativo: int in 2:
		r = await _chiama("/api/accesso.php", JSON.stringify({"utente": chi, "password": password, "csrf": gettone}))
		# 419: il gettone era vecchio e la password non è stata guardata: si può ripetere, una volta
		if r["codice"] != 419:
			break
		gettone = str(r["json"].get("csrf", ""))
	if r["codice"] != 200 or not r["json"].has("csrf"):
		return {"codice": _strana(r["codice"])}
	_epoca += 1
	_csrf = str(r["json"]["csrf"])
	utente = str(r["json"].get("utente", chi.strip_edges().to_lower()))
	return {"codice": 200}


## chiede al sito di chiudere la sessione e aspetta di saperlo, senza dimenticare niente → codice
func chiudi_sessione() -> int:
	var corpo: String = JSON.stringify({"csrf": _csrf})
	var r: Dictionary = await _invia("/api/esci.php", corpo, _intestazioni(corpo))
	if r["codice"] == 200 and not r["json"].has("ok"):
		return -1                     # la pagina di un wifi, non il sito
	return r["codice"]


## chiude la sessione sul sito; qui si dimentica subito, senza aspettare
func esci() -> void:
	if utente == "":
		dimentica()
		return
	var corpo: String = JSON.stringify({"csrf": _csrf})
	var intestazioni: PackedStringArray = _intestazioni(corpo)
	dimentica()
	await _invia("/api/esci.php", corpo, intestazioni)


func dimentica() -> void:
	_biscotti.clear()
	_csrf = ""
	utente = ""
	_epoca += 1


## → { codice, dati, giro }
func scarica() -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=giochi.salvataggio&app=" + APP)
	if r["codice"] != 200 or not r["json"].has("giro"):
		return {"codice": _strana(r["codice"])}
	return {"codice": 200, "dati": r["json"].get("dati"), "giro": int(r["json"]["giro"])}


## → { codice, salvato, dati, giro }. salvato falso = nel frattempo ha scritto un altro: arrivano i suoi dati
func manda(carriera: Dictionary, giro: int) -> Dictionary:
	var r: Dictionary = await _scrivi("giochi.salva", {"app": APP, "dati": carriera, "giro": giro})
	if r["codice"] != 200 or not r["json"].has("giro"):
		return {"codice": _strana(r["codice"])}
	return {"codice": 200, "salvato": Carriera.vero(r["json"].get("salvato")), "dati": r["json"].get("dati"), "giro": int(r["json"]["giro"])}


## i primi dieci e il mio numero → { codice, righe: [{ nome, punti }], mio (null se non ci sono ancora) }
func classifica() -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=giochi.classifica&app=" + APP)
	var elenco: Variant = r["json"].get("righe")
	if r["codice"] != 200 or not elenco is Array:
		return {"codice": _strana(r["codice"])}
	var righe: Array[Dictionary] = []
	for x: Variant in elenco as Array:
		var nome: String = Carriera.pulisci_testo(Carriera.voce(x, "nome"), NOME_IN_CLASSIFICA)
		if nome != "":
			righe.append({"nome": nome, "punti": Carriera.intero(Carriera.voce(x, "punti"), 1e12)})
	var mio: Variant = r["json"].get("mio")
	return {"codice": 200, "righe": righe, "mio": null if mio == null else Carriera.intero(mio, 1e12)}


## segna i miei punti in classifica: il sito tiene il numero più alto → { codice }
func segna(punti: int) -> Dictionary:
	var r: Dictionary = await _scrivi("giochi.punteggio", {"app": APP, "punti": punti})
	return {"codice": 200 if r["codice"] == 200 and r["json"].has("record") else _strana(r["codice"])}


## la Regia c'è sul sito, per chi è entrato; non sul link pubblico, dove il server non la apre
func ha_regia() -> bool:
	return web and not pubblico


## il sito serve lo studio solo all'amministratore (gate.php): se risponde, il menu mostra la sua porta. Nascondere la voce
## non protegge niente, la porta la chiude il server
func ha_studio() -> bool:
	return web and not pubblico and (await _chiama(STUDIO))["codice"] == 200


## le scene salvate nella Regia, pubblicate dalla repo del gioco → { codice, scene: { "midway": differenze } }
func scene_salvate() -> Dictionary:
	var r: Dictionary = await _chiama("%s?v=%d" % [SCENE, int(Time.get_unix_time_from_system())])
	var scene: Variant = r["json"].get("scene")
	return {"codice": r["codice"], "scene": scene if scene is Dictionary else {}}


## le missioni pubblicate nello studio → { codice, missioni: [{ id, titolo, campagna, capitolo, numero }] }
func studio_pubblicate() -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=studio.pubblicate")
	var elenco: Variant = r["json"].get("missioni")
	if r["codice"] != 200 or not elenco is Array:
		return {"codice": _strana(r["codice"])}
	var missioni: Array[Dictionary] = []
	for x: Variant in elenco as Array:
		var m: Dictionary = {"id": Carriera.intero(Carriera.voce(x, "id"), 1e9), "numero": Carriera.intero(Carriera.voce(x, "numero"), 99)}
		for chiave: String in ["titolo", "campagna", "capitolo"]:
			m[chiave] = Carriera.pulisci_testo(Carriera.voce(x, chiave), 60 if chiave != "titolo" else 80)
		if m["id"] > 0 and m["titolo"] != "":
			missioni.append(m)
	return {"codice": 200, "missioni": missioni}


## la versione pubblicata di una missione → { codice, documento } (il testo com'è, lo controlla Bozza)
func studio_pubblicata(id: int) -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=studio.pubblicata&id=%d" % id)
	var testo: Variant = r["json"].get("documento")
	if r["codice"] != 200 or not testo is String:
		return {"codice": _strana(r["codice"]), "documento": ""}
	return {"codice": 200, "documento": testo}


func chiudi() -> void:
	PaginaWeb.non_ascoltare(_in_vista)
	PaginaWeb.non_ascoltare(_in_linea)
	if is_instance_valid(_rete):
		_rete.queue_free()
	_rete = null


static func _strana(codice: int) -> int:
	return -1 if codice == 200 else codice


func _intestazioni(corpo: String) -> PackedStringArray:
	var h: PackedStringArray = ["Accept: application/json", "Cache-Control: no-store"]
	if corpo != "":
		h.append("Content-Type: application/json")
	if not web and not _biscotti.is_empty():
		var coppie: PackedStringArray = []
		for n: String in _biscotti:
			coppie.append(n + "=" + String(_biscotti[n]))
		h.append("Cookie: " + "; ".join(coppie))
	return h


# una scrittura col gettone. Se il sito dice che è vecchio (419) se ne prende uno nuovo e si ripete, una volta e solo se a essere
# collegata è ancora la stessa persona
func _scrivi(azione: String, corpo: Dictionary, rifatto: bool = false) -> Dictionary:
	var r: Dictionary = await _chiama("/api/gestione.php?azione=" + azione, Carriera.testo_json(corpo), PackedStringArray(["X-CSRF-Token: " + _csrf]))
	if r["codice"] != 419 or rifatto:
		return r
	var prima: String = utente
	var s: Dictionary = await sessione()
	if s["codice"] != 200:
		return {"codice": s["codice"], "json": {}}
	if s["utente"] != prima:
		return {"codice": 401, "json": {}}
	return await _scrivi(azione, corpo, true)


func _chiama(percorso: String, corpo: String = "", altre: PackedStringArray = PackedStringArray()) -> Dictionary:
	return await _invia(percorso, corpo, _intestazioni(corpo) + altre)


# → { codice (0 = nessuna risposta), json (vuoto se non è un oggetto JSON) }
func _invia(percorso: String, corpo: String, intestazioni: PackedStringArray) -> Dictionary:
	var niente: Dictionary = {"codice": 0, "json": {}}
	if base == "":
		return niente
	var epoca: int = _epoca
	if not is_instance_valid(_rete):
		# il nodo nasce solo quando serve una chiamata
		_rete = Rete.new()
		_rete.name = "ReteTornil"
		_rete.chiamate = weakref(self)
		_rete.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_rete)
	if not _rete.is_inside_tree():
		await _rete.tree_entered
	var h: HTTPRequest = HTTPRequest.new()
	h.timeout = scadenza_s
	h.max_redirects = 0        # mai seguire altrove: i cookie restano su questa origine
	h.accept_gzip = not web    # nel browser scompatta già il browser
	_rete.add_child(h)
	var metodo: HTTPClient.Method = HTTPClient.METHOD_POST if corpo != "" else HTTPClient.METHOD_GET
	# niente set_tls_options: il certificato si controlla sempre
	if h.request(base + percorso, intestazioni, metodo, corpo) != OK:
		h.queue_free()
		return niente
	var risposta: Array = await h.request_completed
	h.queue_free()
	if risposta[0] != HTTPRequest.RESULT_SUCCESS:
		return niente
	if not web and epoca == _epoca:
		_leggi_biscotti(risposta[2])
	var j: JSON = JSON.new()
	var dati: Dictionary = {}
	if j.parse((risposta[3] as PackedByteArray).get_string_from_utf8()) == OK and typeof(j.data) == TYPE_DICTIONARY:
		dati = j.data
	return {"codice": int(risposta[1]), "json": dati}


func _leggi_biscotti(intestazioni: PackedStringArray) -> void:
	for riga: String in intestazioni:
		if riga.get_slice(":", 0).to_lower() != "set-cookie":
			continue
		var parti: PackedStringArray = riga.substr(riga.find(":") + 1).split(";")
		var uguale: int = parti[0].find("=")
		if uguale < 1:
			continue
		var n: String = parti[0].substr(0, uguale).strip_edges()
		var valore: String = parti[0].substr(uguale + 1).strip_edges()
		var altrove: bool = false
		var scaduto: bool = valore == "" or valore == "deleted"
		for i: int in range(1, parti.size()):
			var a: String = parti[i].strip_edges().to_lower()
			if a.begins_with("domain="):
				altrove = base.get_slice("://", 1).get_slice(":", 0).to_lower() != a.substr(7).trim_prefix(".")
			elif a == "max-age=0":
				scaduto = true
			elif a == "secure" and not base.begins_with("https://"):
				altrove = true
		if altrove:
			continue
		if scaduto:
			_biscotti.erase(n)
		else:
			_biscotti[n] = valore
