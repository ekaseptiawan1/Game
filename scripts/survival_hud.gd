extends CanvasLayer

var status_label: Label
var hint_label: Label

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)

    status_label = Label.new()
    status_label.position = Vector2(18, 18)
    status_label.add_theme_font_size_override("font_size", 18)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    status_label.add_theme_constant_override("shadow_offset_x", 2)
    status_label.add_theme_constant_override("shadow_offset_y", 2)
    root.add_child(status_label)

    hint_label = Label.new()
    hint_label.position = Vector2(18, 48)
    hint_label.add_theme_font_size_override("font_size", 14)
    hint_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65))
    root.add_child(hint_label)
    set_inventory(0, 0, false)
    set_message("Dekati pohon atau batu, lalu tekan E / AMBIL.")

func set_inventory(wood: int, stone: int, has_hatchet: bool) -> void:
    var tool_text := "Kapak: siap" if has_hatchet else "Kapak: belum dibuat"
    status_label.text = "KAYU: %d   BATU: %d   %s" % [wood, stone, tool_text]

func set_message(message: String) -> void:
    hint_label.text = message
