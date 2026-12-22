class_name RegiaMusica
extends RefCounted
## Quale musica ci vuole adesso. Segue la partita a ondate: calma, arrivano i nemici, si combatte, l'ondata è finita (il
## finale dello stesso brano), si riparte con un'altra musica. Ogni volta che si torna a combattere la battaglia cambia brano.
## Solo conti: chi suona è MusicaAudio.

var ondate: int = 0              ## quante sono finite
var _aperta: bool = false        ## si sta combattendo un'ondata
var _battaglie: int = 0          ## quante ne sono cominciate: dispari il primo brano, pari il secondo
var _si_combatte: bool = false
var _caduto: float = -100.0      ## quando è caduto l'ultimo di quest'ondata: se se ne sono andati non si festeggia
var _soli_da: float = 0.0        ## da quando non c'è più nessuno in giro
var _combattimento: float = -100.0
var _tensione: float = -100.0
var _respiro: float = -100.0

var _entro: float = 4500.0       ## m: un aereo nemico più vicino di così sta arrivando
var _entro_navi: float = 3500.0
var _addosso: float = 700.0      ## m: più vicino di così si combatte, anche senza sparare
var _campo: float = 3000.0       ## m: l'ondata è finita quando chi gioca non ha più nessuno così vicino, anche se altri arrivano da lontano
var _di_nuovo: float = 2000.0    ## m: chi arriva così vicino interrompe il finale dell'ondata
var _resta: float = 8.0          ## s di tensione dopo che si sono allontanati
var _battaglia: float = 12.0     ## s di battaglia dopo l'ultimo colpo
var _quiete: float = 1.5         ## s senza nessuno prima di dire che è finita
var _fresco: float = 20.0        ## s: un abbattimento più vecchio di così non si festeggia
var _fuga: float = 8.0           ## lo stesso, se invece di cadere se ne sono andati
var _dura_respiro: float = 9.0


func _init(d: Dictionary) -> void:
	_entro = d.get("entro_m", _entro)
	_entro_navi = d.get("entro_navi_m", _entro_navi)
	_addosso = d.get("addosso_m", _addosso)
	_campo = d.get("campo_m", _campo)
	_resta = d.get("resta_s", _resta)
	_battaglia = d.get("battaglia_s", _battaglia)
	_di_nuovo = d.get("di_nuovo_m", _di_nuovo)
	_quiete = d.get("quiete_s", _quiete)
	_fresco = d.get("fresco_s", _fresco)
	_fuga = d.get("fuga_s", _fuga)
	_dura_respiro = d.get("respiro_s", _dura_respiro)


func azzera() -> void:
	ondate = 0
	_aperta = false
	_battaglie = 0
	_si_combatte = false
	_caduto = -100.0
	_combattimento = -100.0
	_tensione = -100.0
	_respiro = -100.0


## si spara, o si viene colpiti
func colpi(ora: float) -> void:
	_combattimento = ora


## un nemico è caduto, a tanti metri da chi gioca: per mano sua o di un compagno
func caduto(ora: float, distanza: float) -> void:
	if distanza < _entro:
		_caduto = ora


## `fermo`: la musica tace (kill cam), quindi il finale dell'ondata aspetta che si possa sentire
func scegli(ora: float, partita: Partita, fermo: bool = false) -> StringName:
	var io: Aereo = partita.giocatore
	var vicino: float = INF
	if io != null and io.vivo:
		for a: Aereo in partita.aerei:
			# chi è parcheggiato non fa parte di nessuna ondata
			if a.vivo and a.squadra != io.squadra and a.vel.length_squared() > 900.0:
				vicino = minf(vicino, a.pos.distance_to(io.pos))
		for n: Nave in partita.navi:
			if n.vivo and n.squadra != io.squadra and n.pos.distance_to(io.pos) < _entro_navi:
				_tensione = ora
	if vicino < _addosso:
		_combattimento = ora
	if vicino < _entro:
		_tensione = ora
	if vicino < _di_nuovo:
		_respiro = -100.0
	if not _aperta and vicino < _campo and ora - _combattimento < _battaglia:
		_aperta = true
		_caduto = -100.0
	if vicino < _campo or fermo:
		_soli_da = ora
	var vinta: bool = ora - _caduto < _fresco
	if _aperta and ora - _soli_da > (_quiete if vinta else _fuga):
		_aperta = false
		ondate += 1
		_combattimento = -100.0
		if vinta:
			_respiro = ora
	var secondo: String = "" if _battaglie % 2 == 1 else "2"
	if ora - _respiro < _dura_respiro:
		_combattimento = -100.0      # gli ultimi spari al vento non riaprono la battaglia
		_si_combatte = false
		_tensione = -100.0           # dopo il finale conta solo chi è vicino in quel momento
		return StringName("respiro" + secondo)
	if ora - _combattimento < _battaglia:
		if not _si_combatte:
			_si_combatte = true
			_battaglie += 1
		return &"ingaggio" if _battaglie % 2 == 1 else &"ingaggio2"
	_si_combatte = false
	if ora - _tensione < _resta:
		return &"tensione"
	return &"calma" if _battaglie == 0 else &"ripresa"
