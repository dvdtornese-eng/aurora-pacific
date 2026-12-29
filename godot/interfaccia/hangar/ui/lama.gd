class_name Lama
extends Riflesso
## La lama d'ambra che attraversa lo schermo passando da una schermata all'altra: si muove come il riflesso (e le prove la contano
## allo stesso modo), cambia solo il disegno.


func _init() -> void:
	super(0.2, 0.16)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://interfaccia/hangar/ui/lama.gdshader") as Shader
	m.set_shader_parameter("larga", 0.16)
	m.set_shader_parameter("sporge", 0.45)
	material = m
