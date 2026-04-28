extends CharacterBody2D
class_name Player

# ─── SPEED CONSTANTS ───────────────────────────────────────────────
@export var WALKING_MAX_SPEED = 75.0
@export var RUNNING_MAX_SPEED = 130.0
@export var SPRINTING_MAX_SPEED = 180.0

# ─── JUMP CONSTANTS ────────────────────────────────────────────────
@export var JUMP_HEIGHT = -300
@export var SPINJUMP_HEIGHT = -277.5
@export var JUMP_SPEED_MULTIPLIER := 9.375
@export var SPINJUMP_SPEED_MULTIPLIER := 8.67

# ─── GRAVITY & FALL ────────────────────────────────────────────────
@export var GRAVITY_AB      := 675    # reduced gravity while holding jump
@export var GRAVITY_NO_AB   := 1350
@export var MAX_FALL_SPEED  := 240

# ─── ACCELERATION / DECELERATION CO	NSTANTS ─────────────────────────
@export var WALKING_ACELERATION: 		float = 337.5
@export var RUNNING_ACELERATION: 		float = 337.5
@export var DECEL_STILL: 		 		float = 225.0
@export var DECEL_WALKING_SKID:  		float = 562.5
@export var DECEL_RUNNING_SKID:  		float = 1225.0
@export var DECEL_AIR_INERTIA: 	 		float = 860.0
@export var MIN_SPEED_TO_P_METER: 		int = RUNNING_MAX_SPEED - 7
@export var MAX_P_METER: 				int = 112

@export var JUMP_BUFFER:		int = 5

# ─── STATE FLAGS ───────────────────────────────────────────────────
var is_ducking:     			bool = false
var is_spinjumping: 			bool = false
var jumping_with_full_p_meter:  bool = false
var just_jumped:				bool = false

# ─── RUNTIME VARIABLES ─────────────────────────────────────────────
var p_meter: float = 0
var max_hspeed: 		float = WALKING_ACELERATION
var gravity: 			float = GRAVITY_NO_AB
var deceleration:		float = DECEL_STILL
var acceleration:		float = WALKING_ACELERATION

var direction: 			int
var facing_direction:	int = 1
var jump_buffer:		int = 0
var spinjump_buffer:	int = 0

# ─── INPUT HELPERS ─────────────────────────────────────────────────
# Returns true if player is pressing in the same direction they're moving
func is_holding_fowards() -> bool:
	if (Input.is_action_pressed("ui_left") and velocity.x < 0):
		return true
	elif (Input.is_action_pressed("ui_right") and velocity.x > 0):
		return true
	return false

# Returns true if player is pressing opposite to their current movement
func is_holding_oposite_direction() -> bool:
	if (Input.is_action_pressed("ui_left") and velocity.x > 0):
		return true
	elif (Input.is_action_pressed("ui_right") and velocity.x < 0):
		return true
	return false

func is_holding_jump_button() -> bool:
	if (Input.is_action_pressed("jump") or Input.is_action_pressed("spinjump")):
		return true
	return false

# ─── PHYSICS HANDLERS ──────────────────────────────────────────────
# Reads raw left/right input into direction (-1, 0, 1)
func _handle_direction() -> void:
	direction = Input.get_axis("ui_left", "ui_right")

# Applies gravity each frame; uses lower gravity while holding jump (SMB-style floaty jump)
func _handle_gravity(delta) -> void:
	if (is_holding_jump_button()):
		gravity = GRAVITY_AB
	else:
		gravity = GRAVITY_NO_AB
		
	if not is_on_floor():
		velocity.y += gravity * delta
		deceleration = 0
	velocity.y = min(velocity.y, MAX_FALL_SPEED)

func _accelerate(delta):
	velocity.x += acceleration * direction * delta

func _decelerate(delta):
	velocity.x = move_toward(velocity.x, 0, deceleration * delta)

# Handles jump and spinjump inputs; jump height scales with horizontal speed
func _handle_jump(delta) -> void:	
	#Handleling coyout time
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER
	jump_buffer = max(0, jump_buffer - 1)
	
	if Input.is_action_just_pressed("spinjump"):
		spinjump_buffer = JUMP_BUFFER
	spinjump_buffer = max(0, spinjump_buffer - 1)

	if is_on_floor():
		jumping_with_full_p_meter = false
		if velocity.y >= 0:
			is_spinjumping = false

		if jump_buffer > 0 and jump_buffer > spinjump_buffer:
			jump_buffer = 0
			velocity.y = JUMP_HEIGHT - (abs(velocity.x) / JUMP_SPEED_MULTIPLIER)
			if p_meter == 112:
				jumping_with_full_p_meter = true

		if spinjump_buffer > 0:
			spinjump_buffer = 0
			velocity.y = SPINJUMP_HEIGHT - (abs(velocity.x) / SPINJUMP_SPEED_MULTIPLIER)
			is_spinjumping = true
			if p_meter == 112:
				jumping_with_full_p_meter = true
		velocity.y = clamp(velocity.y, -1000, MAX_FALL_SPEED) #TODO: DEFINE MAX NEGATIVE Y SPEED

func jump_from_enemy():
	if is_spinjumping:
		velocity.y = SPINJUMP_HEIGHT - (abs(velocity.x) / SPINJUMP_SPEED_MULTIPLIER)
	else:
		velocity.y = JUMP_HEIGHT - (abs(velocity.x) / JUMP_SPEED_MULTIPLIER)

# Handles all horizontal movement logic: skidding, walking, running, sprinting
func _handle_hspeed(delta) -> void:
	if is_holding_oposite_direction() and not is_holding_fowards():
		# Skidding: player is trying to reverse direction
		if is_on_floor():
			$AnimatedSprite2D.play("skiding")
			if abs(velocity.x) <= WALKING_MAX_SPEED:
				deceleration = DECEL_WALKING_SKID
			if abs(velocity.x) > WALKING_MAX_SPEED:
				deceleration = DECEL_RUNNING_SKID
		else:
			deceleration = DECEL_AIR_INERTIA
		_decelerate(delta)

	elif direction:
		# Moving forward: pick acceleration/max speed based on run button and p-meter
		if (Input.is_action_pressed("run")):
			if (p_meter < 112):
				max_hspeed = RUNNING_MAX_SPEED
				acceleration = RUNNING_ACELERATION
			else:
				max_hspeed = SPRINTING_MAX_SPEED
		else:
			acceleration = WALKING_ACELERATION
			max_hspeed = WALKING_MAX_SPEED

		if abs(velocity.x) <= abs(max_hspeed):
				_accelerate(delta)
		else:
			if is_on_floor():
				_decelerate(delta)
	else:
		# No input: decelerate to a stop
		if is_on_floor():
			deceleration = DECEL_STILL
		else:
			deceleration = 0
		_decelerate(delta)

# Fills the p-meter while running fast on the ground; drains otherwise
func _handle_pspeed(delta) -> void:
	if abs(velocity.x) >= MIN_SPEED_TO_P_METER:
		if Input.is_action_pressed("run") and is_on_floor():
			p_meter += 2
		elif not jumping_with_full_p_meter:
			p_meter -= 1
	elif is_on_floor():
		p_meter -= 1
	p_meter = clamp(p_meter, 0, MAX_P_METER)

# Picks the correct animation based on state (idle, walk, run, sprint, jump, fall, spinjump)
func _handle_animations() -> void:
	if direction and not is_spinjumping: facing_direction = direction
	
	if is_on_floor():
		if velocity.x == 0:
			$AnimatedSprite2D.play("idle")
		if abs(velocity.x) > 0 and p_meter < MAX_P_METER and !is_holding_oposite_direction():
			$AnimatedSprite2D.play("walking")
			if abs(velocity.x) > WALKING_MAX_SPEED:
				$AnimatedSprite2D.speed_scale = 2.2
			else:
				$AnimatedSprite2D.speed_scale = 1.0
		if p_meter == MAX_P_METER and !is_holding_oposite_direction():
			$AnimatedSprite2D.play("sprinting")

	if !is_on_floor():
		if is_spinjumping:
			# Spinjump flips facing_direction based on animation frame
			$AnimatedSprite2D.play("spinjumping")
			if $AnimatedSprite2D.frame == 0:
				facing_direction = 1
			elif $AnimatedSprite2D.frame == 2:
				facing_direction = -1
		else:
			if p_meter < MAX_P_METER:
				if velocity.y < 0:
					$AnimatedSprite2D.play("jumping")
				elif velocity.y > 0:
					$AnimatedSprite2D.play("falling")
			elif velocity.y < 0:
				$AnimatedSprite2D.play("lauching")

	if not is_spinjumping and not is_holding_oposite_direction():
		$AnimatedSprite2D.scale.x = facing_direction

# ─── MAIN LOOP ─────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	_handle_direction()
	_handle_jump(delta)
	_handle_gravity(delta)
	_handle_hspeed(delta)
	_handle_pspeed(delta)
	_handle_animations()

	%Label.text = str(jump_buffer) + ", " + str(spinjump_buffer)

	print(jump_buffer)
	print(spinjump_buffer)

	move_and_slide()
