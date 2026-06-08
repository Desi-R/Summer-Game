extends CharacterBody2D

# Exported variables to allow editing in inspector
@export var speed: float = 150
@export var accelleration: int = 10
@export var FALLING_gravity_factor: float = 1.5
@export var wall_jump_pushback: float = 100
@export var sprint: float = 1.5
@export var crouch: bool = false


# Reference nodes
@onready var animations: AnimatedSprite2D = $AnimatedSprite2D
@onready var jump_buffer_timer: Timer = $jump_buffer_timer
@onready var coyote_timer: Timer = $coyote_timer
@onready var ray_cast_right: RayCast2D = $RayCastRight
@onready var ray_cast_left: RayCast2D = $RayCastLeft

# other local variables
var is_rolling: bool = false
enum State{IDLE, WALK, JUMP, FALLING, CROUCH, SNEAK, ROLL, SPRINT, SLIDE}
var current_state: State = State.IDLE
var slide_speed: float = gravity/3
var roll_speed: float = speed+100
var jump_speed: float = -speed * 5/3
var gravity: float = speed * 5
var sneak_speed: float = speed * 2/3

func _physics_process(delta: float) -> void:
	"""
	Physics process function that runs at 60 fps for physics related calculations
	"""
	handle_input()
	update_animation()
	move_and_slide()
	update_movement(delta)
	update_states()

# When an input is pressed
func handle_input() -> void:
	if Input.is_action_just_pressed("jump") and not is_on_wall_only() and crouch == false:
		jump_buffer_timer.start()
	
	# sets direction var [-1,0,1] for left, none, and right respectively
	var direction = Input.get_axis("move_left", "move_right")
	
	if direction == 0:
		velocity.x = move_toward(velocity.x, 0, accelleration)
	else:
		if crouch == true:
			velocity.x = move_toward(velocity.x, sneak_speed * direction, accelleration)
		elif Input.is_action_pressed("sprint"):
			velocity.x = move_toward(velocity.x, speed * direction * sprint, accelleration)
		else: 
			velocity.x = move_toward(velocity.x, speed * direction, accelleration)
	if Input.is_action_just_pressed("jump") and is_on_wall_only() and crouch == false:
		if ray_cast_left.is_colliding():
			velocity.y = jump_speed
			current_state = State.JUMP
			velocity.x += wall_jump_pushback
		if ray_cast_right.is_colliding():
			velocity.y = jump_speed
			current_state = State.JUMP
			velocity.x -= wall_jump_pushback
	if Input.is_action_just_pressed("crouch"):
		crouch = !crouch
		if crouch == true:
			current_state = State.CROUCH

# Jump and other movements
func update_movement(delta: float) -> void:
	
	var direction = Input.get_axis("move_left", "move_right")

	if (is_on_floor() || coyote_timer.time_left > 0) && jump_buffer_timer.time_left > 0:
		velocity.y = jump_speed
		current_state = State.JUMP
		jump_buffer_timer.stop()
		coyote_timer.stop()
	if current_state == State.JUMP:
		velocity.y += gravity * delta
	if current_state == State.FALLING:
		velocity.y += gravity * FALLING_gravity_factor * delta
	if current_state == State.SLIDE:
		velocity.y += slide_speed * delta
	if current_state == State.ROLL:
		velocity.x = move_toward(velocity.x, roll_speed * direction, accelleration)
# Updates which state the player is in based on condition
func update_states() -> void:
	match current_state:
		State.IDLE when velocity.x != 0:
			current_state = State.WALK
		State.SPRINT:
			if velocity.x == 0:
				current_state = State.IDLE
			if not is_on_floor():
				current_state = State.FALLING
				coyote_timer.start()
			if not Input.is_action_pressed("sprint"):
				current_state = State.WALK
		State.WALK:
			if velocity.x == 0:
				current_state = State.IDLE
			if not is_on_floor():
				current_state = State.FALLING
				coyote_timer.start()
			if Input.is_action_pressed("sprint"):
				current_state = State.SPRINT
				
		State.JUMP when velocity.y > 0:
			current_state = State.FALLING
		State.SLIDE:
			if is_on_floor():
				if velocity.x == 0: 
					current_state = State.IDLE
				else:
					current_state = State.WALK
			else: 
				if not is_on_wall():
					current_state = State.FALLING
		State.FALLING:
			if is_on_floor():	
				if velocity.x == 0: 
					current_state = State.IDLE
				elif velocity.x > speed - 20:
					current_state = State.ROLL
					is_rolling = true
				else:
					current_state = State.WALK
				if crouch == true:
					current_state = State.CROUCH
			elif (Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right")) and is_on_wall_only():
				current_state = State.SLIDE
		State.CROUCH:
			if is_on_floor():
				if velocity.x == 0:
					current_state = State.CROUCH
				if crouch == false:
					if velocity.x == 0:
						current_state = State.IDLE
					else:
						current_state = State.WALK
			if not is_on_floor():
				current_state = State.FALLING
			
		State.SNEAK:
			if velocity.x != 0:
				current_state = State.SNEAK
			if not is_on_floor():
				current_state = State.FALLING
			if crouch == true:
				if velocity.x == 0:
					current_state = State.IDLE
				else:
					current_state = State.WALK
		State.ROLL when is_rolling == false:
			if velocity.x == 0:
				current_state = State.IDLE
			else:
				current_state = State.WALK
# Update condition based on state
func update_animation()-> void:
	if velocity.x != 0:
		animations.scale.x = sign(velocity.x)

	match current_state:
		State.IDLE: animations.play("idle")
		State.WALK: animations.play("walk")
		State.JUMP: animations.play("jump")
		State.FALLING: animations.play("falling")
		State.CROUCH: animations.play("crouch")
		State.SNEAK: animations.play("sneak")
		State.SPRINT: animations.play("sprint")
		State.ROLL: animations.play("roll")
		State.SLIDE: animations.play("slide")# slide down wall


func _on_animated_sprite_2d_animation_finished() -> void:
	if animations.name == "roll":
		is_rolling = false # Replace with function body.
