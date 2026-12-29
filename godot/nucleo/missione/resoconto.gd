class_name Resoconto
extends RefCounted
## Ciò che il giocatore ha fatto in una partita, contato dagli eventi: lo leggono il debriefing e la carriera (RegoleCarriera.fine_missione).
## Conta solo ciò che è suo: un aereo finito da un gregario o dalla contraerea non è una sua vittoria.

var abbattuti: int = 0
var miei: Dictionary[int, bool] = {}          ## id dei nemici abbattuti da lui: dice se fra loro c'è un asso
var bombardieri: int = 0        ## quanti di quelli non erano caccia
var terra: int = 0
var navi: int = 0
var portaerei: int = 0
var colpi_a_segno: int = 0      ## pallottole su aerei e navi nemiche
var appontaggi: int = 0         ## cavi presi
var atterraggi: int = 0         ## toccate su una pista (un rimbalzo non conta due volte)
var schianti: int = 0           ## contro il mare o il terreno senza essere già stato abbattuto
var _ha_toccato: bool = false   ## finché non ridecolla, un altro tocco è un rimbalzo
var _caduto: bool = false
var sganciate: int = 0          ## bombe, razzi e siluri partiti dal suo aereo
var a_bersaglio: int = 0        ## quanti di quelli hanno preso una nave o un bersaglio a terra
var gregari_persi: int = 0      ## caccia amici caduti, per mano di chiunque
var vittorie: Dictionary[int, int] = {}      ## id di un amico → nemici che ha abbattuto lui
var lanciati: Dictionary[int, bool] = {}     ## id di chi si è lanciato: il paracadute si è aperto


## ciò che fa lui a un mezzo (Evento.da = giocatore, Evento.chi = il mezzo)
const SUOI: Array[Evento.Tipo] = [Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE, Evento.Tipo.NAVE_AFFONDA, Evento.Tipo.ESPLOSIONE,
	Evento.Tipo.SCOPPIO_BOMBA, Evento.Tipo.SILURO_A_SEGNO]


func ascolta(e: Evento, b: Battaglia) -> void:
	var io: int = b.giocatore.id
	if e.tipo == Evento.Tipo.ABBATTUTO and e.chi != io:
		var g: GruppoMissione = b.gruppi[b.gruppo_di(e.chi)]
		if g.squadra == b.giocatore.squadra:
			gregari_persi += int(g.ruolo == &"caccia")
		elif e.da == io:
			abbattuti += 1
			miei[e.chi] = true
			bombardieri += int(g.ruolo != &"caccia")
		elif e.da >= 0:
			vittorie[e.da] = vittorie.get(e.da, 0) + 1
		return
	if e.tipo == Evento.Tipo.PARACADUTE:
		lanciati[e.chi] = true
		return
	if e.tipo == Evento.Tipo.SGANCIO:
		sganciate += int(e.chi == io)
		return
	if e.chi == io:
		_come_vola(e)
	if e.da != io or not e.tipo in SUOI:
		return
	var m: Mezzo = b.mezzo(e.chi)
	if m == null or m.squadra == b.giocatore.squadra:
		return
	match e.tipo:
		Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE:
			colpi_a_segno += 1
		Evento.Tipo.SCOPPIO_BOMBA, Evento.Tipo.SILURO_A_SEGNO:
			a_bersaglio += int(e.forza > 0.0)       # 0 = non è scoppiato
		Evento.Tipo.NAVE_AFFONDA:
			navi += 1
			portaerei += int((m as Nave).classe == &"portaerei")
		Evento.Tipo.ESPLOSIONE:
			terra += int(m is Installazione)


## atterraggi, appontaggi e schianti del suo aereo
func _come_vola(e: Evento) -> void:
	match e.tipo:
		Evento.Tipo.DECOLLO:
			_ha_toccato = false
		Evento.Tipo.AGGANCIO:
			appontaggi += int(not _ha_toccato)
			_ha_toccato = true
		Evento.Tipo.TOCCO:
			if e.nome == &"pista":      # sul ponte conta il cavo preso, non il tocco
				atterraggi += int(not _ha_toccato)
				_ha_toccato = true
		Evento.Tipo.ABBATTUTO:
			_caduto = true
		Evento.Tipo.SCHIANTO_MARE, Evento.Tipo.SCHIANTO_TERRA:
			schianti += int(not _caduto)
			_caduto = true


func dati(b: Battaglia) -> Dictionary:
	var d: Dictionary = {"abbattuti": abbattuti, "bombardieri": bombardieri, "terra": terra, "navi": navi, "portaerei": portaerei,
		"appontaggi": appontaggi, "atterraggi": atterraggi, "schianti": schianti,
		"colpi_a_segno": colpi_a_segno, "sganciate": sganciate, "a_bersaglio": a_bersaglio, "gregari_persi": gregari_persi, "obiettivi_dinamici": b.storia.riusciti("dinamico")}
	d["compagni"] = compagni(b)
	if b.infinita != null:
		d["infinita"] = b.infinita.resoconto()
	var stelle: Array[bool] = b.storia.stelle(b)
	if not stelle.is_empty():
		d["stelle"] = stelle
	return d


## com'è andata agli amici che volavano sul suo stesso aereo: { gruppo, posto, abbattuti, vivo, salvo (si è lanciato) }. Chi la missione
## non ha mai messo in volo non c'è. La carriera ne ricorda qualcuno (Compagni)
func compagni(b: Battaglia) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for g: GruppoMissione in b.elenco:
		if g.squadra != b.giocatore.squadra or not g.in_volo:
			continue
		for k: int in g.membri.size():
			var a: Aereo = g.membri[k]
			if a != b.giocatore and a.tipo == b.giocatore.tipo:
				r.append({"gruppo": String(g.nome), "posto": k, "abbattuti": vittorie.get(a.id, 0), "vivo": a.vivo,
					"salvo": not a.vivo and (lanciati.has(a.id) or b.sta_per_lanciarsi(a.id))})
	return r
