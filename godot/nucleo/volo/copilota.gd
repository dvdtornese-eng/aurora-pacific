class_name Copilota
extends RefCounted
## Porta l'aereo mentre chi gioca sta a una torretta o al traguardo di puntamento (R19): tiene la quota di quando ci si è alzati, passa sui
## bersagli che la missione chiede, se non ce ne sono segue la formazione, e non esce dalla zona. Muove gli stessi comandi di una mano.

const QUOTA_MINIMA: float = 60.0        ## m sul suolo
const QUOTA_SILURO: float = 32.0        ## come il secondo pilota (Secondo.QUOTA_LANCIO)
const PASSATO: float = 350.0            ## m: più vicino di così e il bersaglio non è più davanti, si va avanti
const TORNA_DA: float = 2000.0          ## m: e da qui si gira per ripassare
const COMPAGNI_FINO: float = 2500.0     ## m: fin qui si segue un bombardiere amico
const CORREGGE: float = 0.5             ## rad/s di rotta che il traguardo può spostare
const CORREGGE_MAX: float = 0.7         ## rad
const CAPO_FINO: float = 1500.0         ## m: entro qui si tiene la quota di chi guida la formazione
const POSTO: float = 150.0              ## m: di quanto si sta dietro a chi si segue
const INDIETRO: float = 350.0           ## m: più indietro di così si spinge tutto, finché non si è di nuovo al posto

var quota: float = -1.0
var mira: Mezzo = null                  ## il bersaglio di adesso, o l'amico che si scorta
var rotta: float = 0.0                  ## quella da tenere quando non c'è niente da fare
var correzione: float = 0.0             ## quanto il traguardo ha spostato la rotta
var lontano: bool = false               ## ci si sta allontanando per ripassare
var posto: Vector3 = Vector3.INF        ## un luogo dove andare (l'uscita, il campo) quando non c'è un mezzo da seguire
var capo: Aereo = null                  ## chi guida la formazione: se ne tiene la quota
var rimasto_indietro: bool = false


func lascia() -> void:
	quota = -1.0
	mira = null
	correzione = 0.0
	lontano = false
	posto = Vector3.INF
	capo = null
	rimasto_indietro = false


## scrive in `m` i comandi di volo; `sterzo` è la correzione di rotta di chi sta al traguardo (-1..1)
func guida(b: Battaglia, io: Aereo, sterzo: float, m: ComandiVolo) -> void:
	var primo: bool = quota < 0.0
	if primo:
		quota = maxf(io.pos.y, b.mondo.quota_suolo(io.pos.x, io.pos.z) + QUOTA_MINIMA)
		rotta = Numeri.arcotan2(io.vel.x, -io.vel.z)
	correzione = clampf(correzione + sterzo * CORREGGE * Partita.DT, -CORREGGE_MAX, CORREGGE_MAX)
	if primo or b.passo_n % 30 == 0 or (mira != null and not mira.vivo):
		mira = _cerca(b, io)
		capo = mira as Aereo if mira is Aereo and mira.squadra == io.squadra else _capo(b, io)
	var verso: Vector3
	var amico: bool = mira is Aereo and mira.squadra == io.squadra
	if capo != null and capo.vivo and not capo.a_terra and Compiti.piano(capo.pos, io.pos) < CAPO_FINO:
		quota = capo.pos.y             # in formazione si scende e si sale con chi guida
	if mira != null and not amico:
		verso = mira.pos - io.pos
		var piano: float = Vector2(verso.x, verso.z).length()
		var davanti: float = Vector2(io.vel.x, io.vel.z).normalized().dot(Vector2(verso.x, verso.z).normalized())
		if lontano and piano > TORNA_DA:
			lontano = false
		elif not lontano and piano < PASSATO and davanti < 0.5:
			lontano = true
		if lontano:
			verso = Vector3(io.vel.x, 0.0, io.vel.z).normalized() * 1000.0
		else:
			rotta = Numeri.arcotan2(verso.x, -verso.z)
	elif mira == null and posto.is_finite() and Compiti.piano(io.pos, posto) > PASSATO:
		lontano = false
		rotta = Numeri.arcotan2(posto.x - io.pos.x, -(posto.z - io.pos.z))
		quota = maxf(posto.y, b.mondo.quota_suolo(io.pos.x, io.pos.z) + QUOTA_MINIMA)      # le nuvole dove nascondersi, il campo
		verso = posto - io.pos
	else:
		lontano = false
		verso = _senza_bersaglio(b, io, mira as Aereo if amico else capo)
	var h: float = Numeri.arcotan2(verso.x, -verso.z) + correzione
	verso = Vector3(Numeri.sen(h), 0.0, -Numeri.coseno(h)) * 1000.0
	var siluro: bool = Ordigno.SILURI.has(io.appeso)
	var alta: float = QUOTA_SILURO if siluro and mira != null and not amico else quota
	alta = maxf(alta, Secondo._terreno(b, io) + (QUOTA_SILURO if siluro else QUOTA_MINIMA))
	Secondo._punta(io, m, io.pos + verso, alta)
	m.imbardata = 0.0
	m.manetta = 0.8
	if amico or (mira == null and not posto.is_finite() and capo != null):      # dietro a chi guida: né addosso né persi
		var chi: Aereo = mira as Aereo if amico else capo
		var avanti: float = Vector2(io.vel.x, io.vel.z).normalized().dot(Vector2(chi.pos.x - io.pos.x, chi.pos.z - io.pos.z))
		m.manetta = clampf(0.8 + (avanti - POSTO) * 0.004 + (chi.tas - io.tas) * 0.02, 0.35, 1.0)
		rimasto_indietro = avanti > (POSTO if rimasto_indietro else INDIETRO)
	m.carrello = false
	m.flap = 0.0
	m.freno = false
	m.emergenza = (amico or (mira == null and not posto.is_finite() and capo != null)) and rimasto_indietro     # per riprenderlo si spinge tutto


## senza un bersaglio: dietro a chi si scorta o al bombardiere amico più vicino, se no avanti dritto; sul bordo della zona si torna dentro
func _senza_bersaglio(b: Battaglia, io: Aereo, chi: Aereo) -> Vector3:
	if Compiti.piano(io.pos, b.centro()) > b.raggio() * 0.85:
		var dentro: Vector3 = b.centro() - io.pos
		rotta = Numeri.arcotan2(dentro.x, -dentro.z)
	elif chi != null and chi.vivo:
		var la: Vector3 = chi.pos - io.pos
		rotta = Numeri.arcotan2(la.x, -la.z) if Compiti.piano(chi.pos, io.pos) > 250.0 else Numeri.arcotan2(chi.vel.x, -chi.vel.z)
	return Vector3(Numeri.sen(rotta), 0.0, -Numeri.coseno(rotta)) * 1000.0


## il bombardiere amico più vicino che non stia seguendo me
func _capo(b: Battaglia, io: Aereo) -> Aereo:
	var meglio: Aereo = null
	var q: float = COMPAGNI_FINO * COMPAGNI_FINO
	for a: Aereo in b.aerei:
		if a != io and a.vivo and not a.a_terra and a.squadra == io.squadra and a.ruolo == io.ruolo and a.pos.distance_squared_to(io.pos) < q and not _mi_segue(b, a):
			meglio = a
			q = a.pos.distance_squared_to(io.pos)
	return meglio


## chi segue me non si segue: la formazione che dà retta al capo, se il capo le va dietro, gira in tondo
func _mi_segue(b: Battaglia, a: Aereo) -> bool:
	var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
	return g != null and String(g.compito.get("tipo", "")) == "segui" and String(g.compito.get("capo", "")) == "giocatore"


## il bersaglio: la prima cosa segnata da un obiettivo aperto (prima i principali), e fra più cose la più vicina; quando lì non
## c'è più niente vale `poi` (come lo segna lo schermo), e un luogo finisce in `posto`. Senza missione, la nave o il bersaglio a terra
## nemico più vicino, se l'aereo porta ancora qualcosa da sganciare
func _cerca(b: Battaglia, io: Aereo) -> Mezzo:
	var meglio: Mezzo = null
	var voto: float = INF
	var luogo: float = INF
	var scarico: bool = io.carico_rimasto <= 0
	posto = Vector3.INF
	for o: Dictionary in b.obiettivi():
		if b.storia.stati.get(String(o["id"]), &"") != &"aperto":
			continue
		var peso: float = 0.0 if String(o.get("genere", "")) == "principale" else 1.0e7
		var voci: Array = _valide(b, o.get("segna", []), scarico)
		if o.has("poi") and voci.all(func(v: Dictionary) -> bool: return _mezzi(b, io, v).is_empty() and not _luogo(b, v).is_finite()):
			voci = _valide(b, o["poi"], scarico)
		for voce: Dictionary in voci:
			for m: Mezzo in _mezzi(b, io, voce):
				var d: float = Compiti.piano(io.pos, m.pos) + peso
				if d < voto:
					voto = d
					meglio = m
			var la: Vector3 = _luogo(b, voce)
			if la.is_finite() and Compiti.piano(io.pos, la) + peso < luogo:
				luogo = Compiti.piano(io.pos, la) + peso
				posto = la
	if meglio != null or posto.is_finite() or scarico:
		return meglio
	var tutto: Array[Mezzo] = []
	tutto.append_array(b.navi)
	tutto.append_array(b.installazioni.values())
	for m: Mezzo in tutto:
		if m.vivo and m.squadra != io.squadra and Compiti.piano(io.pos, m.pos) < voto:
			voto = Compiti.piano(io.pos, m.pos)
			meglio = m
	return meglio


## le voci di `segna` che valgono in questo momento, tutte come { cosa, ... }
func _valide(b: Battaglia, scritte: Array, scarico: bool) -> Array:
	var v: Array = []
	for x: Variant in scritte:
		var voce: Dictionary = x if x is Dictionary else {"cosa": x}
		if voce.has("dopo") and (not b.storia.scattati.has(String(voce["dopo"])) or b.secondi() - float(b.storia.scattati[String(voce["dopo"])]) < float(voce.get("attesa_s", 0.0))):
			continue
		if (voce.has("fino") and b.storia.scattati.has(String(voce["fino"]))) or (scarico and voce.get("col_carico", false)):
			continue
		v.append(voce)
	return v


## il luogo di una voce (un punto della missione), INF se non è un luogo
func _luogo(b: Battaglia, voce: Dictionary) -> Vector3:
	var nome: String = String(voce.get("cosa", ""))
	return b.luogo(StringName(nome)) if b.ha_punto(nome) else Vector3.INF


## ciò che una voce di `segna` indica adesso: un bersaglio a terra, una nave o un gruppo di aerei, come le legge l'HUD
func _mezzi(b: Battaglia, io: Aereo, voce: Dictionary) -> Array[Mezzo]:
	var nome: String = String(voce.get("cosa", ""))
	var trovati: Array[Mezzo] = []
	if b.ha_punto(nome):
		return trovati
	if nome == "*nave" or nome == "*terra":
		var lista: Array = b.navi if nome == "*nave" else b.installazioni.values()
		for m: Mezzo in lista:
			if m.vivo and m.squadra != io.squadra:
				trovati.append(m)
		return trovati
	var c: Mezzo = b.bersaglio(StringName(nome))
	if c != null:
		if c.vivo:
			trovati.append(c)
		return trovati
	# un gruppo di aerei: il copilota ci va solo se è amico (lo si scorta), agli aerei nemici non si corre dietro con un bombardiere
	for m: Mezzo in b.mezzi_di(StringName(nome)):
		if m.vivo and m != io and m.squadra == io.squadra:
			trovati.append(m)
	return trovati
