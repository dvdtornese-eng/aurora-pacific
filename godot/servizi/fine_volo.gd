class_name FineVolo
extends RefCounted
## Un volo entra nella carriera appena finisce, una volta sola: chiudere il gioco nei secondi dopo, o lasciare la rivista
## della giocata, non lo perde. Il volo ancora in corso è messo da parte ogni tanto: se il gioco si chiude a metà (scheda
## chiusa, app tolta dal telefono) al menu dopo conta lo stesso, come «volo lasciato», come faceva il gioco di prima.

const NOME: String = "volo_sospeso.json"
const OGNI_S: float = 15.0


## ciò che la carriera vuole sapere di una partita (RegoleCarriera.fine_missione); `resoconto` è quello della partita
static func dati(p: Partita, missione: Dictionary, resoconto: Dictionary) -> Dictionary:
	var id: String = str(missione.get("id", ""))
	var d: Dictionary = {"missione": "" if Modi.ha(StringName(id)) else id, "vinta": p.esito == &"vittoria", "finito": p.esito != &"abbandono",
		"secondi": p.secondi(), "difficile": str(missione.get("difficolta", Impostazioni.leggi("gioco/difficolta"))) == "difficile",
		"volte_abbattuto": int(p.giocatore != null and not p.giocatore.vivo)}
	if p.giocatore != null:
		d["aereo"] = String(p.giocatore.tipo)
	if d["vinta"]:   # nelle missioni vincere è riuscire l'obiettivo della prima stella: vale anche se la partita non dice le stelle
		d["stelle"] = [true, false, false]
	d.merge(resoconto, true)
	d["asso"] = AssiNemici.preso(p)
	return d


## conta il volo finito → { dati, resoconto, rapporto, ondate (-1 = non è la sopravvivenza), infinita ({} = non è la battaglia
## aperta) }. La seconda volta torna ciò che è uscito la prima, senza contare di nuovo
static func conta(p: Partita, missione: Dictionary) -> Dictionary:
	if p.has_meta(&"contata"):
		return p.get_meta(&"contata")
	var resoconto: Dictionary = p.resoconto()
	var d: Dictionary = dati(p, missione, resoconto)
	var esito: Dictionary = d.duplicate()
	esito["partita"] = p
	esito["dati_missione"] = missione
	var rapporto: Dictionary = Archivio.fine_missione(esito)
	var fatto: Dictionary = {"dati": d, "resoconto": resoconto, "rapporto": rapporto, "ondate": -1, "infinita": {}}
	var id: String = str(missione.get("id", ""))
	if id == "sopravvivenza":
		var s: Dictionary = _ondate(p, missione, resoconto)
		fatto["ondate"] = s["onda"]
		if rapporto.get("contato", false):
			var primati: Dictionary = Archivio.fine_sopravvivenza(s)
			rapporto["primato"] = primati["record"]
			rapporto["primato_di_oggi"] = primati["oggi"]
			rapporto["punti_ondate"] = s["punti"]
	elif id == "atollo":
		fatto["infinita"] = resoconto.get("infinita", {"punti": 0, "episodi": 0})
		if rapporto.get("contato", false):
			rapporto["primato"] = Archivio.fine_infinita(fatto["infinita"])
	p.set_meta(&"contata", fatto)
	butta()
	return fatto


## la sopravvivenza ha i suoi punti e la sua classifica, con le regole del gioco di prima
static func _ondate(p: Partita, missione: Dictionary, resoconto: Dictionary) -> Dictionary:
	# senza nominare la battaglia: questo file si legge all'apertura, e il suo nome ne porterebbe dietro tutto il codice
	var storia: Variant = p.get("storia")
	var ondate: int = 0 if storia == null else ModoSopravvivenza.vinte(storia.scattati)
	var scelte: Dictionary = missione.get("scelte", {})
	var sfida: String = scelte.get("sfida", "")
	return {"punti": ModoSopravvivenza.punti(resoconto, ondate, sfida), "onda": ondate,
		"aereo": String(p.giocatore.tipo) if p.giocatore != null else "", "giorno": scelte.get("giorno", ""), "sfida": sfida}


## accanto alla carriera di questo dispositivo; "" = qui non si salva niente (le prove dello studio)
static func _percorso() -> String:
	var s: ServizioConto = Archivio.conto()
	var qui: ServizioLocale = (s as ServizioTornil).locale if s is ServizioTornil else s as ServizioLocale
	return "" if qui == null else qui.accanto(NOME)


## mette da parte il volo in corso (dalla pausa e ogni tanto). Non nella rivista, né se è già finito
static func sospendi(p: Partita, missione: Dictionary) -> void:
	if p == null or p.finita or p.has_meta(&"contata") or Sessione.in_ripresa() or p.secondi() < RegoleCarriera.VOLO_MINIMO_S:
		return
	if str(missione.get("id", "")) == "scuola":   # come nel gioco di prima: la scuola lasciata a metà non è un volo
		return
	var dove: String = _percorso()
	if dove == "":
		return
	var resoconto: Dictionary = p.resoconto()
	var d: Dictionary = dati(p, missione, resoconto)
	d.merge({"finito": false, "vinta": false}, true)
	for k: String in ["stelle", "compagni", "infinita"]:
		d.erase(k)
	var s: Dictionary = {"conto": Archivio.conto().nome(), "dati": d}
	var id: String = str(missione.get("id", ""))
	if id == "sopravvivenza":
		s["sopravvivenza"] = _ondate(p, missione, resoconto)
	elif id == "atollo":
		s["infinita"] = resoconto.get("infinita", {"punti": 0, "episodi": 0})
	var f: FileAccess = FileAccess.open(dove, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(s))


## il volo in corso non va più contato: è finito, o è stato lasciato dalla pausa (che lo dice: i progressi si perdono)
static func butta() -> void:
	var dove: String = _percorso()
	if dove != "" and FileAccess.file_exists(dove):
		DirAccess.remove_absolute(dove)


## al menu: conta il volo rimasto a metà la volta prima. Vero se è entrato nella carriera
static func recupera() -> bool:
	var dove: String = _percorso()
	if dove == "" or not FileAccess.file_exists(dove):
		return false
	var letto: JSON = JSON.new()
	var buono: bool = letto.parse(FileAccess.get_file_as_string(dove)) == OK
	DirAccess.remove_absolute(dove)
	if not buono or not letto.data is Dictionary:
		return false
	var s: Dictionary = letto.data
	# di un altro account (nel frattempo se n'è usato un altro): non si mescola
	if not s.get("dati") is Dictionary or s.get("conto", "") != Archivio.conto().nome():
		return false
	if not Archivio.fine_missione(s["dati"]).get("contato", false):
		return false
	if s.get("sopravvivenza") is Dictionary:
		Archivio.fine_sopravvivenza(s["sopravvivenza"])
	if s.get("infinita") is Dictionary:
		Archivio.fine_infinita(s["infinita"])
	return true
