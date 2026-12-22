extends Partita
## Una partita scritta a copione, per ascoltare e misurare l'audio nella ScenaVolo vera: aerei mossi a mano ed eventi
## agli istanti voluti. Non è la simulazione. Senza class_name: strumenti/ ha il .gdignore.

var copione: Callable          ## chiamato a ogni passo con (partita, secondi)


func prepara(_dati: Dictionary, _seme: int) -> void:
	giocatore = nuovo(1, &"f4f", Mezzo.USA, Vector3(20000.0, 800.0, -15000.0), Vector3(1.0, 0.0, 0.0), 110.0)
	giocatore.giocatore = true


func nuovo(id: int, tipo: StringName, squadra: int, pos: Vector3, verso: Vector3, velocita: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = id
	a.tipo = tipo
	a.squadra = squadra
	a.metti(pos, verso, velocita)
	a.giri = 0.75
	aerei.append(a)
	return a


func passo(c: ComandiVolo) -> void:
	for a: Aereo in aerei:
		a.pos += a.vel * DT
		a.tas = a.vel.length()
	giocatore.comandi.manetta = c.manetta
	copione.call(self, (passo_n + 1) * DT)


func fa(tipo: Evento.Tipo, pos: Vector3, chi: int = -1, da: int = -1, nome: StringName = &"", forza: float = 1.0) -> void:
	var e: Evento = Evento.new(tipo, pos)
	e.chi = chi
	e.da = da
	e.nome = nome
	e.forza = forza
	eventi.append(e)
