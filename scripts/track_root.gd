class_name TrackRoot
extends Node3D
## A built track: geometry plus the data other systems need (waypoints, checkpoints).

signal checkpoint_passed(index: int, body: Node3D)

var waypoints: Array[Vector3] = []
var width := 8.0
var walls: Array = []      # [[a: Vector3, b: Vector3], ...] edge polylines (both sides)
var segments: Array = []   # [[from: Vector3, to: Vector3], ...], closed loop
var checkpoint_count := 0
var weapon_spots: Array[Vector3] = []   # where weapon boxes go (on the road surface)
