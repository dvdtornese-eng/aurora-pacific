class_name Allarme
extends RefCounted
## L'allarme aereo: una formazione con bombe o siluri arriva vicino a ciò che deve colpire, e lì suonano le sirene. Una volta per ondata,
## per tutte e due le parti e in ogni missione. Non cambia niente nella partita: è solo un evento, lo suona l'audio.

const ENTRO: float = 6000.0            ## m sul piano
const OGNI: int = 15                   ## passi
const ATTACCHI: Array[String] = ["bombarda", "picchiata", "silura"]


static func passo(b: Battaglia) -> void:
	if b.passo_n % OGNI != 0:
		return
	for g: GruppoMissione in b.elenco:
		if g.allarme or not g.in_volo or g.via or not ATTACCHI.has(g.compito.get("tipo", "")):
			continue
		var capo: Aereo = g.primo()
		if capo == null:
			continue
		for nome: String in g.compito.get("bersagli", []):
			var m: Mezzo = b.bersaglio(StringName(nome))
			if m == null or not m.vivo or m.squadra == g.squadra or Compiti.piano(m.pos, capo.pos) > ENTRO:
				continue
			g.allarme = true
			var e: Evento = b.evento(Evento.Tipo.ALLARME, m.pos, m.id, capo.id)
			e.nome = &"nave" if m is Nave else &"base"
			e.forza = g.vivi()
			break
