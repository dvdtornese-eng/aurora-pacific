class_name Dotazione
extends RefCounted
## I potenziamenti di chi gioca, come numeri nei dati della missione (R14):
##   giocatore.dotazione = {danno, fuoco, penetra, bombe, razzi, perdite, spinta, corazza, tracce}
## Ogni numero è un fattore (1 = di serie); «tracce» è ogni quanti colpi c'è un tracciante (0 = nessuno, assente = di serie). Il nucleo non sa da dove vengono: stessi dati e stesso seme = stessa partita.


static func numero(d: Dictionary, chiave: String) -> float:
	return clampf(float(d.get(chiave, 1.0)), 0.25, 3.0)


## sull'aereo appena messo (o riparato): armi migliori o senza traccianti, serbatoio, corazza, ordigni
static func monta(d: Dictionary, a: Aereo, armi: Armi) -> void:
	if d.is_empty():
		return
	var dn: Danni = a.danni as Danni
	var danno: float = numero(d, "danno")
	var fuoco: float = numero(d, "fuoco")
	var penetra: float = numero(d, "penetra")
	var tracce: int = int(d.get("tracce", -1))
	if danno != 1.0 or fuoco != 1.0 or penetra != 1.0 or tracce >= 0:
		for g: Armi.Gruppo in dn.armamento.gruppi:
			g.arma = armi.variante(g.arma, danno, fuoco, penetra, tracce)
		for t: Armi.Torretta in dn.armamento.torrette:
			t.arma = armi.variante(t.arma, danno, fuoco, penetra, tracce)
	dn.tenuta = numero(d, "perdite")
	dn.sconto *= numero(d, "corazza")
	a.potenza_bombe = numero(d, "bombe")
	a.potenza_razzi = numero(d, "razzi")
