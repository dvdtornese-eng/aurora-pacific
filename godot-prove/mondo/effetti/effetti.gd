class_name Effetti
extends Node3D
## Gli effetti del combattimento. `lancia(tipo, pos, verso, scala)` prende un effetto pronto dal serbatoio (nessun nodo
## creato mentre si gioca, tranne al primo caricamento). Il tempo è `Mondo.tempo`: stesso istante, stessa immagine.
##
## Tipi: esplosione_aria (verso = moto dell'aereo), flak, colonna_acqua, spruzzo (verso = direzione della fila),
## esplosione_terra, esplosione_nave, incendio (dura finché non si chiama `spegni`), tracciante e vampa (verso = tiro).

## quanti effetti di ogni tipo possono stare accesi insieme
const POSTI: Dictionary[StringName, int] = {
	&"esplosione_aria": 6, &"flak": 24, &"colonna_acqua": 6, &"spruzzo": 10, &"esplosione_terra": 4,
	&"esplosione_nave": 3, &"incendio": 4, &"tracciante": 6, &"vampa": 8,
}

var _max_particelle: int = 6000
var _densita: float = 1.0
var _max_luci: int = 6
var _moto: bool = true
var _serbatoio: Dictionary[StringName, Array] = {}
var _luci: Array[OmniLight3D] = []
var _pronto: bool = false


func imposta_profilo(p: ProfiloGrafico) -> void:
	_max_particelle = p.particelle_max
	_densita = p.particelle_densita
	_max_luci = p.luci_lampo_max
	# i vettori di moto (quattro letture in più per pixel) solo col renderer grande
	_moto = p.renderer == &"forward_plus"
	_prepara()


func _ready() -> void:
	if not _pronto:
		_prepara.call_deferred()


func _prepara() -> void:
	for c: Node in get_children():
		c.queue_free()
	_serbatoio.clear()
	_luci.clear()
	var ricette := RicetteEffetti.new(_densita, _moto)
	for tipo: StringName in POSTI:
		var r: Dictionary = ricette.crea(tipo)
		var posti: Array[Effetto] = []
		for i: int in POSTI[tipo]:
			var e := Effetto.new()
			add_child(e)
			e.costruisci(tipo, r)
			posti.append(e)
		_serbatoio[tipo] = posti
	for i: int in _max_luci:
		var l := OmniLight3D.new()
		l.shadow_enabled = false
		l.omni_attenuation = 1.4
		l.visible = false
		add_child(l)
		_luci.append(l)
	_pronto = true


func lancia(tipo: StringName, pos: Vector3, verso: Vector3 = Vector3.UP, scala: float = 1.0) -> Effetto:
	if not _pronto:
		_prepara()
	if not _serbatoio.has(tipo):
		push_error("Effetto sconosciuto: %s" % tipo)
		return null
	var scelto: Effetto = null
	for e: Effetto in _serbatoio[tipo]:
		if not e.attivo:
			scelto = e
			break
		if scelto == null or e.nascita < scelto.nascita:
			scelto = e
	_spegni_luce(scelto)
	scelto.ferma()
	_rispetta_tetto(scelto.particelle)
	var suolo: float = -100000.0
	if scelto.ricetta.has("suolo"):
		suolo = scelto.ricetta["suolo"]
		# effetti appoggiati (terra, mare, nave): la quota è quella del punto colpito
		if tipo != &"esplosione_aria":
			suolo = pos.y
		if tipo == &"esplosione_nave":
			suolo = 0.0
	scelto.avvia(pos, verso, scala, Mondo.tempo, suolo)
	scelto.aggiorna(Mondo.tempo)
	if scelto.ricetta.has("luce"):
		_dai_luce(scelto, scala)
	return scelto


## Scia dalla punta di un'ala (nodo Trail3D di Godot 4.8). Si appende alla punta e nasce spenta: il chiamante mette
## `emitting = true` solo con un forte fattore di carico, e chiama `clear()` se sposta l'aereo di colpo (replay).
## Il Trail3D registra col proprio delta, non con `Mondo.tempo`.
func scia_ala(punta: Node3D, larga: float = 0.35, dura: float = 0.9) -> Trail3D:
	var s := Trail3D.new()
	s.emitting = false
	s.lifetime = dura
	s.width = larga
	s.min_section_length = 1.0
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.6))
	c.add_point(Vector2(1.0, 1.0))
	s.width_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.95, 0.97, 1.0, 0.45))
	g.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
	s.color_gradient = g
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	punta.add_child(s)
	return s


func spegni(e: Effetto) -> void:
	_spegni_luce(e)
	e.ferma()


func particelle_accese() -> int:
	var n: int = 0
	for posti: Array in _serbatoio.values():
		for e: Effetto in posti:
			if e.attivo:
				n += e.particelle
	return n


## sopra il tetto si spengono i più vecchi (gli incendi restano)
func _rispetta_tetto(nuove: int) -> void:
	var tot: int = particelle_accese() + nuove
	while tot > _max_particelle:
		var vecchio: Effetto = null
		for posti: Array in _serbatoio.values():
			for e: Effetto in posti:
				if e.attivo and e.tipo != &"incendio" and (vecchio == null or e.nascita < vecchio.nascita):
					vecchio = e
		if vecchio == null:
			return
		tot -= vecchio.particelle
		spegni(vecchio)


func _dai_luce(e: Effetto, scala: float) -> void:
	if _luci.is_empty():
		return
	var libera: OmniLight3D = null
	for l: OmniLight3D in _luci:
		if not l.visible:
			libera = l
			break
		if libera == null or l.light_energy < libera.light_energy:
			libera = l
	for posti: Array in _serbatoio.values():
		for altro: Effetto in posti:
			if altro.luce == libera:
				altro.luce = null
	var d: Dictionary = e.ricetta["luce"]
	libera.light_color = d["colore"]
	libera.omni_range = float(d["portata"]) * scala
	libera.position = e.position + Vector3.UP * float(d["alta"]) * scala
	libera.visible = true
	e.luce = libera
	_accendi(e, 0.0)


func _spegni_luce(e: Effetto) -> void:
	if e.luce != null:
		e.luce.visible = false
		e.luce = null


func _accendi(e: Effetto, eta: float) -> void:
	var d: Dictionary = e.ricetta["luce"]
	var forza: float = float(d["energia"])
	if d["fissa"]:
		# tremolio del fuoco: somma di seni, uguale a ogni giro
		forza *= 0.8 + 0.12 * sin(eta * 17.0) + 0.08 * sin(eta * 41.0 + 1.3)
	else:
		var u: float = clampf(eta / float(d["durata"]), 0.0, 1.0)
		forza *= (1.0 - u) * (1.0 - u)
	e.luce.light_energy = forza
	if not d["fissa"] and eta > float(d["durata"]):
		_spegni_luce(e)


func _process(_delta: float) -> void:
	var t: float = Mondo.tempo
	for posti: Array in _serbatoio.values():
		for e: Effetto in posti:
			if not e.attivo:
				continue
			var eta: float = e.aggiorna(t)
			if e.finito(eta):
				spegni(e)
			elif e.luce != null:
				_accendi(e, eta)
