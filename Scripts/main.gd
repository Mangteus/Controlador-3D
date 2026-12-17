extends Node3D

@onready var player: Player = $Player

var combat_state = false #estado do level

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func _physics_process(delta: float) -> void:
	get_tree().call_group("Enemys","target_position",player.transform.origin) #seta o alvo de navegação dos inimigos
	
