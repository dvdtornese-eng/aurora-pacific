class_name CarrelloAudio
extends RefCounted
## Il carrello di chi gioca: la meccanica gira finché `Aereo.carrello` si muove e un colpo secco dice che si è bloccato.
## Si guarda solo il valore vero, chiunque l'abbia comandato (pulsante, tasto, secondo pilota). Rimettere l'aereo da
## un'altra parte (nascita, ponte, salto) cambia il valore di colpo: non è un movimento e non suona.

const TIENE: float = 0.15    ## s: la simulazione va a passi suoi, fra due fotogrammi il valore può restare fermo
const SALTO: float = 0.5     ## s di corsa oltre il tempo passato: più avanti di così è stato rimesso lì
const CORSA_VERA: float = 0.05   ## di corsa: chi si sporge di un niente e torna indietro non ha niente da bloccare

var pool: PoolVoci
var moto: StratoAudio
var colpo: SchedaSuono
var _aereo: Aereo
var _prima: float = 0.0
var _gira: float = 0.0       ## s per cui l'anello resta acceso se il valore non cambia più
var _via: float = 0.0        ## quanto si è staccato dal fine corsa dall'ultimo blocco


func _init(t: TabellaSuoni, p: PoolVoci) -> void:
	pool = p
	moto = StratoAudio.new(t.scheda(&"carrello_moto"))
	colpo = t.scheda(&"carrello_blocco")


func aggiorna(a: Aereo, delta: float) -> void:
	if a != _aereo:
		_via = 0.0
	var passo: float = a.carrello - _prima if a == _aereo else 0.0
	_aereo = a
	_prima = a.carrello
	_gira = maxf(_gira - delta, 0.0)
	if not a.vivo or a.secondi_carrello <= 0.0 or absf(passo) * a.secondi_carrello > delta + SALTO:
		_gira = 0.0
		_via = 0.0
	elif passo != 0.0:
		_via = maxf(_via, minf(a.carrello, 1.0 - a.carrello))
		if a.carrello > 0.0 and a.carrello < 1.0:
			_gira = TIENE
		else:                                  # fine corsa
			if _via >= CORSA_VERA:
				pool.avvia(colpo, colpo.db, 1.0)
			_gira = 0.0
			_via = 0.0
	moto.regola(pool, 1.0 if _gira > 0.0 else 0.0)


func ferma() -> void:
	moto.ferma(pool)
	_aereo = null
	_gira = 0.0
