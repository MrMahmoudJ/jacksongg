extends CharacterBody3D

# Player nodes
@onready var neck = $neck
@onready var head = $neck/head
@onready var camera = $neck/head/eyes/Camera3D
@onready var eyes: Node3D = $neck/head/eyes
@onready var crouching_collision_shape: CollisionShape3D = $crouching_collision_shape
@onready var standing_collision_shape: CollisionShape3D = $standing_collision_shape
@onready var check_celling: RayCast3D = $check_celling
@onready var animation_player: AnimationPlayer = $neck/head/eyes/AnimationPlayer
@onready var interaction_ray: RayCast3D = $neck/head/eyes/Camera3D/interaction_ray
@onready var hand: Node3D = $neck/head/eyes/hand

# interaction vars

var current_interactable = null



# speed vars

var current_speed = 5.0

const walking_speed = 5.0
const sprinting_speed = 8.0
const crouching_speed = 3.0

# Movement vars

const jump_velocity = 4.5
var crouching_depth = -0.5
var lerp_speed = 10.0
var air_lerp_speed = 5.0
var free_look_tilt_amount = 8.0
var last_velocity = Vector3.ZERO

# Input vars
var direction = Vector3.ZERO
var mouse_sense = 0.1

# States

var walking = false
var sprinting = false
var crouching = false
var freelooking = false
var sliding = false

# Slide vars

var slide_timer =0.0
var slide_timer_max = 1.0
var slide_vector = Vector2.ZERO
var slide_speed = 10.0


# Head bobbing vars

const head_bobbing_sprinting_speed = 22.0
const head_bobbing_walking_speed = 14.0
const head_bobbing_crouching_speed = 10.0

const head_bobbing_sprinting_intensity = 0.2
const head_bobbing_walking_intensity = 0.1
const head_bobbing_crouching_intensity = 0.05

var head_bobbing_vector = Vector2.ZERO
var head_bobbing_index = 0.0
var head_bobbing_current_intensity = 0.0

# interact




func check_hover_collision():
	if interaction_ray.is_colliding():
		var hover_collider = interaction_ray.get_collider()
		if hover_collider and is_instance_valid(hover_collider) and hover_collider.has_method("interact") and hover_collider.has_method("show_prompt"):
			if current_interactable != hover_collider:
				if current_interactable:
					current_interactable.hide_prompt()
				current_interactable = hover_collider
				current_interactable.show_prompt()
		else:
			hide_current_prompt()
	else:
		hide_current_prompt()

func hide_current_prompt():
	if current_interactable:
		current_interactable.hide_prompt()
		current_interactable = null

  

func _ready():
	# Hides the cursor
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	
	# Mouse looking logic
	
	if event is InputEventMouseMotion:
		if freelooking:
			neck.rotate_y(deg_to_rad(-event.relative.x*mouse_sense))
			neck.rotation.y = clamp(neck.rotation.y, deg_to_rad(-120), deg_to_rad(120))
		else:
			rotate_y(deg_to_rad(-event.relative.x * mouse_sense))
		head.rotate_x(deg_to_rad(-event.relative.y * mouse_sense))
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))


func _physics_process(delta: float) -> void:
	
	check_hover_collision()
	
	# # Getting movement input
	var input_dir = Input.get_vector("left", "right", "forward", "backward")
	
	# Handle movement state
	
	# Crouching
	
	if Input.is_action_pressed("crouch") || sliding:
		
		current_speed = lerp(current_speed,crouching_speed,delta*lerp_speed)
		head.position.y = lerp(head.position.y, crouching_depth,delta*lerp_speed)
		
		standing_collision_shape.disabled = true
		crouching_collision_shape.disabled = false
		
		# Slide begin logic
		
		if sprinting && input_dir != Vector2.ZERO:
			sliding = true
			slide_timer = slide_timer_max
			slide_vector = input_dir
			freelooking = true
		
		walking = false
		sprinting =false
		crouching = true
	elif !check_celling.is_colliding():
	
	# Standing
	
		standing_collision_shape.disabled = false
		crouching_collision_shape.disabled = true
		
		head.position.y = lerp(head.position.y,0.0,delta*lerp_speed)
		
		if Input.is_action_pressed("sprint"):
			# Sprinting
			current_speed = lerp(current_speed,sprinting_speed,delta*lerp_speed)
			
			walking = false
			sprinting = true
			crouching = false
			
			
		else:
			# Walking
			current_speed = lerp(current_speed,walking_speed,delta*lerp_speed)
			
			walking = true
			sprinting = false
			crouching =false
			
			
	
	# Habdle free looking
	if Input.is_action_pressed("free_look") || sliding:
		freelooking = true
		
		if sliding:
			eyes.rotation.z = lerp(eyes.rotation.z,-deg_to_rad(7.0),delta * lerp_speed)
		else:
			eyes.rotation.z = -deg_to_rad(neck.rotation.y*free_look_tilt_amount)
	else:
		freelooking = false
		neck.rotation.y =lerp(neck.rotation.y,0.0,delta*lerp_speed)
		eyes.rotation.z = lerp(eyes.rotation.z,0.0,delta*lerp_speed)
	
	# Handle sliding
	
	if sliding:
		slide_timer -=delta
		if slide_timer <= 0:
			sliding = false
			freelooking = false
	
	
	# Handle Headbob
	if sprinting:
		head_bobbing_current_intensity = head_bobbing_sprinting_intensity
		head_bobbing_index += head_bobbing_sprinting_speed*delta
	elif walking:
		head_bobbing_current_intensity = head_bobbing_walking_intensity
		head_bobbing_index += head_bobbing_walking_speed*delta
	elif crouching:
		head_bobbing_current_intensity = head_bobbing_crouching_intensity
		head_bobbing_index += head_bobbing_crouching_speed*delta
	
	if is_on_floor() && !sliding && input_dir!= Vector2.ZERO:
		head_bobbing_vector.y = sin(head_bobbing_index)
		head_bobbing_vector.x = sin(head_bobbing_index/2)+0.5
		
		eyes.position.y = lerp(eyes.position.y,head_bobbing_vector.y*(head_bobbing_current_intensity/2.0),delta * lerp_speed)
		eyes.position.x = lerp(eyes.position.x,head_bobbing_vector.x*head_bobbing_current_intensity,delta * lerp_speed)
	else:
		eyes.position.y = lerp(eyes.position.y,0.0,delta * lerp_speed)
		eyes.position.x = lerp(eyes.position.y,0.0,delta * lerp_speed)
	


	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta



	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		sliding = false
		animation_player.play("jump")
		
		
	# Handle landing
	if is_on_floor():
		if last_velocity.y < -10.0:
			animation_player.play("roll")
		elif last_velocity.y < -4.0:
			animation_player.play("landing")



	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	if is_on_floor():
		direction = lerp(direction ,(transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(),delta * lerp_speed)
	else:
		if input_dir != Vector2.ZERO:
			direction = lerp(direction ,(transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(),delta * air_lerp_speed)

	if sliding:
		direction = (transform.basis * Vector3(slide_vector.x,0,slide_vector.y)).normalized()
		current_speed = (slide_timer + 0.1) * slide_speed

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	last_velocity = velocity
	
	move_and_slide()
	
