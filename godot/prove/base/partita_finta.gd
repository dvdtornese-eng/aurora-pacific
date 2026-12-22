class_name PartitaFinta
extends Partita
## Serve solo alle prove della base: aerei che volano dritti e un evento ogni tanto. La partita vera è Battaglia.

var partenza: Vector3 = Vector3(20000.0, 500.0, -15000.0)
var tipo_aerei: StringName = &""        ## vuoto = quello di Aereo
var _caso: Caso


func prepara(_dati: Dictionary, seme_partita: int) -> void:
	_caso = Caso.new(seme_partita)
	for i: int in 3:
		var a: Aereo = Aereo.new()
		a.id = i + 1
		if tipo_aerei != &"":
			a.tipo = tipo_aerei
		a.metti(partenza + Vector3(20.0 * i, 0.0, 10.0 * i), Vector3(1.0, 0.0, 0.0), 180.0)
		aerei.append(a)
	giocatore = aerei[0]
	giocatore.giocatore = true


func passo(c: ComandiVolo) -> void:
	for a: Aereo in aerei:
		a.pos += a.vel * DT
	giocatore.pos.y += c.beccheggio * 0.5 + _caso.tra(-0.01, 0.01)
	if c.fuoco:
		var e: Evento = Evento.new(Evento.Tipo.SPARO, giocatore.pos)
		e.chi = giocatore.id
		eventi.append(e)
	if passo_n == 59 and aerei.size() == 3:
		var e: Evento = Evento.new(Evento.Tipo.ABBATTUTO, aerei[2].pos)
		e.chi = aerei[2].id
		eventi.append(e)
		aerei.remove_at(2)
