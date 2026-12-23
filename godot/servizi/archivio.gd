class_name Archivio
extends RefCounted
## L'unica porta del gioco verso carriera e conto. Niente autoload: nasce alla prima richiesta e non aspetta mai la rete.
## Chi mostra il conto o la carriera ascolta Archivio.conto().stato_cambiato e .carriera_cambiata.

static var _conto: ServizioConto = null
static var _contata: WeakRef = null


static func conto() -> ServizioConto:
	if _conto == null:
		var t: ServizioTornil = ServizioTornil.new()
		if t.chiamate.pubblico:
			apri(ServizioLocale.new())
		else:
			apri(t)
	return _conto


## sostituisce il servizio (le prove: cartella loro e server finto su questo computer)
static func apri(servizio: ServizioConto) -> void:
	chiudi()
	_conto = servizio
	if servizio is ServizioTornil and (servizio as ServizioTornil).chiamate.web:
		servizio.riprendi()


static func chiudi() -> void:
	if _conto != null:
		_conto.chiudi()
	_conto = null
	_contata = null


## il pilota per menu, hangar e debriefing
static func pilota() -> Dictionary:
	var c: Dictionary = conto().leggi_carriera()
	var p: Dictionary = {}
	for k: String in Carriera.CONTATORI:
		p[k] = c[k]
	p["nome"] = c["pilota"]["nome"]
	p["nominativo"] = c["pilota"]["nominativo"]
	p["grado"] = RegoleCarriera.grado(c)
	p["grado_nome"] = RegoleCarriera.NOMI_GRADO[p["grado"]]
	p["medaglie"] = c["medaglie"]
	var blocco: Dictionary = c.get(DocumentoCarriera.CHIAVE, {})
	p["aerei"] = RegoleOfficina.miei(c)
	p["aereo"] = blocco.get("aereo", "")
	return p


## di una missione della campagna («op3-m1»): { stelle [3], volte, riuscite, tempo (secondi, 0 = mai) }
static func missione(chiave: String) -> Dictionary:
	var m: Dictionary = RegoleCarriera.missioni(conto().leggi_carriera()).get(chiave, {})
	return {"stelle": m.get("stelle", [0, 0, 0]), "volte": m.get("volte", 0), "riuscite": m.get("riuscite", 0), "tempo": m.get("tempo", 0)}


## chi volerà col giocatore in questa missione (Compagni.assegna su una copia: non scrive niente)
static func compagni(dati_missione: Dictionary) -> Array[Dictionary]:
	return Compagni.assegna(conto().leggi_carriera(), dati_missione)


## la squadriglia per il libretto: { vivi, caduti }
static func squadriglia(parte: String) -> Dictionary:
	return Compagni.elenco(conto().leggi_carriera(), parte)


## un volo finito: punti, stelle, medaglie, promozione (vedi RegoleCarriera.fine_missione). Con «partita» in `esito`
## la stessa partita non si conta due volte
static func fine_missione(esito: Dictionary) -> Dictionary:
	var c: Dictionary = conto().leggi_carriera()
	var partita: Object = esito.get("partita")
	if partita != null and _contata != null and _contata.get_ref() == partita:
		return RegoleCarriera.fine_missione(c, {"finito": false})
	var rapporto: Dictionary = RegoleCarriera.fine_missione(c, esito)
	if rapporto["contato"]:
		if partita != null:
			_contata = weakref(partita)
		conto().scrivi_carriera(c)
	return rapporto


## una partita di sopravvivenza, dopo fine_missione: {punti, onda, aereo, giorno, sfida}. I primati fatti: vedi RegoleCarriera.sopravvivenza
static func fine_sopravvivenza(esito: Dictionary) -> Dictionary:
	var c: Dictionary = conto().leggi_carriera()
	var primati: Dictionary = RegoleCarriera.sopravvivenza(c, esito)
	conto().scrivi_carriera(c)
	return primati


## una battaglia infinita, dopo fine_missione: {punti, episodi}. Vero se è il primato
static func fine_infinita(esito: Dictionary) -> bool:
	var c: Dictionary = conto().leggi_carriera()
	var primato: bool = RegoleCarriera.infinita(c, esito)
	conto().scrivi_carriera(c)
	return primato


## {partite, record, episodi}: quanto si è fatto finora nella battaglia infinita
static func infinita() -> Dictionary:
	return (conto().leggi_carriera().get(DocumentoCarriera.CHIAVE, {}) as Dictionary).get("infinita", {"partite": 0, "record": 0, "episodi": 0})


## {partite, record, onda}: quanto si è resistito finora
static func sopravvivenza() -> Dictionary:
	return conto().leggi_carriera()["sopravvivenza"]


static func cambia_pilota(nome: String, nominativo: String) -> void:
	var c: Dictionary = conto().leggi_carriera()
	var nuovo: Dictionary = {"nome": Carriera.pulisci_testo(nome, Carriera.NOME_MAX),
		"nominativo": Carriera.maiuscolo(Carriera.pulisci_testo(nominativo, Carriera.NOMINATIVO_MAX))}
	if nuovo != c["pilota"]:
		c["pilota"] = nuovo
		c["agg"] = _adesso_ms()
		conto().scrivi_carriera(c)


## l'aereo scelto nell'hangar (sta a parte da quello del gioco web, che non conosce gli aerei nuovi)
static func scegli_aereo(id: String) -> void:
	var c: Dictionary = conto().leggi_carriera()
	var blocco: Dictionary = c.get_or_add(DocumentoCarriera.CHIAVE, {"f": DocumentoCarriera.FORMATO_GODOT})
	if blocco.get("aereo", "") != id:
		blocco["aereo"] = id
		blocco["agg"] = _adesso_ms()
		conto().scrivi_carriera(c)


# ---- officina (RegoleOfficina): ogni cambiamento si salva subito ----

## la carriera per leggere l'officina: saldo, acquisti, scelte
## la carriera con la sua officina; insieme si legge se è accesa la fase di prova «tutto sbloccato»
static func officina() -> Dictionary:
	RegoleOfficina.prova_tutto = Impostazioni.leggi("gioco/tutto_sbloccato")
	return conto().leggi_carriera()


static func cambia_firma(testo: String) -> void:
	var c: Dictionary = conto().leggi_carriera()
	RegoleOfficina.cambia_firma(c, testo, _adesso_ms())
	conto().scrivi_carriera(c)


static func compra(chiave: String) -> bool:
	var c: Dictionary = conto().leggi_carriera()
	if not RegoleOfficina.compra(c, chiave):
		return false
	conto().scrivi_carriera(c)
	return true


static func monta(id: String, campo: String, valore: Variant) -> bool:
	var c: Dictionary = conto().leggi_carriera()
	if not RegoleOfficina.monta(c, id, campo, valore, _adesso_ms()):
		return false
	conto().scrivi_carriera(c)
	return true


static func cambia_casco(quale: String) -> bool:
	var c: Dictionary = conto().leggi_carriera()
	if not RegoleOfficina.cambia_casco(c, quale, _adesso_ms()):
		return false
	conto().scrivi_carriera(c)
	return true


static func scegli_pilota(quale: String) -> bool:
	var c: Dictionary = conto().leggi_carriera()
	if not RegoleOfficina.scegli_pilota(c, quale, _adesso_ms()):
		return false
	conto().scrivi_carriera(c)
	return true


static func _adesso_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)
