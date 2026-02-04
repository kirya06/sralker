extends Node

## Handle multiple weaponry. To add a weapon you need to add a child of Weapon class to this node. 
class_name WeaponHolster

@export var active_weapon : int = 0:
	set(value):
		active_weapon = clamp(value, 0, get_child_count() - 1)

var active_weapon_node : Weapon:
	get:
		if get_child_count() <= 0:
			return null
		
		var node = get_child(active_weapon)
		if !(node is Weapon):
			return null
		
		return node

## scrolls your weapon slot in a specified direction
func scroll(dir : int):
	active_weapon = active_weapon + dir
