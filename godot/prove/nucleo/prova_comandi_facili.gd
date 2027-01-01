extends "res://prove/nucleo/base_battaglia.gd"
## Comandi a dito nella Battaglia aperta (regola «comandi_facili»): il freno tenuto davanti a casa fa uscire il carrello e atterrare, senza il
## tasto FIRE si spara da sé anche su cannoni e veicoli, e le altre partite restano com'erano.


func _aperta() -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3})
	m["senza_danni"] = true
	var b: Battaglia = _apri(m, 3)
	_vola(b, 0.2)
	return b


func _sgombra(b: Battaglia) -> void:
	for a: Aereo in b.aerei:
		if a.squadra != b.giocatore.squadra:
			a.vivo = false


## a `lontano` metri dal ponte, `alto` sopra, `lato` di fianco, in volo livellato verso di lui
func _arriva(b: Battaglia, p: Ponte, lontano: float, alto: float, lato: float) -> Aereo:
	var io: Aereo = b.giocatore
	var f: Vector3 = Secondo._asse(p, 1.0)
	var dove: Vector3 = p.punto(0.0, 0.0) - f * (p.poppa + lontano) + Vector3(-f.z, 0.0, f.x) * lato
	dove.y = p.punto(0.0, p.contatto).y + alto
	io.metti(dove, f, 90.0)
	io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
	(io.modello as VoloArcade).inizia(io)
	return io


func _dito(freno: bool) -> ComandiVolo:
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	c.fuoco_automatico = true
	c.freno = freno
	return c


## un nemico resta a 1500 m dietro, come nella battaglia vera: da solo il secondo pilota non proverebbe ad atterrare
func _passo(b: Battaglia, c: ComandiVolo, secondi: float) -> void:
	var io: Aereo = b.giocatore
	var dietro: Aereo = null
	for a: Aereo in b.aerei:
		if a.squadra != io.squadra and not a.a_terra:
			dietro = a
			break
	for i: int in int(secondi * 60.0):
		if dietro != null and not io.a_terra:
			dietro.vivo = true
			dietro.pos = io.pos - Vector3(io.vel.x, 0.0, io.vel.z).normalized() * 1500.0 + Vector3.UP * 200.0
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1


func prova_il_freno_davanti_a_casa_fa_atterrare() -> void:
	for nome: StringName in [&"enterprise", &"hornet", &"sud"]:
		var b: Battaglia = _aperta()
		_sgombra(b)
		var p: Ponte = Portaerei.di(b, nome)
		var io: Aereo = _arriva(b, p, 2200.0, 250.0, 120.0)     # alto, di fianco, senza scendere: come arriva chi gioca
		_passo(b, _dito(true), 3.0)
		verifica(b.secondo.chiesto and b.secondo.pista != null, "%s: tre secondi di freno e ci pensa il secondo pilota" % nome)
		verifica(io.carrello > 0.0, "%s: il carrello sta uscendo" % nome)
		var lascia: ComandiVolo = _dito(false)
		for i: int in 200:
			_sgombra(b)
			_passo(b, lascia, 1.0)
			if io.a_terra or not io.vivo:
				break
		verifica(io.vivo and io.a_terra, "%s: è atterrato intero (%s, fase %s)" % [nome, io.pos.round(), Secondo.Fase.keys()[b.secondo.fase]])


func prova_un_tocco_di_freno_resta_un_freno() -> void:
	var b: Battaglia = _aperta()
	_sgombra(b)
	_arriva(b, Portaerei.di(b, &"sud"), 2200.0, 250.0, 120.0)
	_passo(b, _dito(true), 0.3)
	_passo(b, _dito(false), 1.0)
	verifica(not b.secondo.chiesto, "un tocco breve non fa niente")


func prova_con_un_nemico_davanti_il_freno_e_solo_freno() -> void:
	var b: Battaglia = _aperta()
	_sgombra(b)
	var io: Aereo = _arriva(b, Portaerei.di(b, &"sud"), 2200.0, 250.0, 0.0)
	var preda: Aereo = null
	for a: Aereo in b.aerei:
		if a.squadra != io.squadra and not a.a_terra:
			preda = a
			break
	verifica(preda != null, "c'è un nemico da mettere davanti")
	preda.vivo = true
	var c: ComandiVolo = _dito(true)
	for i: int in 90:
		preda.vivo = true
		preda.pos = io.pos + io.avanti() * 300.0
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
	verifica(not b.secondo.chiesto, "sta inseguendo: il freno non gli toglie l'aereo")


func prova_la_barra_o_il_turbo_riprendono_l_aereo() -> void:
	for turbo: bool in [false, true]:
		var b: Battaglia = _aperta()
		_sgombra(b)
		_arriva(b, Portaerei.di(b, &"sud"), 2500.0, 250.0, 120.0)
		_passo(b, _dito(true), 1.5)
		var c: ComandiVolo = _dito(false)
		c.emergenza = turbo
		c.rollio = 0.0 if turbo else 1.0
		_passo(b, c, 1.0)
		verifica(not b.secondo.chiesto and b.secondo.fase == Secondo.Fase.VOLO, "%s: l'aereo torna a chi gioca" % ("BOOST" if turbo else "barra decisa"))


func prova_le_altre_partite_non_cambiano() -> void:
	verifica(_aperta().comandi_facili, "accesa nella Battaglia aperta")
	verifica(not _apri(Campagna.missione(&"op3-m2")).comandi_facili, "spenta nella campagna")
	verifica(not _apri(Modi.missione(&"dogfight", {"aereo": "f6f", "seme": 3})).comandi_facili, "spenta nei duelli singoli")


## senza il tasto FIRE nessun bersaglio a terra deve restare fuori dallo sparo automatico
func prova_si_spara_da_se_anche_su_cannoni_e_veicoli() -> void:
	var b: Battaglia = _aperta()
	_sgombra(b)
	var io: Aereo = b.giocatore
	for classe: Variant in [Veicolo, Batteria]:
		var nemici: Array = b.installazioni.values().filter(func(x: Installazione) -> bool:
			return is_instance_of(x, classe) and x.vivo and x.squadra != io.squadra and x.raffiche_per_cadere > 0)
		verifica(not nemici.is_empty(), "nella battaglia ci sono bersagli a terra di questo tipo")
		if nemici.is_empty():
			continue
		var x: Installazione = nemici[0]
		var spenti: Array = b.installazioni.values().filter(func(i: Installazione) -> bool: return i != x and i.vivo)
		for m: Mezzo in spenti + b.navi:             # niente altro dietro: se no si sparerebbe a quello
			m.vivo = false
		var da: Vector3 = x.pos + Vector3(0.0, 250.0, 550.0)
		io.metti(da, (x.pos + Vector3(0.0, 4.0, 0.0) - da).normalized(), 90.0)
		b.presa._spara_fino = -1
		io.comandi.azzera()
		b._mirino(_dito(false))
		verifica(io.comandi.fuoco, "il muso su %s basta a far partire i colpi" % x.nome)
		for m: Mezzo in spenti:
			m.vivo = true


## il mirino su prua, poppa o su un aereo fermo: col tasto FIRE nascosto i colpi devono partire lo stesso
func prova_si_spara_da_se_su_prua_poppa_e_aerei_fermi() -> void:
	var b: Battaglia = _aperta()
	var io: Aereo = b.giocatore
	var nave: Nave = null
	var fermo: Aereo = null
	for n: Nave in b.navi:
		if n.squadra != io.squadra:
			nave = n
			break
	for a: Aereo in b.aerei:
		if a.squadra != io.squadra:
			fermo = a
			break
	verifica(nave != null and fermo != null, "c'è una nave e un aereo nemico")
	if nave == null or fermo == null:
		return
	_sgombra(b)
	for m: Mezzo in b.installazioni.values() + b.navi.filter(func(n: Nave) -> bool: return n != nave):
		m.vivo = false
	for capo: float in [-0.46, 0.46]:                 # prua e poppa
		var punto: Vector3 = nave.pos + nave.assetto * Vector3(0.0, 2.0, nave.lunga() * capo)
		_mira(b, punto, true, "%s a %s" % [nave.tipo, "prua" if capo < 0.0 else "poppa"])
	nave.vivo = false
	fermo.vivo = true
	fermo.a_terra = true
	fermo.pos = Vector3(nave.pos.x, 20.0, nave.pos.z)
	_mira(b, fermo.pos, true, "aereo nemico fermo")
	_mira(b, fermo.pos, false, "aereo nemico fermo, senza la regola")


func _mira(b: Battaglia, punto: Vector3, regola: bool, cosa: String) -> void:
	var io: Aereo = b.giocatore
	var da: Vector3 = punto + Vector3(350.0, 200.0, 350.0)
	io.metti(da, (punto - da).normalized(), 90.0)
	b.comandi_facili = regola
	b.presa._spara_fino = -1
	io.comandi.azzera()
	b._mirino(_dito(false))
	uguale(io.comandi.fuoco, regola, cosa)
