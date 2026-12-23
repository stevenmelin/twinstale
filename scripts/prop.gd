class_name Prop
extends Node3D
# Anything Roxine can use or whip.
var prompt := ""
var reach := 2.4
var enabled := true
var girth := .4
var on_use: Callable
var on_strike: Callable
func _ready() -> void: add_to_group("prop")
func use(_h: Hero) -> void: on_use.call()
func strike() -> void: on_strike.call()
