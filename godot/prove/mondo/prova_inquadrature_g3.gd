extends Prova
## Le cose che stonavano nel foglio delle inquadrature G3 (23/12), perché non tornino: pioggia a rettangolo, prato verde acceso,
## strisce rosse degli ananas, strade a righello su Guadalcanal, nuvole color confetto all'alba. La foschia sta in prova_cielo.


func _testo(via: String) -> String:
	return FileAccess.get_file_as_string(via)


## il primo `vec3(a, b, c)` della riga che contiene `segno`
func _colore_di(testo: String, segno: String) -> Vector3:
	var dove: int = testo.find(segno)
	verifica(dove >= 0, "nello shader c'è «%s»" % segno)
	var da: int = testo.find("vec3(", dove) + 5
	var parti: PackedStringArray = testo.substr(da, testo.find(")", da) - da).split(",")
	return Vector3(float(parti[0]), float(parti[1]), float(parti[2]))


func prova_il_prato_non_e_verde_acceso() -> void:
	var s: String = _testo("res://isole/oahu.gdshader")
	var erba: Vector3 = _colore_di(s, "erba rasata a strisce")
	verifica(erba.y / erba.x < 1.25, "l'erba dei campi è oliva, non verde prato (verde su rosso %.2f)" % (erba.y / erba.x))
	verifica(s.contains("float savana = paglia"), "prati chiari e savana hanno chiazze e cespugli")


func prova_gli_ananas_non_fanno_strisce_rosse() -> void:
	var terra: Vector3 = _colore_di(_testo("res://isole/oahu.gdshader"), "vec3 terra = ")
	verifica(terra.x / terra.y < 2.0 and terra.x < 0.2, "la terra fra le file è bruna, non rosso acceso (%s)" % terra)


func prova_la_pioggia_lontana_ha_gli_orli_sfrangiati() -> void:
	var s: String = _testo("res://effetti/pioggia/rovescio.gdshader")
	verifica(s.contains("a *= quota * orli;"), "la colonna di pioggia sfuma ai lati a orli irregolari")


func prova_le_nuvole_dell_alba_non_sono_confetti() -> void:
	verifica(_testo("res://nuvole/sagome/sagoma.gdshader").contains("float confetto = "), "il magenta di troppo vira al pesca")


## da un punto a un altro 600 m più in là la pista si scosta di almeno qualche metro: a righello sembrava un graffio
func prova_le_piste_di_guadalcanal_serpeggiano() -> void:
	var mappa: Dictionary = JSON.parse_string(_testo("res://dati/mappe/guadalcanal.json"))
	for nome: String in mappa["strade"]:
		var linea: Array = mappa["strade"][nome]
		var diritta: float = 0.0               ## il tratto più lungo che resta entro 4 m dalla sua corda
		var a: int = 0
		for b: int in range(2, linea.size()):
			var da := Vector2(linea[a][0], linea[a][1])
			var fin := Vector2(linea[b][0], linea[b][1])
			for i: int in range(a + 1, b):
				var p := Vector2(linea[i][0], linea[i][1])
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, da, fin)) > 4.0:
					a = i
					break
			diritta = maxf(diritta, Vector2(linea[a][0], linea[a][1]).distance_to(fin))
		verifica(diritta < 700.0, "la strada «%s» non tira diritta per più di 700 m (%.0f)" % [nome, diritta])
