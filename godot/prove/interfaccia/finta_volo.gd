extends Partita
## Una partita finta per le prove e le foto dell'interfaccia: il giocatore, due gregari, qualche Zero messo dove serve e
## una nave lontana. Volano tutti dritti; non è la partita vera (Battaglia).

const Gregario: int = 2

## posizioni degli Zero rispetto al giocatore: destra, alto, avanti (m)
var zeri: Array[Vector3] = [Vector3(60, 25, 420), Vector3(-230, 90, 900), Vector3(420, -60, 2400), Vector3(-900, 40, -300)]
var gregari: int = 2
var con_nave: bool = true
var quota_partenza: float = 1200.0


func prepara(_dati: Dictionary, _seme: int) -> void:
	giocatore = aggiungi(&"f4f", Mezzo.USA, Vector3(0, quota_partenza, 0), 120.0)
	giocatore.giocatore = true
	for i: int in gregari:
		aggiungi(&"f4f", Mezzo.USA, giocatore.pos + Vector3(-70.0 if i == 0 else 90.0, 4.0, -40.0 - i * 160.0 + (260.0 if i == 0 else 0.0)), 120.0)
	for z: Vector3 in zeri:
		aggiungi(&"a6m", Mezzo.GIAPPONE, giocatore.pos + Vector3(z.x, z.y, -z.z), 110.0)
	if con_nave:
		var n: Nave = Nave.new()
		n.id = 100
		n.squadra = Mezzo.GIAPPONE
		n.tipo = &"fletcher"
		n.pos = Vector3(-1500, 0, -5200)
		navi.append(n)


func aggiungi(tipo: StringName, squadra: int, p: Vector3, velocita: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = aerei.size() + 1
	a.tipo = tipo
	a.squadra = squadra
	a.metti(p, Vector3(0, 0, -1), velocita)
	aerei.append(a)
	return a


func gregari_in_ascolto() -> int:
	return gregari


func passo(c: ComandiVolo) -> void:
	giocatore.comandi.carrello = c.carrello
	for a: Aereo in aerei:
		a.pos += a.vel * DT
