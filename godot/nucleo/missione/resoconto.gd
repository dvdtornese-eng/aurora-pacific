class_name Resoconto
extends RefCounted
## Ciò che il giocatore ha fatto in una partita, contato dagli eventi: lo leggono il debriefing e la carriera (RegoleCarriera.fine_missione).
## Conta solo ciò che è suo: un aereo finito da un gregario o dalla contraerea non è una sua vittoria.

var abbattuti: int = 0
var bombardieri: int = 0        ## quanti di quelli non erano caccia
var terra: int = 0
var navi: int = 0
var portaerei: int = 0
var colpi_a_segno: int = 0      ## pallottole su aerei e navi nemiche
var gregari_persi: int = 0      ## caccia amici caduti, per mano di chiunque


func ascolta(e: Evento, b: Battaglia) -> void:
	var io: int = b.giocatore.id
	if e.tipo == Evento.Tipo.ABBATTUTO and e.chi != io:
		var g: GruppoMissione = b.gruppi[b.gruppo_di(e.chi)]
		if g.squadra == b.giocatore.squadra:
			gregari_persi += int(g.ruolo == &"caccia")
		elif e.da == io:
			abbattuti += 1
			bombardieri += int(g.ruolo != &"caccia")
		return
	if e.da != io or not e.tipo in [Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE, Evento.Tipo.NAVE_AFFONDA, Evento.Tipo.ESPLOSIONE]:
		return
	var m: Mezzo = b.mezzo(e.chi)
	if m == null or m.squadra == b.giocatore.squadra:
		return
	match e.tipo:
		Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE:
			colpi_a_segno += 1
		Evento.Tipo.NAVE_AFFONDA:
			navi += 1
			portaerei += int((m as Nave).classe == &"portaerei")
		Evento.Tipo.ESPLOSIONE:
			terra += int(m is Installazione)


func dati(b: Battaglia) -> Dictionary:
	var d: Dictionary = {"abbattuti": abbattuti, "bombardieri": bombardieri, "terra": terra, "navi": navi, "portaerei": portaerei,
		"colpi_a_segno": colpi_a_segno, "gregari_persi": gregari_persi, "obiettivi_dinamici": b.storia.riusciti("dinamico")}
	var stelle: Array[bool] = b.storia.stelle(b)
	if not stelle.is_empty():
		d["stelle"] = stelle
	return d
