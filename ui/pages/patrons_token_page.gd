# ============================================================
# 信物页·原件直载（2026-11-05）
# 原件：Patrons/Token（750×1334 全屏页），由 tools/fgui_fetch.py 取的运行时包直载。
# 本页只绑数据 + 接线，不画原件控件；缺的标题/星/勾选等用 overlay 贴字贴图。
# 数据全部走既有 systems/token_system.gd（m01547：逻辑数据复用，页只做壳）。
# 对照基准：模拟器原作「门客 → 任一门客 → 右上信物章」。
# ============================================================
class_name PatronsTokenPage
extends FguiPage

const CARD_DIR := "res://assets/portraits/heroes_card/"
const PORTRAIT_DIR := "res://assets/portraits/heroes/"
const ASSET_HERO_DIR := "res://assets/heroes/"
const BANNER_PATH := "res://assets/heroes/banner_q%d.png"
const ITEM_ICON_DIR := "res://assets/items/icons/"
const SKILL_ITEM_URL := "ui://dpmcwa3bee8hscf"
const ICON_MAP_PATH := "res://data/item_icon_map.json"
const ITEM_ICON_DIR2 := "res://assets/items/icons/"
const CHECK_ON := "res://assets/common/check_on.png"
const CHECK_OFF := "res://assets/common/check_off.png"

const COLOR_GOLD := Color(0.98, 0.86, 0.62)
const COLOR_GREEN := Color(0.45, 0.82, 0.45)
const COLOR_RED := Color(0.88, 0.30, 0.22)

var hero_id := ""
var _batch := false
var _overlay: Control = null
var _on_close: Callable = Callable()


func _init(p_c: Node) -> void:
	super._init(p_c, "Patrons", "Token")


# ── 绑数据 ────────────────────────────────────────────────
func _bind() -> void:
	var p: Dictionary = {}
	if _payload is Dictionary:
		p = _payload
	hero_id = str(p.get("hero_id", ""))
	_on_close = p.get("on_close", Callable())
	_clear_overlay()
	_hide_unused()
	_bind_title()
	if hero_id == "" or c == null:
		return
	var tm = c.data.token_system
	var has: bool = bool(tm.has_token(hero_id))
	var cfg: Dictionary = tm.get_token_cfg(hero_id) if has else {}
	_bind_name(p, cfg, has)
	_bind_art(p, has)
	_bind_relations(cfg, has)
	_bind_level_panel(cfg, has)
	_bind_skills(has)
	_bind_buttons(has)


# 原件里属于别的入口（拜师/凤魁/复制天赋/时限/第二羁绊格）的子件：先收掉，避免空框
func _hide_unused() -> void:
	# 注意：这些名字里含连续大写（TTBL/QXGY），find() 的蛇形→驼峰回退转换不出来，
	# 必须直接写原件驼峰名，否则会留下「拳头/拜师」这类贴图残块（实测 m07059）
	for k in ["btnApprenticeTTBL", "btnFollowerQXGY", "patronsItem1",
			"btnCopy", "txtCopyTips", "txtSame", "txtTime", "imgLevelMax"]:
		var o := find(k)
		if o != null:
			_set_vis(o, false)


func _bind_title() -> void:
	var ov := _ensure_overlay()
	if ov == null:
		return
	var lbl := _label("信物", Vector2(308, 60), Vector2(134, 52), 34, COLOR_GOLD,
		Color(0.26, 0.13, 0.03), HORIZONTAL_ALIGNMENT_CENTER)
	ov.add_child(lbl)


# 竖排名牌：原件 nameItem 在 Token 里尺寸是 0×0（运行期定），子件图集也不全，
# 改用项目里已验过的 banner_q%d.png 贴一枚 + 自绘竖排信物名（同 info 页口径）。
func _bind_name(_p: Dictionary, p_cfg: Dictionary, p_has: bool) -> void:
	var ov := _ensure_overlay()
	if ov == null:
		return
	var ni := find("name_item")
	if ni != null:
		_set_vis(ni, false)
	if not p_has:
		return
	var token_name := str(p_cfg.get("token_name", ""))
	# 信物品质 = 门客品质 + 1（李白传奇→无双，与原作一致）；不能读 payload（打开信物时只传 hero_id）
	var hero_q: int = int((c.data.heroes.get(hero_id, {}) as Dictionary).get("quality", 0))
	var q: int = clampi(hero_q + 1, 0, 4)
	var plate := _tex_rect(_file_tex(BANNER_PATH % q), Vector2(66, 175), Vector2(96, 274))
	if plate != null:
		ov.add_child(plate)
	var chars: Array = []
	for i in range(token_name.length()):
		chars.append(token_name.substr(i, 1))
	# 竖牌自带的品质字（banner_q3 的「无双」）占顶部约 55 设计像素，名字从 236 起排
	var name_lbl := _label("\n".join(chars), Vector2(66, 282), Vector2(96, 150), 25,
		Color.WHITE, Color(0.20, 0.10, 0.04), HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	ov.add_child(name_lbl)


# 信物大图：原件挂 Spine 骨骼，项目无 Spine 运行时 → 静态图占位（仅李白/王昭君有图）
func _bind_art(p: Dictionary, p_has: bool) -> void:
	var sk := find("skeleton_container")
	if sk == null or sk.node == null:
		return
	for ch in (sk.node as Node).get_children():
		if ch.has_meta("page_extra"):
			ch.queue_free()
	if not p_has:
		return
	var file := "token_" + hero_id.replace("_", "") + ".png"
	var tex := _file_tex(ASSET_HERO_DIR + file)
	if tex == null:
		tex = _file_tex(PORTRAIT_DIR + str(p.get("portrait", hero_id)) + ".png")
	if tex == null:
		return
	var tex_rect := _tex_rect(tex, Vector2.ZERO, Vector2.ZERO)
	tex_rect.name = "TokenArt"
	tex_rect.set_meta("page_extra", true)
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(sk.node as Node).add_child(tex_rect)


# 左=主人（资质+N），右=第一羁绊（赚钱+X%）；未绑定显原件 imgAdd + 提示
func _bind_relations(p_cfg: Dictionary, p_has: bool) -> void:
	var tm = c.data.token_system
	var binds: Array = tm.get_binds(hero_id) if p_has else ["", ""]
	var bound_id := str(binds[0]) if binds.size() > 0 else ""
	_bind_relation_item("relation_item_1", hero_id, str(_hero_name(hero_id)))
	var ri2 := find("relation_item_2")
	if bound_id == "":
		if ri2 != null:
			_set_vis(ri2, false)
		var add := find("img_add")
		if add != null:
			_set_vis(add, p_has)
		# 未绑定时「羁绊」框/底也一起收掉，只留 + 号和「点击绑定」
		for k in ["n42", "n75", "txt_title_2"]:
			var fb := find(k)
			if fb != null:
				_set_vis(fb, false)
		var ov := _ensure_overlay()
		if ov != null and p_has:
			ov.add_child(_label("点击绑定", Vector2(468, 600), Vector2(200, 32), 20,
				COLOR_GOLD, Color(0.22, 0.10, 0.03), HORIZONTAL_ALIGNMENT_CENTER))
		# 点加号/「点击绑定」打开羁绊门客选择器（未绑定时 relationItem2 是隐藏的）
		on_obj(find("img_add"), func(): _open_bind_selector())
	else:
		var add2 := find("img_add")
		if add2 != null:
			_set_vis(add2, false)
		for k2 in ["n42", "n75", "txt_title_2"]:
			var fb2 := find(k2)
			if fb2 != null:
				_set_vis(fb2, true)
		_bind_relation_item("relation_item_2", bound_id, str(_hero_name(bound_id)))
		# 已绑定：点羁绊头像可换绑（原件没有解绑入口，选择器里给「解除绑定」）
		on_obj(ri2, func(): _open_bind_selector())
	var ov2 := _ensure_overlay()
	if ov2 == null or not p_has:
		return
	if bound_id != "":
		ov2.add_child(_label("羁绊", Vector2(529, 428), Vector2(120, 32), 20,
			COLOR_GOLD, Color(0.22, 0.10, 0.03), HORIZONTAL_ALIGNMENT_CENTER))
	# 主人：资质加成
	var own_apt: int = int(tm.get_owner_aptitude(hero_id))
	ov2.add_child(_label("资质+%d" % own_apt, Vector2(91, 606), Vector2(160, 36), 20,
		Color(0.96, 0.95, 0.90), Color(0.20, 0.10, 0.04), HORIZONTAL_ALIGNMENT_CENTER))
	if bound_id != "":
		var pct: float = float(p_cfg.get("bind_income_pct", 0.0)) * 100.0
		ov2.add_child(_label("赚钱+%d%%" % int(round(pct)), Vector2(500, 602), Vector2(190, 36), 20,
			COLOR_GREEN, Color(0.10, 0.22, 0.08), HORIZONTAL_ALIGNMENT_CENTER))


func _bind_relation_item(p_node: String, p_hero: String, p_name: String) -> void:
	var it := find(p_node)
	if it == null:
		return
	_set_vis(it, true)
	text(p_node + "/txt_name", p_name)
	var icon_o := find(p_node + "/icon_item/icon")
	if icon_o == null or icon_o.node == null:
		icon_o = find(p_node + "/icon_item")
	if icon_o == null or icon_o.node == null:
		return
	var host := icon_o.node as Control
	for ch in host.get_children():
		if ch.has_meta("page_extra"):
			ch.queue_free()
	var tex := _file_tex(CARD_DIR + p_hero + ".png")
	if tex == null:
		tex = _file_tex(PORTRAIT_DIR + p_hero + ".png")
	if tex == null:
		return
	var tex_rect := _tex_rect(tex, Vector2.ZERO, Vector2.ZERO)
	tex_rect.set_meta("page_extra", true)
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(tex_rect)


# 信物等级面板：标题 / 技能图标 / 名称等级 / 资质描述 / 绑定上限 / 消耗 / 升级按钮 / 十连勾选
func _bind_level_panel(p_cfg: Dictionary, p_has: bool) -> void:
	text("details_title_item_1/txt_value", "信物等级")
	if not p_has:
		for k in ["cost_group", "ten_group", "btn_upgrade", "skill_item"]:
			var o := find(k)
			if o != null:
				_set_vis(o, false)
		text("txt_skill_name", "未获得信物")
		text("txt_skill_lv", "")
		text("txt_skill_addition", "")
		text("txt_skill_tips", "")
		return
	var tm = c.data.token_system
	var lv: int = int(tm.get_level(hero_id))
	var per: int = int(p_cfg.get("aptitude_per_level", 3))
	var owner_apt: int = int(tm.get_owner_aptitude(hero_id))
	var skill_name := str(p_cfg.get("skill_name", ""))
	var cost_item := str(p_cfg.get("cost_item", ""))
	var cost_per: int = int(p_cfg.get("cost_per_level", 600))
	text("txt_skill_name", skill_name)
	text("txt_skill_lv", "%d级" % lv)
	text("txt_skill_addition", "%s和羁绊门客资质+%d（下级+%d）" % [_hero_name(hero_id), owner_apt, owner_apt + per])
	# 绑定格：已解锁数 / 配置数
	var unlocks: Array = p_cfg.get("bind_unlock_levels", [0])
	var slot_total: int = unlocks.size()
	var slot_open := 0
	for i in range(slot_total):
		if bool(tm.is_bind_unlocked(hero_id, i)):
			slot_open += 1
	var bind_used := 0
	for b in tm.get_binds(hero_id):
		if str(b) != "":
			bind_used += 1
	# 原件面板这一块是三行：上限说明 / （已绑/格数） / 绿色解锁提示。
	# 原件文本框各只有一行高（846/880），长句会被 FGUI 自动折行压到下一行上，
	# 所以这里隐藏原件文本，用 overlay 按 30 设计像素行距自己排三行。
	for k0 in ["txt_skill_tips", "txt_skill_addition_2"]:
		var ko := find(k0)
		if ko != null:
			_set_vis(ko, false)
	var ovp := _ensure_overlay()
	if ovp != null:
		var tip_line := "%s可被绑定的信物数量上限" % _hero_name(hero_id)
		ovp.add_child(_label(tip_line, Vector2(188, 843), Vector2(330, 26), 20,
			Color(0.94, 0.90, 0.80), Color(0.16, 0.08, 0.02), HORIZONTAL_ALIGNMENT_LEFT))
		ovp.add_child(_label("（%d/%d）" % [bind_used, slot_open], Vector2(188, 873), Vector2(330, 26), 20,
			Color(0.94, 0.90, 0.80), Color(0.16, 0.08, 0.02), HORIZONTAL_ALIGNMENT_LEFT))
		if slot_total > 1:
			var next_unlock: int = int(unlocks[1])
			ovp.add_child(_label("%d级绑定数量上限+1" % next_unlock, Vector2(188, 905), Vector2(330, 26), 20,
				COLOR_GREEN, Color(0.06, 0.16, 0.04), HORIZONTAL_ALIGNMENT_LEFT))
	# 技能图标（原件 skillItem/icon 是 FGUI loader，塞 token 道具图标）
	_bind_icon_in("skill_item/icon", _item_icon(cost_item))
	# 星级：信物品质+1（无双=4 星，与原作李白页一致）
	var hero_q2: int = int((c.data.heroes.get(hero_id, {}) as Dictionary).get("quality", 0))
	_bind_stars(clampi(hero_q2 + 2, 1, 5))
	# 消耗行：拥有/需求
	var have: int = int(c.data.items.get(cost_item, 0))
	text("txt_cost_num", "%s/%s" % [_short(have), _short(cost_per)])
	var cost_lbl := find("txt_cost_num")
	if cost_lbl != null and "color" in cost_lbl:
		cost_lbl.set("color", COLOR_GREEN if have >= cost_per else COLOR_RED)
	for k in ["cost_group", "btn_upgrade", "ten_group", "skill_item"]:
		var o := find(k)
		if o != null:
			_set_vis(o, true)
	_bind_icon_in("skill_cost_icon", _item_icon(cost_item))
	var btn := find("btn_upgrade")
	if btn != null:
		# 原件在 Token 里把按钮尺寸留成 0×0（运行期定），这里按原作截图还原成 150×46
		if btn.node != null:
			var un := btn.node as Control
			un.position = Vector2(520, 845)
			un.size = Vector2(150, 46)
		if btn is FGUIButton:
			(btn as FGUIButton).title = "升级"
	var ten := find("btn_ten_toggle")
	if ten != null:
		_set_vis(ten, true)
		if ten is FGUIButton:
			(ten as FGUIButton).selected = _batch
	text("txt_ten_toggle", "升级10次")


func _bind_stars(p_stars: int) -> void:
	var ov := _ensure_overlay()
	if ov == null:
		return
	var n: int = clampi(p_stars, 1, 5)
	var txt := ""
	for i in range(n):
		txt += "★"
	ov.add_child(_label(txt, Vector2(62, 908), Vector2(120, 22), 18,
		Color(1.0, 0.82, 0.36), Color(0.32, 0.13, 0.02), HORIZONTAL_ALIGNMENT_CENTER))


# 伴生技能：不用原件 skillList（它把每项压成 575/3 × 144，TokenSkillItem 的文字在 y=130
# 会被裁成半截——实测只留红色上半）。改为自建 3 张 TokenSkillItem 贴到 overlay 上按原件坐标排。
func _bind_skills(p_has: bool) -> void:
	text("details_title_item_2/txt_value", "伴生技能")
	var lst := find("skill_list")
	if lst != null:
		_set_vis(lst, false)
	if not p_has:
		return
	var ov := _ensure_overlay()
	if ov == null:
		return
	var pkg := FGUIPackage.get_by_name(pkg_name)
	if pkg == null:
		return
	var tm = c.data.token_system
	var lv: int = int(tm.get_level(hero_id))
	var skills: Array = tm.get_skill_cfgs()
	for i in range(mini(skills.size(), 3)):
		var sc: Dictionary = skills[i]
		var item: FGUIObject = pkg.create_object("TokenSkillItem")
		if item == null or item.node == null:
			continue
		var inode := item.node as Control
		inode.position = Vector2(90 + i * 195, 1116)
		inode.size = Vector2(195, 210)
		inode.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(inode)
		var star: int = int(sc.get("star", 1))
		var star_o := find_in(item, "skill_item/star_item")
		if star_o is FGUIComponent:
			var ct = (star_o as FGUIComponent).get_controller("c1")
			if ct != null:
				ct.selected_index = clampi(star, 0, 5)
		# TokenSkillItem 里 txtSkillTips 与 txtSkillTips2 默认同一行(y=130/131)，原件是上下两行
		var t1 := find_in(item, "txt_skill_tips")
		var t2 := find_in(item, "txt_skill_tips_2")
		if t1 != null and t1.node != null:
			(t1.node as Control).position = Vector2(13, 124)
		if t2 != null and t2.node != null:
			(t2.node as Control).position = Vector2(13, 160)
			(t2.node as Control).size = Vector2(167, 32)
		var unlock: int = int(sc.get("unlock_level", 1))
		if lv >= unlock:
			text_of(item, "txt_skill_tips", "信物%d级后" % unlock)
			text_of(item, "txt_skill_tips_2", "等级上限+%d" % int(sc.get("cap_base", 0)))
			for to in [t1, t2]:
				if to != null and "color" in to:
					to.set("color", COLOR_GREEN)
		else:
			text_of(item, "txt_skill_tips", "信物%d级解锁" % unlock)
			text_of(item, "txt_skill_tips_2", "")
			if t1 != null and "color" in t1:
				t1.set("color", COLOR_RED)
		_bind_icon_in(find_in(item, "skill_item/icon"), _skill_icon(str(sc.get("name", ""))))


func _bind_buttons(p_has: bool) -> void:
	# 原件 btnClose 是 Basic/BtnClose2，图集缺帧时整块看不见 → 叠一个 ✕ 保底（点击仍走原件按钮）
	var ov := _ensure_overlay()
	if ov != null:
		ov.add_child(_label("×", Vector2(622, 70), Vector2(100, 102), 40,
			Color(0.99, 0.92, 0.80), Color(0.20, 0.10, 0.03), HORIZONTAL_ALIGNMENT_CENTER))
	on_obj(find("btn_close"), func(): _do_close())
	on_obj(find("btn_upgrade"), func(): _on_upgrade())
	on_obj(find("btn_ten_toggle"), func(): _on_toggle_batch())
	if not p_has:
		return


func _on_upgrade() -> void:
	if hero_id == "" or c == null:
		return
	var n: int = int(c.data.token_system.upgrade(hero_id, _batch))
	if n <= 0:
		if c.has_method("_show_success_popup"):
			c._show_success_popup("信物升级道具不足", 0.0, "warn")
		return
	var hp = c.get("hero_page")
	if hp != null and hp.has_method("update_hero_panel"):
		hp.update_hero_panel()
	if c.has_method("update_all_ui"):
		c.update_all_ui()
	bind_with(_payload)


func _on_toggle_batch() -> void:
	_batch = not _batch
	var ten := find("btn_ten_toggle")
	if ten != null and ten is FGUIButton:
		(ten as FGUIButton).selected = _batch
	# 勾选态由原件按钮 selected 页控制，这里不再重绑面板（会重复贴字）


# 羁绊门客选择器（原件点「+」弹出；沿用项目 _create_base_popup 弹窗外壳）
func _open_bind_selector() -> void:
	if c == null or hero_id == "":
		return
	var old := c.get_node_or_null("TokenBindSelector")
	if old != null:
		old.queue_free()
	var popup = c._create_base_popup("选择羁绊门客", Vector2(440, 480))
	popup.name = "TokenBindSelector"
	popup.z_index = 96
	c.add_child(popup)
	var vb = popup.get_child(0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(420, 320)
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var tm = c.data.token_system
	var ids: Array = tm.get_bindable_heroes(hero_id)
	ids.sort_custom(func(a, b): return int(c.data.get_hero_income(a)) > int(c.data.get_hero_income(b)))
	if ids.is_empty():
		var empty := Label.new()
		empty.text = "暂无可绑定的门客"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	for hid in ids:
		var btn := Button.new()
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var h: Dictionary = c.data.heroes.get(hid, {})
		btn.text = "【%s】Lv.%d  %s/秒" % [str(h.get("name", hid)), int(h.get("level", 1)),
			c.format_number(c.data.get_hero_income(hid))]
		btn.pressed.connect(func():
			var res: Dictionary = tm.bind_hero(hero_id, 0, hid)
			if bool(res.get("ok", false)):
				var sel := c.get_node_or_null("TokenBindSelector")
				if sel != null:
					sel.queue_free()
				bind_with(_payload)
				var hp2 = c.get("hero_page")
				if hp2 != null and hp2.has_method("update_hero_panel"):
					hp2.update_hero_panel()
				if c.has_method("update_all_ui"):
					c.update_all_ui()
			elif c.has_method("_show_success_popup"):
				c._show_success_popup(str(res.get("msg", "绑定失败")), 0.0, "warn")
		)
		list.add_child(btn)
	# 已绑定则给「解除绑定」
	var binds: Array = tm.get_binds(hero_id)
	if binds.size() > 0 and str(binds[0]) != "":
		var un := Button.new()
		un.text = "解除绑定【%s】" % _hero_name(str(binds[0]))
		un.pressed.connect(func():
			tm.unbind(hero_id, 0)
			var sel2 := c.get_node_or_null("TokenBindSelector")
			if sel2 != null:
				sel2.queue_free()
			bind_with(_payload)
			var hp3 = c.get("hero_page")
			if hp3 != null and hp3.has_method("update_hero_panel"):
				hp3.update_hero_panel()
			if c.has_method("update_all_ui"):
				c.update_all_ui()
		)
		list.add_child(un)


func _do_close() -> void:
	if _on_close.is_valid():
		_on_close.call()
	else:
		close()


# ── 小工具 ────────────────────────────────────────────────
func _hero_name(p_id: String) -> String:
	if c == null or p_id == "":
		return ""
	var cfg: Dictionary = c.data.get_hero_config(p_id)
	return str(cfg.get("name", p_id))


var _icon_map: Dictionary = {}
var _icon_map_loaded := false


# 道具图标：优先 data/item_icon_map.json（工程 id → 原作 6 位图标 id，与背包页同口径），
# 再回落 ITEM_CONFIG.icon。信物道具（青锋剑等）只有前者里有。
func _item_icon(p_id: String) -> Texture2D:
	if c == null or p_id == "":
		return null
	if not _icon_map_loaded:
		_icon_map_loaded = true
		if FileAccess.file_exists(ICON_MAP_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ICON_MAP_PATH))
			if typeof(parsed) == TYPE_DICTIONARY:
				var m: Variant = parsed.get("map", null)
				if typeof(m) == TYPE_DICTIONARY:
					_icon_map = m
	var icon_id := str((_icon_map.get(p_id, {}) as Dictionary).get("icon", ""))
	if icon_id == "":
		icon_id = str(c.data.ITEM_CONFIG.get(p_id, {}).get("icon", ""))
	if icon_id == "":
		return null
	var fp := ITEM_ICON_DIR2 + icon_id + ".png"
	if not FileAccess.file_exists(fp):
		return null
	return _file_tex(fp)


# 伴生技能图标：assets/skill_icons/<技能名>.png（同名约定，见 hero_page 技能栏）
func _skill_icon(p_name: String) -> Texture2D:
	var sp := "res://assets/skill_icons/%s.png" % p_name
	if FileAccess.file_exists(sp):
		return _file_tex(sp)
	return _item_icon("aptitude_pill")


# 把贴图塞进原件某个 loader/容器的节点里（loader 只认 ui://，贴不了 res:// png）
func _bind_icon_in(p_target: Variant, p_tex: Texture2D) -> void:
	var o: FGUIObject = null
	if p_target is String:
		o = find(str(p_target))
	elif p_target is FGUIObject:
		o = p_target
	if o == null or o.node == null:
		return
	var host := o.node as Control
	if host == null:
		return
	for ch in host.get_children():
		if ch.has_meta("page_icon_tex"):
			ch.queue_free()
	if p_tex == null:
		return
	var tex_rect := _tex_rect(p_tex, Vector2.ZERO, Vector2.ZERO)
	tex_rect.set_meta("page_icon_tex", true)
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(tex_rect)


# 在任意原件组件内部按路径找子件（支持驼峰/下划线两种名）
func find_in(p_obj: FGUIObject, p_path: String) -> FGUIObject:
	if p_obj == null:
		return null
	var cur: FGUIObject = p_obj
	for seg in p_path.split("/", false):
		if cur == null:
			return null
		var cc := cur as FGUIComponent
		if cc == null:
			return null
		var nxt: FGUIObject = cc.get_child(seg)
		if nxt == null:
			nxt = cc.get_child(_to_camel(seg))
		cur = nxt
	return cur


func text_of(p_obj: FGUIObject, p_path: String, p_value: String) -> void:
	var cur := find_in(p_obj, p_path)
	if cur != null and ("text" in cur):
		cur.set("text", p_value)


func _set_vis(p_o: FGUIObject, p_vis: bool) -> void:
	if p_o == null:
		return
	p_o.visible = p_vis
	if p_o.node != null:
		(p_o.node as CanvasItem).visible = p_vis


func _clear_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		for ch in _overlay.get_children():
			ch.queue_free()


func _ensure_overlay() -> Control:
	if obj == null or obj.node == null:
		return null
	if _overlay != null and is_instance_valid(_overlay) and _overlay.get_parent() != null:
		return _overlay
	_overlay = Control.new()
	_overlay.name = "TokenOverlay"
	_overlay.set_meta("page_extra", true)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	obj.node.add_child(_overlay)
	return _overlay


func _file_tex(p_path: String) -> Texture2D:
	if p_path == "" or not FileAccess.file_exists(p_path):
		return null
	var fh := FileAccess.open(p_path, FileAccess.READ)
	if fh == null:
		return null
	var bytes := fh.get_buffer(fh.get_length())
	fh.close()
	var img := Image.new()
	var ok := OK
	if p_path.to_lower().ends_with(".jpg") or p_path.to_lower().ends_with(".jpeg"):
		ok = img.load_jpg_from_buffer(bytes)
	else:
		ok = img.load_png_from_buffer(bytes)
	if ok != OK:
		return null
	return ImageTexture.create_from_image(img)


func _tex_rect(p_tex: Texture2D, p_pos: Vector2, p_size: Vector2) -> TextureRect:
	if p_tex == null:
		return null
	var tex_rect := TextureRect.new()
	tex_rect.texture = p_tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if p_size != Vector2.ZERO:
		tex_rect.position = p_pos
		tex_rect.size = p_size
	return tex_rect


func _label(p_text: String, p_pos: Vector2, p_size: Vector2, p_font: int, p_color: Color,
		p_outline: Color, p_align: int) -> Label:
	var l := Label.new()
	l.text = p_text
	l.position = p_pos
	l.size = p_size
	l.horizontal_alignment = p_align as HorizontalAlignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", p_font)
	l.add_theme_color_override("font_color", p_color)
	l.add_theme_color_override("font_outline_color", p_outline)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _short(p_v: int) -> String:
	if p_v >= 100000000:
		return "%.2f亿" % (float(p_v) / 100000000.0)
	if p_v >= 10000:
		return "%.2f万" % (float(p_v) / 10000.0)
	return str(p_v)
