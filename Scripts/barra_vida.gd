extends ProgressBar

@onready var barra_dano: ProgressBar = $Barra_dano
@onready var timer: Timer = $Timer

var vida = 0: set=_set_vida

func _set_vida(nova_vida):
	var prev_vida = vida
	vida = min(max_value,nova_vida)
	value = vida
	
	if vida <= 0:
		queue_free()
	
	if vida < prev_vida:
		timer.start()
	else:
		barra_dano.value = vida
	return(nova_vida)

func init_vida(vida_i):
	vida = vida_i
	max_value = vida
	value = vida
	barra_dano.max_value = vida
	barra_dano.value = vida


func _on_timer_timeout() -> void:
	barra_dano.value = vida
	pass # Replace with function body.
