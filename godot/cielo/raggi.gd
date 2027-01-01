class_name Raggi
extends MultiMeshInstance3D
## Raggi crepuscolari e striscia anamorfica (raggi.gdshader): due quadrati in un solo disegno. La striscia la mette tutta
## lo shader; qui si decide solo quanto è forte (c'è anche col cielo senza nuvole). Per i raggi, attorno al sole il cielo è diviso in spicchi; per ogni spicchio si
## guarda quante nuvole lontane ci stanno e la luce passa nei vuoti fra una nuvola e l'altra. Dove non ci sono nuvole non
## c'è niente. Il conto si rifà solo quando cambiano le nuvole o il tempo, o la camera si è spostata di PASSO metri: sono
## direzioni nel mondo, girare lo sguardo non cambia niente. Lo monta nuvole/nuvole.gd.

const Meteo := preload("res://nuvole/meteo.gd")
const SPICCHI := 64
const PASSO := 300.0            # metri: a 20 km una nuvola si sposta di meno di un grado
const RAGGIO := 0.49            # radianti attorno al sole (28 gradi)
const LONTANE := 45000.0
const VICINE := 4000.0          # solo dove le nuvole arrivano vicino (missioni in cui ci si nasconde)
const FORZA := 0.15             # quanta luce si somma al massimo, sul colore dello schermo
const STRISCIA := 0.14          # sul colore dello schermo; sul cielo chiaro arriva a circa 25 livelli su 255
const LARGO := 6                # spicchi per lato entro cui si cercano le nuvole vicine di un vuoto

var camera: Camera3D
var meteo: Meteo
var luce := PackedFloat32Array()      # quella data allo shader (la leggono le prove)
var forza: float = 0.0                # dei raggi: 0 anche quando non ci sono nuvole
var striscia: float = 0.0
var _materiale := ShaderMaterial.new()
var _qui := Vector3(INF, 0.0, 0.0)    # da dove si è fatto l'ultimo conto, in coordinate meteo


func _init() -> void:
	luce.resize(SPICCHI)
	_materiale.shader = load("res://cielo/raggi.gdshader")
	_materiale.render_priority = -102            # prima del coperto (-101) e delle nuvole (-100), che gli passano sopra
	_materiale.set_shader_parameter(&"apertura", tan(RAGGIO))
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quadro
	multimesh.instance_count = 2
	for i: int in 2:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	material_override = _materiale
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	visible = false


## il tempo o le nuvole sono cambiati: si rifà tutto al prossimo fotogramma
func rigenera() -> void:
	_qui.x = INF


## quanto si vedono i raggi: sole sopra l'orizzonte (di più se basso), cielo non coperto, niente tempesta né notte
static func quanto() -> float:
	return sereno() * lerpf(1.0, 0.6, smoothstep(0.30, 0.65, Cielo.sole_vero().y))


## c'è il sole: 0 sotto l'orizzonte, di notte, col coperto e in tempesta. La usa anche l'abbaglio (abbaglio.gd)
static func sereno() -> float:
	return smoothstep(0.02, 0.10, Cielo.sole_vero().y) * (1.0 - smoothstep(0.0, 0.3, Mondo.buio())) \
			* (1.0 - smoothstep(0.45, 0.75, Mondo.copertura_qui())) * (1.0 - smoothstep(0.10, 0.45, Mondo.tempesta_qui()))


func _process(_delta: float) -> void:
	aggiorna()
	if visible:       # dietro un'ala, un'isola o una nuvola la striscia dell'obiettivo si spegne con l'abbaglio
		_materiale.set_shader_parameter(&"striscia", striscia * Abbaglio.libero_ora)


func aggiorna() -> void:
	if camera == null or meteo == null or not camera.is_inside_tree():
		return
	var vero: Vector3 = Mondo.in_simulazione(camera.global_position)
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	var qui := Vector3(vero.x - spinta.x, vero.y, vero.z - spinta.y)
	if qui.distance_squared_to(_qui) < PASSO * PASSO:
		return
	_qui = qui
	var q: float = quanto()
	striscia = STRISCIA * q
	forza = FORZA * q if q > 0.01 else 0.0
	if forza > 0.0 and _conta(qui) <= 0.02:
		forza = 0.0
	visible = q > 0.01
	_materiale.set_shader_parameter(&"striscia", striscia)
	_materiale.set_shader_parameter(&"forza", forza)
	_materiale.set_shader_parameter(&"luce", luce)


## riempie `luce` con le nuvole viste da `qui`; restituisce il valore più alto
func _conta(qui: Vector3) -> float:
	var sole: Vector3 = Mondo.direzione_sole()
	var destra: Vector3 = sole.cross(Vector3.UP).normalized()
	var su: Vector3 = destra.cross(sole)
	var piano: Vector2 = Vector2(sole.x, sole.z).normalized()
	var sgombro: bool = Meteo.sgombro() > 0.0
	# il meteo si ripete ogni 32 km: di ogni nuvola si prende la copia nel quadrato che sta verso il sole
	var meta := Vector2(qui.x, qui.z) + piano * 26000.0
	var coseno: float = cos(RAGGIO)
	var ombra := PackedFloat32Array()
	ombra.resize(SPICCHI)
	for n: Dictionary in meteo.nuvole:
		var c: Vector2 = meta + Meteo.giro((n["centro"] as Vector2) - meta) - Vector2(qui.x, qui.z)
		var lontano: float = c.length()
		if lontano > LONTANE or c.dot(piano) < lontano * 0.5:
			continue
		var peso: float = smoothstep(Meteo.SGOMBRO_DA, Meteo.SGOMBRO_A, lontano) if sgombro else smoothstep(VICINE, VICINE * 2.0, lontano)
		if peso <= 0.0:
			continue
		var verso: Vector3 = Vector3(c.x, Meteo.BASE + float(n["alta"]) * 0.5 - qui.y, c.y).normalized()
		var cs: float = verso.dot(sole)
		if cs < coseno:
			continue
		var x: float = verso.dot(destra)
		var y: float = verso.dot(su)
		var dove: float = atan2(x, y) / TAU * SPICCHI
		var mezzo: float = clampf(float(n["raggio"]) / lontano / maxf(sqrt(x * x + y * y), 0.05) / TAU * SPICCHI, 0.3, 4.0)
		peso *= float(n["densa"]) * (1.0 - smoothstep(0.8, 1.0, acos(minf(cs, 1.0)) / RAGGIO)) * (1.0 - smoothstep(LONTANE * 0.7, LONTANE, lontano))
		for i: int in range(floori(dove - mezzo), ceili(dove + mezzo) + 1):
			ombra[posmod(i, SPICCHI)] += peso * maxf(1.0 - absf(i - dove) / (mezzo + 0.5), 0.0)
	var massimo: float = 0.0
	var netta := PackedFloat32Array()
	netta.resize(SPICCHI)
	for i: int in SPICCHI:
		var intorno: float = 0.0
		var pesi: float = 0.0
		for k: int in range(-LARGO, LARGO + 1):
			var w: float = LARGO + 1 - absi(k)
			intorno += ombra[posmod(i + k, SPICCHI)] * w
			pesi += w
		intorno /= pesi
		# luce dove c'è meno nuvola che intorno, e tanta quante sono le nuvole intorno
		netta[i] = clampf((intorno * 1.35 - ombra[i]) / (intorno + 0.05), 0.0, 1.0) * smoothstep(0.02, 0.35, intorno)
	# orli morbidi: mai strisce nette
	for i: int in SPICCHI:
		luce[i] = netta[i] * 0.6 + (netta[posmod(i - 1, SPICCHI)] + netta[posmod(i + 1, SPICCHI)]) * 0.2
		massimo = maxf(massimo, luce[i])
	return massimo
