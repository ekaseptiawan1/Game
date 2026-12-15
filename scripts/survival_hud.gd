extends CanvasLayer

signal craft_requested

var status_label: Label
var hint_label: Label
var inventory_panel: PanelContainer
var inventory_label: Label
var craft_button: Button
var inventory_open := false
var current_wood := 0
var current_stone := 0
var tool_ready := false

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

    var open_button := Button.new()
    open_button.text = "TAS / CRAFT"
    open_button.position = Vector2(-154, 18)
    open_button.size = Vector2(136, 42)
    open_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    open_button.pressed.connect(toggle_inventory)
    root.add_child(open_button)

    inventory_panel = PanelContainer.new()
    inventory_panel.position = Vector2(-286, 70)
    inventory_panel.size = Vector2(268, 210)
    inventory_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    root.add_child(inventory_panel)

    var panel_content := VBoxContainer.new()
    panel_content.add_theme_constant_override("separation", 10)
    inventory_panel.add_child(panel_content)

    var title := Label.new()
    title.text = "TAS & CRAFTING"
    title.add_theme_font_size_override("font_size", 18)
    panel_content.add_child(title)

    inventory_label = Label.new()
    inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    panel_content.add_child(inventory_label)

    var recipe_label := Label.new()
    recipe_label.text = "Resep: Alat pengumpul\n3 Kayu + 2 Batu"
    panel_content.add_child(recipe_label)

    craft_button = Button.new()
    craft_button.text = "BUAT ALAT"
    craft_button.pressed.connect(_on_craft_pressed)
    panel_content.add_child(craft_button)

    var close_button := Button.new()
    close_button.text = "TUTUP"
    close_button.pressed.connect(toggle_inventory)
    panel_content.add_child(close_button)

    inventory_panel.visible = false
    set_inventory(0, 0, false)
    set_message("Dekati pohon atau batu, lalu tekan E / AMBIL. Tekan I untuk tas.")

func set_inventory(wood: int, stone: int, has_hatchet: bool) -> void:
    current_wood = wood
    current_stone = stone
    tool_ready = has_hatchet
    var tool_text := "Alat pengumpul: sudah dibuat" if has_hatchet else "Alat pengumpul: belum dibuat"
    status_label.text = "KAYU: %d   BATU: %d   %s" % [wood, stone, tool_text]
    inventory_label.text = "Bahan tersimpan\nKayu: %d\nBatu: %d\n\n%s" % [wood, stone, tool_text]
    craft_button.disabled = has_hatchet or wood < 3 or stone < 2
    craft_button.text = "SUDAH DIBUAT" if has_hatchet else "BUAT ALAT (3K + 2B)"

func set_message(message: String) -> void:
    hint_label.text = message

func toggle_inventory() -> void:
    inventory_open = not inventory_open
    inventory_panel.visible = inventory_open

func _on_craft_pressed() -> void:
    craft_requested.emit()
