extends Control

## Tela inicial landscape de Super Worms com selecao de modo,
## bots, idioma (pt-BR / en-US / es) e multiplayer LAN (Host/Join).

var _title_lbl: Label
var _subtitle_lbl: Label
var _mode_lbl: Label
var _mode_select: OptionButton
var _bots_lbl: Label
var _bots_spin: SpinBox
var _lang_lbl: Label
var _lang_select: OptionButton
var _ip_lbl: Label
var _ip_edit: LineEdit
var _net_status: Label
var _map_info: Label
var _btn_host: Button
var _btn_join: Button
var _btn_play: Button


func _ready() -> void:
	_build_ui()
	I18n.locale_changed.connect(func(_l): _apply_texts())
	NetworkManager.status_changed.connect(_on_net_status)
	_apply_texts()


func _make_card_style(border_col: Color = Color(0.32, 0.78, 0.96, 0.56)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.09, 0.13, 0.90)
	s.border_color = border_col
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	return s


func _build_ui() -> void:
	# Fundo subterraneo escuro estilizado (terra escura em corte limpo, sem cavernas)
	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.075, 0.052)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Estratos horizontais sutis no fundo
	for i in range(6):
		var band := ColorRect.new()
		band.color = Color(0.16, 0.10, 0.068, 0.55) if i % 2 == 0 else Color(0.08, 0.055, 0.038, 0.65)
		band.set_anchors_preset(Control.PRESET_TOP_WIDE)
		band.offset_top = i * 125
		band.offset_bottom = i * 125 + 68
		add_child(band)

	# Halo sutil central
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -330
	card.offset_right = 330
	card.offset_top = -235
	card.offset_bottom = 235
	card.add_theme_stylebox_override("panel", _make_card_style())
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	vbox.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 18)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.32, 0.90, 1.0))
	vbox.add_child(_subtitle_lbl)

	_map_info = Label.new()
	_map_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_info.add_theme_font_size_override("font_size", 13)
	_map_info.add_theme_color_override("font_color", Color(0.72, 0.82, 0.90))
	vbox.add_child(_map_info)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	_mode_lbl = Label.new()
	grid.add_child(_mode_lbl)
	_mode_select = OptionButton.new()
	_mode_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_mode_select)

	_bots_lbl = Label.new()
	grid.add_child(_bots_lbl)
	_bots_spin = SpinBox.new()
	_bots_spin.min_value = 1
	_bots_spin.max_value = 5
	_bots_spin.value = 3
	grid.add_child(_bots_spin)

	_lang_lbl = Label.new()
	grid.add_child(_lang_lbl)
	_lang_select = OptionButton.new()
	_lang_select.add_item("Português (BR)", 0)
	_lang_select.add_item("English (US)", 1)
	_lang_select.add_item("Español", 2)
	_lang_select.select(I18n.SUPPORTED_LOCALES.find(I18n.current_locale))
	_lang_select.item_selected.connect(func(idx: int):
		I18n.set_locale(I18n.SUPPORTED_LOCALES[idx])
	)
	grid.add_child(_lang_select)

	_ip_lbl = Label.new()
	grid.add_child(_ip_lbl)
	var net_row := HBoxContainer.new()
	net_row.add_theme_constant_override("separation", 8)
	grid.add_child(net_row)

	_ip_edit = LineEdit.new()
	_ip_edit.text = "127.0.0.1"
	_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	net_row.add_child(_ip_edit)

	_btn_host = Button.new()
	_btn_host.pressed.connect(func(): NetworkManager.host_game())
	net_row.add_child(_btn_host)

	_btn_join = Button.new()
	_btn_join.pressed.connect(func(): NetworkManager.join_game(_ip_edit.text))
	net_row.add_child(_btn_join)

	_net_status = Label.new()
	_net_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_status.add_theme_font_size_override("font_size", 12)
	_net_status.add_theme_color_override("font_color", Color(0.62, 0.84, 0.96))
	_net_status.text = I18n.t("hud_net_idle")
	vbox.add_child(_net_status)

	_btn_play = Button.new()
	_btn_play.custom_minimum_size = Vector2(220, 56)
	_btn_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn_play.add_theme_font_size_override("font_size", 22)
	var play_style := StyleBoxFlat.new()
	play_style.bg_color = Color(0.20, 0.68, 0.34)
	play_style.border_color = Color(0.54, 0.96, 0.62)
	play_style.set_border_width_all(2)
	play_style.set_corner_radius_all(10)
	_btn_play.add_theme_stylebox_override("normal", play_style)
	_btn_play.pressed.connect(_on_play_pressed)
	vbox.add_child(_btn_play)


func _apply_texts() -> void:
	_title_lbl.text = I18n.t("game_title")
	_subtitle_lbl.text = I18n.t("game_subtitle")
	_map_info.text = I18n.t("map_info") % [GameConfig.MAP_WIDTH, GameConfig.MAP_HEIGHT]
	_mode_lbl.text = I18n.t("label_mode")
	_bots_lbl.text = I18n.t("label_bots")
	_lang_lbl.text = I18n.t("label_lang")
	_ip_lbl.text = I18n.t("label_ip")
	_btn_host.text = I18n.t("btn_host")
	_btn_join.text = I18n.t("btn_join")
	_btn_play.text = I18n.t("btn_play")

	var prev := _mode_select.selected
	_mode_select.clear()
	_mode_select.add_item(I18n.t("mode_solo"), 0)
	_mode_select.add_item(I18n.t("mode_pvp"), 1)
	_mode_select.add_item(I18n.t("mode_team"), 2)
	_mode_select.select(clampi(prev if prev >= 0 else 0, 0, 2))


func _on_net_status(status_key: String, detail: String) -> void:
	if status_key == "hud_net_hosting":
		_net_status.text = I18n.t(status_key) % [detail, GameConfig.DEFAULT_NET_PORT]
	else:
		_net_status.text = I18n.t(status_key)


func _on_play_pressed() -> void:
	var selected_mode := clampi(_mode_select.selected, 0, 2) as MatchStateAutoload.GameMode
	MatchState.configure_match(selected_mode, int(_bots_spin.value))
	get_tree().change_scene_to_file("res://scenes/arena.tscn")
