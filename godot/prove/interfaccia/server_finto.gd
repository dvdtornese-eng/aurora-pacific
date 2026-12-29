extends RefCounted
## Il sito finto delle prove: ascolta solo su questo computer (TCPServer su 127.0.0.1) e risponde come le chiamate che il
## gioco usa (sessione, accesso, uscita, lettura e scrittura del salvataggio), con cookie, gettone csrf e «giro».
## Si guasta a comando: `forza(pezzo_di_indirizzo, codice, volte)` e `muto`.

var utenti: Dictionary = {}          # nome → parola d'accesso
var carriere: Dictionary = {}        # nome → { dati, giro }
var record: Dictionary = {}          # nome → il punteggio più alto mandato
var richieste: Array[Dictionary] = []   # { percorso, intestazioni (nomi minuscoli), corpo }
var muto: bool = false               # riceve e non risponde
var cookie_dati: Array[String] = []  # i valori dei cookie di sessione creati
var studio: Array[Dictionary] = []   # le missioni pubblicate nello studio: { capo (ciò che va nell'elenco), documento }
var scene: Dictionary = {}           # le scene della Regia pubblicate dalla repo; vuote = il file non c'è
var barattolo: String = ""           # il cookie che il browser aggiunge da sé (nel gioco web il client non ne manda)
var _dopo: Array[Dictionary] = []    # { pezzo, cosa }: da fare una volta, subito dopo aver risposto

var _ascolto: TCPServer = TCPServer.new()
var _aperte: Array[Array] = []       # [StreamPeerTCP, PackedByteArray]
var _sessioni: Dictionary = {}       # cookie → { utente, csrf }
var _guasti: Array[Dictionary] = []


func apri() -> String:
	_ascolto.listen(0, "127.0.0.1")
	(Engine.get_main_loop() as SceneTree).process_frame.connect(_giro)
	return "http://127.0.0.1:%d" % _ascolto.get_local_port()


func chiudi() -> void:
	(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_giro)
	for c: Array in _aperte:
		(c[0] as StreamPeerTCP).disconnect_from_host()
	_aperte.clear()
	_ascolto.stop()


## le prossime `volte` richieste che contengono `pezzo` (con «$» in fondo: che finiscono così) avranno quel codice
## (302 = rimando, 0 = pagina che non è JSON)
func forza(pezzo: String, codice: int, volte: int = 1000) -> void:
	_guasti.append({"pezzo": pezzo, "codice": codice, "volte": volte})


func guarisci() -> void:
	_guasti.clear()
	muto = false


## `cosa` si fa una volta sola, dopo la risposta alla prossima richiesta che contiene `pezzo` (vedi forza)
func dopo(pezzo: String, cosa: Callable) -> void:
	_dopo.append({"pezzo": pezzo, "cosa": cosa})


func scadi_sessioni() -> void:
	_sessioni.clear()


func quante(pezzo: String) -> int:
	return richieste.filter(func(r: Dictionary) -> bool: return _e(r["percorso"], pezzo)).size()


static func _e(percorso: String, pezzo: String) -> bool:
	return percorso.ends_with(pezzo.trim_suffix("$")) if pezzo.ends_with("$") else percorso.contains(pezzo)


func _giro() -> void:
	while _ascolto.is_connection_available():
		_aperte.append([_ascolto.take_connection(), PackedByteArray()])
	for c: Array in _aperte.duplicate():
		var p: StreamPeerTCP = c[0]
		p.poll()
		if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_aperte.erase(c)
			continue
		var n: int = p.get_available_bytes()
		if n <= 0:
			continue
		var arrivati: PackedByteArray = c[1]
		arrivati.append_array(p.get_data(n)[1])
		c[1] = arrivati
		var testo: String = arrivati.get_string_from_utf8()
		var fine: int = testo.find("\r\n\r\n")
		if fine < 0:
			continue
		var righe: PackedStringArray = testo.left(fine).split("\r\n")
		var intestazioni: Dictionary = {}
		for i: int in range(1, righe.size()):
			intestazioni[righe[i].get_slice(":", 0).to_lower()] = righe[i].substr(righe[i].find(":") + 1).strip_edges()
		var corpo: String = testo.substr(fine + 4)
		if corpo.to_utf8_buffer().size() < int(intestazioni.get("content-length", "0")):
			continue
		var r: Dictionary = {"percorso": righe[0].get_slice(" ", 1), "intestazioni": intestazioni, "corpo": corpo}
		richieste.append(r)
		if muto:
			continue
		_rispondi(p, r)
		p.disconnect_from_host()
		_aperte.erase(c)
		for d: Dictionary in _dopo.duplicate():
			if _e(r["percorso"], d["pezzo"]):
				_dopo.erase(d)
				(d["cosa"] as Callable).call()


func _rispondi(p: StreamPeerTCP, r: Dictionary) -> void:
	var percorso: String = r["percorso"]
	for g: Dictionary in _guasti:
		if g["volte"] > 0 and _e(percorso, g["pezzo"]):
			g["volte"] -= 1
			if g["codice"] == 302:
				_manda(p, 302, "", ["Location: /altrove"])
			elif g["codice"] == 0:
				_manda(p, 200, "<html>accesso del wifi</html>")
			else:
				_json(p, g["codice"], {"ok": false, "errore": "guasto"})
			return
	var intestazioni: Dictionary = r["intestazioni"]
	var cookie: String = str(intestazioni.get("cookie", "")).get_slice("S=", 1).get_slice(";", 0)
	if not intestazioni.has("cookie"):
		cookie = barattolo
	var sessione: Dictionary = _sessioni.get(cookie, {})
	var dentro: Variant = JSON.parse_string(r["corpo"]) if r["corpo"] != "" else {}
	var corpo: Dictionary = dentro if dentro is Dictionary else {}
	if percorso.begins_with("/api/sessione.php"):
		var nuove: Array[String] = []
		if sessione.is_empty():
			cookie = _nuova("")
			sessione = _sessioni[cookie]
			nuove = ["Set-Cookie: S=%s; path=/; HttpOnly" % cookie]
		_json(p, 200, {"ok": true, "autenticato": sessione["utente"] != "", "utente": sessione["utente"] if sessione["utente"] != "" else null, "csrf": sessione["csrf"]}, nuove)
	elif percorso.begins_with("/api/accesso.php"):
		if sessione.is_empty() or corpo.get("csrf") != sessione["csrf"]:
			_json(p, 419, {"ok": false, "csrf": sessione.get("csrf", "")})
		elif utenti.get(str(corpo.get("utente")).to_lower()) != corpo.get("password"):
			_json(p, 401, {"ok": false, "errore": "Credenziali non valide."})
		else:
			_sessioni.erase(cookie)
			cookie = _nuova(str(corpo["utente"]).to_lower())
			_json(p, 200, {"ok": true, "utente": _sessioni[cookie]["utente"], "csrf": _sessioni[cookie]["csrf"]}, ["Set-Cookie: S=%s; path=/; HttpOnly" % cookie])
	elif percorso.begins_with("/api/esci.php"):
		_sessioni.erase(cookie)
		_json(p, 200, {"ok": true}, ["Set-Cookie: S=deleted; Max-Age=0; path=/"])
	elif sessione.get("utente", "") == "":
		_json(p, 401, {"ok": false})
	elif percorso.contains("/aurora-pacific-3d/scene/scene.txt"):
		_json(p, 404 if scene.is_empty() else 200, {"scene": scene} if not scene.is_empty() else {})
	elif percorso.contains("azione=studio.pubblicate"):
		_json(p, 200, {"ok": true, "missioni": studio.map(func(m: Dictionary) -> Dictionary: return m["capo"])})
	elif percorso.contains("azione=studio.pubblicata"):
		var chiesta: int = int(percorso.get_slice("id=", 1))
		var trovate: Array[Dictionary] = studio.filter(func(m: Dictionary) -> bool: return m["capo"]["id"] == chiesta)
		if trovate.is_empty():
			_json(p, 404, {"ok": false})
		else:
			_json(p, 200, {"ok": true, "documento": trovate[0]["documento"], "versione": 1})
	elif percorso.contains("azione=giochi.salvataggio"):
		var s: Dictionary = carriere.get(sessione["utente"], {"dati": null, "giro": 0})
		_json(p, 200, {"ok": true, "dati": s["dati"], "giro": s["giro"]})
	elif percorso.contains("azione=giochi.salva"):
		var s: Dictionary = carriere.get(sessione["utente"], {"dati": null, "giro": 0})
		if intestazioni.get("x-csrf-token") != sessione["csrf"]:
			_json(p, 419, {"ok": false})
		elif int(corpo.get("giro", -1)) != s["giro"]:
			_json(p, 200, {"ok": true, "salvato": false, "dati": s["dati"], "giro": s["giro"]})
		else:
			carriere[sessione["utente"]] = {"dati": corpo["dati"], "giro": s["giro"] + 1}
			_json(p, 200, {"ok": true, "salvato": true, "giro": s["giro"] + 1})
	elif percorso.contains("azione=giochi.punteggio"):
		if intestazioni.get("x-csrf-token") != sessione["csrf"]:
			_json(p, 419, {"ok": false})
		else:
			var prima: Variant = record.get(sessione["utente"])
			record[sessione["utente"]] = corpo["punti"] if prima == null else maxf(prima, corpo["punti"])
			_json(p, 200, {"ok": true, "record": record[sessione["utente"]], "nuovo_record": prima == null or corpo["punti"] > prima}.merged(_classifica(sessione["utente"], 5)))
	elif percorso.contains("azione=giochi.classifica"):
		_json(p, 200, {"ok": true}.merged(_classifica(sessione["utente"], 10)))
	else:
		_json(p, 404, {"ok": false})


# come giochi_classifica() del sito: dal più alto, e il numero di chi guarda
func _classifica(chi: String, quanti: int) -> Dictionary:
	var nomi: Array = record.keys()
	nomi.sort_custom(func(a: String, b: String) -> bool: return record[a] > record[b])
	return {"righe": nomi.slice(0, quanti).map(func(n: String) -> Dictionary: return {"id": n.hash(), "nome": n.capitalize(), "punti": record[n], "partite": 1}),
		"mio": record.get(chi)}


func _nuova(utente: String) -> String:
	var cookie: String = "c%08x%08x" % [randi(), randi()]
	_sessioni[cookie] = {"utente": utente, "csrf": "g%08x" % randi()}
	cookie_dati.append(cookie)
	return cookie


func _json(p: StreamPeerTCP, codice: int, dati: Dictionary, altre: Array = []) -> void:
	_manda(p, codice, JSON.stringify(dati), altre)


func _manda(p: StreamPeerTCP, codice: int, corpo: String, altre: Array = []) -> void:
	var byte: PackedByteArray = corpo.to_utf8_buffer()
	var testa: PackedStringArray = ["HTTP/1.1 %d X" % codice, "Content-Type: application/json", "Content-Length: %d" % byte.size(), "Connection: close"]
	testa.append_array(altre)
	p.put_data(("\r\n".join(testa) + "\r\n\r\n").to_utf8_buffer() + byte)
