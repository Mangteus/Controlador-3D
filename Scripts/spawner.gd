extends Node3D

@export var Enemy = load("res://Scenes/lobo.tscn") #carrega o inimgo para o spawner
@export var spawn: Area3D #area para espawnar inimigo
@export var despawn : Area3D #area para despawnar inimigo

var instance

var state = true #switch para inimigo pode ser spawnado

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	instance = Enemy.instantiate() #instancia o inimigo


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if spawn.get_overlapping_bodies() and state and not(instance.dead): #verifica se player entrou na area de spawn e se inimigo pode ser spawnado
		get_parent().add_child(instance)
		instance.global_position = global_position
		state = false
		get_parent().combat_state = true
		
	if not(despawn.get_overlapping_bodies()) and not(state): #se player saiu da area de combate e se inimigo foi spawnado
		get_parent().remove_child(instance)
		state = true
		get_parent().combat_state = false
	
	if instance.dead: #quando inimigo morre, o spawner também é queue
			instance.queue_free()
			queue_free()
