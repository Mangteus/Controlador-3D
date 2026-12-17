extends CharacterBody3D
class_name Inimigo

enum {IDLE, RUN}
var cur_anim = IDLE

enum {MOVE, ATTACK, STUN}
var state = MOVE #define a proxima ação

@onready var barra_vida: ProgressBar = $Barra_vida
@onready var timer: Timer = $Barra_vida/Timer
@onready var corpo: MeshInstance3D = $Visual/Armature/Skeleton3D/Corpo
@onready var navigator: NavigationAgent3D = $NavigationAgent3D
@onready var visual: Node3D = $Visual
@onready var anim_tree: AnimationTree = $Visual/AnimationTree

@onready var damage_box: Area3D = $Visual/Armature/Skeleton3D/BoneAttachment3D/Damage_box
@onready var d_b_colision: CollisionShape3D = $Visual/Armature/Skeleton3D/BoneAttachment3D/Damage_box/D_B_colision
@onready var decison: Timer = $Decison

const SPEED : float = 3

var max_vida : int= 100
var vida : int
var dead : bool = false
var check #Identifica se inimigo esta sendo mirado

var trans : float = 0 #transição para animação de knookback

var r : int # numero aleatorio papra decidir a ação

func handle_animation():
	match cur_anim:
		IDLE:
			anim_tree.set("parameters/Movimentacao/transition_request","Idle")
		RUN:
			anim_tree.set("parameters/Movimentacao/transition_request","Run")

func state_monitor(): #define as ações a serem tomadas
	var new_vel
	match state:
		MOVE:
			var next_loc = navigator.get_next_path_position()
			var curr_loc = global_transform.origin
			new_vel = (next_loc - curr_loc).normalized()*SPEED
			rotation.y = lerp_angle(rotation.y,atan2(new_vel.x,new_vel.z),1)
			velocity = velocity.move_toward(new_vel,0.25)
		ATTACK:
			new_vel = Vector3.ZERO
			if decison.is_stopped():
				r = randi() % 10
				decison.start()
				if (r == 1 and
				not(anim_tree.get("parameters/Attack/active")) and
				anim_tree.get("parameters/Knockback/blend_amount") < 0.1):
					attack()
					r += 2
		STUN:
			new_vel = Vector3.ZERO
	if new_vel == Vector3.ZERO:
		velocity.x = velocity.move_toward(Vector3.ZERO,9.8 * 0.8*0.017)[0]
		velocity.z = velocity.move_toward(Vector3.ZERO,9.8 * 0.8*0.017)[2]

func _ready() -> void:
	barra_vida.visible = false
	vida = max_vida
	barra_vida.init_vida(vida)
	check = get_node("../Player/Interface/Target")

func _physics_process(delta: float) -> void:
	barra_vida._set_vida(vida)
	if vida<=0:
		dead = true
		barra_vida.visible = false
	
	if not (state == ATTACK) and not(state == STUN) and is_on_floor():
		state = MOVE
	
	if check.position == global_position:
		barra_vida.visible = true
	else: barra_vida.visible = false
	
	
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= 9.8 * 0.8*delta
	
	if velocity == Vector3.ZERO:
		cur_anim = IDLE
	else: cur_anim = RUN
	
	if navigator.distance_to_target()<2:
		state = ATTACK
	
	
	if anim_tree.get("parameters/Attack/active"):
		d_b_colision.disabled=false
	else: d_b_colision.disabled=true
	
	if anim_tree.get("parameters/Attack/active"): knoockback(10,1)
	
	state_monitor()
	handle_animation()
	inv_frames()
	move_and_slide()

func inv_frames(): #frames de invencibilidade quando em knoockback
	if not(timer.is_stopped()):
		state = STUN
		set_collision_layer_value(10,false)
		trans = lerpf(trans,1,0.2)
		anim_tree.set("parameters/Knockback/blend_amount",trans)
	elif timer.is_stopped() and is_on_floor():
		set_collision_layer_value(10,true) 
		trans = lerpf(trans,0,0.2)
		anim_tree.set("parameters/Knockback/blend_amount",trans)
		state = MOVE

func target_position(target): # define player como alvo para atacar
	navigator.target_position = target

func _on_navigation_agent_3d_target_reached() -> void: #ao chegar a alvo, muda estado para ataque
	state = ATTACK

func attack():
	anim_tree.set("parameters/Attack/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func knoockback(dmg, distance): #knoockback dos ataques
	if damage_box.get_overlapping_bodies():
		var arr = damage_box.get_overlapping_bodies()
		for i in arr:
			var vec = (global_position - i.global_position).normalized()
			vec.y = -0.5
			i.velocity = i.velocity.move_toward(-vec*distance,20)
			i.vida -= dmg
