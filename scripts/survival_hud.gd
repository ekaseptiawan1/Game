extends CanvasLayer

signal craft_requested
signal fishing_rod_requested
signal fish_spear_requested
signal eat_requested
signal build_selected(piece_name: String)
signal place_build_requested
signal chest_deposit_requested
signal chest_withdraw_requested
signal chest_close_requested
signal dismantle_toggle_requested
signal save_requested
signal load_requested
signal slot_selected(slot: int)
signal world_name_changed(new_name: String)
signal new_world_requested
signal delete_world_requested

var status_label: Label
var hint_label: Label
var inventory_panel: PanelContainer
var inventory_label: Label
var craft_button: Button
var eat_button: Button
var fishing_rod_button: Button
var fish_spear_button: Button
var health_bar: ProgressBar
var hunger_bar: ProgressBar
var stamina_bar: ProgressBar
var stamina_value_label: Label
var swim_status_label: Label
var oxygen_bar: ProgressBar
var oxygen_value_label: Label
var depth_value_label: Label
var health_value_label: Label
var hunger_value_label: Label
var build_panel: PanelContainer
var chest_panel: PanelContainer
var chest_label: Label
var dismantle_button: Button
var inventory_open := false
var selected_slot := 1
var slot_label: Label
var world_name_input: LineEdit
var world_info_label: Label
var new_world_button: Button
var delete_world_button: Button
var new_world_confirm := false
var delete_world_confirm := false

func _ready() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(root)

    health_value_label = Label.new()
    health_value_label.position = Vector2(18, 16)
    health_value_label.text = "KESEHATAN"
    health_value_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(health_value_label)
    health_bar = ProgressBar.new()
    health_bar.position = Vector2(18, 38)
    health_bar.size = Vector2(210, 18)
    health_bar.max_value = 100
    health_bar.show_percentage = false
    root.add_child(health_bar)

    hunger_value_label = Label.new()
    hunger_value_label.position = Vector2(18, 60)
    hunger_value_label.text = "LAPAR"
    hunger_value_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(hunger_value_label)
    hunger_bar = ProgressBar.new()
    hunger_bar.position = Vector2(18, 82)
    hunger_bar.size = Vector2(210, 18)
    hunger_bar.max_value = 100
    hunger_bar.show_percentage = false
    root.add_child(hunger_bar)

    stamina_value_label = Label.new()
    stamina_value_label.position = Vector2(18, 104)
    stamina_value_label.text = "STAMINA: 100%"
    stamina_value_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(stamina_value_label)
    stamina_bar = ProgressBar.new()
    stamina_bar.position = Vector2(18, 126)
    stamina_bar.size = Vector2(210, 14)
    stamina_bar.max_value = 100
    stamina_bar.show_percentage = false
    root.add_child(stamina_bar)
    swim_status_label = Label.new()
    swim_status_label.position = Vector2(18, 144)
    swim_status_label.text = ""
    swim_status_label.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
    root.add_child(swim_status_label)

    oxygen_value_label = Label.new()
    oxygen_value_label.position = Vector2(18, 164)
    oxygen_value_label.text = "OKSIGEN: 100%"
    oxygen_value_label.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
    root.add_child(oxygen_value_label)
    oxygen_bar = ProgressBar.new()
    oxygen_bar.position = Vector2(18, 186)
    oxygen_bar.size = Vector2(210, 12)
    oxygen_bar.max_value = 100
    oxygen_bar.show_percentage = false
    root.add_child(oxygen_bar)

    depth_value_label = Label.new()
    depth_value_label.position = Vector2(18, 200)
    depth_value_label.text = "KEDALAMAN: 0 m"
    depth_value_label.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
    depth_value_label.visible = false
    root.add_child(depth_value_label)

    status_label = Label.new()
    status_label.position = Vector2(18, 226)
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
    root.add_child(status_label)

    hint_label = Label.new()
    hint_label.position = Vector2(18, 250)
    hint_label.add_theme_font_size_override("font_size", 14)
    hint_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.65))
    hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint_label.size = Vector2(430, 54)
    root.add_child(hint_label)


    slot_label = Label.new()
    slot_label.text = "SLOT AKTIF: 1"
    slot_label.position = Vector2(-154, 154)
    slot_label.size = Vector2(136, 24)
    slot_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    root.add_child(slot_label)

    var slot_row := HBoxContainer.new()
    slot_row.position = Vector2(-230, 178)
    slot_row.size = Vector2(212, 36)
    slot_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    root.add_child(slot_row)
    for slot_number in range(1, 4):
        var slot_button := Button.new()
        slot_button.text = str(slot_number)
        slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        slot_button.pressed.connect(_on_slot_selected.bind(slot_number))
        slot_row.add_child(slot_button)

    var save_button := Button.new()
    save_button.text = "SIMPAN"
    save_button.position = Vector2(-154, 220)
    save_button.size = Vector2(136, 38)
    save_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    save_button.pressed.connect(func(): save_requested.emit())
    root.add_child(save_button)

    var load_button := Button.new()
    load_button.text = "MUAT"
    load_button.position = Vector2(-154, 262)
    load_button.size = Vector2(136, 38)
    load_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    load_button.pressed.connect(func(): load_requested.emit())
    root.add_child(load_button)

    world_info_label = Label.new()
    world_info_label.position = Vector2(-224, 304)
    world_info_label.size = Vector2(206, 64)
    world_info_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    world_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    world_info_label.text = "Slot 1: kosong"
    root.add_child(world_info_label)

    world_name_input = LineEdit.new()
    world_name_input.position = Vector2(-224, 372)
    world_name_input.size = Vector2(206, 34)
    world_name_input.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    world_name_input.placeholder_text = "Nama dunia"
    world_name_input.text = "Pulau Baru"
    world_name_input.text_submitted.connect(_on_world_name_submitted)
    world_name_input.focus_exited.connect(_on_world_name_focus_exited)
    root.add_child(world_name_input)

    new_world_button = Button.new()
    new_world_button.text = "DUNIA BARU"
    new_world_button.position = Vector2(-224, 410)
    new_world_button.size = Vector2(206, 36)
    new_world_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    new_world_button.pressed.connect(_on_new_world_pressed)
    root.add_child(new_world_button)

    delete_world_button = Button.new()
    delete_world_button.text = "HAPUS DUNIA"
    delete_world_button.position = Vector2(-224, 450)
    delete_world_button.size = Vector2(206, 36)
    delete_world_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    delete_world_button.pressed.connect(_on_delete_world_pressed)
    root.add_child(delete_world_button)

    var open_button := Button.new()
    open_button.text = "TAS / CRAFT"
    open_button.position = Vector2(-154, 18)
    open_button.size = Vector2(136, 42)
    open_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    open_button.pressed.connect(toggle_inventory)
    root.add_child(open_button)

    inventory_panel = PanelContainer.new()
    inventory_panel.position = Vector2(-286, 70)
    inventory_panel.size = Vector2(268, 270)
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
    recipe_label.text = "Resep alat pengumpul\n3 Kayu + 2 Batu"
    panel_content.add_child(recipe_label)
    craft_button = Button.new()
    craft_button.pressed.connect(_on_craft_pressed)
    panel_content.add_child(craft_button)

    fishing_rod_button = Button.new()
    fishing_rod_button.pressed.connect(func(): fishing_rod_requested.emit())
    panel_content.add_child(fishing_rod_button)

    fish_spear_button = Button.new()
    fish_spear_button.pressed.connect(func(): fish_spear_requested.emit())
    panel_content.add_child(fish_spear_button)

    eat_button = Button.new()
    eat_button.text = "MAKAN 1 BUAH (+30 LAPAR)"
    eat_button.pressed.connect(_on_eat_pressed)
    panel_content.add_child(eat_button)

    var close_button := Button.new()
    close_button.text = "TUTUP"
    close_button.pressed.connect(toggle_inventory)
    panel_content.add_child(close_button)

    var build_button := Button.new()
    build_button.text = "BANGUN"
    build_button.position = Vector2(-154, 66)
    build_button.size = Vector2(136, 42)
    build_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    build_button.pressed.connect(toggle_build_menu)
    root.add_child(build_button)

    build_panel = PanelContainer.new()
    build_panel.position = Vector2(-286, 118)
    build_panel.size = Vector2(268, 300)
    build_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    root.add_child(build_panel)
    var build_content := VBoxContainer.new()
    build_content.add_theme_constant_override("separation", 6)
    build_panel.add_child(build_content)
    var build_title := Label.new()
    build_title.text = "KONSTRUKSI MARKAS"
    build_content.add_child(build_title)
    _add_build_option(build_content, "Lantai", "4 kayu")
    _add_build_option(build_content, "Dinding", "3 kayu")
    _add_build_option(build_content, "Pintu", "4 kayu")
    _add_build_option(build_content, "Peti", "5 kayu + 2 batu")
    _add_build_option(build_content, "Api unggun", "3 kayu + 2 batu")
    var place_button := Button.new()
    place_button.text = "PASANG DI DEPAN (G)"
    place_button.pressed.connect(_on_place_build_pressed)
    build_content.add_child(place_button)
    var build_close := Button.new()
    build_close.text = "TUTUP"
    build_close.pressed.connect(toggle_build_menu)
    build_content.add_child(build_close)
    build_panel.visible = false

    dismantle_button = Button.new()
    dismantle_button.text = "MODE BONGKAR (X)"
    dismantle_button.position = Vector2(-190, 114)
    dismantle_button.size = Vector2(172, 42)
    dismantle_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    dismantle_button.pressed.connect(_on_dismantle_pressed)
    root.add_child(dismantle_button)

    chest_panel = PanelContainer.new()
    chest_panel.position = Vector2(0.5, 0.5)
    chest_panel.size = Vector2(300, 230)
    chest_panel.set_anchors_preset(Control.PRESET_CENTER)
    root.add_child(chest_panel)
    var chest_content := VBoxContainer.new()
    chest_panel.add_child(chest_content)
    var chest_title := Label.new()
    chest_title.text = "PETI PENYIMPANAN"
    chest_content.add_child(chest_title)
    chest_label = Label.new()
    chest_content.add_child(chest_label)
    var deposit_button := Button.new()
    deposit_button.text = "SIMPAN SEMUA INVENTARIS"
    deposit_button.pressed.connect(_on_chest_deposit)
    chest_content.add_child(deposit_button)
    var withdraw_button := Button.new()
    withdraw_button.text = "AMBIL SEMUA ISI PETI"
    withdraw_button.pressed.connect(_on_chest_withdraw)
    chest_content.add_child(withdraw_button)
    var chest_close := Button.new()
    chest_close.text = "TUTUP PETI"
    chest_close.pressed.connect(_on_chest_close)
    chest_content.add_child(chest_close)
    chest_panel.visible = false

    inventory_panel.visible = false
    set_inventory(0, 0, 0, false)
    set_survival(100.0, 100.0)
    set_message("Kumpulkan buah liar dan makan saat lapar.")

func _on_slot_selected(slot_number: int) -> void:
    selected_slot = slot_number
    slot_label.text = "SLOT AKTIF: %d" % selected_slot
    slot_selected.emit(selected_slot)

func set_dismantle_mode(active: bool) -> void:
    dismantle_button.text = "BONGKAR: AKTIF (X)" if active else "MODE BONGKAR (X)"

func set_chest_inventory(stored_wood: int, stored_stone: int, stored_food: int, carried_wood: int, carried_stone: int, carried_food: int) -> void:
    chest_label.text = "Isi peti\nKayu: %d | Batu: %d | Buah: %d\n\nInventaris kamu\nKayu: %d | Batu: %d | Buah: %d" % [stored_wood, stored_stone, stored_food, carried_wood, carried_stone, carried_food]

func open_chest() -> void:
    chest_panel.visible = true

func close_chest() -> void:
    chest_panel.visible = false

func _on_chest_deposit() -> void:
    chest_deposit_requested.emit()

func _on_chest_withdraw() -> void:
    chest_withdraw_requested.emit()

func _on_chest_close() -> void:
    chest_close_requested.emit()

func _on_dismantle_pressed() -> void:
    dismantle_toggle_requested.emit()

func _add_build_option(parent: VBoxContainer, piece_name: String, cost: String) -> void:
    var option := Button.new()
    option.text = "%s (%s)" % [piece_name, cost]
    option.pressed.connect(func(): build_selected.emit(piece_name))
    parent.add_child(option)

func toggle_build_menu() -> void:
    build_panel.visible = not build_panel.visible

func _on_place_build_pressed() -> void:
    place_build_requested.emit()

func set_inventory(wood: int, stone: int, food: int, has_hatchet: bool, has_fishing_rod: bool = false, has_fish_spear: bool = false) -> void:
    var tool_text := "Alat pengumpul: sudah dibuat" if has_hatchet else "Alat pengumpul: belum dibuat"
    var rod_text := "Joran: tersedia" if has_fishing_rod else "Joran: belum dibuat"
    var spear_text := "Tombak ikan: tersedia" if has_fish_spear else "Tombak ikan: belum dibuat"
    status_label.text = "KAYU: %d   BATU: %d   MAKANAN: %d" % [wood, stone, food]
    inventory_label.text = "Bahan tersimpan\nKayu: %d\nBatu: %d\nMakanan: %d\n%s\n%s\n%s" % [wood, stone, food, tool_text, rod_text, spear_text]
    craft_button.disabled = has_hatchet or wood < 3 or stone < 2
    craft_button.text = "SUDAH DIBUAT" if has_hatchet else "BUAT ALAT (3K + 2B)"
    fishing_rod_button.disabled = has_fishing_rod or wood < 4
    fishing_rod_button.text = "JORAN TERSEDIA" if has_fishing_rod else "BUAT JORAN (4 KAYU)"
    fish_spear_button.disabled = has_fish_spear or wood < 2 or stone < 3
    fish_spear_button.text = "TOMBAK TERSEDIA" if has_fish_spear else "BUAT TOMBAK (2K + 3B)"
    eat_button.disabled = food <= 0

func set_stamina(value: float, swimming: bool) -> void:
    stamina_bar.value = value
    stamina_value_label.text = "STAMINA: %d%%" % int(round(value))
    swim_status_label.text = "BERENANG | LOMPAT: NAIK | CTRL/SELAM: MENYELAM" if swimming else ""

func set_oxygen(value: float, submerged: bool, depth: float) -> void:
    oxygen_bar.value = value
    oxygen_value_label.text = "OKSIGEN: %d%%" % int(round(value))
    oxygen_value_label.visible = submerged or value < 100.0
    oxygen_bar.visible = oxygen_value_label.visible
    depth_value_label.visible = submerged
    depth_value_label.text = "KEDALAMAN: %.1f m / 12 m" % depth

func set_survival(health: float, hunger: float) -> void:
    health_bar.value = health
    hunger_bar.value = hunger
    health_value_label.text = "KESEHATAN: %d%%" % int(round(health))
    hunger_value_label.text = "LAPAR: %d%%" % int(round(hunger))

func set_message(message: String) -> void:
    hint_label.text = message

func toggle_inventory() -> void:
    inventory_open = not inventory_open
    inventory_panel.visible = inventory_open

func _on_craft_pressed() -> void:
    craft_requested.emit()

func _on_eat_pressed() -> void:
    eat_requested.emit()

func _on_world_name_submitted(value: String) -> void:
    world_name_changed.emit(value)

func _on_world_name_focus_exited() -> void:
    world_name_changed.emit(world_name_input.text)

func _on_new_world_pressed() -> void:
    if not new_world_confirm:
        new_world_confirm = true
        new_world_button.text = "KONFIRMASI DUNIA BARU?"
        set_message("Tekan sekali lagi untuk memulai dunia baru di slot aktif. Progres slot ini akan diganti saat kamu menyimpan.")
        return
    new_world_confirm = false
    new_world_button.text = "DUNIA BARU"
    world_name_changed.emit(world_name_input.text)
    new_world_requested.emit()

func _on_delete_world_pressed() -> void:
    if not delete_world_confirm:
        delete_world_confirm = true
        delete_world_button.text = "YAKIN HAPUS SLOT?"
        set_message("Tekan sekali lagi untuk menghapus permanen save pada slot aktif.")
        return
    delete_world_confirm = false
    delete_world_button.text = "HAPUS DUNIA"
    delete_world_requested.emit()

func get_world_name() -> String:
    return world_name_input.text

func set_world_name(value: String) -> void:
    world_name_input.text = value

func set_world_details(value: String, saved_at: String, playtime: float, slot_number: int) -> void:
    var total_seconds := maxi(0, int(playtime))
    var hours := total_seconds / 3600
    var minutes := (total_seconds % 3600) / 60
    world_info_label.text = "SLOT %d: %s\nSimpan: %s\nWaktu bermain: %02d:%02d" % [slot_number, value, saved_at, hours, minutes]
    if world_name_input != null:
        world_name_input.text = value

func set_slot_empty(slot_number: int) -> void:
    world_info_label.text = "SLOT %d: KOSONG\nBelum ada dunia tersimpan." % slot_number
    world_name_input.text = "Pulau Baru"
