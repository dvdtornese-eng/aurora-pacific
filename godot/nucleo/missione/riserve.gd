class_name Riserve
extends RefCounted
## Chi è caduto, affondato o distrutto torna con un mezzo nuovo: stesso nome nella missione, id nuovo. Così condizioni, segni e radio
## continuano a valere, e nessun elenco della partita cresce col tempo. Serve alle battaglie che non finiscono (Infinita).
## Si torna solo dove chi gioca non guarda: niente compare dal nulla davanti agli occhi.

const LONTANO: float = 9000.0          ## m: da qui in poi una nave o un edificio non si distingue, si può comparire ovunque
const LONTANO_ARIA: float = 3500.0     ## m: e un aereo, che a questa distanza è due punti sullo schermo
const LONTANO_VIA: float = 6000.0      ## m: chi si stava guardando può sparire solo più in là
const LARGO: float = 300.0             ## m
const PIU_IN_LA: float = 1.7
const APRE_S: float = 2.0              ## s: il volo si sta aprendo, chi c'è c'è già
const VICINO: float = 1300.0           ## m: più vicino di così non compare niente, nemmeno alle spalle
const LASCIA: float = 2600.0           ## m: e chi è più vicino di così non viene tolto, anche se non lo si vede: potrebbe essere in coda a chi gioca
const RIFATTO: float = 5000.0          ## m: un edificio torna in piedi solo se chi gioca è ben lontano. Lì accanto le macerie le ha viste adesso
const VISTA: float = 0.35              ## coseno: più di lato di così è fuori dallo schermo
const PROVE: int = 9                   ## posti provati ogni volta, si tiene il migliore
const SOPRA_TERRA: float = 350.0       ## m
const SOTTO_IL_TETTO: float = 250.0    ## m
const RICORDA_S: float = 30.0          ## s: per tanto un caduto può essere ancora nei pensieri di un pilota


static func fuori_vista(b: Battaglia, p: Vector3, lontano: float = LONTANO, vicino: float = VICINO) -> bool:
	var d: Vector3 = p - b.giocatore.pos
	var l: float = d.length()
	return l > lontano or (l > vicino and b.giocatore.avanti().dot(d / l) < VISTA)


## non è rimasto niente di quel gruppo: né in volo, né in caduta, né bombe in aria. Un gruppo mai entrato è pronto
static func pronto(b: Battaglia, nome: StringName) -> bool:
	var g: GruppoMissione = b.gruppi[nome]
	if not g.in_volo:
		return true
	for a: Aereo in g.membri:
		if b.aerei.has(a) or b.sta_per_lanciarsi(a.id):
			return false
	return b.ordigni_di(nome) == 0


## chi ha finito e se ne va esce davvero appena non lo si vede: un ferito inseguito per tutta la mappa tiene occupato il posto degli altri
static func congeda(b: Battaglia, nome: StringName) -> void:
	var g: GruppoMissione = b.gruppi[nome]
	for a: Aereo in g.membri.duplicate():
		if a.vivo and not g.tolto.has(a.id) and b.aerei.has(a) and fuori_vista(b, a.pos, LONTANO_VIA, LASCIA):
			b.esce(a, g)


## il gruppo ricomincia con aerei nuovi, in attesa: poi `entra`. `cambi` = ciò che cambia rispetto alla missione (quanti, tipo, esperienza…)
static func rifai(b: Battaglia, nome: StringName, cambi: Dictionary) -> void:
	var d: Dictionary = Campagna.gruppo(b._dati, nome).merged(cambi, true)
	d["in_attesa"] = true
	var g: GruppoMissione = b.gruppi[nome]
	for a: Aereo in g.membri:
		_dimentica(b, a)
	b.elenco.erase(g)
	b._metti_gruppo(d)
	b.rinnovi += 1


## un gruppo intero, che è largo `LARGO` metri per parte: nessuno deve comparire davanti agli occhi, nemmeno l'ultimo dell'ala
static func _nascosti(b: Battaglia, p: Vector3) -> bool:
	var lato: Vector3 = (p - b.giocatore.pos).cross(Vector3.UP).normalized() * LARGO
	return fuori_vista(b, p + lato, LONTANO_ARIA) and fuori_vista(b, p - lato, LONTANO_ARIA)


## a `m` metri da `centro`, arrivando dalla parte di `gradi` (bussola) con un'apertura di `largo` gradi per parte, rivolto verso il centro.
## Fra più posti prende quello che chi gioca non vede e che non gli sta addosso. Se lo vedrebbe comparire dovunque si prova più in
## là; se non basta, INF (si riprova dopo), salvo `comunque`
static func posto(b: Battaglia, centro: Vector3, m: float, gradi: float, largo: float, su: float, caso: Caso, comunque: bool = false) -> Vector3:
	var meglio: Vector3 = Vector3.ZERO
	var voto: float = -INF
	var buono: bool = false
	for k: int in PROVE * 2:
		if k == PROVE and buono:
			break
		var dir: Vector3 = Campagna.verso(gradi + caso.tra(-largo, largo))
		var p: Vector3 = centro + dir * m * caso.tra(0.9, 1.1) * (1.0 if k < PROVE else PIU_IN_LA)
		var d: float = p.distance_to(b.giocatore.pos)
		var v: float = minf(d, 6000.0) * 0.001 + (4.0 if _nascosti(b, p) else 0.0) - (50.0 if d < VICINO else 0.0) \
				- (100.0 if Compiti.piano(p, b._centro) > b._raggio * 0.95 else 0.0)
		if v > voto:
			voto = v
			meglio = p
			buono = b.secondi() < APRE_S or _nascosti(b, p)
	meglio.y = clampf(centro.y + su, b.mondo.quota_suolo(meglio.x, meglio.z) + SOPRA_TERRA, b._centro.y - SOTTO_IL_TETTO)
	return meglio if buono or comunque else Vector3.INF


static func metti(b: Battaglia, nome: StringName, p: Vector3, verso: Vector3) -> void:
	var g: GruppoMissione = b.gruppi[nome]
	g.inizio = p
	g.sq.capo.metti(p, verso, g.velocita)
	g.sq.schiera()
	for a: Aereo in g.membri:
		(a.pilota as PilotaIA).casa = p
	b.entra(nome)


## una nave nuova al posto di quella affondata. Cannoni, ponte e segni passano a lei
static func nave(b: Battaglia, nome: StringName, p: Vector3, rotta_gradi: float) -> void:
	var prima: Nave = b.per_nave[nome]
	b.navi.erase(prima)
	b._gruppo_di.erase(prima.id)
	var d: Dictionary = Campagna.gruppo(b._dati, nome)
	b._metti_nave(d.merged({"pos": [p.x, 0.0, p.z], "rotta": rotta_gradi, "insegna": _prossimo_nome(d.get("nomi", []), prima.insegna)}, true))
	b.rinnovi += 1
	var n: Nave = b.per_nave[nome]
	for x: Batteria in b.batterie:
		if x.a_bordo == prima:
			x.a_bordo = n
			x.vivo = true
			x.pos = n.pos + n.assetto * x.scarto
	for x: Ponte in b.ponti:
		if x.nave == prima:
			x.nave = n
			x.aggiorna()


## chi arriva al posto di una nave affondata è un'altra nave, con un altro nome: rivedere la Akagi appena mandata a fondo direbbe che è tutto finto
static func _prossimo_nome(nomi: Array, era: String) -> String:
	for k: int in nomi.size():
		if (nomi[k] as String).to_upper() == era:
			return (nomi[(k + 1) % nomi.size()] as String).to_upper()
	return era


## una cosa a terra ricostruita: il fuoco si spegne, la rovina lascia il posto all'edificio
static func terra(b: Battaglia, nome: StringName) -> void:
	var prima: Installazione = b.installazioni[nome]
	b.evento(Evento.Tipo.INCENDIO, prima.pos, prima.id).forza = 0.0
	b.altri.erase(prima)
	b._gruppo_di.erase(prima.id)
	if prima is Batteria:                     # un cannone torna com'era: acceso se lo era
		b.batterie.erase(prima)
		for d: Dictionary in b._dati["contraerea"]:
			if d["id"] == String(nome):
				b._metti_batteria(d)
				b.batterie[-1].accesa = (prima as Batteria).accesa
				b.batterie[-1].fermata = (prima as Batteria).fermata
				b.batterie[-1].a_tutti = (prima as Batteria).a_tutti
	else:
		for d: Dictionary in b._dati["bersagli"]:
			if d["id"] == String(nome):
				b._metti_installazione(d)
	b.rinnovi += 1


## toglie quell'aereo da ogni tabella della partita. Resta un poco fra i congedati, perché un pilota potrebbe averlo ancora in mente
static func _dimentica(b: Battaglia, a: Aereo) -> void:
	for t: Dictionary in [b._per_id, b._gruppo_di, b._carichi, b._lancio, b._fumo_detto, b._condannati, b._in_fila, b.colpi.fattori, b.colpi.duri, b.colpi.duri_caccia,
			b.conto.lanciati, b.conto.vittorie]:
		t.erase(a.id)
	b.congedati.append(a)
	b.congedati_al.append(b.passo_n)


## chi non serve più a nessuno si libera: un pilota ricorda gli altri e gli altri lui, e senza sciogliere il nodo la memoria resta occupata
static func libera(chi: Array[Aereo], quando: Array[int], fino_a: int) -> void:
	while not chi.is_empty() and quando[0] <= fino_a:
		chi[0].pilota = null
		chi.remove_at(0)
		quando.remove_at(0)
