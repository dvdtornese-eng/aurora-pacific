class_name ProfiliIA
extends RefCounted
## Chi è il pilota: esperienza × tratti suoi (a seme) × dottrina dell'aereo. Si crea una volta e non cambia.
## Tutti i numeri sono di gioco, non storici [DA VERIFICARE]; quelli di reazione e mira partono da ABIL di nemici.js.

enum Esperienza { NOVELLINO, NORMALE, VETERANO, ASSO }
enum Dottrina { ENERGIA, VIRATA, ATTACCO, SILURO, ORIZZONTALE }

var esperienza: int = Esperienza.NORMALE
var dottrina: int = Dottrina.ENERGIA

# tratti, 0..1
var aggressivita: float = 0.5
var disciplina: float = 0.5
var prudenza: float = 0.5
var precisione: float = 0.5

# percezione e riflessi
var t_reazione: float = 1.0        ## s fra «lo vedo» e «ci faccio qualcosa»
var t_decisione: float = 0.3       ## s fra due decisioni
var cos_campo: float = -0.5        ## coseno oltre il quale (dietro) si vede poco
var p_coda: float = 0.15           ## probabilità, a decisione, di accorgersi di chi sta dietro
var p_vista: float = 0.8           ## probabilità, a decisione, di vedere chi sta nel campo visivo
var vista: float = 4000.0          ## m

# tiro
var errore_mira: float = 0.02      ## rad
var portata: float = 380.0         ## m: da dove apre il fuoco
var t_raffica: float = 1.0         ## s
var t_pausa: float = 0.6           ## s
var compenso: float = 0.7          ## quanto anticipa il ritardo del proprio muso (0..1)

const DIFESA_FORTE: float = 3.0
static var _dietro: Dictionary[StringName, int] = {}

const _REAZIONE: Array[float] = [1.8, 1.0, 0.6, 0.35]
const _DECISIONE: Array[float] = [0.40, 0.32, 0.25, 0.20]
const _CAMPO: Array[float] = [-0.1, -0.45, -0.7, -0.8]
const _CODA: Array[float] = [0.03, 0.10, 0.28, 0.45]
const _VISTA: Array[float] = [0.45, 0.7, 0.9, 0.97]
const _ERRORE: Array[float] = [0.055, 0.028, 0.013, 0.008]
const _PORTATA: Array[float] = [430.0, 480.0, 575.0, 620.0]     ## gioco web: 480 m, novellino ×0,9, veterano ×1,2, asso ×1,3
const _RAFFICA: Array[float] = [0.4, 0.5, 0.5, 0.5]             ## s: raffiche corte e pause lunghe, come nel gioco web
const _PAUSA: Array[float] = [2.4, 1.8, 0.55, 0.55]
const _COMPENSO: Array[float] = [0.25, 0.65, 0.9, 1.0]


static func dottrina_di(tipo: StringName) -> int:
	match tipo:
		&"a6m", &"a5m", &"ki43":
			return Dottrina.VIRATA
		&"sbd", &"d3a", &"d4y":
			return Dottrina.ATTACCO
		&"tbf", &"b5n", &"b6n", &"tbd":
			return Dottrina.SILURO
		&"b25", &"b26", &"b17", &"pb4y", &"b29", &"c47", &"g4m", &"g3m", &"ki21", &"pby":
			return Dottrina.ORIZZONTALE
		_:
			return Dottrina.ENERGIA


## quanto fuoco sa mandare all'indietro: 0 niente, 1 una mitragliatrice leggera brandeggiata, 2 torrette, cannoni o più armi
static func difesa_dietro(tipo: StringName) -> int:
	if not _dietro.has(tipo):
		var peso: float = 0.0
		for t: Dictionary in DatiAerei.parte(tipo, "armamento").get("torrette", []):
			var asse: Array = t["asse"]
			if float(asse[2]) > 0.3:
				var w: Dictionary = DatiAerei.leggi_json(Armi.CARTELLA + (t["arma"] as String) + ".json")
				peso += float(t["canne"]) * float(w["danno"])
		_dietro[tipo] = 0 if peso <= 0.0 else (1 if peso < DIFESA_FORTE else 2)
	return _dietro[tipo]


static func crea(tipo: StringName, liv: int, caso: Caso) -> ProfiliIA:
	var p: ProfiliIA = ProfiliIA.new()
	var e: int = clampi(liv, 0, 3)
	p.esperienza = e
	p.dottrina = dottrina_di(tipo)
	p.aggressivita = caso.tra(0.2, 0.9)
	p.disciplina = clampf(caso.tra(0.1, 0.7) + 0.1 * e, 0.0, 1.0)
	p.prudenza = caso.tra(0.2, 0.8)
	p.precisione = caso.tra(0.3, 0.7)
	p.t_reazione = _REAZIONE[e] * caso.tra(0.85, 1.15)
	p.t_decisione = _DECISIONE[e]
	p.cos_campo = _CAMPO[e]
	p.p_coda = _CODA[e]
	p.p_vista = _VISTA[e]
	p.vista = 3500.0 + 500.0 * e
	p.errore_mira = _ERRORE[e] * (1.35 - 0.7 * p.precisione)
	p.portata = _PORTATA[e]
	p.t_raffica = _RAFFICA[e]
	p.t_pausa = _PAUSA[e]
	p.compenso = _COMPENSO[e]
	return p
