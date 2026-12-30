extends Prova
## Battaglia aperta, quanto resistono aerei e navi (Davide, 29/12): aerei il 30% in più, almeno due bombe per affondare una nave, le raffiche la
## danneggiano in 5, 10 o 15 minuti di passaggi ma non la affondano.

const BOMBE: Dictionary[StringName, int] = {&"trasporto": 2, &"cacciatorpediniere": 2, &"incrociatore": 3, &"portaerei": 3, &"corazzata": 4}
const MINUTI_A_META: Dictionary[StringName, int] = {&"trasporto": 5, &"cacciatorpediniere": 5, &"incrociatore": 10, &"portaerei": 15,
	&"corazzata": 15}


func _apri(modo: StringName = &"atollo", regole: Dictionary = {}) -> Battaglia:
	var m: Dictionary = Modi.missione(modo, {"aereo": "f6f", "seme": 1})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	if not regole.is_empty():
		m["regole"] = regole
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 1)
	_passo(b, ComandiVolo.new())      # le navi già in fiamme prendono le loro bombe al primo passo
	return b


func _passo(b: Battaglia, c: ComandiVolo) -> Array[Evento]:
	# qui si misura solo ciò che fa chi gioca: le bombe e i siluri degli altri non ci sono
	for o: Ordigno in b.ordigni.duplicate():
		if o.padrone != b.giocatore.id:
			b.ordigni.erase(o)
			b.altri.erase(o)
	b.eventi.clear()
	b.passo(c)
	b.passo_n += 1
	return b.eventi


## la prima nave nemica di quella classe, intatta (o già in fiamme)
func _nave(b: Battaglia, classe: StringName, in_fiamme: bool = false) -> Nave:
	for n: Nave in b.navi:
		if n.classe == classe and n.vivo and not n.affonda and n.squadra != b.giocatore.squadra and (n.bombe > 0) == in_fiamme:
			return n
	return null


## chi gioca lascia una bomba vera appena sopra il ponte; vero se la nave va giù
func _bomba(b: Battaglia, n: Nave) -> bool:
	b.giocatore.carico_rimasto = 1
	b._carichi[b.giocatore.id] = [&"bomba_500"]
	b._molla(b.giocatore, &"giocatore", n, Vector3.ZERO)
	var o: Ordigno = b.ordigni[b.ordigni.size() - 1]
	o.pos = n.pos + Vector3(0.0, n.ponte() + 15.0, 0.0)
	o.vel = n.vel + Vector3(0.0, -60.0, 0.0)
	for k: int in 120:
		for e: Evento in _passo(b, ComandiVolo.new()):
			if e.tipo == Evento.Tipo.NAVE_COLPITA and e.chi == n.id and e.da == b.giocatore.id:
				return n.affonda
	verifica(false, "la bomba lasciata sopra %s non la prende" % n.nome)
	return n.affonda


func prova_gli_aerei_reggono_il_30_in_piu() -> void:
	var aperta: Battaglia = _apri()
	var altrove: Battaglia = _apri(&"dogfight")
	vicino(altrove.colpi.letalita / aperta.colpi.letalita, 1.3, 0.001, "solo nella Battaglia aperta i colpi fanno meno male")
	var chiesta: Battaglia = _apri(&"dogfight", {"resistenza_nuova": true})
	vicino(chiesta.colpi.letalita, aperta.colpi.letalita, 0.001, "e nelle missioni che la chiedono")
	# e si vede: gli stessi colpi sugli stessi aerei ne servono circa il 30% in più per metterli fuori combattimento
	var normali: float = _colpi_per_abbattere(altrove, altrove.colpi.letalita)
	var duri: float = _colpi_per_abbattere(altrove, aperta.colpi.letalita)
	verifica(duri / normali > 1.15 and duri / normali < 1.45, "colpi per abbattere uno Zero: %.1f invece di %.1f" % [duri, normali])


## media su 300 Zero presi in coda con la mitragliatrice pesante americana
func _colpi_per_abbattere(b: Battaglia, letalita: float) -> float:
	var w: Armi.Arma = b.armi.armamento(&"f6f").gruppi[0].arma
	var totale: int = 0
	var eventi: Eventi = Eventi.new()
	for seme: int in 300:
		var a: Aereo = Aereo.new()
		a.tipo = &"a6m"
		var d: Danni = Danni.prepara(a, b.sagome, b.armi)
		a.danni = d
		var caso: Caso = Caso.new(seme)
		var k: int = 0
		while k < 2000 and not d.fuori_combattimento():
			# da dietro, sparsi su fusoliera e ali
			var verso: Vector3 = Vector3(caso.tra(-0.05, 0.05), caso.tra(-0.05, 0.05), -1.0).normalized()
			var da: Vector3 = Vector3(caso.tra(-4.0, 4.0), caso.tra(-0.5, 0.5), 9.0)
			var t: float = d.sagoma.primo(da, da + verso * 20.0)
			if t >= 0.0:
				d.colpo(a, d.sagoma.ultima, da + verso * (20.0 * t), verso, w, w.velocita, letalita, 1, eventi, caso)
				k += 1
			eventi.svuota()
		totale += k
	return totale / 300.0


func prova_quante_bombe_per_affondare_una_nave() -> void:
	var b: Battaglia = _apri()
	for classe: StringName in BOMBE:
		for in_fiamme: bool in [false, true]:
			var n: Nave = _nave(b, classe, in_fiamme)
			if n == null:
				verifica(in_fiamme, "nella battaglia manca una nave intatta: %s" % classe)
				continue
			var k: int = 1
			while not _bomba(b, n) and k < 8:
				k += 1
			if in_fiamme:
				verifica(k >= 2, "%s già in fiamme: ne servono almeno due (%d)" % [n.nome, k])
			else:
				uguale(k, BOMBE[classe], "bombe per affondare %s (%s) intatta" % [n.nome, classe])


func prova_il_siluro_vale_due_bombe() -> void:
	var b: Battaglia = _apri()
	var n: Nave = _nave(b, &"incrociatore")
	b.giocatore.carico_rimasto = 1
	b._carichi[b.giocatore.id] = [&"siluro_mk13"]
	b._molla(b.giocatore, &"giocatore", n, Vector3.ZERO)
	var o: Ordigno = b.ordigni[b.ordigni.size() - 1]
	var fianco: Vector3 = n.assetto * Vector3.RIGHT
	o.pos = n.pos + fianco * (n.larga() * 0.5 + 4.0)
	o.pos.y = -1.0
	o.vel = -fianco * 20.0
	o.corsa = Ordigno.ARMA + 100.0
	o.guasto = false
	o.in_acqua = true
	for k: int in 120:
		_passo(b, ComandiVolo.new())
		if n.integrita < 1.0:
			break
	vicino(n.integrita, 1.0 - 2.0 / 3.0, 0.02, "un siluro toglie a un incrociatore quanto due bombe su tre")
	verifica(not n.affonda, "e non basta da solo")
	verifica(_bomba(b, n), "poi una bomba lo affonda")


## un passaggio: tre secondi di colpi veri addosso alla nave, da 350 m sul fianco
func _passaggio(b: Battaglia, n: Nave, c: ComandiVolo) -> int:
	var io: Aereo = b.giocatore
	var fuochi: int = 0
	for k: int in 180:
		var centro: Vector3 = n.pos + Vector3(0.0, n.ponte() * 0.5, 0.0)
		var da: Vector3 = centro + n.assetto * Vector3(350.0, 0.0, 0.0) + Vector3(0.0, 60.0, 0.0)
		io.pos = da
		io.assetto = Basis.looking_at(centro - da).get_rotation_quaternion()
		io.vel = (centro - da).normalized() * 90.0
		io.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
		(io.modello as VoloArcade).inizia(io)
		for e: Evento in _passo(b, c):
			if e.tipo == Evento.Tipo.INCENDIO and e.chi == n.id and e.da == io.id:
				fuochi += 1
	return fuochi


func prova_le_raffiche_danneggiano_ma_non_affondano() -> void:
	var fuoco: ComandiVolo = ComandiVolo.new()
	fuoco.fuoco = true
	for classe: StringName in [&"cacciatorpediniere", &"incrociatore", &"portaerei", &"corazzata"]:   # il trasporto è come il primo
		var b: Battaglia = _apri()
		var n: Nave = _nave(b, classe)
		var passaggi: int = MINUTI_A_META[classe] * 2          # uno ogni trenta secondi
		var fuochi: int = 0
		for k: int in passaggi:
			fuochi += _passaggio(b, n, fuoco)
		verifica(n.integrita > 0.4 and n.integrita < 0.62, "%s: dopo %d minuti di passaggi è a circa metà (%.2f)" % [classe, MINUTI_A_META[classe], n.integrita])
		verifica(fuochi >= 3, "%s: le raffiche accendono fuochi (%d)" % [classe, fuochi])
		verifica(n.canne_vive(8) < 8, "%s: e zittiscono pezzi" % classe)
		for k: int in passaggi:                        # altri il doppio di ciò che serve per arrivare al fondo
			_passaggio(b, n, fuoco)
		# si guarda la parte persa per le raffiche, non l'integrità: nella mischia un colpo degli altri può arrivare sulla stessa nave
		vicino(n.raffiche, 0.7, 0.03, "%s: di sole raffiche non scende sotto il 30%%" % classe)
		verifica(not n.affonda, "%s: e resta a galla" % classe)
		verifica(_bomba(b, n), "%s: da lì basta una bomba" % classe)
