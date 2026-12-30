@tool
class_name CameraSpot
extends Marker3D
## A point that attracts the race camera, as in the original tracks.

@export var radius := 50.0
@export var pulls_camera := true
@export var use_height := false
@export_range(0, 1) var power := 0.25
