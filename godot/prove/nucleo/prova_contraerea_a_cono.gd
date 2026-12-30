extends Prova
## La contraerea della Battaglia aperta ha una forma: un cono sopra ogni nave e ogni cannone, che li segue. Dentro il fuoco è pieno, allontanandosi
## cala, sopra il tetto e sotto la quota minima non c'è. Nello stesso punto si trova sempre la stessa intensità.

const MIGLIO: float = 0.3048 * 1000.0      ## mille piedi in metri


## la Battaglia aperta con una sola nave che spara; `altre`: copie della stessa accanto, a 500 m
func _con_una(altre: int = 0) -> Battaglia:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"seme": 7, "aereo": "f6f"}), 3)
	b.sorpresa = false
	var una: Nave = null
	for n: Nave in b.navi:
		if una == null and n.classe == &"portaerei" and n.squadra != b.giocatore.squadra:
			una = n
	b.batterie.clear()
	b.navi.clear()
	b.navi.append(una)
	for i: int in altre:
		var n := Nave.new()
		n.id = 9000 + i
		n.tipo = una.tipo
		n.classe = una.classe
		n.squadra = una.squadra
		n.assetto = una.assetto
		n.pos = una.pos + Vector3(0.0, 0.0, 500.0 * float(i + 1))
		b.navi.append(n)
	return b


## scoppi al secondo con chi gioca fermo a `dove` dalla nave
func _scoppi(b: Battaglia, dove: Vector3, secondi: float = 20.0) -> float:
	var prima: int = 0
	for i: int in int((secondi + 4.0) / Partita.DT):
		if i == int(4.0 / Partita.DT):          # i primi secondi: arrivano quelli già in volo
			prima = b.fuoco_bordo.scoppiati
		b.giocatore.pos = b.navi[0].pos + dove
		b.giocatore.vel = Vector3(0.0, 0.0, -110.0)
		b.eventi.clear()
		b.fuoco_bordo.passo(Partita.DT, b)
		b.passo_n += 1
	return float(b.fuoco_bordo.scoppiati - prima) / secondi


func prova_il_cono_sopra_la_nave() -> void:
	var b: Battaglia = _con_una()
	verifica(b.tetto_scoppi > 2400.0 and b.tetto_scoppi < 2500.0, "nella Battaglia aperta il tetto è a 8.000 piedi (%.0f m)" % b.tetto_scoppi)
	var sopra: float = _scoppi(b, Vector3(0.0, MIGLIO * 3.0, 0.0))
	verifica(sopra >= 8.0 and sopra <= 9.3, "sopra la nave fino a nove scoppi al secondo (%.1f)" % sopra)
	for caso: Array in [[1.0, 240.0, 330.0], [3.0, 740.0, 850.0]]:        # migliaia di piedi, m dentro, m fuori
		var h: float = MIGLIO * float(caso[0])
		verifica(FuocoDiBordo.cono(Vector3.ZERO, Vector3(float(caso[1]), h, 0.0)) > 0.99, "a %d.000 piedi il cono è largo %d m per lato" % [caso[0], caso[1]])
		verifica(FuocoDiBordo.cono(Vector3.ZERO, Vector3(float(caso[2]), h, 0.0)) < 0.97, "e non di più")
	var a_mille: float = _scoppi(b, Vector3(1000.0, 500.0, 0.0))
	verifica(a_mille >= sopra * 0.42 and a_mille <= sopra * 0.58, "a 1 km dalla nave circa la metà (%.1f contro %.1f)" % [a_mille, sopra])
	var al_bordo: float = _scoppi(b, Vector3(2000.0, 500.0, 0.0))
	verifica(al_bordo >= 1.0 and al_bordo <= 2.0, "al bordo uno o due al secondo (%.1f)" % al_bordo)
	var via: float = _scoppi(b, Vector3(2450.0, 500.0, 0.0))
	verifica(via <= 0.3, "a 2,5 km quasi nulla (%.1f)" % via)


func prova_cala_con_regolarita() -> void:
	for h: float in [200.0, 600.0, 1200.0, 2000.0]:
		var prima: float = 1.0
		for m: int in range(0, 2600, 50):
			var f: float = FuocoDiBordo.cono(Vector3.ZERO, Vector3(float(m), h, 0.0))
			verifica(f <= prima + 0.0001 and prima - f < 0.14, "a %d m di quota e %d di distanza: mai più fitto allontanandosi, mai un salto (%.2f dopo %.2f)" % [int(h), m, f, prima])
			prima = f


func prova_fra_la_quota_minima_e_il_tetto() -> void:
	var b: Battaglia = _con_una()
	uguale(_scoppi(b, Vector3(0.0, 120.0, 0.0)), 0.0, "sotto i 500 piedi niente scoppi")
	verifica(b.fuoco_bordo.sparati > 100, "ma le mitragliere sì (%d colpi)" % b.fuoco_bordo.sparati)
	var piena: float = _scoppi(b, Vector3(0.0, MIGLIO * 6.0, 0.0))
	var rada: float = _scoppi(b, Vector3(0.0, MIGLIO * 7.6, 0.0))
	verifica(rada > 0.5 and rada < piena * 0.6, "sopra i 6.500 piedi più radi (%.1f contro %.1f)" % [rada, piena])
	uguale(_scoppi(b, Vector3(0.0, MIGLIO * 8.3, 0.0)), 0.0, "sopra gli 8.000 piedi niente")


func prova_stesso_punto_stessa_intensita() -> void:
	var b: Battaglia = _con_una()
	var letti: Array[float] = []
	for giro: int in 5:
		letti.append(_scoppi(b, Vector3(900.0, 600.0, 0.0), 10.0))
		_scoppi(b, Vector3(0.0, 900.0, 0.0), 2.0)
	verifica(letti.max() - letti.min() <= 0.6, "tornando nello stesso punto il fuoco è lo stesso (%s)" % str(letti))


## la nave si sposta e il cono con lei
func prova_il_cono_segue_la_nave() -> void:
	var b: Battaglia = _con_una()
	var fermo: Vector3 = b.navi[0].pos + Vector3(0.0, 600.0, 0.0)
	var prima: float = _scoppi(b, Vector3(0.0, 600.0, 0.0))
	b.navi[0].pos += Vector3(2000.0, 0.0, 0.0)
	var dopo: float = _scoppi(b, fermo - b.navi[0].pos)
	verifica(dopo < prima * 0.3, "dove la nave non c'è più il fuoco si dirada (%.1f dopo %.1f)" % [dopo, prima])


func prova_piu_navi_si_sommano_fino_a_un_tetto() -> void:
	var una: float = _scoppi(_con_una(), Vector3(1200.0, 500.0, 0.0))
	var tre: float = _scoppi(_con_una(2), Vector3(1200.0, 500.0, 0.0))
	verifica(tre > una * 1.1, "più navi vicine, più fuoco (%.1f contro %.1f)" % [tre, una])
	var in_mezzo: float = _scoppi(_con_una(6), Vector3(1000.0, 500.0, 0.0))
	verifica(in_mezzo <= FuocoDiBordo.CONO_SCOPPI * 0.8, "ma di fianco a sei navi resta meno fitto che sopra una (%.1f)" % in_mezzo)
	verifica(_scoppi(_con_una(6), Vector3(0.0, 900.0, 0.0)) <= FuocoDiBordo.CONO_SCOPPI * 1.05, "ma mai oltre nove al secondo")


## i pezzi della missione stanno nello stesso conto: tutti insieme, nella partita vera, non passano il tetto di quantità né quello di quota
func prova_nella_partita_vera() -> void:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"seme": 7, "aereo": "f6f"}), 3)
	b.sorpresa = false
	var loro: Nave = null
	for n: Nave in b.navi:
		if n.classe == &"portaerei" and n.squadra != b.giocatore.squadra and loro == null:
			loro = n
	for x: Batteria in b.batterie:
		x.accesa = true
	var attorno: int = 0
	var alti: int = 0
	var bassi: int = 0
	for i: int in 40 * 60:
		b.eventi.clear()
		b.giocatore.metti(loro.pos + Vector3(0.0, 900.0, 0.0), Vector3.FORWARD, 110.0)
		(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
		for a: Aereo in b.aerei:
			if a != b.giocatore:
				a.pos.y = 6000.0          # nessun altro sotto tiro: si conta solo ciò che arriva a chi gioca
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SCOPPIO_FLAK:
				var q: float = Batteria.sopra_il_suolo(b.mondo, e.pos)
				alti += int(q > b.tetto_scoppi + 0.5)
				bassi += int(q < b.quota_scoppi - 0.5)
				attorno += int(e.pos.distance_to(b.giocatore.pos) < 700.0 and i > 600)
	uguale([bassi, alti], [0, 0], "nessuno scoppio sotto la quota minima o sopra il tetto")
	verifica(attorno / 30.0 >= 7.0 and attorno / 30.0 <= 10.5, "sopra la portaerei circa nove al secondo in tutto (%.1f)" % (attorno / 30.0))
