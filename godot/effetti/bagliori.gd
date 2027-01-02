class_name Bagliori
extends RefCounted
## La luce degli scoppi e dei fuochi su ciò che sta vicino (mare, navi, aerei, fumo) senza luci vere: le quattro fonti più vicine a chi
## guarda vanno in tre variabili globali degli shader (bagliori.gdshaderinc). Il calo del lampo e il tremolio del fuoco li fa lo shader dal
## solo `tempo_mondo`: qui si lavora solo quando una fonte nasce, si muove o finisce. Posizioni in coordinate vere.

const POSTI: int = 4
const FUOCO_RESTA_S: float = 3.5        ## un fuoco che si fa vivo a sbuffi (le navi) si spegne dopo tanto silenzio
const SEMPRE: float = 1.0e9

class Fonte:
	var pos: Vector3
	var vel: Vector3
	var raggio: float
	var forza: float
	var nato: float
	var durata: float = -1.0            ## del lampo; negativa: è un fuoco
	var fino: float = SEMPRE            ## quando il fuoco finisce
	var id: int = -1                    ## dell'effetto che brucia (Scoppi)

static var quante: int = POSTI           ## quante se ne accendono: sul telefono meno (LuciLampo.imposta_profilo)
static var _fonti: Array[Fonte] = []


static func lampo(pos: Vector3, raggio: float, forza: float, secondi: float, vel: Vector3 = Vector3.ZERO) -> void:
	var f := _nuova(pos, raggio, forza, vel)
	f.durata = maxf(secondi, 0.05)
	_manda()


## un fuoco che si ripresenta ogni tanto: chi è lì vicino è lo stesso di prima
static func fuoco(pos: Vector3, raggio: float, forza: float, vel: Vector3 = Vector3.ZERO) -> void:
	var suo: Fonte = null
	for f: Fonte in _fonti:
		if f.durata < 0.0 and f.id < 0 and f.fino > Mondo.tempo and (f.pos + f.vel * (Mondo.tempo - f.nato)).distance_squared_to(pos) < raggio * raggio * 0.25:
			suo = f
			break
	if suo == null:
		suo = _nuova(pos, raggio, forza, vel)
	else:
		# due focolai vicini fanno un chiarore solo, che non salta dall'uno all'altro
		pos = (suo.pos + suo.vel * (Mondo.tempo - suo.nato)).lerp(pos, 0.25)
	suo.pos = pos - vel * (Mondo.tempo - suo.nato)        # lo shader lo porta avanti da quando è nato
	suo.vel = vel
	suo.fino = Mondo.tempo + FUOCO_RESTA_S
	_manda()


## un fuoco fermo che brucia finché non lo si toglie
static func acceso(id: int, pos: Vector3, raggio: float, forza: float) -> void:
	_nuova(pos, raggio, forza, Vector3.ZERO).id = id
	_manda()


static func via(id: int) -> void:
	var prima: int = _fonti.size()
	_fonti = _fonti.filter(func(f: Fonte) -> bool: return f.id != id)
	if _fonti.size() != prima:
		_manda()


static func svuota() -> void:
	_fonti.clear()
	_manda()


static func quante_vive() -> int:
	return _fonti.filter(_viva).size()


static func _nuova(pos: Vector3, raggio: float, forza: float, vel: Vector3) -> Fonte:
	var f := Fonte.new()
	f.pos = pos
	f.vel = vel
	f.raggio = maxf(raggio, 1.0)
	f.forza = forza
	f.nato = Mondo.tempo
	_fonti.append(f)
	return f


static func _viva(f: Fonte) -> bool:
	if f.nato > Mondo.tempo + 0.5:
		return false                     # il tempo è tornato indietro (replay, missione nuova)
	return Mondo.tempo < (f.fino if f.durata < 0.0 else f.nato + f.durata * 5.0)


static func _manda() -> void:
	_fonti = _fonti.filter(_viva)
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	var camera: Camera3D = albero.root.get_camera_3d() if albero != null else null
	var occhio: Vector3 = Mondo.in_simulazione(camera.global_position) if camera != null else Vector3.ZERO
	# prima chi da qui si vede di più: vicino e largo
	_fonti.sort_custom(func(a: Fonte, b: Fonte) -> bool: return a.pos.distance_to(occhio) / a.raggio < b.pos.distance_to(occhio) / b.raggio)
	var dove: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var dati: Array[Vector4] = dove.duplicate()
	var moto: Array[Vector4] = dove.duplicate()
	for i: int in mini(_fonti.size(), quante):
		var f: Fonte = _fonti[i]
		dove[i] = Vector4(f.pos.x, f.pos.y, f.pos.z, f.raggio)
		dati[i] = Vector4(f.forza, f.nato, f.durata, fposmod(f.nato * 7.31 + f.pos.x * 0.173, 64.0))
		moto[i] = Vector4(f.vel.x, f.vel.y, f.vel.z, f.fino)
	RenderingServer.global_shader_parameter_set(&"baglio_dove", Projection(dove[0], dove[1], dove[2], dove[3]))
	RenderingServer.global_shader_parameter_set(&"baglio_dati", Projection(dati[0], dati[1], dati[2], dati[3]))
	RenderingServer.global_shader_parameter_set(&"baglio_moto", Projection(moto[0], moto[1], moto[2], moto[3]))
