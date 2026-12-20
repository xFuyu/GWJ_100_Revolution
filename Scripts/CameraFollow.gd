extends Camera3D
class_name PlayerCamera

@export var player_target_offset: Vector3 = Vector3.ZERO
@export var camera_offset: Vector3 = Vector3(12, 12, 12)
@export var follow_speed: float = 0.05

var wall_occlusion: WallOcclusionHandler
@export var mouse_interactor: MouseInteractor
var player: CharacterBody3D
var initialized: bool = false

var game_manager = GameManager

func _ready() -> void:
	
	
	player = game_manager.player
	wall_occlusion = get_node_or_null("WallOcclusionHandler") as WallOcclusionHandler
	mouse_interactor = get_node_or_null("MouseInteractor") as MouseInteractor



	if wall_occlusion:
		wall_occlusion.setup(self, player, player_target_offset)
	else:
		push_error("CameraFollow: Child-Node 'WallOcclusionHandler' nicht gefunden!")

	if mouse_interactor:
		mouse_interactor.setup(self, player, wall_occlusion)
		print("Mouse interaktor gefunden")
	else:
		push_error("CameraFollow: Child-Node 'MouseInteractor' nicht gefunden!")
		
	

func _physics_process(_delta: float) -> void:
	if not player:
		return
	if(GameManager.current_day == -1):
		return

	var target: Vector3 = player.global_position + player_target_offset
	var desired: Vector3 = target + global_transform.basis.z * camera_offset.length()
	if initialized:
		global_position = global_position.lerp(desired, follow_speed)
	else:
		global_position = desired
		initialized = true
