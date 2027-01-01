extends Prova
## Gli attrezzi delle prove della battaglia: una missione minima, un gruppo, qualche secondo di volo, contare gli eventi.

const TERRA: Dictionary = {"mappa": "mare", "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [0, 0, 0]}


func _missione(gruppi: Array, altro: Dictionary = {}) -> Dictionary:
	var m: Dictionary = VoloLibero.dati({})
	m["ambiente"] = TERRA
	m["gruppi"] = gruppi
	m["area"] = {"centro": [0, 0], "raggio_m": 20000, "tetto_m": 6500}
	m["giocatore"]["pos"] = [0, 3000, 0]
	m["giocatore"]["rotta"] = 0
	m["obiettivi"] = []
	m["esito"] = {"vittoria": {"se": {"tipo": "tempo", "secondi": 100000}, "attesa_s": 0}, "sconfitta": {"se": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}, "attesa_s": 3}}
	m.merge(altro, true)
	return m


func _gruppo(id: String, tipo: String, parte: String, quanti: int, pos: Array, rotta: float, compito: Dictionary, altro: Dictionary = {}) -> Dictionary:
	var g: Dictionary = {"id": id, "tipo": tipo, "parte": parte, "ruolo": "caccia", "quanti": quanti, "formazione": "shotai", "esperienza": "normale",
		"pos": pos, "rotta": rotta, "velocita": 80, "compito": compito}
	g.merge(altro, true)
	return g


func _apri(dati: Dictionary, seme: int = 1) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, seme)
	return b


## chi prova un compito solo toglie di mezzo il duello: in ogni partita i caccia nemici lasciano il compito e vengono da chi gioca
func _senza_duello(b: Battaglia) -> Battaglia:
	b.duello_vivo = false
	b.duello_ravvicinato = false
	return b


## fa passare dei secondi e restituisce tutti gli eventi
func _vola(b: Battaglia, secondi: float, chi: PilotaFinto = null) -> Array[Evento]:
	var tutti: Array[Evento] = []
	var fermi: ComandiVolo = ComandiVolo.new()
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(chi.decidi(b) if chi != null else fermi)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	return tutti


func _quanti(e: Array[Evento], tipo: Evento.Tipo, nome: StringName = &"") -> int:
	var n: int = 0
	for x: Evento in e:
		if x.tipo == tipo and (nome == &"" or x.nome == nome):
			n += 1
	return n


func _impronta(b: Battaglia) -> int:
	var v: PackedFloat64Array = PackedFloat64Array()
	for a: Aereo in b.aerei:
		v.append_array([a.id, a.pos.x, a.pos.y, a.pos.z, a.vel.x, a.vel.y, a.vel.z, a.salute])
	return b.colpi.impronta(Numeri.impronta(v))
