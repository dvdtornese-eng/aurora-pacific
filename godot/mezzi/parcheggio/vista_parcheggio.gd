class_name VistaParcheggio
extends VistaMezzo
## Aerei fermi sul campo: un bersaglio della simulazione, come gli altri edifici, disegnato con la copia leggera dell'aereo vero (cotta da
## strumenti/mondo/cuoci_fermi.gd dalla sua sagoma lontana) ripetuta in fila in un MultiMesh: un comando di disegno per tutta la fila.
## Caduta, gli stessi aerei restano storti e bruciati.

const AEREI: String = "res://mezzi/aerei/%s/%s"
## i caccia e gli aerosiluranti sono piccoli: da un chilometro erano puntini. Si vedono quasi il doppio del vero; i grandi un terzo in più
const PICCOLI: float = 1.45            ## sopra `Installazione.grandezza` (1,3 nella Battaglia aperta): 1,9 volte il vero
const GRANDI: float = 1.0
const BRUCIATO := Vector3(0.14, 0.12, 0.11)
## vernice più chiara del vero: sulle piazzole e sull'erba scura un aereo fermo si deve staccare
const CHIARA := Vector3(1.6, 1.6, 1.6)

## tipo → aereo, quanti, passo fra le loro mezzerie (m veri), quanto più grandi
const TIPI: Dictionary[StringName, Array] = {
	&"parcheggiati_f4f": [&"f4f", 4, 17.0, PICCOLI], &"parcheggiati_sbd": [&"sbd", 4, 18.0, PICCOLI], &"parcheggiati_tbf": [&"tbf", 3, 23.0, PICCOLI],
	&"parcheggiati_pby": [&"pby", 2, 38.0, GRANDI], &"parcheggiati_c47": [&"c47", 2, 36.0, GRANDI],
	&"parcheggiato_f4f": [&"f4f", 1, 0.0, PICCOLI], &"parcheggiato_sbd": [&"sbd", 1, 0.0, PICCOLI], &"parcheggiato_tbf": [&"tbf", 1, 0.0, PICCOLI],
	&"parcheggiato_c47": [&"c47", 1, 0.0, GRANDI], &"parcheggiato_pby": [&"pby", 1, 0.0, GRANDI],
	&"parcheggiati_a6m": [&"a6m", 4, 17.0, PICCOLI], &"parcheggiati_d3a": [&"d3a", 4, 19.0, PICCOLI], &"parcheggiati_b5n": [&"b5n", 3, 21.0, PICCOLI],
}

var _fila: MultiMeshInstance3D
var _vernice: ShaderMaterial
var _sotto: float = 0.0                 ## quanto il modello scende sotto il suo zero
var _in_piedi: bool = true


static func ha(tipo: StringName) -> bool:
	return TIPI.has(tipo)


## i due file che servono a quel tipo (la copia leggera e la vernice della sagoma): per chi li vuole pronti prima (Scorta)
static func vie(tipo: StringName) -> PackedStringArray:
	var a: StringName = TIPI[tipo][0]
	return PackedStringArray([ModelliLeggeri.CARTELLA + "fermo_%s.res" % a, AEREI % [a, a] + "_lontano_colore.webp"])


static func scala(tipo: StringName, grandezza: float) -> float:
	return grandezza * float(TIPI[tipo][3])


func prepara(m: Mezzo, p: ProfiloGrafico, _scritte_sue: Dictionary = {}) -> void:
	mezzo = m
	profilo = p
	name = "%s_%d" % [m.tipo, m.id]
	_pos_a = m.pos
	_pos_b = m.pos
	_ass_a = m.assetto
	_ass_b = m.assetto
	_in_piedi = m.vivo
	_monta()


func disegna(f: float, delta: float) -> void:
	super.disegna(f, delta)
	if _fila == null:                    # nel browser la sagoma può arrivare dopo il decollo
		_monta()


func passo_fatto() -> void:
	super.passo_fatto()
	if mezzo.vivo != _in_piedi:
		_in_piedi = mezzo.vivo
		_disponi()


func _monta() -> void:
	var tipo: StringName = mezzo.tipo
	for via: String in vie(tipo):
		if Pacchetti.deve_arrivare(via) or not ResourceLoader.exists(via):
			return
	var mm: MultiMesh = ModelliLeggeri.multimesh("fermo_%s" % TIPI[tipo][0], int(TIPI[tipo][1]), vie(tipo)[1])
	var scatola: AABB = mm.mesh.get_aabb()
	_sotto = -scatola.position.y
	_vernice = mm.mesh.surface_get_material(0) as ShaderMaterial
	_fila = MultiMeshInstance3D.new()
	_fila.multimesh = mm
	_fila.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF       # l'ombra la fa la piazzola (Piazzole)
	add_child(_fila)
	_disponi()


## in fila ala contro ala lungo x, il muso verso −z; bruciati: sbandati, schiacciati e neri
func _disponi() -> void:
	if _fila == null:
		return
	var come: Array = TIPI[mezzo.tipo]
	var grande: float = scala(mezzo.tipo, (mezzo as Installazione).grandezza)
	var quanti: int = come[1]
	for i: int in quanti:
		var x: float = (i - (quanti - 1) * 0.5) * float(come[2]) * grande
		var storto: float = sin(float(i) * 2.4 + mezzo.id)            # sempre uguale: nessun caso
		var base: Basis = Basis.from_scale(Vector3.ONE * grande)
		if not _in_piedi:
			base = Basis.from_euler(Vector3(0.12 * storto, 0.5 * storto, 0.3 if storto > 0.0 else -0.3)) * base
			base = Basis.from_scale(Vector3(1.0, 0.6, 1.0)) * base
		var su: float = _sotto * grande * (1.0 if _in_piedi else 0.35)
		_fila.multimesh.set_instance_transform(i, Transform3D(base, Vector3(x, su, 0.0)))
	_vernice.set_shader_parameter(&"velatura", CHIARA if _in_piedi else BRUCIATO)


func categoria() -> StringName:
	return &"edificio"


func misure() -> Vector3:
	var come: Array = TIPI[mezzo.tipo]
	var lungo: float = maxf((int(come[1]) - 1) * float(come[2]), 0.0) + 14.0
	return Vector3(lungo, 4.0, 14.0) * scala(mezzo.tipo, (mezzo as Installazione).grandezza)
