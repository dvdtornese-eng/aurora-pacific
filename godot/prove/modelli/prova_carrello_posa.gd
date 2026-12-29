extends Prova
## Davide, 29/12: «gli aerei avversari ancora hanno le ruote estratte». Qui si guarda ciò che si DISEGNA, non il numero nel nucleo:
## i nemici decollano dai campi e dai ponti con le ruote giù, e le ritirano spesso mentre nessuno li inquadra (`animata` falso, vedi
## Quadro). Il carrello deve rientrare lo stesso, anche col modello intero arrivato dopo la sagoma, nel browser e col profilo pieno.

const PROFILI: Array[String] = ["web", "high"]


func prova_le_ruote_rientrano_anche_fuori_inquadratura() -> void:
	var quanti: int = 0
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		if SchedeVolo.scheda(StringName(tipo)).carrello_s <= 0.0:
			continue
		quanti += 1
		for profilo: String in PROFILI:
			for inquadrato: bool in [true, false]:
				_un_decollo(StringName(tipo), profilo, inquadrato)
	verifica(quanti >= 25, "ci sono gli aerei a carrello rientrante (%d)" % quanti)


## decolla (ruote giù), la sagoma lascia il posto al modello intero, poi il comando dice «su» per tutto il tempo che ci vuole
func _un_decollo(tipo: StringName, profilo: String, inquadrato: bool) -> void:
	var nome: String = "%s %s %s" % [tipo, profilo, "inquadrato" if inquadrato else "fuori inquadratura"]
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	a.secondi_carrello = SchedeVolo.scheda(tipo).carrello_s
	a.comandi.carrello = true
	a.carrello = 1.0
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	_in_arrivo(v.scheda if v.scheda != null else SchedaMezzo.di(tipo, &"aereo"))
	v.prepara(a, load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	verifica(v.sagoma, "%s: all'inizio c'è la sagoma" % nome)
	Pacchetti.usa(null)
	v.completa()
	var giu: float = _ruote(v)
	v.animata = inquadrato
	a.comandi.carrello = false
	for i: int in int(a.secondi_carrello * 10.0) + 10:
		a.muovi_carrello(0.1)
		v.disegna(1.0, 0.1)
	var su: float = _ruote(v)
	verifica(su - giu > 0.3, "%s: le ruote disegnate salgono (%.2f m -> %.2f m)" % [nome, giu, su])
	v.free()


## i file dell'aereo non ci sono ancora, come nel browser quando compare
func _in_arrivo(scheda: SchedaMezzo) -> void:
	Pacchetti.usa(null)
	for via: String in Scorta.vie_di(scheda):
		for ridotte: bool in [false, true]:
			for n: StringName in Taglio.con_immagini(Taglio.di(via), ridotte):
				Pacchetti.elenco[String(n)] = {}
				Pacchetti.dopo.append(n)


## il punto più basso di gambe e ruote come sono disegnate adesso, in metri nel sistema dell'aereo
func _ruote(v: VistaAereo) -> float:
	var basso: float = INF
	for n: Node in v.find_children("Carrello_*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		var scatola: AABB = v.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		basso = minf(basso, scatola.position.y)
	return basso
