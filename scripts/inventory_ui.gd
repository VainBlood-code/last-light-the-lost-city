extends CanvasLayer

@onready var prompt_label: Label = $PromptLabel
@onready var panel: PanelContainer = $InventoryPanel
@onready var list_box: VBoxContainer = $InventoryPanel/Margin/VBox/ItemList
@onready var weapon_box: VBoxContainer = $InventoryPanel/Margin/VBox/WeaponList
@onready var close_button: Button = $InventoryPanel/Margin/VBox/Header/CloseButton

var inventory: GameInventory
var player: Node


func _ready() -> void:
	if prompt_label:
		prompt_label.visible = false
	if panel:
		panel.visible = true
		refresh()
	if close_button:
		close_button.pressed.connect(toggle_panel)


func bind_inventory(inv: GameInventory) -> void:
	inventory = inv
	if inventory and not inventory.changed.is_connected(refresh):
		inventory.changed.connect(refresh)
		refresh()


func bind_player(bound_player: Node) -> void:
	player = bound_player
	var weapon_callback := Callable(self, "_on_weapon_changed")
	if player and player.has_signal("weapon_changed") and not player.is_connected("weapon_changed", weapon_callback):
		player.connect("weapon_changed", weapon_callback)
	var ammo_callback := Callable(self, "_on_weapon_ammo_changed")
	if player and player.has_signal("weapon_ammo_changed") and not player.is_connected("weapon_ammo_changed", ammo_callback):
		player.connect("weapon_ammo_changed", ammo_callback)
	refresh()


func set_prompt(text: String, show_it: bool) -> void:
	if prompt_label:
		prompt_label.text = text.to_upper()
		prompt_label.visible = show_it


func toggle_panel() -> void:
	if panel:
		panel.visible = not panel.visible
		if panel.visible:
			refresh()


func refresh() -> void:
	if not list_box or not inventory:
		return
	for child in list_box.get_children():
		child.queue_free()

	for item_id in GameInventory.ITEM_DEFS.keys():
		var definition: Dictionary = GameInventory.ITEM_DEFS[item_id]
		var count := inventory.get_count(item_id)
		var row_panel := PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0, 58)
		row_panel.add_theme_stylebox_override("panel", _make_row_style())
		list_box.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = load(str(definition.get("icon", ""))) as Texture2D
		row.add_child(icon)

		var item_name := Label.new()
		item_name.text = str(definition["name"])
		item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_name.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		item_name.add_theme_font_size_override("font_size", 16)
		row.add_child(item_name)

		var count_label := Label.new()
		count_label.text = "%d / %d" % [count, int(definition["max_stack"])]
		count_label.custom_minimum_size = Vector2(68, 0)
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92))
		count_label.add_theme_font_size_override("font_size", 15)
		row.add_child(count_label)

		var can_use: bool = item_id in ["food", "water"] and count > 0 and player != null
		var use_button := _make_use_button(can_use)
		use_button.pressed.connect(_use_item.bind(str(item_id)))
		row.add_child(use_button)
	_refresh_weapons()


func _refresh_weapons() -> void:
	if weapon_box == null:
		return
	for child in weapon_box.get_children():
		child.queue_free()
	if player == null or not player.has_method("get_weapon_options"):
		return
	var equipped_id := str(player.get("equipped_weapon_id"))
	for weapon in player.get_weapon_options():
		var weapon_id := str(weapon.get("id", ""))
		var row_panel := PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0, 50)
		row_panel.add_theme_stylebox_override("panel", _make_row_style())
		weapon_box.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)

		var name_label := Label.new()
		name_label.text = str(weapon.get("name", "Weapon"))
		name_label.custom_minimum_size = Vector2(138, 0)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		name_label.add_theme_font_size_override("font_size", 15)
		row.add_child(name_label)

		var stats_label := Label.new()
		if weapon.has("ammo_capacity"):
			stats_label.text = "%d DMG | %d/%d" % [int(weapon.get("damage", 0.0)), int(weapon.get("ammo", 0)), int(weapon.get("ammo_capacity", 0))]
		else:
			stats_label.text = "%d DMG / %.1fm" % [int(weapon.get("damage", 0.0)), float(weapon.get("range", 0.0))]
		stats_label.custom_minimum_size = Vector2(112, 0)
		stats_label.add_theme_color_override("font_color", Color(0.72, 0.81, 0.92))
		stats_label.add_theme_font_size_override("font_size", 13)
		row.add_child(stats_label)

		var is_equipped := weapon_id == equipped_id
		var ammo_capacity := int(weapon.get("ammo_capacity", 0))
		var ammo := int(weapon.get("ammo", ammo_capacity))
		var reloading := bool(weapon.get("reloading", false))
		var can_reload := is_equipped and ammo_capacity > 0 and ammo < ammo_capacity and not reloading
		var action_button := _make_use_button(not is_equipped or can_reload)
		action_button.text = "Reload" if can_reload else ("Equipped" if is_equipped else "Equip")
		action_button.custom_minimum_size = Vector2(78, 38)
		action_button.disabled = is_equipped and not can_reload
		if can_reload:
			action_button.pressed.connect(_reload_weapon)
		elif not is_equipped:
			action_button.pressed.connect(_equip_weapon.bind(weapon_id))
		row.add_child(action_button)


func _make_use_button(can_use: bool) -> Button:
	var button := Button.new()
	button.text = "Use"
	button.custom_minimum_size = Vector2(88, 42)
	button.disabled = not can_use
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	button.add_theme_color_override("font_disabled_color", Color(0.43, 0.49, 0.58))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.28, 0.16, 0.035, 0.98) if can_use else Color(0.13, 0.17, 0.22, 0.96)
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(1.0, 0.62, 0.12, 1) if can_use else Color(0.25, 0.31, 0.39, 1)
	normal.corner_radius_top_left = 12
	normal.corner_radius_top_right = 12
	normal.corner_radius_bottom_right = 12
	normal.corner_radius_bottom_left = 12
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("disabled", normal)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.43, 0.25, 0.055, 1)
	hover.border_color = Color(1.0, 0.75, 0.27, 1)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	return button


func _make_row_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.06, 0.095, 0.92)
	style.border_width_bottom = 1
	style.border_color = Color(0.15, 0.23, 0.33, 0.96)
	style.corner_radius_top_left = 7
	style.corner_radius_top_right = 7
	style.corner_radius_bottom_right = 7
	style.corner_radius_bottom_left = 7
	return style


func _use_item(item_id: String) -> void:
	if item_id in ["food", "water"] and player and player.has_method("use_item"):
		player.use_item(item_id)


func _equip_weapon(weapon_id: String) -> void:
	if player and player.has_method("equip_weapon"):
		player.equip_weapon(weapon_id)
		refresh()


func _on_weapon_changed(_weapon_id: String) -> void:
	if panel and panel.visible:
		refresh()


func _on_weapon_ammo_changed(_weapon_id: String) -> void:
	if panel and panel.visible:
		refresh()


func _reload_weapon() -> void:
	if player and player.has_method("try_reload_weapon"):
		player.try_reload_weapon()
