extends CharacterBody3D

@export var mouse_sensetivity : float = 0.05

var wish_dir: Vector3 = Vector3()
var wish_jump: bool
var holding_walk: bool
var holding_crouch: bool

@export_subgroup("Tweaks")
@export var movement_speed : float = 1.0
@export var auto_bhop : bool = false

@export_subgroup("Lean")
@export var lean_max_angle : float = 15
@export var lean_speed : float = 0.25
@export var lean_position_addition : float = 0.05

const MAX_VELOCITY_AIR = 0.6
const MAX_VELOCITY_GROUND = 6.0
const MAX_VELOCITY_GROUND_WALK = MAX_VELOCITY_GROUND / 2
const MAX_VELOCITY_GROUND_CROUCH = MAX_VELOCITY_GROUND / 3
const MAX_ACCELERATION = 7 * MAX_VELOCITY_GROUND
const GRAVITY = 15.34
const STOP_SPEED = 1.5
const JUMP_IMPULSE = sqrt(2 * GRAVITY * 0.85)

var friction = 8

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	# todo logic for hiding it on client only
	$Spine/Head/Camera3D.set_cull_mask_value(5, false)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_handle_camera(event)
		
	if event is InputEventMouseButton:
		if event.is_pressed():
			var dt = 0
			
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				dt = -1
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				dt = 1
			
			_handle_weapon_holster_scroll(dt)

func  _handle_camera(event: InputEvent) -> void:
	rotate_y(deg_to_rad(-event.relative.x * mouse_sensetivity))
	$Spine/Head.rotate_x(deg_to_rad(-event.relative.y * mouse_sensetivity))
	$Spine/Head.rotation.x = clamp($Spine/Head.rotation.x, deg_to_rad(-90), deg_to_rad(90))

func  _handle_lean(dir: float):
	var zRot = lerpf($Spine.rotation.z, $Spine.rotation.z + (dir * lean_speed), 0.15)
	if (dir == 0):
		zRot = lerpf($Spine.rotation.z, 0, 0.25)
		
	$Spine.rotation.z = clamp(zRot, deg_to_rad(-lean_max_angle), deg_to_rad(lean_max_angle))
	
	$Spine.position.x = -zRot * lean_position_addition

func _handle_weapon():
	if Input.is_action_just_pressed("attack1"):
		if $WeaponHolster.active_weapon_node != null:
			$WeaponHolster.active_weapon_node.trigger_pull()

func _handle_weapon_holster_scroll(dt : int):
	$WeaponHolster.scroll(dt)

## todo
func _handle_weapon_holster_nums():
	pass

func _process(delta: float) -> void:
	var inputDir = Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	
	wish_dir = (transform.basis * Vector3(inputDir.x, 0, inputDir.y)).normalized()
	wish_jump = _wants_to_jump()
	
	holding_walk = Input.is_action_pressed("walk")
	holding_crouch = Input.is_action_pressed("crouch")
	
	
	
	_handle_weapon()
	_handle_lean(Input.get_axis("lean_right", "lean_left"))
	
	process_movement(delta)
	
	

func process_movement(delta) -> void:
	
	if is_on_floor():
		# If wish_jump is true then we won't apply any friction and allow the 
		# player to jump instantly, this gives us a single frame where we can 
		# perfectly bunny hop
		if wish_jump:
			velocity.y = JUMP_IMPULSE
			# Update velocity as if we are in the air
			velocity = update_velocity_air(delta)
			wish_jump = false
		else:
			velocity = update_velocity_ground(delta)
	else:
		# Only apply gravity while in the air
		velocity.y -= GRAVITY * delta
		velocity = update_velocity_air(delta)
	
	move_and_slide()


func update_velocity_ground(delta) -> Vector3:
	var max_velocity : float = MAX_VELOCITY_GROUND
	
	if holding_walk:
		max_velocity = MAX_VELOCITY_GROUND_WALK
	
	var speed = velocity.length()
	
	if speed != 0:
		var control = max(STOP_SPEED, speed)
		var drop = control * friction * delta
		
		velocity *= max(speed - drop, 0) / speed
	
	return accelerate(wish_dir, max_velocity * movement_speed, delta)

func update_velocity_air(delta):
	return accelerate(wish_dir, MAX_VELOCITY_AIR, delta)


func accelerate(wishdir: Vector3, maxSpeed: float, delta) -> Vector3:
	var current_speed = velocity.dot(wishdir)
	var add = clamp(maxSpeed - current_speed, 0, MAX_ACCELERATION * delta)
	
	return velocity + add * wishdir


func _wants_to_jump() -> bool:
	if auto_bhop:
		return Input.is_action_pressed("jump")
	
	return Input.is_action_just_pressed("jump")
	
	
