class_name BottomNavBar
extends Control

signal tab_selected(tab_index: int)
signal locked_tab_tapped(tab_index: int, unlock_level: int)

enum Tab {
	CARDS = 0,
	HOME = 1,
	CHALLENGES = 2,
}

const BASE_HEIGHT: float = 82.0
const SIDE_MARGIN: float = 16.0
const BOTTOM_GAP: float = 12.0
const TOAST_DURATION_SEC: float = 2.6

var _colors: AppColors = AppColors.dark()
var _active_tab: int = Tab.HOME
var _highest_level: int = 1
var _bottom_safe_inset: float = 0.0
var _reduced_motion: bool = false
var _toast_timer: float = 0.0
var _shake_timer: float = 0.0
var _shake_tab: int = -1
var _seen_cards_unlock: bool = false
var _seen_challenges_unlock: bool = false

var _bar_panel: PanelContainer = null
var _divider: ColorRect = null
var _tab_buttons: Array[Button] = []
var _tab_icons: Array[Control] = []
var _tab_labels: Array[Label] = []
var _tab_pills: Array[ColorRect] = []
var _lock_sub_labels: Array[Label] = []
var _toast_panel: PanelContainer = null
var _toast_label: Label = null


class _NavIcon extends Control:
	var icon_kind: int = 1
	var icon_color: Color = Color.WHITE
	var locked: bool = false
	var lock_bg: Color = Color.BLACK
	var shake_offset_x: float = 0.0
	var show_medallion: bool = false
	var medallion_color: Color = Color.TRANSPARENT
	var show_badge: bool = false
	var badge_color: Color = Color.RED

	func _draw() -> void:
		var c: Vector2 = size * 0.5 + Vector2(shake_offset_x, 0.0)
		if show_medallion:
			draw_circle(c, 16.0, medallion_color)
		var col: Color = icon_color
		if icon_kind == 0:
			# Stacked cards vector icon
			draw_rect(Rect2(c + Vector2(-10.0, -7.0), Vector2(15.0, 18.0)), col, false, 2.0)
			draw_rect(Rect2(c + Vector2(-4.0, -11.0), Vector2(15.0, 18.0)), col, false, 2.0)
		elif icon_kind == 1:
			# Home house vector icon
			var roof: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -11.0),
				c + Vector2(-12.0, 0.0),
				c + Vector2(12.0, 0.0),
			])
			draw_polyline(PackedVector2Array([roof[1], roof[0], roof[2]]), col, 2.4, true)
			draw_rect(Rect2(c + Vector2(-8.0, 0.0), Vector2(16.0, 11.0)), col, false, 2.2)
			draw_rect(Rect2(c + Vector2(-3.0, 4.0), Vector2(6.0, 7.0)), col, true)
		else:
			# Challenges trophy vector icon
			draw_rect(Rect2(c + Vector2(-7.0, -10.0), Vector2(14.0, 11.0)), col, false, 2.2)
			draw_line(c + Vector2(0.0, 1.0), c + Vector2(0.0, 8.0), col, 2.2, true)
			draw_line(c + Vector2(-6.0, 8.0), c + Vector2(6.0, 8.0), col, 2.4, true)
			draw_line(c + Vector2(-10.0, -7.0), c + Vector2(-7.0, -7.0), col, 2.0, true)
			draw_line(c + Vector2(7.0, -7.0), c + Vector2(10.0, -7.0), col, 2.0, true)

		if locked:
			var badge_c: Vector2 = c + Vector2(10.0, 6.0)
			draw_circle(badge_c, 7.0, lock_bg)
			draw_arc(badge_c + Vector2(0.0, -2.5), 3.0, PI, TAU, 10, col, 1.5, true)
			draw_rect(Rect2(badge_c + Vector2(-4.0, -1.5), Vector2(8.0, 6.0)), col, true)
		elif show_badge:
			draw_circle(c + Vector2(12.0, -8.0), 4.5, badge_color)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_apply_layout()
	set_process(false)


func _build_ui() -> void:
	if _bar_panel != null:
		return

	_bar_panel = PanelContainer.new()
	_bar_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bar_panel)

	_divider = ColorRect.new()
	_divider.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_divider.offset_top = 0.0
	_divider.offset_bottom = 1.0
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_divider)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 0)
	_bar_panel.add_child(hbox)

	var titles: Array[String] = [
		GameConfig.BOTTOM_TAB_LEFT_TITLE,
		GameConfig.BOTTOM_TAB_CENTER_TITLE,
		GameConfig.BOTTOM_TAB_RIGHT_TITLE,
	]

	for i: int in range(3):
		var btn: Button = Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(64.0, 56.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_tab_pressed.bind(i))

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 2)
		btn.add_child(vbox)

		var pill: ColorRect = ColorRect.new()
		pill.custom_minimum_size = Vector2(36.0, 3.0)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(pill)

		var icon: _NavIcon = _NavIcon.new()
		icon.icon_kind = i
		icon.custom_minimum_size = Vector2(26.0, 24.0)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(icon)

		var lbl: Label = Label.new()
		lbl.text = titles[i]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(lbl)

		var sub_lbl: Label = Label.new()
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.visible = false
		vbox.add_child(sub_lbl)

		hbox.add_child(btn)
		_tab_buttons.append(btn)
		_tab_icons.append(icon)
		_tab_labels.append(lbl)
		_tab_pills.append(pill)
		_lock_sub_labels.append(sub_lbl)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_left = 24.0
	_toast_panel.offset_right = -24.0
	_toast_panel.offset_top = -62.0
	_toast_panel.offset_bottom = -12.0
	_toast_panel.visible = false
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_panel.add_child(_toast_label)
	add_child(_toast_panel)

	apply_theme(_colors)


func _apply_layout() -> void:
	var h: float = BASE_HEIGHT
	var bottom_margin: float = BOTTOM_GAP + _bottom_safe_inset
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = SIDE_MARGIN
	offset_right = -SIDE_MARGIN
	offset_top = -(h + bottom_margin)
	offset_bottom = -bottom_margin
	custom_minimum_size = Vector2(0.0, h)
	if _divider != null:
		_divider.visible = false
	if _bar_panel != null:
		var style: StyleBoxFlat = _bar_panel.get_theme_stylebox(&"panel") as StyleBoxFlat
		if style != null:
			style.content_margin_bottom = 8.0


func set_bottom_safe_inset(inset: float) -> void:
	_bottom_safe_inset = maxf(0.0, inset)
	_apply_layout()


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled


func get_active_tab() -> int:
	return _active_tab


func is_lock_toast_visible() -> bool:
	return _toast_panel != null and _toast_panel.visible


func refresh_unlock_state(highest_level: int) -> void:
	_highest_level = maxi(1, highest_level)
	_sync_visuals()


func set_active_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, Tab.CARDS, Tab.CHALLENGES)
	_sync_visuals()


func apply_theme(c: AppColors) -> void:
	_colors = c
	if _bar_panel == null:
		return
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = c.dock_bg
	panel_style.border_color = c.dock_border
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(28)
	panel_style.shadow_color = c.shadow
	panel_style.shadow_size = 8
	panel_style.shadow_offset = Vector2(0.0, 4.0)
	panel_style.content_margin_left = 8.0
	panel_style.content_margin_right = 8.0
	panel_style.content_margin_top = 6.0
	panel_style.content_margin_bottom = 8.0
	_bar_panel.add_theme_stylebox_override(&"panel", panel_style)
	_divider.color = c.divider
	_divider.visible = false

	var toast_style: StyleBoxFlat = StyleBoxFlat.new()
	toast_style.bg_color = c.elevated
	toast_style.border_color = c.border_strong
	toast_style.set_border_width_all(1)
	toast_style.set_corner_radius_all(12)
	toast_style.content_margin_left = 14.0
	toast_style.content_margin_right = 14.0
	toast_style.content_margin_top = 8.0
	toast_style.content_margin_bottom = 8.0
	_toast_panel.add_theme_stylebox_override(&"panel", toast_style)
	_toast_label.add_theme_color_override(&"font_color", c.text_primary)
	_sync_visuals()


func _sync_visuals() -> void:
	if _tab_icons.size() < 3:
		return
	var unlocked: Array[bool] = [
		GameConfig.is_cards_unlocked(_highest_level),
		true,
		GameConfig.is_challenges_unlocked(_highest_level),
	]
	var req_levels: Array[int] = [
		GameConfig.CARDS_UNLOCK_LEVEL,
		1,
		GameConfig.CHALLENGES_UNLOCK_LEVEL,
	]
	for i: int in range(3):
		var is_active: bool = (i == _active_tab)
		var is_unlk: bool = unlocked[i]
		var col: Color = _colors.text_primary if is_active else (_colors.text_secondary if is_unlk else _colors.text_muted)
		var icon: _NavIcon = _tab_icons[i] as _NavIcon
		icon.icon_color = col
		icon.locked = not is_unlk
		icon.lock_bg = _colors.dock_bg
		icon.show_medallion = is_active
		icon.medallion_color = _colors.dock_active_pill
		icon.show_badge = (
			(i == Tab.CARDS and is_unlk and not _seen_cards_unlock)
			or (i == Tab.CHALLENGES and is_unlk and not _seen_challenges_unlock)
		)
		icon.badge_color = _colors.dock_badge_red
		icon.queue_redraw()
		_tab_labels[i].add_theme_color_override(&"font_color", col)
		_tab_pills[i].color = _colors.accent if is_active else Color(_colors.accent.r, _colors.accent.g, _colors.accent.b, 0.0)
		_lock_sub_labels[i].visible = not is_unlk
		if not is_unlk:
			_lock_sub_labels[i].text = "Lv %d" % req_levels[i]
			_lock_sub_labels[i].add_theme_color_override(&"font_color", _colors.text_muted)


func _on_tab_pressed(tab_idx: int) -> void:
	if tab_idx == Tab.CARDS and not GameConfig.is_cards_unlocked(_highest_level):
		_trigger_locked_feedback(tab_idx, GameConfig.BOTTOM_TAB_LEFT_TITLE, GameConfig.CARDS_UNLOCK_LEVEL)
		return
	if tab_idx == Tab.CHALLENGES and not GameConfig.is_challenges_unlocked(_highest_level):
		_trigger_locked_feedback(tab_idx, GameConfig.BOTTOM_TAB_RIGHT_TITLE, GameConfig.CHALLENGES_UNLOCK_LEVEL)
		return
	if tab_idx == Tab.CARDS:
		_seen_cards_unlock = true
	elif tab_idx == Tab.CHALLENGES:
		_seen_challenges_unlock = true
	_active_tab = tab_idx
	_sync_visuals()
	tab_selected.emit(tab_idx)


func _trigger_locked_feedback(tab_idx: int, tab_title: String, unlock_lvl: int) -> void:
	if _toast_panel != null and _toast_label != null:
		_toast_label.text = "Reach Infinite Lv %d to unlock %s (Current: Lv %d)" % [unlock_lvl, tab_title, _highest_level]
		_toast_panel.modulate.a = 1.0
		_toast_panel.visible = true
		_toast_timer = TOAST_DURATION_SEC
	if not _reduced_motion:
		_shake_tab = tab_idx
		_shake_timer = 0.25
	set_process(true)
	locked_tab_tapped.emit(tab_idx, unlock_lvl)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	var keep_running: bool = false

	if _shake_timer > 0.0 and _shake_tab >= 0 and _shake_tab < _tab_icons.size():
		_shake_timer = maxf(0.0, _shake_timer - dt)
		var icon: _NavIcon = _tab_icons[_shake_tab] as _NavIcon
		icon.shake_offset_x = sin(_shake_timer * 50.0) * 4.0 if _shake_timer > 0.0 else 0.0
		icon.queue_redraw()
		if _shake_timer > 0.0:
			keep_running = true

	if _toast_timer > 0.0 and _toast_panel != null:
		_toast_timer -= dt
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		else:
			if _toast_timer < 0.5:
				_toast_panel.modulate.a = clampf(_toast_timer / 0.5, 0.0, 1.0)
			keep_running = true

	if not keep_running:
		set_process(false)
