class_name Gira
extends Node3D
## Gira sem parar em volta de um eixo local (hélice do moinho, facho do farol, esfera armilar, estrela).

@export var velocidade := 1.0 ## radianos por segundo
@export var eixo := Vector3.UP


func _process(delta: float) -> void:
	rotate_object_local(eixo.normalized(), velocidade * delta)
