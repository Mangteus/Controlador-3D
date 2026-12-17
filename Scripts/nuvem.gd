extends CharacterBody3D

@onready var tranp: Area3D = $Tranpolim
@onready var collisão: CollisionShape3D = $CollisionShape3D

signal mort()

var fin_scale := Vector3(1,1,1)

func _ready() -> void:
	scale = Vector3.ZERO #começa com escala 0, para aumentar com o tempo

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity()/2 * delta
	move_and_slide()
	trampolim()

func despawn(): #função para despawnar
	mort.emit()
	queue_free()

func _process(delta: float) -> void:
	scale = scale.lerp(fin_scale,5*delta) #aumenta de tamanho

func trampolim() -> void: #lança player para cima
	if tranp.get_overlapping_bodies():
		var body = tranp.get_overlapping_bodies()[0]
		if body.velocity.y!=0 and scale >= Vector3(0.999,0.999,0.999):
			body.velocity.y = 12
			despawn()

func _on_timer_timeout() -> void: #após tempo, nuvem despawna
	mort.emit(mort,true)
	despawn()
