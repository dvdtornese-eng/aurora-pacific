class_name VistaVeicolo
extends VistaMezzo
## Un carro o una jeep degli agenti: qui solo il posto (per fuoco, lampi e audio). Li disegna tutti insieme effetti/agenti/, un
## MultiMesh per modello: trenta mezzi non sono trenta chiamate di disegno.


func prepara(m: Mezzo, p: ProfiloGrafico, scritte: Dictionary = {}) -> void:
	mezzo = m
	profilo = p
	name = "%s_%d" % [m.tipo, m.id]
	stacca()
