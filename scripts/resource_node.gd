extends StaticBody3D

@export_enum("wood", "stone", "food") var resource_type: String = "wood"
@export var resource_amount: int = 3
@export var display_name: String = "Resource"

var collected := false

func _ready() -> void:
    add_to_group("harvestable")

func harvest(multiplier: int = 1) -> Dictionary:
    if collected:
        return {}
    collected = true
    var result := {
        "type": resource_type,
        "amount": resource_amount * multiplier,
        "name": display_name
    }
    queue_free()
    return result
