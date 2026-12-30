extends Prova
## Davide, 29/12: il fuoco delle navi «può aumentare del doppio… non come quantità delle origini del fuoco, ma come intensità»; «si devono vedere
## un po' più i lampi alla partenza e un po' meno i traccianti di ciò che arriva da terra… solo la linea un po' prima che arrivi verso la tua
## posizione». Un minuto di Battaglia aperta contato come lo si vede: lampi, linee e scoppi.

const SECONDI: float = 60.0
const LINEE_PRIMA: float = 1.9        ## lampi e linee al secondo della portaerei a 1500 m com'era il 28/12, contati con questa stessa prova
const SCOPPI_PRIMA: float = 2.0       ## e scoppi al secondo attorno a chi gioca

var lampi: int = 0
var linee: int = 0
var insieme: int = 0        ## il massimo di linee in cielo della nave guardata
var scoppi: int = 0
var schizzi: int = 0        ## colpi caduti attorno a chi gioca
var storti: int = 0         ## e quelli finiti dove non si devono vedere: addosso, dietro o fuori dall'acqua
var accese: int = 0         ## il massimo di lampi accesi insieme, di tutti


## un minuto con chi gioca fermo a `metri` da `chi` (una nave o una postazione a terra); `sola`: nessun altro spara
func _minuto(metri: float, terra: bool, sola: bool, quota: float = -1.0) -> void:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"aereo": "f4f", "seme": 3}), 3)
	b.sorpresa = false
	var qui: Mezzo = null
	if terra:
		for x: Batteria in b.batterie:
			if x.a_bordo == null and x.squadra != b.giocatore.squadra and Batteria.MITRAGLIERE.has(x.arma):
				qui = x
				break
	else:
		for n: Nave in b.navi:
			if n.squadra != b.giocatore.squadra and n.classe == &"portaerei":
				qui = n
				break
	verifica(qui != null, "nella Battaglia aperta c'è chi spara")
	for x: Batteria in b.batterie:
		x.accesa = true
		if sola and x != qui and x.a_bordo != qui:
			x.vivo = false
	if sola:
		for n: Nave in b.navi:
			n.vivo = n.vivo and n == qui
	Mondo.scorre = false
	Mondo.tempo = 100.0
	Mondo.metti_origine(qui.pos)
	var fx: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(fx)
	var camera := Camera3D.new()
	radice.add_child(camera)
	fx.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	fx.imposta_camera(camera)
	fx._batterie = b.batterie
	fx.aerei.giocatore = b.giocatore.id
	var palco := Node3D.new()
	radice.add_child(palco)
	var v := VistaAereo.new()
	palco.add_child(v)
	v.prepara(b.giocatore, load("res://profili/mobile.tres") as ProfiloGrafico)
	fx.metti_viste({b.giocatore.id: v} as Dictionary[int, VistaMezzo])
	var suoi: Dictionary = {qui.id: true}
	for x: Batteria in b.batterie:
		if x.a_bordo == qui:
			suoi[x.id] = true
	lampi = 0
	linee = 0
	insieme = 0
	accese = 0
	schizzi = 0
	storti = 0
	var scoppiati: int = b.fuoco_bordo.scoppiati
	var t: Traccianti = fx.traccianti
	b.giocatore.vel = Vector3(0.0, 0.0, -110.0)
	for i: int in int(SECONDI / Partita.DT):
		b.giocatore.pos = qui.pos + Vector3(metri * 0.97, metri * 0.24 if quota < 0.0 else quota, 0.0)
		b.eventi.clear()
		b.fuoco_bordo.passo(Partita.DT, b)
		b.passo_n += 1
		Mondo.tempo += Partita.DT
		fx._primo_passo = -1
		for e: Evento in b.eventi:
			var l: int = t._vampa_n
			var c: int = t._numero
			fx.evento(e)
			if suoi.has(e.chi):
				lampi += t._vampa_n - l
				linee += t._numero - c
		var caduti: int = fx.scoppi._colpetto_n
		for c: Vector4 in fx._schizzi:
			storti += int(c.x <= Mondo.tempo and (c.y < 35.0 or absf(c.z) < 6.0))
		fx._cadono()
		schizzi += fx.scoppi._colpetto_n - caduti
		var ora: int = 0
		for n: int in t._colpi:
			ora += int(suoi.has(t._chi[n]) and t._nato[n] <= Mondo.tempo and t._fine[n] >= Mondo.tempo)
		insieme = maxi(insieme, ora)
		var luci: int = 0
		for f: float in t._vampa_fino:
			luci += int(f > Mondo.tempo)
		accese = maxi(accese, luci)
	scoppi = b.fuoco_bordo.scoppiati - scoppiati
	fx.queue_free()
	camera.queue_free()
	palco.queue_free()


## lampi e linee si contano sulla portaerei da sola: nella mappa nuova le navi sono così vicine che le bocche vanno a quelle più accosto.
## Gli scoppi davanti a chi gioca invece sono di tutta la flotta (29/12)
func prova_una_portaerei_a_1500_metri() -> void:
	_minuto(1500.0, false, true)
	verifica(lampi / SECONDI >= LINEE_PRIMA * 2.0, "lampi almeno il doppio di prima (%.1f al secondo)" % (lampi / SECONDI))
	verifica(linee / SECONDI >= LINEE_PRIMA * 1.7 and linee / SECONDI <= 4.6, "linee circa il doppio (%.1f al secondo)" % (linee / SECONDI))
	verifica(insieme <= 5 and insieme >= 4, "e in cielo mai più di 5 insieme (%d)" % insieme)
	_minuto(1500.0, false, false)
	verifica(scoppi / SECONDI >= SCOPPI_PRIMA * 1.8 and scoppi / SECONDI <= FuocoDiBordo.CONO_SCOPPI * 1.05, "scoppi il doppio (%.1f al secondo)" % (scoppi / SECONDI))
	verifica(FuocoDiBordo.CANNE == 48 and FuocoDiBordo.POSTI[&"portaerei"] == 16, "le bocche restano quelle: aumenta il ritmo")


func prova_da_vicino_non_diventa_un_muro() -> void:
	_minuto(700.0, false, false)
	verifica(insieme <= 5, "anche da vicino mai più di 5 linee insieme (%d)" % insieme)
	verifica(scoppi / SECONDI <= FuocoDiBordo.CONO_SCOPPI * 1.05, "gli scoppi si fermano a nove al secondo (%.1f)" % (scoppi / SECONDI))
	verifica(accese < Traccianti.VAMPE / 2, "l'anello dei lampi ne tiene il doppio (%d)" % accese)


func prova_una_postazione_a_terra() -> void:
	_minuto(900.0, true, true)
	verifica(lampi / SECONDI >= 5.0, "i lampi si vedono (%.1f al secondo)" % (lampi / SECONDI))
	verifica(insieme == 1 and linee / SECONDI <= 1.6, "una linea sola per volta (%d, %.1f al secondo)" % [insieme, linee / SECONDI])


## un colpo solo verso chi gioca: subito il lampo, la linea dalla metà del volo in poi; se arriva prima di farsi vedere non compare
func prova_la_linea_solo_quando_sta_per_arrivare() -> void:
	var t := Traccianti.new()
	radice.add_child(t)
	Mondo.scorre = false
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.tempo = 100.0
	var id: int = t.spara(Vector3.ZERO, Vector3(0.0, 0.0, -750.0), 1.1, &"contraerea_25", 9, 0.0, 100.0, 0.9)
	uguale(t.in_volo(), 0, "appena sparato la linea non c'è")
	Mondo.tempo = 101.0
	uguale(t.in_volo(), 1, "nell'ultima metà del volo sì")
	vicino(t._da[id % Traccianti.COLPI].z, -675.0, 0.5, "e nasce a mezza strada")
	Mondo.tempo = 102.2
	uguale(t.in_volo(), 0, "poi il cielo è pulito")
	Mondo.tempo = 200.0
	id = t.spara(Vector3.ZERO, Vector3(0.0, 0.0, -750.0), 1.1, &"contraerea_25", 9, 0.0, 200.0, 0.9)
	Mondo.tempo = 200.4
	uguale(t.a_segno(9, Vector3(0.0, 0.0, -300.0)), id, "colpisce qualcuno prima di farsi vedere")
	Mondo.tempo = 201.2
	uguale(t.in_volo(), 0, "e la linea non compare più")
	t.queue_free()


## Davide, 29/12: polvere dietro ai mezzi a terra in marcia
func prova_polvere_dietro_ai_mezzi_in_marcia() -> void:
	Mondo.scorre = false
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.tempo = 100.0
	var fx: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(fx)
	var camera := Camera3D.new()
	radice.add_child(camera)
	fx.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	fx.imposta_camera(camera)
	var carro := Aereo.new()
	carro.id = 5
	carro.tipo = &"sherman"
	carro.pos = Vector3(0.0, 2.0, -200.0)
	carro.vel = Vector3.ZERO
	var prima: int = fx.scoppi._colpetto_n
	fx.veicoli._polvere(carro)
	uguale(fx.scoppi._colpetto_n, prima, "fermo: niente polvere")
	carro.vel = Vector3(7.0, 0.0, 0.0)
	for i: int in 60:
		Mondo.tempo += 1.0 / 30.0
		fx.veicoli._polvere(carro)
	var sbuffi: int = fx.scoppi._colpetto_n - prima
	verifica(sbuffi >= 6 and sbuffi <= 10, "in marcia: uno sbuffo ogni quarto di secondo (%d in due secondi)" % sbuffi)
	fx.queue_free()
	camera.queue_free()


## (29/12) la scena del ponte di «Devotion»: chi passa basso fra le navi vede i colpi cadere in acqua attorno a sé; chi vola alto no
func prova_basso_sull_acqua_i_colpi_cadono_attorno() -> void:
	_minuto(1200.0, false, false, 25.0)
	verifica(schizzi / SECONDI >= 5.0 and schizzi / SECONDI <= 1.0 / Effetti.SCHIZZI_OGNI, "schizzi attorno (%.1f al secondo)" % (schizzi / SECONDI))
	uguale(storti, 0, "sempre davanti e di lato, mai addosso")
	_minuto(1200.0, false, false, 300.0)
	uguale(schizzi, 0, "a trecento metri nessuno")


## stesso riferimento: scoppi grigi e morbidi col lampo piccolo, di giorno niente palline arancioni in cielo; e il lampo di chi spara si vede
## anche su un iPhone vero, che ha tre volte i punti di quello delle prove
func prova_aspetto_della_contraerea() -> void:
	for ricetta: Dictionary in [RicetteScoppi.TUTTE[&"flak"], RicetteScoppi.CORTINA]:
		for strato: Dictionary in ricetta["strati"]:
			if str(strato["disegno"]) in ["a", "b"]:
				var t: Color = strato["tinta"]
				verifica(maxf(t.r, maxf(t.g, t.b)) - minf(t.r, minf(t.g, t.b)) < 0.04, "fumo grigio, non marrone")
				verifica(float(strato["sparisce"]) <= 0.15, "si scioglie presto, non resta una zolla")
			if str(strato["disegno"]) == "a":
				verifica(float(strato["vita"][1]) <= 1.4, "la palla dura un attimo")
			if strato["disegno"] is int and strato["disegno"] == RicetteScoppi.BAGLIORE:
				verifica(float(strato["r0"][1]) <= 15.0 and float(strato["vita"][1]) <= 0.2, "da lontano, di giorno, un punto che scatta")
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	verifica(codice.contains("0.0065 * min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y)"), "il lampo cresce coi punti del lato corto dello schermo")


## (29/12, sera) i lampi erano più grandi della nave, tagliati dallo scafo e sospesi sopra il ponte: misura con un tetto, quadro davanti a ciò che
## illumina, forma che cambia con l'angolo, e ogni vampa su un'arma del modello
func prova_lampi_dentro_la_nave() -> void:
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	var tetto: float = float(codice.get_slice("const float LAMPO_MAX = ", 1).get_slice(";", 0))
	verifica(tetto >= 3.0 and tetto <= 7.0 and codice.contains(", LAMPO_MAX));"), "da lontano il lampo resta sotto i sette metri")
	verifica(not codice.contains("ALONE_LAMPO"), "niente alone largo il doppio attorno al lampo")
	verifica(codice.contains("p = (p + di_lato * gr * 0.45) * stretto;"), "il quadro sta davanti allo scafo, non dentro")
	var particelle: String = (load("res://effetti/scoppi/particelle.gdshader") as Shader).code
	verifica(particelle.contains("centro += n * via;"), "e così gli aloni degli scoppi")
	for nome: StringName in RicetteScoppi.TUTTE:
		for strato: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			if strato["disegno"] is int and strato["disegno"] == RicetteScoppi.BAGLIORE:
				verifica(float(strato["r0"][1]) <= 34.0, "%s: l'alone non è più largo di una portaerei" % nome)
	var nave := Nave.new()
	nave.tipo = &"akagi"
	nave.pos = Vector3(500.0, 0.0, -900.0)
	nave.assetto = Basis(Vector3.UP, 0.7)
	var bordo := Batteria.new()
	bordo.a_bordo = nave
	var s: SchedaMezzo = SchedaMezzo.di(&"akagi", &"nave")
	for p: int in 16:
		var dove: Vector3 = Effetti.alla_bocca(FuocoDiBordo.postazione(nave, p, 16), Vector3.UP, bordo)
		var qui: Vector3 = nave.assetto.inverse() * (dove - nave.pos)
		var vicina: float = INF
		for i: int in s.punti[&"bocche"].size():
			vicina = minf(vicina, qui.distance_to(s.punto(&"bocche", i)))
		verifica(vicina < 0.01, "canna %d: su un'arma del modello" % p)
	var terra := Batteria.new()
	terra.pos = Vector3(100.0, 3.0, 40.0)
	verifica(Effetti.alla_bocca(terra.pos + Vector3(7.0, 1.6, 0.0), Vector3.FORWARD, terra).distance_to(terra.pos) < 3.5, "a terra il lampo esce dalla postazione, non dall'erba attorno")
	var spoglia := Nave.new()
	spoglia.tipo = &"nessuna"
	uguale(Effetti.alla_bocca(Vector3.ONE, Vector3.UP, spoglia), Vector3.ONE, "senza armi nella scheda resta dov'era")


## (29/12) a parità di costo. L'alone è una particella dell'effetto, al posto di un'altra: il totale non cresce
func prova_l_alone_a_parita_di_peso() -> void:
	var prima: Dictionary[StringName, int] = {&"flak": 14, &"vampata": 22, &"bomba_terra": 41, &"bomba_nave": 64, &"incendio": 45, &"fuoco_mare": 24, &"rogo": 42}
	for nome: StringName in prima:
		var quante: int = 0
		var aloni: int = 0
		for strato: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			quante += int(strato.get("n", 1))
			if strato["disegno"] is int and strato["disegno"] == RicetteScoppi.BAGLIORE:
				aloni += 1
		uguale(aloni, 1, "%s ha il suo alone" % nome)
		verifica(quante <= prima[nome], "%s: particelle %d, non più di %d" % [nome, quante, prima[nome]])


## Il fuoco da terra si vede come quello delle navi. Nave, postazione, cannone di un aeroporto e carro:
## lo stesso lampo, senza sbuffo, una linea al massimo per chi sta a terra; dove arriva il colpo di un carro schizza terra
func prova_a_terra_come_sulle_navi() -> void:
	Mondo.scorre = false
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.tempo = 100.0
	var fx: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(fx)
	var camera := Camera3D.new()
	radice.add_child(camera)
	fx.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	fx.imposta_camera(camera)
	var nave := Nave.new()
	nave.id = 10
	nave.classe = &"cacciatorpediniere"
	var bordo := Batteria.new()
	bordo.id = 11
	bordo.a_bordo = nave
	var terra := Batteria.new()
	terra.id = 12
	fx._batterie = [bordo, terra] as Array[Batteria]
	# una postazione col suo modello in scena: è il caso vero
	var in_scena := VistaTerra.new()
	in_scena.mezzo = Batteria.new()
	in_scena.mezzo.id = 14
	radice.add_child(in_scena)
	fx.viste[14] = in_scena
	var t: Traccianti = fx.traccianti
	for chi: Array in [[14, &"mitragliere_25"], [14, &"mitragliere_127"], [11, &"tipo99_2"], [12, &"tipo99_2"], [12, &"flak_76"], [13, &"flak_76"], [13, &"tipo99_2"]]:
		var lampi_prima: int = t._vampa_n
		var sbuffi_prima: int = t._sbuffo_n
		var linee_prima: int = t._numero
		for i: int in 10:
			var e := Evento.new(Evento.Tipo.SPARO, Vector3(0.0, 3.0, -300.0))
			e.chi = chi[0]
			e.nome = chi[1]
			e.verso = Vector3.RIGHT
			e.forza = 1.0
			fx.evento(e)
		uguale(t._vampa_n - lampi_prima, 10, "%s: un lampo a colpo" % [chi])
		uguale(t._sbuffo_n, sbuffi_prima, "%s: senza sbuffo" % [chi])
		if chi[0] != 11:
			verifica(t._numero - linee_prima <= Effetti.IN_CIELO_TERRA, "%s: una linea al massimo" % [chi])
	var colpetti: int = fx.scoppi._colpetto_n
	var cortina: int = fx.scoppi._cortina_n
	var arriva := Evento.new(Evento.Tipo.COLPO_TERRA, Vector3(0.0, 3.0, -300.0))
	arriva.nome = &"granata"
	fx.evento(arriva)
	verifica(fx.scoppi._colpetto_n > colpetti and fx.scoppi._cortina_n == cortina and fx.scoppi.vivi() == 0, "il colpo di un carro alza terra, non fuoco")
	in_scena.queue_free()
	fx.queue_free()
	camera.queue_free()


## Le portaerei si vedono sparare con i cannoni, anche sulle navi nemiche: a ogni colpo un lampo e una fumata, dal fianco della nave, senza occupare
## i posti delle esplosioni e senza passare la misura della nave
func prova_le_portaerei_sparano_coi_cannoni() -> void:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"aereo": "f4f", "seme": 3}), 3)
	var fx: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(fx)
	fx.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	var camera := Camera3D.new()
	radice.add_child(camera)
	fx.imposta_camera(camera)
	fx._batterie = b.batterie
	Mondo.scorre = false
	Mondo.tempo = 100.0
	var viste: Dictionary[int, VistaMezzo] = {}
	var portaerei: Array[Nave] = []
	for n: Nave in b.navi:
		if n.classe == &"portaerei":
			portaerei.append(n)
			var v := VistaMezzo.new()
			radice.add_child(v)
			v.mezzo = n
			viste[n.id] = v
	fx.metti_viste(viste)
	var salve: Dictionary = {}
	var schizzi_loro: int = 0
	var lampi_visti: int = 0
	var fumate: int = 0
	var posti: int = 0
	var lontani: int = 0
	for i: int in 40 * 60:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		Mondo.tempo += Partita.DT
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.COLPO_MARE and e.forza == 127.0:
				schizzi_loro += 1
			if e.tipo != Evento.Tipo.SALVA_NAVE or not viste.has(e.chi):
				continue
			var n: Nave = viste[e.chi].mezzo as Nave
			salve[e.chi] = salve.get(e.chi, 0) + 1
			Mondo.metti_origine(n.pos)
			camera.position = Vector3(300.0, 60.0, 0.0)
			var l: int = fx.traccianti._vampa_n
			var c: int = fx.scoppi._colpetto_n
			var p: int = fx.scoppi._numero
			fx._primo_passo = -1
			fx.evento(e)
			lampi_visti += fx.traccianti._vampa_n - l
			fumate += int(fx.scoppi._colpetto_n != c)
			posti += fx.scoppi._numero - p
			var qui: Vector3 = n.assetto.inverse() * (e.pos - n.pos)
			lontani += int(absf(qui.x) > n.larga() * 0.5 or absf(qui.z) > n.lunga() * 0.5)
	var in_tutto: int = 0
	for n: Nave in portaerei:
		in_tutto += int(salve.get(n.id, 0))
		verifica(int(salve.get(n.id, 0)) >= 15 or n.affonda or not n.vivo, "%s spara con i cannoni almeno ogni due secondi e mezzo (%d in 40 s)" % [n.nome, salve.get(n.id, 0)])
		verifica(n.tira_danno == 0.0, "e non affonda nessuno da sola")
	verifica(portaerei.size() >= 7, "ci sono tutte le portaerei (%d)" % portaerei.size())
	uguale(lampi_visti, in_tutto, "a ogni colpo un lampo")
	uguale(fumate, in_tutto, "e una fumata")
	uguale(posti, 0, "senza occupare i posti delle esplosioni")
	uguale(lontani, 0, "tutti dalla nave")
	verifica(schizzi_loro > in_tutto / 3, "le granate cadono in acqua attorno alle navi nemiche (%d)" % schizzi_loro)
	var f: Dictionary = RicetteScoppi.COLPETTI[&"fumata"]["strati"][0]
	verifica(float(f["r1"][1]) * Effetti.FUMATA_CRESCE <= 12.0, "la fumata resta più piccola della nave")
	fx.queue_free()
	camera.queue_free()
	for v: VistaMezzo in viste.values():
		v.queue_free()
