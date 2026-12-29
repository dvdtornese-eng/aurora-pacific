class_name Esposizione
extends RefCounted
## Il fuoco di navi, terra e aeroporti su chi gioca non rompe subito: più si sta sotto tiro, più è facile che un colpo o uno scoppio
## faccia un danno, piccolo e su una parte a caso. Uscendone il rischio scende. I colpi dei caccia non passano di qui.
## I numeri stanno in dati/volo/tiro.json, «esposizione».

var grazia_s: float = 8.0          ## sotto il fuoco da meno di così non succede niente
var massimo_s: float = 45.0        ## da qui il rischio è quello pieno
var zero_s: float = 15.0           ## fuori dal fuoco, dal pieno a niente
var tiene_s: float = 3.0           ## fra una salva e l'altra si è ancora sotto tiro
var p_colpo: float = 0.0           ## probabilità di danno di un colpo leggero, al massimo
var p_scoppio: float = 0.0         ## di uno scoppio
var punti: float = 0.0             ## di danno ogni volta (Danni.schegge: tre parti a caso)

var esposto_s: float = 0.0         ## quanto si è accumulato: da 0 a massimo_s
var _fino: float = -1.0            ## s di partita: fin lì è sotto tiro


func leggi(d: Dictionary) -> void:
	grazia_s = float(d["grazia_s"])
	massimo_s = float(d["massimo_s"])
	zero_s = float(d["zero_s"])
	tiene_s = float(d["tiene_s"])
	p_colpo = float(d["p_colpo"])
	p_scoppio = float(d["p_scoppio"])
	punti = float(d["punti"])


## un pezzo gli sta tirando, adesso
func tira(t: float) -> void:
	_fino = t + tiene_s


func passo(dt: float, t: float) -> void:
	if t < _fino:
		esposto_s = minf(massimo_s, esposto_s + dt)
	else:
		esposto_s = maxf(0.0, esposto_s - dt * massimo_s / zero_s)


func azzera() -> void:
	esposto_s = 0.0
	_fino = -1.0


## 0..1
func livello() -> float:
	return clampf((esposto_s - grazia_s) / (massimo_s - grazia_s), 0.0, 1.0)


## questo colpo (o scoppio) fa danno? Il caso si tira solo quando può
func ferisce(scoppio: bool, caso: Caso) -> bool:
	var p: float = (p_scoppio if scoppio else p_colpo) * livello()
	return p > 0.0 and caso.numero() < p
