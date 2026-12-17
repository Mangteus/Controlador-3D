extends CharacterBody3D
class_name Player

enum {IDLE, JUMP, RUN}
var cur_anim = IDLE

@onready var camera_m: Node3D = $Camera_m
@onready var camera_3d: Camera3D = $Camera_m/Pivot/Camera3D
@onready var lock_area: Area3D = $Lock_area
@onready var target: AnimatedSprite3D = $Interface/Target
@onready var pivot: Node3D = $Camera_m/Pivot
@onready var visuals: Node3D = $boneco
@onready var anim_tree: AnimationTree = $boneco/AnimationTree
@onready var mira: Marker3D = $Camera_m/Mira_nuvem
@onready var animation_player: AnimationPlayer = $boneco/AnimationPlayer
@onready var bone_attachment_3d: BoneAttachment3D = $boneco/Armature/Skeleton3D/BoneAttachment3D
@onready var delay: Timer = $Delay
@onready var on_guard: Timer = $On_Guard
@onready var Nuvem = preload("res://Scenes/nuvem.tscn")
@onready var barra_vida: ProgressBar = $Interface/Barra_vida

const SPEED : float = 8.0 # velocidade movimentação

@export var sens_h : float = 0.5 #sensibilidade horizontal camera
@export var sens_v : float = 0.5 #sensibilidade vertical camera

var lock_on : bool = false
var n : int = 0 #id inimigo com alvo
var d_j : bool #double jump possivel
var n_shoots : int = 0 #n de tiros do bastão
var cont : int = 0  #contador do combo
var on_guard_initiator : bool = true 

var switch_p : bool = false #pode pegar a arma
var switch_g : bool = false #pode guardar a arma

var state : bool = false #em combate
var vida : int= 100

func handle_animation():
	match cur_anim:
		IDLE:
			anim_tree.set("parameters/Movimentacao/transition_request","Idle")
		RUN:
			anim_tree.set("parameters/Movimentacao/transition_request","Run")
		JUMP:
			anim_tree.set("parameters/Movimentacao/transition_request","Jump")

func _ready() -> void:
	barra_vida.init_vida(vida)
	pass

func _input(event):
	#controle de camera
	if event is InputEventMouseMotion:
		camera_m.rotate_y(deg_to_rad(-event.relative.x*sens_h))
		pivot.rotate_x(deg_to_rad(-event.relative.y*sens_v))
		pivot.rotation.x= clamp(pivot.rotation.x,deg_to_rad(-45), deg_to_rad(45))
		if abs(rad_to_deg(pivot.rotation.x)) > 44:
			camera_3d.fov = lerpf(camera_3d.fov,50,0.1)
		else:
			camera_3d.fov = lerpf(camera_3d.fov,75,0.1)

func _process(_delta):
	barra_vida._set_vida(vida) #set de vida
	
	#leitura de inimigos na lock_on area
	var pos_l_on = $"Camera_m/Pivot/Pos_cam_l-on".position #posição camera em lock_on
	var pos_l_off = $"Camera_m/Pivot/Pos_cam_l-off".position #posição camera em lock_off
	if lock_area.get_overlapping_bodies():
		var l_inimigos = lock_area.get_overlapping_bodies() #listas de inimigos em lock_on area
		var n_inimigos = len(l_inimigos) - 1 #numero de inimigos na lock_on area
		if n > n_inimigos: n = n_inimigos
		if Input.is_action_just_pressed("proximo"):
			if n == n_inimigos: n = 0
			else: n += 1
		if Input.is_action_just_pressed("anterior"):
			if n == 0: n = n_inimigos
			else: n -= 1
		var pos = l_inimigos[n].global_position 
		target.global_position=pos
		target.look_at(camera_3d.global_position)
		target.frame=1
		#

		#lock_in
		if Input.is_action_just_pressed("Lock_in"):
			if lock_on: lock_on = false
			else: lock_on = true
		if lock_on:
			var ponto = -(global_position - pos)/2
			camera_m.position = ponto
			camera_3d.position = lerp(camera_3d.position,pos_l_on,_delta*15)
			target.frame=2
		else: 
			camera_3d.position = lerp(camera_3d.position,pos_l_off,_delta*15)
			camera_m.position = Vector3(0,0,0)
	else:
		lock_on = false
		target.frame=0
		camera_3d.position = lerp(camera_3d.position,pos_l_off,_delta*15)
		n = 0
		#

func _physics_process(delta: float) -> void:
	handle_animation()
	comabt_state()

	# Add the gravity.
	if not is_on_floor():
		velocity.y -= 9.8 * 0.8*delta
		cur_anim = JUMP

	if is_on_floor(): d_j = true

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and (is_on_floor() or d_j):
		velocity.y = velocity.move_toward(Vector3(velocity.x,10,velocity.z),10)[1]
		if not is_on_floor(): d_j = false

	var input_dir := Input.get_vector("esquerda", "direita", "frente", "tras") #direção dos imputs
	var direction := (camera_m.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized() #dirção da camera
	if direction:
		velocity.x = velocity.move_toward(10*direction,5000*delta)[0]
		velocity.z = velocity.move_toward(10*direction,5000*delta)[2]
		visuals.look_at(position + direction)
		visuals.rotation.x = 0
		if is_on_floor():cur_anim = RUN
		if Input.is_action_just_pressed("dash"):
			velocity.x = move_toward(velocity.x,1000*direction.x,5000*delta)
			velocity.z = move_toward(velocity.z,1000*direction.z,5000*delta)

	else: 
		velocity.x = lerpf(velocity.x, direction.x * SPEED, delta*15)
		velocity.z = lerpf(velocity.z, direction.z * SPEED, delta*15)
		if is_on_floor(): cur_anim = IDLE
	
	handle_ik(delta)
	handle_foot(delta)
	
	attack()
	shoot()
	inv_frames()
	move_and_slide()

func shoot() -> void: #mecanica de atirar
	var max_shoots : int = 3
	if Input.is_action_just_pressed("shoot") and n_shoots<max_shoots:
		n_shoots += 1
		var nova_nuvem = Nuvem.instantiate()
		nova_nuvem.position = mira.global_position
		nova_nuvem.rotation = mira.global_rotation
		get_parent().add_child(nova_nuvem)
		#IA
		nova_nuvem.mort.connect(_on_nuvem_despawn)
		#
		var dir = (camera_m.transform.basis*Vector3(0, 0, 1)).normalized()
		nova_nuvem.velocity = -8 * dir

#IA
func _on_nuvem_despawn(): #despaw de tiros/nuvens
	n_shoots -=1
#

func comabt_state (): #set do estado
	var in_combat = anim_tree.get("parameters/Idle_Switch/blend_amount") #blend da animação de combate
	state = get_parent().combat_state
	
	if state: 
		on_guard_initiator = true
		on_guard.stop()
	
	if state and in_combat == 0 and not(switch_p): #ativar animação de pegar arma
		anim_tree.set("parameters/Pegar_arma/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	
	if not state and in_combat ==1 and not(switch_g): #ativa timer para guardar a arma
		if  on_guard_initiator:
			on_guard.start(-1)
			on_guard_initiator = false

	# controle do switch para pegar arma
	if anim_tree.get("parameters/Pegar_arma/internal_active"):
		switch_p = true
	if switch_p and not(anim_tree.get("parameters/Pegar_arma/active")):
		anim_tree.set("parameters/Idle_Switch/blend_amount",1)
		on_guard_initiator = true
		switch_p = false

	# controle do switch para guardar arma
	if anim_tree.get("parameters/Guardar_arma/internal_active"): switch_g = true
	if switch_g and not(anim_tree.get("parameters/Guardar_arma/active")):
		anim_tree.set("parameters/Idle_Switch/blend_amount",0)
		switch_g = false

@onready var damage_box: Area3D = $boneco/Armature/Skeleton3D/BoneAttachment3D/Damage_box
@onready var d_b_colision: CollisionShape3D = $boneco/Armature/Skeleton3D/BoneAttachment3D/Damage_box/D_B_colision

func attack(): #controle do ataque
	var in_combat = anim_tree.get("parameters/Idle_Switch/blend_amount")
	if anim_tree.get("parameters/Attack_01/active"):
		knoockback(10,2)
	if anim_tree.get("parameters/Attack_02/active"):
		knoockback(10,2)
	if anim_tree.get("parameters/Attack_03/active"): 
		knoockback(10,8)
	
	if Input.is_action_just_pressed("attack"):
		on_guard.start()
		delay.start()
		if cont == 0:
			if in_combat == 0: 
				anim_tree.set("parameters/Pegar_arma+atacar/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
				switch_p = true
				on_guard_initiator = true
			else:
				anim_tree.set("parameters/Attack_01/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			cont = 1
		elif cont == 1 and not(anim_tree.get("parameters/Attack_01/active")):
			anim_tree.set("parameters/Attack_02/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			cont = 2
		elif cont == 2 and not(anim_tree.get("parameters/Attack_02/active")):
			anim_tree.set("parameters/Attack_03/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			cont = 0
	
	
func knoockback(dmg, distance): #knoockback dos ataques
	if damage_box.get_overlapping_bodies():
		var arr := damage_box.get_overlapping_bodies()
		for i in arr:
			var vec := (global_position - i.global_position).normalized()
			vec.y = -0.5
			i.velocity = i.velocity.move_toward(-vec*distance,20)
			i.vida -= dmg

func _on_on_guard_timeout() -> void: #timer para permancer em guarda
	anim_tree.set("parameters/Guardar_arma/request",AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	cont = 0

func _on_delay_timeout() -> void: #timer para resetar o contador do combo
	cont = 0

@onready var timer: Timer = $Interface/Barra_vida/Timer #timer da barra de vida

func inv_frames(): #invencible frames
	if not(timer.is_stopped()):
		set_collision_layer_value(3,false)
	elif timer.is_stopped() and is_on_floor():
		set_collision_layer_value(3,true) 

#ik

@onready var ik_perna_d: TwoBoneIK3D = $boneco/Armature/Skeleton3D/IK_Perna_D

@onready var target_d: Marker3D = $boneco/Armature/Skeleton3D/IK_Perna_D/Target_D
@onready var pole_d: Marker3D = $boneco/Armature/Skeleton3D/IK_Perna_D/Pole_D
@onready var ray_front_d: RayCast3D = $boneco/Armature/Skeleton3D/IK_Perna_D/RayFront_D
@onready var ray_back_d: RayCast3D = $boneco/Armature/Skeleton3D/IK_Perna_D/RayBack_D

@onready var ik_perna_e: TwoBoneIK3D = $boneco/Armature/Skeleton3D/IK_Perna_E

@onready var target_e: Marker3D = $boneco/Armature/Skeleton3D/IK_Perna_E/Target_E
@onready var pole_e: Marker3D = $boneco/Armature/Skeleton3D/IK_Perna_E/Pole_E
@onready var ray_front_e: RayCast3D = $boneco/Armature/Skeleton3D/IK_Perna_E/RayFront_E
@onready var ray_back_e: RayCast3D = $boneco/Armature/Skeleton3D/IK_Perna_E/RayBack_E

@export_range(0.0,1.0,0.05) var front_ray_w:float = 0.5

var ult_offset_d: float = 0.0
var ult_offset_e: float = 0.0

var slop_tresh : int = -1
var pos_y_up : float = 0.11
var pos_y_d : float = 0.1
var pos_y_f : float = 0.11
var ik_ativado: bool = false

func handle_ik(delta: float) -> void:
	var ik_ativo: bool = is_on_floor() and (ik_ativado or cur_anim==IDLE)
	
	ik_perna_d.active = ik_ativo
	ik_perna_e.active = ik_ativo
	
	if ik_ativo: 
		ult_offset_d = _process_leg_ik(ray_front_d,ray_back_d,target_d,ik_perna_d,delta)
		ult_offset_e = _process_leg_ik(ray_front_e,ray_back_e,target_e,ik_perna_e,delta)
		choose_gap(delta)
	
	else:
		visuals.position.y = lerpf(visuals.position.y,-1,15*delta)
		ik_perna_d.influence = 0
		ik_perna_e.influence = 0

func choose_gap(delta: float) -> void:
	var menor_gap: float = min(ult_offset_d,ult_offset_e)
	
	if menor_gap<0.0:
		visuals.position.y = lerpf(visuals.position.y,menor_gap,10*delta)
	else:
		visuals.position.y = lerpf(visuals.position.y,-1,10*delta)

func _process_leg_ik(ray_front,ray_back,target_m, ik_bone, delta):
	var is_f_coll: bool = ray_front.is_colliding()
	var is_b_coll: bool = ray_back.is_colliding()
	
	if not( is_b_coll or is_f_coll):
		ik_bone.influence = lerpf(ik_bone.influence, 0,10*delta)
		return 0
	
	var avg_hit_y:float
	
	if is_b_coll and is_f_coll:
		var w_f:float = front_ray_w
		var w_b:float = 1-front_ray_w
	
		avg_hit_y = (ray_front.get_collision_point().y*w_f)+(ray_back.get_collision_point().y*w_b)
	elif is_f_coll:
		avg_hit_y = ray_front.get_collision_point().y
	else:
		avg_hit_y = ray_back.get_collision_point().y
		
	var height_diff: float = avg_hit_y - global_position.y
	
	var curr_pos_y:float = 0.0
	
	if height_diff > slop_tresh:
		curr_pos_y = pos_y_up
	elif height_diff < -slop_tresh:
		curr_pos_y = pos_y_d
	else:
		curr_pos_y = pos_y_f
		
	target_m.global_position.y = avg_hit_y + curr_pos_y
	
	ik_bone.influence = lerpf(ik_bone.influence,1,10*delta)
	
	return height_diff


#foot ik

var rotate_foot: bool = true

@onready var copy_foot_d: CopyTransformModifier3D = $boneco/Armature/Skeleton3D/CopyTransform_D
@onready var copy_foot_e: CopyTransformModifier3D = $boneco/Armature/Skeleton3D/CopyTransform_E


func handle_foot(delta) -> void:
	if rotate_foot:
		copy_foot_d.active = true
		copy_foot_e.active = true
	
		var ik_force: bool = is_on_floor() and (ik_ativado or cur_anim==IDLE)
		
		if ik_force:
			_process_foot(delta,ray_front_d,ray_back_d,target_d,Vector3(1,0,0))
			_process_foot(delta,ray_front_e,ray_back_e,target_e,Vector3(1,0,0))
			
			_update_influence(delta,1.0)
		else:
			_update_influence(delta,0.0)
	
	else:
		copy_foot_d.active = false
		copy_foot_e.active = false

func _update_influence(delta:float,target_box:float) -> void:
	copy_foot_d.influence = lerpf(copy_foot_d.influence,target_box,15*delta)
	copy_foot_e.influence = lerpf(copy_foot_e.influence,target_box,15*delta)

func _process_foot(delta:float, ray_front:RayCast3D,ray_back:RayCast3D,target_box:Node3D,offset:Vector3) -> void:
	var is_f_coll: bool = ray_front.is_colliding()
	var is_b_coll: bool = ray_back.is_colliding()
	
	if not(is_f_coll or is_b_coll):
		return
	
	var final_normal:Vector3
	var final_hit_y: float
	
	if is_f_coll and is_b_coll:
		final_normal = (ray_front.get_collision_normal() + ray_back.get_collision_normal()).normalized()
		final_hit_y = (ray_front.get_collision_point().y + ray_back.get_collision_point().y )/2
	
	elif is_f_coll:
		final_normal = ray_front.get_collision_normal().normalized()
		final_hit_y = ray_front.get_collision_point().y
	
	else:
		final_normal = ray_back.get_collision_normal().normalized()
		final_hit_y = ray_back.get_collision_point().y
	
	target_box.global_position.y = lerp(target_box.global_position.y,final_hit_y,20*delta)
	
	var real_foot_fw :Vector3 = -visuals.global_transform.basis.z.normalized()
	var lateral_axis: Vector3 = real_foot_fw.cross(final_normal).normalized()
	
	if abs(real_foot_fw.dot(final_normal))>0.99:
		lateral_axis = visuals.global_transform.basis.x.normalized()
	
	var final_fw_z:Vector3 = final_normal.cross(lateral_axis).normalized()
	var target_basis:Basis = Basis(lateral_axis,final_normal,final_fw_z).orthonormalized()
	
	var target_quat:Quaternion = target_basis.get_rotation_quaternion()
	var curr_quat: Quaternion = target_box.global_transform.basis.orthonormalized().get_rotation_quaternion()
	var smoth_quat: Quaternion = curr_quat.slerp(target_quat,15*delta)
	var offset_quat:Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(offset.x),deg_to_rad(offset.y),deg_to_rad(offset.z)))
	
	target_box.global_transform.basis = Basis(smoth_quat*offset_quat)
