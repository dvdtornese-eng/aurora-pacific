extends Prova
## I video che la pagina del gioco mostra mentre scarica (strumenti/web/presentazione): devono pesare poco, partire subito e girare su
## iPhone, iPad e Mac. Qui si apre il file com'è: contenitore, misure, codifica, durata, prima immagine. Se sono belli lo dicono gli occhi.

const CARTELLA: String = "res://strumenti/web/presentazione/"
const PESO: int = 6_000_000                 ## byte
const PESO_LEGGERO: int = 4_000_000
const PESO_IMMAGINE: int = 120_000
const FORMATI: Dictionary[String, Vector2i] = {"orizzontale": Vector2i(1280, 720), "verticale": Vector2i(720, 1280)}


## i pezzi di un mp4 fra due posizioni: [nome, dove comincia il contenuto, dove finisce]
static func _pezzi(b: PackedByteArray, da: int, a: int) -> Array[Array]:
	var tutti: Array[Array] = []
	while da + 8 <= a:
		var lungo: int = _intero(b, da)
		if lungo < 8:
			break
		tutti.append([b.slice(da + 4, da + 8).get_string_from_ascii(), da + 8, mini(da + lungo, a)])
		da += lungo
	return tutti


static func _intero(b: PackedByteArray, dove: int) -> int:
	return b[dove] << 24 | b[dove + 1] << 16 | b[dove + 2] << 8 | b[dove + 3]


## scende per nome (moov, trak, mdia…) e ridà tutti i pezzi che trova in fondo alla strada
static func _cerca(b: PackedByteArray, strada: Array, da: int, a: int) -> Array[Array]:
	var trovati: Array[Array] = []
	for p: Array in _pezzi(b, da, a):
		if p[0] == strada[0]:
			if strada.size() == 1:
				trovati.append(p)
			else:
				trovati.append_array(_cerca(b, strada.slice(1), p[1], p[2]))
	return trovati


func prova_il_video_parte_subito_e_pesa_poco() -> void:
	for nome: String in FORMATI:
		var b: PackedByteArray = FileAccess.get_file_as_bytes(CARTELLA + nome + ".mp4")
		if b.is_empty():
			verifica(false, "manca %s.mp4" % nome)
			continue
		verifica(b.size() <= PESO, "%s.mp4 pesa %.1f MB, il massimo è 6" % [nome, b.size() / 1e6])
		var ordine: Array = _pezzi(b, 0, b.size()).map(func(p: Array) -> String: return p[0])
		verifica(ordine.find("moov") >= 0 and ordine.find("moov") < ordine.find("mdat"), "%s.mp4: l'indice sta in fondo, il video parte solo quando è sceso tutto" % nome)
		var testa: Array = _cerca(b, ["moov", "mvhd"], 0, b.size())[0]
		var durata: float = float(_intero(b, testa[1] + 16)) / _intero(b, testa[1] + 12)
		verifica(durata >= 14.9 and durata <= 30.1, "%s.mp4 dura %.1f s" % [nome, durata])
		var tracce: Dictionary[String, int] = {}
		for t: Array in _cerca(b, ["moov", "trak"], 0, b.size()):
			var tipo: Array = _cerca(b, ["mdia", "minf", "stbl", "stsd"], t[1], t[2])[0]
			var codifica: String = b.slice(tipo[1] + 12, tipo[1] + 16).get_string_from_ascii()
			tracce[codifica] = 1
			if codifica == "avc1":
				var voce: int = tipo[1] + 8
				var misura := Vector2i(b[voce + 32] << 8 | b[voce + 33], b[voce + 34] << 8 | b[voce + 35])
				verifica(misura == FORMATI[nome], "%s.mp4 è %s invece di %s" % [nome, misura, FORMATI[nome]])
				var quanti: int = _intero(b, _cerca(b, ["mdia", "minf", "stbl", "stsz"], t[1], t[2])[0][1] + 8)
				vicino(quanti / durata, 30.0, 0.3, "%s.mp4: fotogrammi al secondo" % nome)
				# 66, 77, 100 = Baseline, Main, High a 8 bit: quello che ogni iPhone decodifica in hardware; livello 4.0 al massimo
				var c: int = _dentro(b, "avcC", voce, tipo[2])
				verifica(c > 0 and b[c + 1] in [66, 77, 100] and b[c + 3] <= 40, "%s.mp4: profilo H.264 non adatto agli iPhone" % nome)
		verifica(tracce.has("avc1") and tracce.has("mp4a") and tracce.size() == 2, "%s.mp4: servono H.264 e AAC, ci sono %s" % [nome, tracce.keys()])


## la copia in HEVC che prendono iPhone, iPad e Mac: stesse misure e durata, etichetta «hvc1» (Safari non apre «hev1»)
func prova_la_copia_leggera_e_adatta_a_safari() -> void:
	for nome: String in FORMATI:
		var b: PackedByteArray = FileAccess.get_file_as_bytes(CARTELLA + nome + "-hevc.mp4")
		if b.is_empty():
			verifica(false, "manca %s-hevc.mp4" % nome)
			continue
		verifica(b.size() <= PESO_LEGGERO, "%s-hevc.mp4 pesa %.1f MB, il massimo è 4" % [nome, b.size() / 1e6])
		var ordine: Array = _pezzi(b, 0, b.size()).map(func(p: Array) -> String: return p[0])
		verifica(ordine.find("moov") >= 0 and ordine.find("moov") < ordine.find("mdat"), "%s-hevc.mp4: l'indice sta in fondo" % nome)
		var tracce: Dictionary[String, int] = {}
		for t: Array in _cerca(b, ["moov", "trak"], 0, b.size()):
			var tipo: Array = _cerca(b, ["mdia", "minf", "stbl", "stsd"], t[1], t[2])[0]
			var codifica: String = b.slice(tipo[1] + 12, tipo[1] + 16).get_string_from_ascii()
			tracce[codifica] = 1
			if codifica == "hvc1":
				var voce: int = tipo[1] + 8
				var misura := Vector2i(b[voce + 32] << 8 | b[voce + 33], b[voce + 34] << 8 | b[voce + 35])
				verifica(misura == FORMATI[nome], "%s-hevc.mp4 è %s invece di %s" % [nome, misura, FORMATI[nome]])
		verifica(tracce.has("hvc1") and tracce.has("mp4a") and tracce.size() == 2, "%s-hevc.mp4: servono HEVC «hvc1» e AAC, ci sono %s" % [nome, tracce.keys()])


static func _dentro(b: PackedByteArray, nome: String, da: int, a: int) -> int:
	var cerca: PackedByteArray = nome.to_ascii_buffer()
	for i: int in range(da, a - 4):
		if b[i] == cerca[0] and b.slice(i, i + 4) == cerca:
			return i + 4
	return -1


func prova_la_prima_immagine_c_e_e_non_e_nera() -> void:
	for nome: String in FORMATI:
		var b: PackedByteArray = FileAccess.get_file_as_bytes(CARTELLA + nome + ".webp")
		verifica(b.size() > 0 and b.size() <= PESO_IMMAGINE, "%s.webp pesa %d byte, il massimo è %d" % [nome, b.size(), PESO_IMMAGINE])
		var im := Image.new()
		if im.load_webp_from_buffer(b) != OK:
			verifica(false, "%s.webp non si apre" % nome)
			continue
		verifica(im.get_size() == FORMATI[nome], "%s.webp è %s" % [nome, im.get_size()])
		im.resize(8, 8, Image.INTERPOLATE_LANCZOS)
		var luce: float = 0.0
		for i: int in 64:
			luce += im.get_pixel(i % 8, i / 8).get_luminance() / 64.0
		verifica(luce > 0.15, "%s.webp è quasi nera (%.2f): chi apre la pagina vede uno schermo spento" % [nome, luce])
