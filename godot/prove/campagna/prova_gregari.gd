extends Prova
## «Gregari sempre presenti, un po' davanti» (richiesta di Davide; il 23/12 in 56 missioni su 80 nessuno rispondeva agli ordini).

const MISSIONI := "res://dati/campagna/missioni/"
## dove la storia vuole un volo solitario ("senza_gregario" nella missione, con il perché)
const SOLI := ["op2-s1", "op7-g2", "op8-m3"]


func _missioni() -> PackedStringArray:
	var t: PackedStringArray = []
	for file: String in DirAccess.get_files_at(MISSIONI):
		if file.ends_with(".json"):
			t.append(file.get_basename())
	return t


func prova_ogni_missione_ha_un_gregario_che_obbedisce() -> void:
	var soli: Array = []
	for id: String in _missioni():
		var dati: Dictionary = Campagna.missione(StringName(id))
		var b: Battaglia = Battaglia.new()
		b.prepara(dati, 1)
		if dati.has("senza_gregario"):
			soli.append(id)
			continue
		var aspetta: bool = b.gruppi.has(Gregario.NOME) and not (b.gruppi[Gregario.NOME] as GruppoMissione).in_volo
		verifica(aspetta or not Ordini.gregari(b).is_empty(), "%s: nessuno risponde agli ordini" % id)
		for g: GruppoMissione in b.elenco:
			if not g.gregario or not g.in_volo or g.compito.get("tipo", "") != "segui" or g.sq.capo.pos.distance_to(b.giocatore.pos) > 200.0:
				continue
			var a: Aereo = g.sq.capo
			var d: Vector3 = a.pos - b.giocatore.pos
			verifica(d.dot(b.giocatore.avanti()) > 30.0, "%s: il gregario parte %d m dietro di te, non si vede" % [id, -d.dot(b.giocatore.avanti())])
			verifica(a in b.aerei and a.vivo and a.danni != null, "%s: il gregario non è un aereo vero che si può colpire" % id)
	soli.sort()
	uguale(soli, SOLI, "le missioni di volo solitario: se la storia ne vuole un'altra, si aggiunge qui")


func prova_il_gregario_resta_davanti_e_risponde() -> void:
	for id: StringName in [&"op1-g2", &"op5-m3", &"op3-s2"]:        # due bimotori e un picchiatore
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(id), 1)
		var c: ComandiVolo = ComandiVolo.new()
		for i: int in 30 * 20:
			b.eventi.clear()
			b.tieni_dritto(c)
			b.passo(c)
			b.passo_n += 1
		var visto: bool = false
		for g: GruppoMissione in b.elenco:
			if g.gregario:
				var d: Vector3 = g.sq.capo.pos - b.giocatore.pos
				visto = d.dot(b.giocatore.avanti()) > 30.0 and d.length() < 150.0
		verifica(visto, "%s: in volo dritto il gregario deve stare un po' davanti" % id)
		verifica(Ordini.dai(b, Ordini.Ordine.IN_FORMAZIONE), "%s: l'ordine non lo sente nessuno" % id)


func prova_chi_parte_dal_ponte_lo_trova_in_volo() -> void:
	for id: StringName in [&"op2-m1", &"op8-s1"]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(id), 1)
		var chi := PilotaMissione.per(id, 1)
		for i: int in 30 * 120:
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
			if b.gruppi.has(Gregario.NOME) and (b.gruppi[Gregario.NOME] as GruppoMissione).in_volo:
				break
		verifica(b.gruppi.has(Gregario.NOME) and (b.gruppi[Gregario.NOME] as GruppoMissione).in_volo, "%s: decollato, ma il gregario non arriva" % id)


## sul telefono c'è un solo tasto: «attacca», e premuto di nuovo «coprimi»
func prova_il_tasto_del_telefono_da_gli_ordini() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-s1"), 1)
	var comandi: ComandiGiocatore = ComandiGiocatore.new()
	var chi: PilotaMissione = PilotaMissione.per(&"op10-s1", 1) as PilotaMissione
	chi.bravura = 0.5
	# «attacca» vale per chi è qui attorno (Ordini.IN_VISTA), come nella Battaglia aperta: si aspetta che un nemico ci arrivi
	while not b.finita and b.secondi() < 200.0 and (Ordini._vicino(b) == null or Ordini.gregari(b).is_empty()):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(not b.finita and not Ordini.gregari(b).is_empty() and Ordini._vicino(b) != null, "c'è un nemico qui attorno e un gregario che ascolta")
	for atteso: Ordini.Ordine in [Ordini.Ordine.ATTACCA, Ordini.Ordine.COPRIMI]:
		comandi._premi_gregario()
		var c: ComandiVolo = ComandiVolo.new()
		comandi.leggi(c, b.passo_n)
		uguale(c.ordine, Ordini.TASTO, "il tasto dà il suo ordine")
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		var g: Array[GruppoMissione] = Ordini.gregari(b)
		verifica(not g.is_empty() and g[0].ordinato == atteso, "il gregario esegue %s" % Ordini.NOMI[atteso])
		# il segno sul bersaglio, e la scritta «copri», ci sono solo mentre attacca per te
		uguale(Ordini.attacca_per_me(b), atteso == Ordini.Ordine.ATTACCA, "attacca per te dopo %s" % Ordini.NOMI[atteso])


## un tocco sull'occhio: la camera guarda e, mezzo secondo dopo, parte l'ordine. Due tocchi cambiano nemico e basta.
func _occhio(comandi: ComandiGiocatore, quando: float, durata: float) -> void:
	comandi.orologio_ms = quando
	comandi._dita[0] = &"bersaglio"
	comandi._premi(&"bersaglio")
	verifica(comandi.guarda_bersaglio(), "premuto, la vista si gira subito")
	comandi.orologio_ms = quando + durata
	comandi._dito_su(0, false)


func _ordini_partiti(comandi: ComandiGiocatore, fino_a: float) -> int:
	comandi.orologio_ms = fino_a
	var c: ComandiVolo = ComandiVolo.new()
	comandi.leggi(c, 1)
	return 1 if c.ordine == Ordini.TASTO else 0


func prova_l_occhio_toccato_da_l_ordine_due_tocchi_no() -> void:
	var comandi: ComandiGiocatore = ComandiGiocatore.new()
	comandi.con_gregario = true
	var tasto: Control = Control.new()
	comandi._pulsanti[&"bersaglio"] = tasto
	_occhio(comandi, 1000.0, 100.0)
	uguale(_ordini_partiti(comandi, 1300.0), 0, "l'ordine aspetta l'eventuale secondo tocco")
	uguale(_ordini_partiti(comandi, 1600.0), 1, "un tocco solo dà l'ordine")
	uguale(_ordini_partiti(comandi, 1700.0), 0, "una volta sola")
	_occhio(comandi, 5000.0, 100.0)
	_occhio(comandi, 5250.0, 100.0)
	uguale(_ordini_partiti(comandi, 9000.0), 0, "due tocchi non danno ordini")
	_occhio(comandi, 10000.0, 100.0)
	uguale(_ordini_partiti(comandi, 10600.0), 1, "il primo tocco, da solo, l'ordine lo dà")
	_occhio(comandi, 11200.0, 100.0)      # a occhiata ancora aperta: cambia nemico
	_occhio(comandi, 12500.0, 100.0)
	uguale(_ordini_partiti(comandi, 16000.0), 0, "sfogliando i nemici non partono altri ordini")
	_occhio(comandi, 20000.0, 900.0)
	uguale(_ordini_partiti(comandi, 23000.0), 0, "tenuto guarda e basta")
	_occhio(comandi, 23100.0, 100.0)
	uguale(_ordini_partiti(comandi, 24000.0), 1, "dopo averlo tenuto, un tocco vale come primo")
	tasto.free()
