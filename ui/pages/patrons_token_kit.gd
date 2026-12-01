extends Control

## 门客信物 · 零件库原生版（2026-12-01 起）
## 原件：Patrons/Token（750×1334 全屏页）。布局坐标照抄原件
## （dzg-dev/tools/_layout_Patrons_Token.json，242 节点）。
## 不走 FairyGUI 运行时：圆盘/面板/印章/按钮全是 assets/parts 下的普通 PNG + 原生 Control。
## 数据与交互沿用 systems/token_system.gd（页面不算任何业务逻辑）。

const DESIGN := Vector2(750, 1334)
const HERO_ART := "res://assets/heroes/"
const CARD_DIR := "res://assets/portraits/heroes_card/"
const PORTRAIT_DIR := "res://assets/portraits/heroes/"
const ITEM_ICON_DIR := "res://assets/items/icons/"
const SKILL_ICON_DIR := "res://assets/skill_icons/"
const BANNER_PATH := "res://assets/heroes/banner_q%d.png"
const ICON_MAP_PATH := "res://data/item_icon_map.json"

# 原件坐标（750×1334）
const PANEL_RECT := Rect2(54, 724, 645, 554)
const TITLE_RECT := Rect2(226, 735, 325, 36)
const SUBTITLE_RECT := Rect2(217, 1080, 325, 36)
const SKILL_ICON_RECT := Rect2(62, 810, 118, 118)
const STAR_RECT := Rect2(64, 898, 120, 24)
const UPGRADE_RECT := Rect2(520, 845, 168, 52)
const MAX_RECT := Rect2(557, 836, 103, 88)
const TEN_RECT := Rect2(508, 893, 163, 40)
const COST_ICON_RECT := Rect2(555, 804, 36, 30)
const COST_TEXT_RECT := Rect2(586, 802, 106, 34)
const CARD_X0 := 90
const CARD_Y := 1116
const CARD_W := 195
const CARD_H := 210

const GOLD := Color(0.98, 0.88, 0.68)
const GOLD_HI := Color(1.0, 0.84, 0.45)
const WHITE := Color(1, 0.97, 0.90)
const GREEN := Color(0.45, 0.82, 0.45)
const RED := Color(0.88, 0.30, 0.22)
const DIM := Color(0.80, 0.74, 0.62)

const CIRCLE_MASK_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5);
	if (length(p) > 0.5) {
		discard;
	}
	COLOR = texture(TEXTURE, UV);
}
"""

var _c: Node = null
var _host: Control = null
var _payload: Dictionary = {}
var _hero_id := ""
var _batch := false
var _design: Control = null
var _dyn: Control = null
var _btn_upgrade: Control = null
var _btn_max: Control = null
var _cost_icon: TextureRect = null
var _ten_on: TextureRect = null
var _ten_off: TextureRect = null
var _icon_map: Dictionary = {}
var _icon_map_loaded := false
var _circle_shader: Shader = null


func setup(p_c: Node) -> void:
	_c = p_c
	name = "PatronsTokenKit"
	mouse_filter = Control.MOUSE_FILTER_STOP


func open(host: Control, payload: Dictionary) -> void:
	_host = host
	_payload = payload
	_hero_id = str(payload.get("hero_id", ""))
	if _design == null:
		_build(host)
	_bind()


func close() -> void:
	var cb: Callable = _payload.get("on_close", Callable())
	if cb.is_valid():
		cb.call()
	else:
		if _host != null:
			_host.visible = true
		queue_free()


# ── 骨架 ────────────────────────────────────────────────
func _build(host: Control) -> void:
	if get_parent() == null:
		host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_design = Control.new()
	_design.name = "Design"
	_design.size = DESIGN
	_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_design)
	_fit()
	resized.connect(_fit)

	# 整屏暗底（原件是暗木纹底的整页浮层）
	var base := ColorRect.new()
	base.color = Color(0.086, 0.063, 0.050, 1.0)
	base.position = Vector2.ZERO
	base.size = DESIGN
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(base)

	# 大圆盘
	_design.add_child(PartsKit.img("Patrons/bg2", Rect2(13, -117, 724, 903)))

	# 顶部压暗（标题/关闭按钮的底）
	_design.add_child(_top_shade())

	# 等级面板 + 两个小节标题
	_design.add_child(PartsKit.nine("Patrons/tokenBg1", PANEL_RECT))
	_design.add_child(PartsKit.nine("Basic/titleBg5", TITLE_RECT))
	_design.add_child(_text("信物等级", TITLE_RECT, 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER,
		Color(0.24, 0.12, 0.03)))
	_design.add_child(PartsKit.nine("Basic/titleBg5", SUBTITLE_RECT))
	_design.add_child(_text("伴生技能", SUBTITLE_RECT, 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER,
		Color(0.24, 0.12, 0.03)))

	# 技能图标底盘（原件 skillItem/icon 118×118）
	_design.add_child(PartsKit.img("Patrons/circle1", SKILL_ICON_RECT))

	# 等级面板右侧：消耗 + 升级 + 满级 + 十连
	_cost_icon = PartsKit.img("Patrons/imgAdd", COST_ICON_RECT)
	_cost_icon.visible = false
	_design.add_child(_cost_icon)

	_btn_upgrade = _make_button(UPGRADE_RECT, "升级", _on_upgrade)
	_design.add_child(_btn_upgrade)
	_btn_upgrade.visible = false

	_btn_max = PartsKit.img("Basic/imgLevelMax1", MAX_RECT)
	_btn_max.visible = false
	_design.add_child(_btn_max)

	# 十连勾选：原件 btnTenToggle 里 n0=勾选框、n1=勾、txtToggle=升级10次
	_ten_off = PartsKit.img("Basic/btnToggleBg", Rect2(TEN_RECT.position + Vector2(20, 0), Vector2(41, 41)))
	_design.add_child(_ten_off)
	_ten_on = PartsKit.img("Basic/btnToggleIcon", Rect2(TEN_RECT.position + Vector2(20, 3), Vector2(39, 31)))
	_design.add_child(_ten_on)
	_design.add_child(_text("升级10次", Rect2(TEN_RECT.position + Vector2(64, 4), Vector2(96, 32)), 20,
		WHITE, HORIZONTAL_ALIGNMENT_LEFT, Color(0.20, 0.10, 0.03)))
	_hit(TEN_RECT, _on_toggle_batch)

	# 伴生技能：三张卡（原件 195×210，贴到 1116 防底部被裁）
	for i in range(3):
		var x: float = float(CARD_X0 + i * CARD_W)
		_design.add_child(PartsKit.img("Patrons/circle1", Rect2(x + 38, CARD_Y + 8, 118, 118)))

	# 动态层（每次重绑清空重建）
	_dyn = Control.new()
	_dyn.name = "Dyn"
	_dyn.size = DESIGN
	_dyn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_dyn)

	# 顶层：标题/关闭必须压在大图（信物立绘）之上，否则被剑身盖掉
	var top := Control.new()
	top.name = "Top"
	top.size = DESIGN
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(top)
	# 标题匾：深红底 + 金字（原件 Patrons/token 是芥末黄满底美术，不能直接用）
	top.add_child(PartsKit.nine("Basic/infoBg2", Rect2(300, 58, 150, 50)))
	top.add_child(_text("信物", Rect2(300, 58, 150, 50), 30, GOLD_HI,
		HORIZONTAL_ALIGNMENT_CENTER, Color(0.24, 0.12, 0.03)))
	# 原件 Basic/btnClose2 是极淡的加色金 ✕，压在深色大图上几乎看不见 → 自绘一个
	top.add_child(_text("×", Rect2(600, 30, 68, 70), 40, Color(0.99, 0.92, 0.80),
		HORIZONTAL_ALIGNMENT_CENTER, Color(0.20, 0.10, 0.03)))
	top.add_child(_text("羁绊", Rect2(500, 428, 120, 32), 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER,
		Color(0.22, 0.10, 0.03)))

	# 羁绊交互热区（未绑定点「+」/已绑定点头像，都开选择器）
	_hit(Rect2(584, 24, 100, 102), _on_close)
	_hit(Rect2(500, 430, 210, 200), _on_bind_area)
	_hit(Rect2(466, 590, 210, 60), _on_bind_area)


func _fit() -> void:
	if _design == null:
		return
	var s := size.x / DESIGN.x
	if s <= 0.0:
		s = 1.0
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	_design.size = Vector2(DESIGN.x, maxf(DESIGN.y, ceilf(size.y / s)))


# ── 绑定 ────────────────────────────────────────────────
func _bind() -> void:
	for ch in _dyn.get_children():
		ch.queue_free()
	if _hero_id == "" or _c == null:
		return
	var tm = _c.data.token_system
	var has: bool = bool(tm.has_token(_hero_id))
	var cfg: Dictionary = tm.get_token_cfg(_hero_id) if has else {}
	_bind_name(cfg, has)
	_bind_art(has)
	_bind_relations(cfg, has)
	_bind_panel(cfg, has)
	_bind_cards(has)
	_bind_state(cfg, has)


# 竖排名牌：信物品质 = 门客品质 + 1（李白传奇→无双），与原作一致
func _bind_name(cfg: Dictionary, has: bool) -> void:
	if not has:
		return
	var q: int = clampi(_hero_quality(_hero_id) + 1, 0, 4)
	var plate := _tex(PartsKit.file_texture(BANNER_PATH % q), Rect2(66, 175, 96, 274))
	if plate != null:
		_dyn.add_child(plate)
	var nm := str(cfg.get("token_name", ""))
	var chars: Array = []
	for i in range(nm.length()):
		chars.append(nm.substr(i, 1))
	var lb := _text("\n".join(chars), Rect2(66, 282, 96, 150), 25, WHITE,
		HORIZONTAL_ALIGNMENT_CENTER, Color(0.22, 0.10, 0.04))
	lb.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_dyn.add_child(lb)


# 信物大图：原件是 Spine 骨骼；项目无 Spine 运行时，用 token_<门客>.png 静态图
func _bind_art(has: bool) -> void:
	if not has:
		return
	var f := "token_" + _hero_id.replace("_", "") + ".png"
	var tex: Texture2D = PartsKit.file_texture(HERO_ART + f)
	if tex == null:
		tex = _hero_texture(_hero_id)
	# 原件是 Spine（自带缩放），本地静态图 319×320，按原作截图的对位放到圆盘中部
	var tex_rect := _tex(tex, Rect2(150, 140, 520, 520))
	if tex_rect != null:
		_dyn.add_child(tex_rect)


# 左=主人（资质+N）/ 右=第一羁绊（赚钱+X%）
func _bind_relations(cfg: Dictionary, has: bool) -> void:
	if not has:
		return
	var tm = _c.data.token_system
	var binds: Array = tm.get_binds(_hero_id)
	var bound_id := str(binds[0]) if binds.size() > 0 else ""
	_relation_item(_hero_id, Rect2(100, 468, 120, 120), Rect2(100, 572, 120, 34))
	var own_apt: int = int(tm.get_owner_aptitude(_hero_id))
	_dyn.add_child(_text("资质+%d" % own_apt, Rect2(91, 606, 160, 36), 20, WHITE,
		HORIZONTAL_ALIGNMENT_CENTER, Color(0.20, 0.10, 0.04)))
	if bound_id == "":
		_dyn.add_child(PartsKit.img("Patrons/imgAdd", Rect2(576, 512, 29, 29)))
		_dyn.add_child(_text("点击绑定", Rect2(468, 596, 200, 32), 20, GOLD,
			HORIZONTAL_ALIGNMENT_CENTER, Color(0.22, 0.10, 0.03)))
		return
	_relation_item(bound_id, Rect2(529, 466, 120, 120), Rect2(529, 570, 120, 34))
	var pct: float = float(cfg.get("bind_income_pct", 0.0)) * 100.0
	_dyn.add_child(_text("赚钱+%d%%" % int(round(pct)), Rect2(500, 602, 190, 36), 20, GREEN,
		HORIZONTAL_ALIGNMENT_CENTER, Color(0.08, 0.20, 0.06)))


func _relation_item(p_hero: String, p_frame: Rect2, p_bar: Rect2) -> void:
	var q: int = clampi(_hero_quality(p_hero), 0, 7)
	# 原件叠法：先品质底盘（bgItem 120），再把头像（iconItem 108）压在盘心
	var fr := PartsKit.img("Basic2/headItemBg%d" % q, p_frame)
	if fr != null:
		_dyn.add_child(fr)
	var av := _tex(_card_texture(p_hero), Rect2(p_frame.position + Vector2(6, 6),
		p_frame.size - Vector2(12, 12)))
	if av != null:
		av.material = _circle_material()
		_dyn.add_child(av)
	var bar := _brush_bar(p_bar)
	if bar != null:
		_dyn.add_child(bar)
	_dyn.add_child(_text(_hero_name(p_hero), p_bar, 18, WHITE, HORIZONTAL_ALIGNMENT_CENTER,
		Color(0.20, 0.10, 0.04)))


# 等级面板正文
func _bind_panel(cfg: Dictionary, has: bool) -> void:
	if not has:
		_dyn.add_child(_text("未获得信物", Rect2(188, 779, 300, 39), 24, GOLD,
			HORIZONTAL_ALIGNMENT_LEFT, Color(0.22, 0.10, 0.03)))
		return
	var tm = _c.data.token_system
	var lv: int = int(tm.get_level(_hero_id))
	var per: int = int(cfg.get("aptitude_per_level", 3))
	var own_apt: int = int(tm.get_owner_aptitude(_hero_id))
	var cost_item := str(cfg.get("cost_item", ""))
	_dyn.add_child(_text(str(cfg.get("skill_name", "")), Rect2(192, 779, 150, 39), 22, WHITE,
		HORIZONTAL_ALIGNMENT_LEFT, Color(0.20, 0.10, 0.03)))
	_dyn.add_child(_text("%d级" % lv, Rect2(319, 781, 132, 34), 22, GOLD,
		HORIZONTAL_ALIGNMENT_LEFT, Color(0.20, 0.10, 0.03)))
	_dyn.add_child(_text("%s和羁绊门客资质+%d（下级+%d）" % [_hero_name(_hero_id), own_apt,
		own_apt + per], Rect2(188, 812, 350, 32), 18, WHITE, HORIZONTAL_ALIGNMENT_LEFT,
		Color(0.20, 0.10, 0.03)))
	# 绑定上限三行（原件这里三个文本框各只一行高，长句会叠在一起，改自排）
	var unlocks: Array = cfg.get("bind_unlock_levels", [0])
	var slot_total: int = unlocks.size()
	var slot_open := 0
	for i in range(slot_total):
		if bool(tm.is_bind_unlocked(_hero_id, i)):
			slot_open += 1
	var used := 0
	for b in tm.get_binds(_hero_id):
		if str(b) != "":
			used += 1
	_dyn.add_child(_text("%s可被绑定的信物数量上限" % _hero_name(_hero_id), Rect2(188, 843, 330, 26), 19,
		DIM, HORIZONTAL_ALIGNMENT_LEFT, Color(0.16, 0.08, 0.02)))
	_dyn.add_child(_text("（%d/%d）" % [used, slot_open], Rect2(188, 871, 330, 26), 19,
		DIM, HORIZONTAL_ALIGNMENT_LEFT, Color(0.16, 0.08, 0.02)))
	if slot_total > 1:
		_dyn.add_child(_text("%d级绑定数量上限+1" % int(unlocks[1]), Rect2(188, 899, 330, 26), 19,
			GREEN, HORIZONTAL_ALIGNMENT_LEFT, Color(0.06, 0.16, 0.04)))
	# 技能图标 = 信物道具图标（原件是另一张技能图，本地没有对应资源）
	var ic := _tex(_item_icon(cost_item), SKILL_ICON_RECT.grow(-4))
	if ic != null:
		_dyn.add_child(ic)
	# 星级 = 门客品质 + 2（李白传奇→4 星）
	var stars: int = clampi(_hero_quality(_hero_id) + 2, 1, 5)
	_dyn.add_child(_text("★".repeat(stars), STAR_RECT, 20, Color(1.0, 0.82, 0.36),
		HORIZONTAL_ALIGNMENT_LEFT, Color(0.32, 0.13, 0.02)))
	# 消耗
	var have: int = int(_c.data.items.get(cost_item, 0))
	var need: int = int(cfg.get("cost_per_level", 600))
	var enough: bool = have >= need
	_dyn.add_child(_text("%s/%s" % [_short(have), _short(need)], COST_TEXT_RECT, 20,
		GREEN if enough else RED, HORIZONTAL_ALIGNMENT_LEFT, Color(0.16, 0.08, 0.02)))


# 伴生技能三张卡
func _bind_cards(has: bool) -> void:
	if not has:
		return
	var tm = _c.data.token_system
	var lv: int = int(tm.get_level(_hero_id))
	var skills: Array = tm.get_skill_cfgs()
	for i in range(mini(skills.size(), 3)):
		var sc: Dictionary = skills[i]
		var x: float = float(CARD_X0 + i * CARD_W)
		var ic := _tex(_skill_icon(str(sc.get("name", ""))), Rect2(x + 42, CARD_Y + 12, 110, 110))
		if ic != null:
			_dyn.add_child(ic)
		var stars: int = int(sc.get("star", 1))
		_dyn.add_child(_text("★".repeat(stars), Rect2(x + 14, CARD_Y + 96, 170, 26), 18,
			Color(1.0, 0.82, 0.36), HORIZONTAL_ALIGNMENT_CENTER, Color(0.32, 0.13, 0.02)))
		var unlock: int = int(sc.get("unlock_level", 1))
		var t1 := Rect2(x + 13, CARD_Y + 124, 170, 32)
		var t2 := Rect2(x + 13, CARD_Y + 158, 170, 32)
		if lv >= unlock:
			_dyn.add_child(_text("信物%d级后" % unlock, t1, 18, GREEN, HORIZONTAL_ALIGNMENT_CENTER,
				Color(0.06, 0.16, 0.04)))
			_dyn.add_child(_text("等级上限+%d" % int(sc.get("cap_base", 0)), t2, 18, GREEN,
				HORIZONTAL_ALIGNMENT_CENTER, Color(0.06, 0.16, 0.04)))
		else:
			_dyn.add_child(_text("信物%d级解锁" % unlock, t1, 18, RED, HORIZONTAL_ALIGNMENT_CENTER,
				Color(0.18, 0.06, 0.02)))


# 按钮/消耗条显隐：满级 vs 正常 vs 未获得
func _bind_state(cfg: Dictionary, has: bool) -> void:
	var max_lv := int(cfg.get("max_level", 300)) if has else 0
	var lv: int = int(_c.data.token_system.get_level(_hero_id)) if has else 0
	var is_max: bool = has and max_lv > 0 and lv >= max_lv
	var show_cost: bool = has and not is_max
	if _cost_icon != null:
		_cost_icon.visible = show_cost
		if show_cost:
			_cost_icon.texture = _item_icon(str(cfg.get("cost_item", "")))
	if _btn_upgrade != null:
		_btn_upgrade.visible = show_cost
	if _btn_max != null:
		_btn_max.visible = is_max
	if _ten_off != null:
		_ten_off.visible = show_cost
	if _ten_on != null:
		_ten_on.visible = show_cost and _batch


# ── 交互 ────────────────────────────────────────────────
func _on_upgrade() -> void:
	if _hero_id == "" or _c == null:
		return
	var n: int = int(_c.data.token_system.upgrade(_hero_id, _batch))
	if n <= 0:
		if _c.has_method("_show_success_popup"):
			_c._show_success_popup("信物升级道具不足", 0.0, "warn")
		return
	_after_change()


func _on_toggle_batch() -> void:
	_batch = not _batch
	if _ten_on != null:
		_ten_on.visible = _batch and _btn_upgrade != null and _btn_upgrade.visible


func _after_change() -> void:
	_bind()
	var hp = _c.get("hero_page") if _c != null else null
	if hp != null and hp.has_method("update_hero_panel"):
		hp.update_hero_panel()
	if _c.has_method("update_all_ui"):
		_c.update_all_ui()


func _on_bind_area() -> void:
	_open_bind_selector()


# 羁绊门客选择器（沿用项目 _create_base_popup 弹窗外壳）
func _open_bind_selector() -> void:
	if _c == null or _hero_id == "":
		return
	var old := _c.get_node_or_null("TokenBindSelector")
	if old != null:
		old.queue_free()
	var popup = _c._create_base_popup("选择羁绊门客", Vector2(440, 480))
	popup.name = "TokenBindSelector"
	popup.z_index = 96
	_c.add_child(popup)
	var vb = popup.get_child(0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420, 320)
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var tm = _c.data.token_system
	var ids: Array = tm.get_bindable_heroes(_hero_id)
	ids.sort_custom(func(a, b): return int(_c.data.get_hero_income(a)) > int(_c.data.get_hero_income(b)))
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "暂无可绑定的门客"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	for hid in ids:
		var btn := Button.new()
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var h: Dictionary = _c.data.heroes.get(hid, {})
		btn.text = "【%s】Lv.%d  %s/秒" % [str(h.get("name", hid)), int(h.get("level", 1)),
			_c.format_number(_c.data.get_hero_income(hid))]
		btn.pressed.connect(func():
			var res: Dictionary = tm.bind_hero(_hero_id, 0, hid)
			if bool(res.get("ok", false)):
				_close_selector()
				_after_change()
			elif _c.has_method("_show_success_popup"):
				_c._show_success_popup(str(res.get("msg", "绑定失败")), 0.0, "warn")
		)
		list.add_child(btn)
	var binds: Array = tm.get_binds(_hero_id)
	if binds.size() > 0 and str(binds[0]) != "":
		var un := Button.new()
		un.text = "解除绑定【%s】" % _hero_name(str(binds[0]))
		un.pressed.connect(func():
			tm.unbind(_hero_id, 0)
			_close_selector()
			_after_change()
		)
		list.add_child(un)


func _close_selector() -> void:
	var sel := _c.get_node_or_null("TokenBindSelector")
	if sel != null:
		sel.queue_free()


func _on_close() -> void:
	close()


# ── 小工具 ────────────────────────────────────────────────
func _hero_name(p_id: String) -> String:
	if _c == null or p_id == "":
		return ""
	return str(_c.data.get_hero_config(p_id).get("name", p_id))


func _hero_quality(p_id: String) -> int:
	if _c == null or p_id == "":
		return 0
	return int((_c.data.heroes.get(p_id, {}) as Dictionary).get("quality", 0))


func _hero_texture(p_id: String) -> Texture2D:
	var dt = _c.get("data") if _c != null else null
	if dt != null and dt.get("costume_system") != null:
		var cp: String = dt.costume_system.get_worn_cos_path(p_id)
		if cp != "" and ResourceLoader.exists(cp):
			var res := load(cp)
			if res is Texture2D:
				return res as Texture2D
	return PartsKit.file_texture(PORTRAIT_DIR + p_id + ".png")


func _card_texture(p_id: String) -> Texture2D:
	var t: Texture2D = PartsKit.file_texture(CARD_DIR + p_id + ".png")
	if t == null:
		t = _hero_texture(p_id)
	return t


func _item_icon(p_id: String) -> Texture2D:
	if _c == null or p_id == "":
		return null
	if not _icon_map_loaded:
		_icon_map_loaded = true
		if FileAccess.file_exists(ICON_MAP_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ICON_MAP_PATH))
			if typeof(parsed) == TYPE_DICTIONARY:
				var m: Variant = parsed.get("map", null)
				if typeof(m) == TYPE_DICTIONARY:
					_icon_map = m
	var icon := str((_icon_map.get(p_id, {}) as Dictionary).get("icon", ""))
	if icon == "":
		icon = str(_c.data.ITEM_CONFIG.get(p_id, {}).get("icon", ""))
	if icon == "":
		return null
	return PartsKit.file_texture(ITEM_ICON_DIR + icon + ".png")


func _skill_icon(p_name: String) -> Texture2D:
	var t: Texture2D = PartsKit.file_texture(SKILL_ICON_DIR + p_name + ".png")
	if t == null:
		t = _item_icon("aptitude_pill")
	return t


func _circle_material() -> ShaderMaterial:
	if _circle_shader == null:
		_circle_shader = Shader.new()
		_circle_shader.code = CIRCLE_MASK_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _circle_shader
	return mat


func _hit(rect: Rect2, cb: Callable) -> Control:
	var h := Control.new()
	h.name = "Hit"
	h.position = rect.position
	h.size = rect.size
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and int(ev.button_index) == MOUSE_BUTTON_LEFT and ev.pressed:
			h.accept_event()
			cb.call()
	)
	_design.add_child(h)
	return h


func _make_button(rect: Rect2, title: String, cb: Callable) -> Control:
	var root := Control.new()
	root.name = "Button_" + title
	root.position = rect.position
	root.size = rect.size
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := PartsKit.nine("Basic/btnBgMiddle1", Rect2(Vector2.ZERO, rect.size))
	root.add_child(bg)
	root.add_child(_text(title, Rect2(Vector2.ZERO, rect.size), 24, WHITE,
		HORIZONTAL_ALIGNMENT_CENTER, Color(0.06, 0.16, 0.04)))
	root.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and int(ev.button_index) == MOUSE_BUTTON_LEFT and ev.pressed:
			root.accept_event()
			cb.call()
	)
	return root


func _top_shade() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 128
	var tex_rect := TextureRect.new()
	tex_rect.texture = gt
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.position = Vector2.ZERO
	tex_rect.size = Vector2(DESIGN.x, 150)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect


func _brush_bar(rect: Rect2) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.texture = PartsKit.texture("Basic/itemNameBg")
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.position = rect.position
	tex_rect.size = rect.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect


func _tex(p_tex: Texture2D, rect: Rect2) -> TextureRect:
	if p_tex == null:
		return null
	var tex_rect := TextureRect.new()
	tex_rect.texture = p_tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = rect.position
	tex_rect.size = rect.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect


func _text(p_text: String, rect: Rect2, p_size: int, p_color: Color, p_align: int,
		p_outline: Color = Color(0, 0, 0, 0)) -> Label:
	var lb := PartsKit.label(p_text, rect, p_size, p_color, p_align)
	if p_outline.a > 0.0:
		lb.add_theme_color_override("font_outline_color", p_outline)
		lb.add_theme_constant_override("outline_size", 5)
	return lb


func _short(p_v: int) -> String:
	if p_v >= 100000000:
		return "%.2f亿" % (float(p_v) / 100000000.0)
	if p_v >= 10000:
		return "%.2f万" % (float(p_v) / 10000.0)
	return str(p_v)
