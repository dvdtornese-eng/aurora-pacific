class_name ManoFisica
extends RefCounted
## La mano di un pilota sul modello a forze (volo «Realistico» o «Personalizzato»): si inclina l'ala verso dove si vuole andare e
## si tira fin dove l'ala regge. Legge quello che un pilota sente e scrive ComandiVolo, come farebbe chi gioca.
## Serve nei filmati, quando chi gioca non tocca i comandi (Battaglia.tieni_dritto), e al pilota di prova.

const MARGINE_STALLO: float = 0.85       ## si tira fino all'85% di quello che l'ala può dare
const G_MASSIMI: float = 5.5
const SVELTEZZA: float = 1.6             ## rad/s di virata chiesti per ogni radiante di errore
const SALITA: float = 0.15               ## pendenza che il motore regge a lungo
const ALTO_ABBASTANZA: float = 60.0      ## m sul suolo: sotto, andando dritti si sale piano
const GUARDA_AVANTI: Array[float] = [0.0, 2.0, 4.0, 6.0]    ## s


## porta il muso verso `meta`; `tremo` è l'errore della mano (rad, di lato e in su); `va` è la velocità di ciò che si insegue:
## chi gli sta dietro tira già quanto serve a seguirlo, invece di restare sempre un po' indietro
static func verso(io: Aereo, c: ComandiVolo, meta: Vector3, tremo: Vector2 = Vector2.ZERO, va: Vector3 = Vector3.INF) -> void:
	# si sale ripidi solo con la velocità d'avanzo; poi piano, e chi è lento abbassa il muso
	var m: VoloFisico = io.modello as VoloFisico
	var d: Vector3 = (meta - io.pos).normalized()
	var avanza: float = m.velocita / maxf(m.velocita_stallo, 1.0)        # quante volte la velocità di stallo
	d.y = minf(d.y, lerpf(-0.1, SALITA, clampf((avanza - 1.25) / 0.45, 0.0, 1.0)) + clampf(avanza - 2.0, 0.0, 1.0))
	var gira: Vector3 = Vector3.ZERO
	if va != Vector3.INF:
		var lontano: float = maxf(meta.distance_to(io.pos), 60.0)
		var di_lato: Vector3 = va - io.vel
		gira = ((di_lato - d * di_lato.dot(d)) / lontano).limit_length(0.8)
	_porta(io, c, io.assetto * Vector3.FORWARD, d, tremo, gira)


## ali piatte e quota ferma; vicino al suolo, o con una collina davanti, sale piano
static func dritto(io: Aereo, c: ComandiVolo, mondo: MondoSim) -> void:
	var m: VoloFisico = io.modello as VoloFisico
	var alto: float = 0.0
	for s: float in GUARDA_AVANTI:
		alto = maxf(alto, mondo.quota_suolo(io.pos.x + io.vel.x * s, io.pos.z + io.vel.z * s))
	# appena staccati si sta piatti a prendere velocità, coi flap fuori; poi si sale
	var svelto: float = clampf((m.velocita / maxf(m.velocita_stallo, 1.0) - 1.15) * 4.0, 0.0, 1.0)
	var sale: float = clampf((ALTO_ABBASTANZA - (io.pos.y - alto)) / 200.0, 0.0, 0.14) * svelto
	if m.velocita < m.velocita_stallo * 1.8:
		c.manetta = 1.0
	if m.velocita < m.velocita_stallo * 1.4:
		c.flap = 0.5
	var d: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z)
	d = d.normalized() if d.length_squared() > 1.0 else io.assetto * Vector3.FORWARD
	_porta(io, c, io.vel / maxf(io.vel.length(), 1.0), d + Vector3.UP * sale, Vector2.ZERO)


## porta `muso` (il muso vero per mirare, la rotta per andare dritti) nella direzione `dove`, che intanto gira di `gira` (rad/s)
static func _porta(io: Aereo, c: ComandiVolo, muso: Vector3, dove: Vector3, tremo: Vector2, gira: Vector3 = Vector3.ZERO) -> void:
	var m: VoloFisico = io.modello as VoloFisico
	var v: float = maxf(io.vel.length(), 20.0)
	var d: Vector3 = (dove.normalized() + io.assetto * Vector3(tremo.x, tremo.y, 0.0)).normalized()
	var fuori: float = Numeri.arcotan2(muso.cross(d).length(), muso.dot(d))
	var di_lato: Vector3 = d - muso * d.dot(muso)
	if di_lato.length_squared() < 0.0001 and muso.dot(d) < 0.0:
		di_lato = io.assetto * Vector3.UP
	var chiesta: Vector3 = Vector3.UP * Numeri.G
	if di_lato.length_squared() > 1e-10:
		chiesta += di_lato.normalized() * minf(fuori * SVELTEZZA, 1.2) * v
	chiesta += gira * v
	var nel_corpo: Vector3 = io.assetto.inverse() * chiesta
	# ali: si gira finché la portanza punta dove serve
	var manca: float = Numeri.arcotan2(nel_corpo.x, nel_corpo.y)
	c.rollio = clampf((manca * 2.6 + io.omega.z * 0.5) / maxf(m.rollio_massimo, 0.3), -1.0, 1.0)
	# stick: quanti g, senza passare lo stallo; storti si tira poco
	var tetto: float = minf(G_MASSIMI, m.carico_aerodinamico * MARGINE_STALLO)
	var g: float = clampf(nel_corpo.y / Numeri.G, -0.5, maxf(tetto, 0.5))
	var alfa: float = m.alfa_per_carico(g)
	# senza aiuti lo stick è l'incidenza, con gli aiuti sono i g: in mezzo, un po' e un po'
	var centro: float = m.alfa_centraggio
	var diretto: float = (alfa - centro) / maxf(m.alfa_fondo_su - centro, 0.01) if alfa >= centro else (alfa - centro) / maxf(centro - m.alfa_fondo_giu, 0.01)
	var chiesto: float = (g - m.n_centro) / maxf(m.n_su - m.n_centro, 0.1) if g >= m.n_centro else (g - m.n_centro) / maxf(m.n_centro - m.n_giu, 0.1)
	c.beccheggio = clampf(lerpf(diretto, chiesto, m.aiuti.assistenza), -1.0, 1.0)


## quanta quota serve per uscire dalla picchiata in cui si è: chi guarda l'altimetro richiama prima
static func richiamata(io: Aereo) -> float:
	var m: VoloFisico = io.modello as VoloFisico
	var v: float = maxf(io.vel.length(), 20.0)
	if io.vel.y >= 0.0:
		return 0.0
	var g: float = clampf(minf(G_MASSIMI, m.carico_aerodinamico * MARGINE_STALLO) - 1.0, 0.5, 4.0)
	var piano: float = sqrt(io.vel.x * io.vel.x + io.vel.z * io.vel.z) / v
	return v * v * (1.0 - piano) / (g * Numeri.G) - io.vel.y * (1.0 + absf(io.bancata) / maxf(m.rollio_massimo, 0.3))
