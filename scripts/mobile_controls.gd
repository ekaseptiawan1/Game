extends Control

signal movement_changed(value: Vector2)
signal look_changed(delta: Vector2)
signal jump_requested
signal dive_changed(active: bool)
signal sprint_changed(active: bool)
signal camera_toggle_requested
signal interact_requested
signal craft_requested
signal inventory_requested
signal attack_requested
signal dodge_requested

const JOYSTICK_RADIUS := 62.0
const BUTTON_RADIUS := 34.0

var move_touch_id := -1
var look_touch_id := -1
var dive_touch_id := -1
var mouse_dive_active := false
var joystick_origin := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var sprint_active := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    var screen_size := get_viewport_rect().size
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < screen_size.x * 0.48 and move_touch_id == -1:
                move_touch_id = event.index
                joystick_origin = Vector2(110.0, screen_size.y - 132.0)
                _update_joystick(event.position)
            elif event.position.x >= screen_size.x * 0.48:
                if _is_dive_button(event.position, screen_size):
                    dive_touch_id = event.index
                    dive_changed.emit(true)
                elif _is_jump_button(event.position, screen_size):
                    jump_requested.emit()
                elif _is_interact_button(event.position, screen_size):
                    interact_requested.emit()
                elif _is_craft_button(event.position, screen_size):
                    craft_requested.emit()
                elif _is_camera_button(event.position, screen_size):
                    camera_toggle_requested.emit()
                elif _is_inventory_button(event.position, screen_size):
                    inventory_requested.emit()
                elif _is_attack_button(event.position, screen_size):
                    attack_requested.emit()
                elif _is_dodge_button(event.position, screen_size):
                    dodge_requested.emit()
                elif _is_sprint_button(event.position, screen_size):
                    sprint_active = true
                    sprint_changed.emit(true)
                elif look_touch_id == -1:
                    look_touch_id = event.index
        else:
            if event.index == dive_touch_id:
                dive_touch_id = -1
                dive_changed.emit(false)
            if event.index == move_touch_id:
                move_touch_id = -1
                joystick_vector = Vector2.ZERO
                movement_changed.emit(Vector2.ZERO)
                queue_redraw()
            if event.index == look_touch_id:
                look_touch_id = -1
            if sprint_active and event.position.x >= screen_size.x * 0.48:
                sprint_active = false
                sprint_changed.emit(false)
                queue_redraw()
    elif event is InputEventScreenDrag:
        if event.index == move_touch_id:
            _update_joystick(event.position)
        elif event.index == look_touch_id:
            look_changed.emit(event.relative)
    elif event is InputEventMouseButton and event.pressed:
        if _is_dive_button(event.position, screen_size):
            mouse_dive_active = not mouse_dive_active
            dive_changed.emit(mouse_dive_active)
        elif _is_jump_button(event.position, screen_size):
            jump_requested.emit()
        elif _is_interact_button(event.position, screen_size):
            interact_requested.emit()
        elif _is_craft_button(event.position, screen_size):
            craft_requested.emit()
        elif _is_camera_button(event.position, screen_size):
            camera_toggle_requested.emit()
        elif _is_inventory_button(event.position, screen_size):
            inventory_requested.emit()
        elif _is_attack_button(event.position, screen_size):
            attack_requested.emit()
        elif _is_dodge_button(event.position, screen_size):
            dodge_requested.emit()
        elif _is_sprint_button(event.position, screen_size):
            sprint_active = not sprint_active
            sprint_changed.emit(sprint_active)
            queue_redraw()

func _update_joystick(position: Vector2) -> void:
    var offset := position - joystick_origin
    joystick_vector = offset.limit_length(JOYSTICK_RADIUS) / JOYSTICK_RADIUS
    movement_changed.emit(Vector2(joystick_vector.x, -joystick_vector.y))
    queue_redraw()

func _is_dive_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 158.0, s.y - 280.0)) <= BUTTON_RADIUS + 12.0

func _is_jump_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 76.0, s.y - 190.0)) <= BUTTON_RADIUS + 10.0

func _is_sprint_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 158.0, s.y - 104.0)) <= BUTTON_RADIUS + 10.0

func _is_camera_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 76.0, s.y - 104.0)) <= BUTTON_RADIUS + 10.0

func _is_interact_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 240.0, s.y - 190.0)) <= BUTTON_RADIUS + 12.0

func _is_craft_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 240.0, s.y - 104.0)) <= BUTTON_RADIUS + 12.0

func _is_inventory_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 76.0, s.y - 280.0)) <= BUTTON_RADIUS + 12.0

func _is_attack_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 240.0, s.y - 280.0)) <= BUTTON_RADIUS + 10.0

func _is_dodge_button(p: Vector2, s: Vector2) -> bool:
    return p.distance_to(Vector2(s.x - 158.0, s.y - 190.0)) <= BUTTON_RADIUS + 10.0

func _draw() -> void:
    var s := get_viewport_rect().size
    var base := joystick_origin if move_touch_id != -1 else Vector2(110.0, s.y - 132.0)
    draw_circle(base, JOYSTICK_RADIUS, Color(0.08, 0.10, 0.12, 0.32))
    draw_arc(base, JOYSTICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.55), 2.0)
    draw_circle(base + Vector2(joystick_vector.x, -joystick_vector.y) * JOYSTICK_RADIUS, 25.0, Color(0.85, 0.9, 0.95, 0.55))
    _draw_button(Vector2(s.x - 76.0, s.y - 190.0), "LOMPAT", Color(0.15, 0.55, 0.25, 0.55))
    _draw_button(Vector2(s.x - 158.0, s.y - 104.0), "LARI", Color(0.2, 0.4, 0.75, 0.55) if sprint_active else Color(0.08, 0.1, 0.12, 0.48))
    _draw_button(Vector2(s.x - 76.0, s.y - 104.0), "FPS", Color(0.55, 0.4, 0.12, 0.55))
    _draw_button(Vector2(s.x - 240.0, s.y - 190.0), "AMBIL", Color(0.12, 0.48, 0.32, 0.58))
    _draw_button(Vector2(s.x - 240.0, s.y - 104.0), "BUAT", Color(0.48, 0.34, 0.12, 0.58))
    _draw_button(Vector2(s.x - 76.0, s.y - 280.0), "TAS", Color(0.35, 0.3, 0.55, 0.58))
    _draw_button(Vector2(s.x - 158.0, s.y - 280.0), "SELAM", Color(0.08, 0.35, 0.58, 0.62))
    _draw_button(Vector2(s.x - 240.0, s.y - 280.0), "SERANG", Color(0.65, 0.18, 0.12, 0.68))
    _draw_button(Vector2(s.x - 158.0, s.y - 190.0), "HINDAR", Color(0.18, 0.42, 0.68, 0.68))

func _draw_button(center: Vector2, caption: String, color: Color) -> void:
    draw_circle(center, BUTTON_RADIUS, color)
    draw_arc(center, BUTTON_RADIUS, 0.0, TAU, 36, Color(1, 1, 1, 0.7), 2.0)
    draw_string(ThemeDB.fallback_font, center + Vector2(-22.0, 5.0), caption, HORIZONTAL_ALIGNMENT_CENTER, 44.0, 10, Color.WHITE)
