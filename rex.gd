extends CharacterBody2D
class_name Enemy

# ─── SPEED CONSTANTS ───────────────────────────────────────────────
@export var WALKING_SPEED = 70.0
@export var RUNNING_SPEED = 110.0

# ─── GRAVITY & FALL ────────────────────────────────────────────────
@export var GRAVITY      := 675
@export var MAX_FALL_SPEED  := 240

# ─── ACCELERATION / DECELERATION CONSTANTS ─────────────────────────
@export var ACELERATION: 	float = 337.5
@export var DECELERATION: 	float = 50

enum states
{
	normal, squished, dead
}

# ─── STATE FLAGS ───────────────────────────────────────────────────
var direction:     			int = 1
var state = states.normal
var curr_velocity:			float 
var despawn_time: 			int = 60

# ─── PHYSICS HANDLERS ──────────────────────────────────────────────
# Reads raw left/right input into direction (-1, 0, 1)
func _handle_direction() -> void:
	if Input.is_action_just_pressed("ui_accept"):
		direction = direction * -1

# Applies gravity each frame; uses lower gravity while holding jump (SMB-style floaty jump)
func _handle_gravity(delta) -> void:		
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	velocity.y = min(velocity.y, MAX_FALL_SPEED)

func _accelerate(delta):
	velocity.x += ACELERATION * direction * delta

func _decelerate(delta):
	velocity.x = move_toward(velocity.x, 0, DECELERATION)

# Handles all horizontal movement logic: skidding, walking, running, sprinting
func _handle_hspeed(delta) -> void:
	_accelerate(delta)
	
	if abs(velocity.x) >= curr_velocity:
		_decelerate(delta)
	
# Picks the correct animation based on state (idle, walk, run, sprint, jump, fall, spinjump)
func _handle_states() -> void:
	match state:
		states.normal:
			curr_velocity = WALKING_SPEED
			$AnimatedSprite2D.play("idle")
		states.squished:
			curr_velocity = RUNNING_SPEED
			$AnimatedSprite2D.play("squished")
			$Area2D/CollisionShape2D.position.y = $CollisionShape2D.position.y + 4
		states.dead:
			velocity.x = 0
			curr_velocity = 0
			$AnimatedSprite2D.play("dead")
			despawn_time -= 1
			if (despawn_time<=0):
				queue_free()
	
	if velocity.x != 0: $AnimatedSprite2D.scale.x = sign(velocity.x)
# ─── MAIN LOOP ─────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	_handle_direction()
	_handle_gravity(delta)
	_handle_states()
	_handle_hspeed(delta)
	
	move_and_slide()


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body is Player and body.velocity.y > 0 and state != states.dead:
		body.jump_from_enemy()
		
		if state == states.normal:
			state = states.squished
		else:
			state = states.dead  
