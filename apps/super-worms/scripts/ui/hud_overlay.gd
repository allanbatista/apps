class_name HudOverlay
extends CanvasLayer

## HUD em estilo vidro escuro azul-petroleo com controles twin-stick mobile,
## minimapa quadrado, painel de objetivo e loja/evolucao rapida.

signal menu_requested
signal rematch_requested
signal weapon_cycle_requested
signal shop_toggled(is_open: bool)
signal shop_buy_item(item_id: String)
signal shop_buy_ammo
signal shop_buy_medkit
signal shop_buy_evolution

var left_stick: TouchStick
var right_stick: TouchStick
var minimap: MinimapView

var dig_held: bool = false
var hook_held: bool = false
var jump_held: bool = false

var _hp_bar: ProgressBar
var _shield_bar: ProgressBar
var _item_label: Label
var _stage_label: Label
var _coins_label: Label
var _timer_label: Label
var _score_label: Label
var _objective_label: Label
var _notice_label: Label
var _notice_timer: float = 0.0
var _btn_dig: Button
var _btn_hook: Button
var _btn_weapon: Button
var _btn_jump: Button
var _btn_shop: Button
var _shop_panel: PanelContainer
var _shop_items_box: VBoxContainer
var _shop_title: Label
var _shop_btn_close: Button
var _end_panel: PanelContainer
var _end_title: Label
var _end_score: Label
var _end_btn_rematch: Button
var _end_btn_menu: Button
var _last_actor: WormActor


func _ready() -> void:
	layer = 10
	_build_ui()
	I18n.locale_changed.connect(_on_locale_changed)
	_apply_texts()


func _make_glass_style(bg: Color = Color(0.05, 0.11, 0.15, 0.80), border: Color = Color(0.42, 0.70, 0.84, 0.52), radius: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _make_action_button(label_text: String, accent: Color, btn_size: Vector2 = Vector2(78, 78)) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = btn_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.12, 0.17, 0.58)
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(int(btn_size.x * 0.5))
	b.add_theme_stylebox_override("normal", normal)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent.r, accent.g, accent.b, 0.45)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover", normal)
	return b


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOPO ESQUERDO: Vida, Escudo, Arma/Municao, Estagio e Moedas ---
	var top_left := PanelContainer.new()
	top_left.position = Vector2(18, 16)
	top_left.custom_minimum_size = Vector2(280, 0)
	top_left.add_theme_stylebox_override("panel", _make_glass_style())
	root.add_child(top_left)

	var tl_vbox := VBoxContainer.new()
	tl_vbox.add_theme_constant_override("separation", 5)
	top_left.add_child(tl_vbox)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(246, 18)
	_hp_bar.show_percentage = false
	_hp_bar.max_value = 100.0
	_hp_bar.value = 100.0
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.32, 0.84, 0.44)
	hp_fill.set_corner_radius_all(4)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.08, 0.14, 0.18, 0.9)
	hp_bg.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	tl_vbox.add_child(_hp_bar)

	_shield_bar = ProgressBar.new()
	_shield_bar.custom_minimum_size = Vector2(246, 8)
	_shield_bar.show_percentage = false
	_shield_bar.max_value = 60.0
	_shield_bar.value = 0.0
	_shield_bar.visible = false
	var sh_fill := StyleBoxFlat.new()
	sh_fill.bg_color = Color(0.24, 0.86, 1.0)
	sh_fill.set_corner_radius_all(3)
	_shield_bar.add_theme_stylebox_override("fill", sh_fill)
	_shield_bar.add_theme_stylebox_override("background", hp_bg)
	tl_vbox.add_child(_shield_bar)

	_item_label = Label.new()
	_item_label.text = "PA - 100%"
	_item_label.add_theme_font_size_override("font_size", 14)
	_item_label.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	tl_vbox.add_child(_item_label)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 12)
	tl_vbox.add_child(meta_row)

	_stage_label = Label.new()
	_stage_label.text = "RECRUTA"
	_stage_label.add_theme_font_size_override("font_size", 12)
	_stage_label.add_theme_color_override("font_color", Color(0.62, 0.86, 0.96))
	meta_row.add_child(_stage_label)

	_coins_label = Label.new()
	_coins_label.text = "0"
	_coins_label.add_theme_font_size_override("font_size", 13)
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30))
	meta_row.add_child(_coins_label)

	_btn_shop = Button.new()
	_btn_shop.text = I18n.t("btn_shop")
	_btn_shop.focus_mode = Control.FOCUS_NONE
	_btn_shop.add_theme_font_size_override("font_size", 12)
	_btn_shop.add_theme_stylebox_override("normal", _make_glass_style(Color(0.14, 0.24, 0.12, 0.88), Color(0.96, 0.78, 0.28, 0.82), 6))
	_btn_shop.pressed.connect(func(): toggle_shop(not _shop_panel.visible))
	meta_row.add_child(_btn_shop)

	# --- TOPO DIREITO: Cronometro, Kills/Times, Minimapa e Objetivo ---
	var top_right := HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_right = -18
	top_right.offset_top = 16
	top_right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_right.add_theme_constant_override("separation", 10)
	root.add_child(top_right)

	var stats_col := VBoxContainer.new()
	stats_col.add_theme_constant_override("separation", 6)
	top_right.add_child(stats_col)

	var timer_panel := PanelContainer.new()
	timer_panel.add_theme_stylebox_override("panel", _make_glass_style())
	stats_col.add_child(timer_panel)
	_timer_label = Label.new()
	_timer_label.text = "05:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 15)
	_timer_label.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	timer_panel.add_child(_timer_label)

	var score_panel := PanelContainer.new()
	score_panel.add_theme_stylebox_override("panel", _make_glass_style())
	stats_col.add_child(score_panel)
	_score_label = Label.new()
	_score_label.text = "ABATES: 0"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.add_theme_font_size_override("font_size", 13)
	_score_label.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	score_panel.add_child(_score_label)

	var radar_col := VBoxContainer.new()
	radar_col.add_theme_constant_override("separation", 6)
	top_right.add_child(radar_col)

	minimap = MinimapView.new()
	minimap.custom_minimum_size = Vector2(142, 142)
	radar_col.add_child(minimap)

	var obj_panel := PanelContainer.new()
	obj_panel.add_theme_stylebox_override("panel", _make_glass_style(Color(0.05, 0.11, 0.15, 0.85), Color(0.42, 0.70, 0.84, 0.45), 6))
	radar_col.add_child(obj_panel)
	_objective_label = Label.new()
	_objective_label.text = I18n.t("obj_excavate")
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.add_theme_font_size_override("font_size", 10)
	_objective_label.add_theme_color_override("font_color", Color(0.84, 0.93, 0.98))
	obj_panel.add_child(_objective_label)

	# --- NOTIFICACAO CENTRAL SUPERIOR ---
	_notice_label = Label.new()
	_notice_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_notice_label.offset_top = 24
	_notice_label.offset_left = 320
	_notice_label.offset_right = -320
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.add_theme_font_size_override("font_size", 18)
	_notice_label.add_theme_color_override("font_color", Color(0.28, 0.95, 1.0))
	_notice_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.08))
	_notice_label.add_theme_constant_override("outline_size", 5)
	_notice_label.visible = false
	root.add_child(_notice_label)

	# --- CONTROLES MOBILE: STICK ESQUERDO ---
	left_stick = TouchStick.new()
	left_stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	left_stick.offset_left = 26
	left_stick.offset_bottom = -22
	left_stick.offset_top = -190
	left_stick.offset_right = 194
	root.add_child(left_stick)

	# --- CONTROLES MOBILE: STICK DIREITO + BOTOES DEDICADOS ---
	right_stick = TouchStick.new()
	right_stick.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_stick.offset_right = -26
	right_stick.offset_bottom = -22
	right_stick.offset_left = -194
	right_stick.offset_top = -190
	root.add_child(right_stick)

	_btn_dig = _make_action_button(I18n.t("btn_dig"), Color(0.95, 0.72, 0.30, 0.72), Vector2(74, 74))
	_btn_dig.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_dig.offset_left = -220
	_btn_dig.offset_right = -146
	_btn_dig.offset_top = -256
	_btn_dig.offset_bottom = -182
	_btn_dig.button_down.connect(func(): dig_held = true)
	_btn_dig.button_up.connect(func(): dig_held = false)
	root.add_child(_btn_dig)

	_btn_hook = _make_action_button(I18n.t("btn_hook"), Color(0.32, 0.88, 1.0, 0.72), Vector2(74, 74))
	_btn_hook.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_hook.offset_left = -282
	_btn_hook.offset_right = -208
	_btn_hook.offset_top = -172
	_btn_hook.offset_bottom = -98
	_btn_hook.button_down.connect(func(): hook_held = true)
	_btn_hook.button_up.connect(func(): hook_held = false)
	root.add_child(_btn_hook)

	_btn_weapon = _make_action_button(I18n.t("btn_weapon"), Color(0.56, 0.92, 0.56, 0.72), Vector2(74, 74))
	_btn_weapon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_weapon.offset_left = -268
	_btn_weapon.offset_right = -194
	_btn_weapon.offset_top = -86
	_btn_weapon.offset_bottom = -12
	_btn_weapon.pressed.connect(func(): weapon_cycle_requested.emit())
	root.add_child(_btn_weapon)

	_btn_jump = _make_action_button(I18n.t("btn_jump"), Color(0.86, 0.90, 0.96, 0.58), Vector2(64, 64))
	_btn_jump.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_btn_jump.offset_left = -114
	_btn_jump.offset_right = -50
	_btn_jump.offset_top = -256
	_btn_jump.offset_bottom = -192
	_btn_jump.button_down.connect(func(): jump_held = true)
	_btn_jump.button_up.connect(func(): jump_held = false)
	root.add_child(_btn_jump)

	# --- PAINEL DE LOJA / EVOLUCAO ---
	_shop_panel = PanelContainer.new()
	_shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	_shop_panel.offset_left = -250
	_shop_panel.offset_right = 250
	_shop_panel.offset_top = -210
	_shop_panel.offset_bottom = 210
	_shop_panel.visible = false
	_shop_panel.add_theme_stylebox_override("panel", _make_glass_style(Color(0.04, 0.09, 0.13, 0.94), Color(0.32, 0.84, 1.0, 0.72), 12))
	root.add_child(_shop_panel)

	var sh_vbox := VBoxContainer.new()
	sh_vbox.add_theme_constant_override("separation", 8)
	_shop_panel.add_child(sh_vbox)

	var sh_header := HBoxContainer.new()
	sh_vbox.add_child(sh_header)
	_shop_title = Label.new()
	_shop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_title.add_theme_font_size_override("font_size", 18)
	_shop_title.add_theme_color_override("font_color", Color(0.95, 0.86, 0.42))
	sh_header.add_child(_shop_title)

	_shop_btn_close = Button.new()
	_shop_btn_close.focus_mode = Control.FOCUS_NONE
	_shop_btn_close.pressed.connect(func(): toggle_shop(false))
	sh_header.add_child(_shop_btn_close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sh_vbox.add_child(scroll)

	_shop_items_box = VBoxContainer.new()
	_shop_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_items_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_shop_items_box)

	# --- PAINEL DE FIM DE PARTIDA ---
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -210
	_end_panel.offset_right = 210
	_end_panel.offset_top = -120
	_end_panel.offset_bottom = 120
	_end_panel.visible = false
	_end_panel.add_theme_stylebox_override("panel", _make_glass_style(Color(0.04, 0.09, 0.13, 0.94), Color(0.95, 0.78, 0.30, 0.75), 12))
	root.add_child(_end_panel)

	var end_vbox := VBoxContainer.new()
	end_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	end_vbox.add_theme_constant_override("separation", 14)
	_end_panel.add_child(end_vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 28)
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	end_vbox.add_child(_end_title)

	_end_score = Label.new()
	_end_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_score.add_theme_font_size_override("font_size", 16)
	end_vbox.add_child(_end_score)

	var end_btns := HBoxContainer.new()
	end_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	end_btns.add_theme_constant_override("separation", 12)
	end_vbox.add_child(end_btns)

	_end_btn_rematch = Button.new()
	_end_btn_rematch.custom_minimum_size = Vector2(130, 42)
	_end_btn_rematch.pressed.connect(func(): rematch_requested.emit())
	end_btns.add_child(_end_btn_rematch)

	_end_btn_menu = Button.new()
	_end_btn_menu.custom_minimum_size = Vector2(130, 42)
	_end_btn_menu.pressed.connect(func(): menu_requested.emit())
	end_btns.add_child(_end_btn_menu)


func _on_locale_changed(_loc: String) -> void:
	_apply_texts()
	if _last_actor != null:
		update_player_hud(_last_actor, 0.0, 0, 0)
		if _shop_panel.visible:
			_rebuild_shop(_last_actor)


func _apply_texts() -> void:
	_btn_dig.text = I18n.t("btn_dig")
	_btn_hook.text = I18n.t("btn_hook")
	_btn_weapon.text = I18n.t("btn_weapon")
	_btn_jump.text = I18n.t("btn_jump")
	_btn_shop.text = I18n.t("btn_shop")
	_shop_title.text = I18n.t("hud_shop_title")
	_shop_btn_close.text = I18n.t("btn_close")
	_end_btn_rematch.text = I18n.t("btn_rematch")
	_end_btn_menu.text = I18n.t("btn_menu")


func _process(delta: float) -> void:
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0:
			_notice_label.visible = false


func show_notice(text: String, duration: float = 2.0, color: Color = Color(0.28, 0.95, 1.0)) -> void:
	_notice_label.text = text
	_notice_label.add_theme_color_override("font_color", color)
	_notice_label.visible = true
	_notice_timer = duration


func update_player_hud(actor: WormActor, time_left: float, green_kills: int, coral_kills: int) -> void:
	_last_actor = actor
	_hp_bar.max_value = actor.max_hp
	_hp_bar.value = actor.hp
	if actor.max_shield > 0.0:
		_shield_bar.visible = true
		_shield_bar.max_value = actor.max_shield
		_shield_bar.value = actor.shield
	else:
		_shield_bar.visible = false

	var item := WeaponCatalog.get_item(actor.equipped_item)
	var item_name := I18n.t(str(item["name_key"]))
	if WeaponCatalog.is_weapon(actor.equipped_item):
		var mag := int(actor.ammo_mag.get(actor.equipped_item, 0))
		var res := int(actor.ammo_reserve.get(actor.equipped_item, 0))
		_item_label.text = "%s  |  %s %d/%d" % [item_name, I18n.t("hud_ammo"), mag, res]
	else:
		_item_label.text = "%s  |  100%%" % item_name

	var stage_key := str(WeaponCatalog.get_stage_data(actor.stage)["name_key"])
	_stage_label.text = I18n.t(stage_key)
	_coins_label.text = "%s: %d" % [I18n.t("hud_coins"), actor.coins]

	var mins := int(maxf(time_left, 0.0)) / 60
	var secs := int(maxf(time_left, 0.0)) % 60
	_timer_label.text = "%02d:%02d" % [mins, secs]

	if MatchState.mode == MatchState.GameMode.TEAMS:
		_score_label.text = "%s %d : %d %s" % [I18n.t("hud_team_green"), green_kills, coral_kills, I18n.t("hud_team_coral")]
	else:
		_score_label.text = "%s: %d" % [I18n.t("hud_kills"), actor.kills]

	if actor.owned_items.size() <= 1:
		_objective_label.text = I18n.t("obj_excavate")
	elif actor.kills == 0:
		_objective_label.text = I18n.t("obj_find_weapons")
	else:
		_objective_label.text = I18n.t("obj_combat")

	if _shop_panel.visible:
		_rebuild_shop(actor)


func toggle_shop(open: bool) -> void:
	_shop_panel.visible = open
	if open and _last_actor != null:
		_rebuild_shop(_last_actor)
	shop_toggled.emit(open)


func is_shop_open() -> bool:
	return _shop_panel.visible


func _rebuild_shop(actor: WormActor) -> void:
	for c in _shop_items_box.get_children():
		c.queue_free()

	# Evolucao de estagio
	var evo_row := _make_shop_row(
		I18n.t("btn_evolve"),
		I18n.t(str(WeaponCatalog.get_stage_data(mini(actor.stage + 1, 3))["name_key"])),
		I18n.t("btn_max") if actor.stage >= 3 else str(int(WeaponCatalog.get_stage_data(actor.stage + 1)["coin_cost"])),
		actor.stage >= 3 or not Economy.can_buy_evolution(actor.coins, actor.stage),
		func(): shop_buy_evolution.emit()
	)
	_shop_items_box.add_child(evo_row)

	# Ferramentas e armas
	for item_id in WeaponCatalog.ORDERED_SHOP_ITEMS:
		var item := WeaponCatalog.get_item(item_id)
		var owned := actor.owned_items.has(item_id)
		var cost := int(item["cost"])
		var btn_label := I18n.t("btn_owned") if owned else "%s (%d)" % [I18n.t("btn_buy"), cost]
		var row := _make_shop_row(
			I18n.t(str(item["name_key"])),
			I18n.t(str(item["desc_key"])),
			btn_label,
			owned or actor.coins < cost,
			func(): shop_buy_item.emit(item_id)
		)
		_shop_items_box.add_child(row)

	# Utilitarios
	var can_ammo := WeaponCatalog.is_weapon(actor.equipped_item) and actor.coins >= GameConfig.SHOP_COST_AMMO
	_shop_items_box.add_child(_make_shop_row(
		I18n.t("item_ammo"),
		I18n.t("item_desc_ammo"),
		"%s (%d)" % [I18n.t("btn_buy"), GameConfig.SHOP_COST_AMMO],
		not can_ammo,
		func(): shop_buy_ammo.emit()
	))

	var can_med := actor.coins >= GameConfig.SHOP_COST_MEDKIT and actor.hp < actor.max_hp
	_shop_items_box.add_child(_make_shop_row(
		I18n.t("item_medkit"),
		I18n.t("item_desc_medkit"),
		"%s (%d)" % [I18n.t("btn_buy"), GameConfig.SHOP_COST_MEDKIT],
		not can_med,
		func(): shop_buy_medkit.emit()
	))


func _make_shop_row(title: String, desc: String, btn_text: String, disabled: bool, on_press: Callable) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_glass_style(Color(0.08, 0.14, 0.19, 0.85), Color(0.32, 0.56, 0.70, 0.42), 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_col)

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 14)
	t_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	text_col.add_child(t_lbl)

	var d_lbl := Label.new()
	d_lbl.text = desc
	d_lbl.add_theme_font_size_override("font_size", 11)
	d_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.88))
	text_col.add_child(d_lbl)

	var btn := Button.new()
	btn.text = btn_text
	btn.disabled = disabled
	btn.custom_minimum_size = Vector2(126, 36)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(on_press)
	row.add_child(btn)
	return panel


func show_match_end(title_text: String, score_text: String) -> void:
	_shop_panel.visible = false
	_end_title.text = title_text
	_end_score.text = score_text
	_end_panel.visible = true
