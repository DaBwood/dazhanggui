# ============================================================
# 门客页（含门客面板/珍兽装备选择）（第3批重构：从 game_controller.gd 拆分而来）
# 纯逻辑模块：场景节点查找/弹窗挂载/共享工具/跨页调用一律经 c.xxx
# （c = game_controller 根脚本，语义与原 controller 内调用完全一致）
# data = GameData 数据中枢，用法与原来完全一致
# ============================================================
class_name HeroPage
extends RefCounted

# ── 场景化批次1（2026-10-12，模板=商铺/闯荡批次）：骨架入 hero_page.tscn，卡片=hero_card.tscn 子场景 ──
# 布局唯一真相源=hero_page.tscn（顶栏/过滤栏/滚动区摆位），本脚本只实例化+灌数据
const HERO_SCENE := preload("res://ui/pages/hero_page.tscn")
const CARD_SCENE := preload("res://ui/pages/hero_card.tscn")
const HERO_PANEL_SCENE := preload("res://ui/pages/hero_panel.tscn")
# 首屏同步建卡/绑卡数量（3 列 × 3 行 = 9，正好一屏）；其余每帧补一批，
# 避免一次进门客页就把上百张缩略图全解码，造成单帧 200ms+ 的"一瞬卡顿"。
const HERO_FIRST_BIND := 9
const HERO_CREATE_CHUNK := 4
var c      # game_controller 根脚本引用
var data   # GameData 数据中枢引用

# ── 子模块（2026-09-25 架构批次B：面板拆分，防单文件膨胀）──
var promo   # HeroPanelPromo：晋升全家桶（赋诗/简单晋升/金兰/亲和/拜师/凤魁/转移/三家光环卡）
var token   # HeroPanelToken：信物+风姿面板

	# ── 本页 UI 状态变量（原 game_controller 成员，第3批收尾迁入）──
var current_hero_id: String = ""

# 【v4新增】技能栏当前标签页："skill"技能 / "shop"副业 / "costume"服装 / "halo"光环（后两者待开发）
var current_skill_tab: String = "skill"

var _cuzhi_last_use_jinghua: bool = false   # 【促织装备】上次升级用的促织精华（true）还是珍兽果（false）
var _guardian_batch: bool = false   # 【新增】守护灵注灵十连勾选状态（面板生命周期内保持）
var _talent_tab: String = "talent"   # 【新增】天赋面板当前页签（类变量记忆：重建刷新/精进后不跳页）
# 【第35节】吃资质丹的技能统一抵扣勾选：true=百业经验（300×每级丹数/级），false=资质丹；四个页签共享记忆
var _use_baiye: bool = false
var _cos_chk_syncing: bool = false   # 【新增】2026-09-25 双货币勾选框互设守卫：true 时屏蔽 toggled 重入，防两回调纠偏死循环
# 【第35节】各页签当前选中技能索引（重建面板不清；满级沉底/技能数变化后自动回退）
var _sel_idx: Dictionary = {"skill": 0, "shop": 0, "costume": 0, "halo": 0}
# 【第35节】各页签按钮排滚动位置记忆（点按钮/升级触发重建时不跳回最左）
var _btn_scroll: Dictionary = {"skill": 0, "shop": 0, "costume": 0, "halo": 0}

# 门客列表过滤：职业页签（""=全部）
var _hero_career := ""
var _hero_career_btns := {}   # 职业→按钮，用于高亮当前页签
var _list_token: int = 0      # 列表构建代次：重建/刷新时 +1，旧的分帧补绑协程自行退出
var _list_building: bool = false   # 分帧补绑进行中（期间重复进页不强制全量重绑）
var _pending_refresh: bool = false # 建卡期间收到刷新请求：建完再全量刷一次
var _hero_card_h: int = 200        # 本次构建的卡片定高（分帧建卡时复用）

# ── FGUI 原件直载（2026-11-04）：门客列表/详情改用原作整窗（Patrons/Main、Patrons/Info）──
# 旧手搓页（hero_page.tscn / hero_card.tscn）保留，置 false 可一键回退对照。
const USE_FGUI_PAGES := true
# 【2026-12-01 m07499】门客列表改用零件库原生重做（assets/parts 普通 PNG，不走 FGUI 运行时）。
# 旧 FGUI 版整窗仍保留：USE_KIT_LIST=false 可一键回退对照。
const USE_KIT_LIST := true
const PatronsListKit = preload("res://ui/pages/patrons_list_kit.gd")
var _kit_list: Control = null
# 【2026-12-01 m07995】门客详情同样改用零件库原生重做（框架税为零：加色美术直接 BLEND_MODE_ADD）。
# FGUI 版整窗保留作对照：USE_KIT_DETAIL=false 可一键回退。
const USE_KIT_DETAIL := true
const PatronsInfoKit = preload("res://ui/pages/patrons_info_kit.gd")
var _kit_detail: Control = null
# 【2026-12-01 m08715】门客信物页同样改用零件库原生重做（原件布局 Patrons/Token）。
# FGUI 版 PatronsTokenPage 保留：USE_KIT_TOKEN=false 可一键回退对照。
const USE_KIT_TOKEN := true
const PatronsTokenKit = preload("res://ui/pages/patrons_token_kit.gd")
var _kit_token: Control = null
var _fgui_list: PatronsMainPage = null
var _fgui_detail: PatronsInfoPage = null
var _fgui_detail_hero: String = ""
# FGUI 详情页的「连续十次」勾选（原件 tenUpgradeItem 里的复选框），与手搓面板 BatchCheck 同语义
var _fgui_batch: bool = false
# 采集开关：FGUI 详情页调 collect_tab_items() 时置真，_fill_* 走到 _render_skill_tab 就只交货不画图
var _collect_mode: bool = false
var _collect_bucket: Array = []
const FGUI_JOBS: Dictionary = {"士": "士人", "农": "农人", "工": "工人", "商": "商人", "侠": "侠客"}
# 门客等级硬上限（模拟器实测：李白/白月初 765 级显示「已满级」，原作不再给升级按钮）
const MAX_HERO_LEVEL := 765


# 由 game_controller._ready 创建本模块时注入引用
func _init(p_c):
	c = p_c
	data = p_c.data
	# 子模块实例化（回传本页引用：共享状态/渲染件经 hp.xxx 访问）
	promo = preload("res://ui/pages/hero_panel_promo.gd").new(self)
	token = preload("res://ui/pages/hero_panel_token.gd").new(self)

# ============ 以下为原 game_controller.gd 搬迁函数（逻辑未改，仅根节点访问加了 c. 前缀） ============

# 懒建入口：首次进「门客」页才建壳，已建则只刷数据。
# 背景：门客立绘 69 张原图同步解码 ≈1.4s / 531 MB 显存，原先 _enter_game 无条件建一次，
# 而默认落地页是府邸 —— 等于每次进游戏都白付一次卡顿。
func ensure_hero_list():
	if USE_FGUI_PAGES:
		_ensure_fgui_list()
		return
	if _list_building:
		return   # 分帧补绑进行中：直接复用，避免重复进页触发全量重绑
	var built: Node = c.get_node_or_null("PageContainer/HeroPage/HeroScene")
	if built == null:
		generate_hero_list()
	else:
		update_hero_list()

func generate_hero_list():
	if USE_FGUI_PAGES:
		_ensure_fgui_list()
		return
	# 配置空兜底（原实现口径）
	if data._hero_configs.is_empty():
		print("警告：门客配置为空，尝试重新加载...")
		data._load_all_configs()
	# 宿主空壳由 controller 建；骨架场景每次重建（free 口径，防重进残留）
	var page = c.get_node("PageContainer/HeroPage")   # 结构硬校验：宿主缺失=报错（废兜底自愈口径）
	for child in page.get_children():
		child.free()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE)
	var inst: Control = HERO_SCENE.instantiate()
	page.add_child(inst)
	# 结构硬校验：缺件即中断，错误不静默
	var scroll := inst.get_node("HeroScroll") as ScrollContainer
	var grid := scroll.get_node("HeroGrid") as GridContainer
	var bar := inst.get_node("HeroFilterBar") as HBoxContainer
	# 页签接线（按钮名=跨文件契约；高亮初值走 _set_hero_career 统一入口）
	for career in ["", "士", "农", "工", "商", "侠"]:
		var key: String = "全部" if career == "" else career
		var b := bar.get_node("CareerBtn_" + key) as Button
		b.pressed.connect(_set_hero_career.bind(career))
		_hero_career_btns[career] = b
	bar.get_node("MythBtn").pressed.connect(func(): c._show_success_popup("神话门客后续版本开放", 0, "info"))
	# 卡片定高=滚动区高/3（一页最多 3 行，用户拍板口径）
	var zone_h := scroll.size.y
	if zone_h < 100:   # 首帧布局未就绪兜底（正常路径不触发）
		zone_h = page.size.y - 120
	_hero_card_h = int((zone_h - 24) / 3)
	# 先算好展示顺序（品质降序→实时赚速降序，未解锁按配置顺序殿后），再按顺序建卡：
	# 分帧建卡时新卡直接 append 就是正确位置，不用等全部建完再 move_child 重排。
	_refresh_hero_top_bar()   # 顺带把收入缓存建起来，排序只查表
	var ordered: Array = []   # [hero_id, locked]
	var unlocked: Array = []  # [hero_id, quality, income]
	for hid in data.heroes.keys():
		var id := str(hid)
		unlocked.append([id, int(data.heroes[hid].get("quality", 0)), data.get_hero_income(id)])
	unlocked.sort_custom(func(a, b):
		if a[1] != b[1]: return a[1] > b[1]
		return a[2] > b[2])
	for row in unlocked:
		ordered.append([str(row[0]), false])
	for cfg_id in data._hero_configs.keys():
		if not data.heroes.has(cfg_id):
			ordered.append([str(cfg_id), true])
	# 首屏同步建卡+绑定；其余分帧建卡并就地绑定
	# （旧实现在尾部还会 update_hero_list 全量重绑一次，等于双倍开销）
	_list_token += 1
	_pending_refresh = false
	var build_token := _list_token
	_list_building = true
	var first := mini(HERO_FIRST_BIND, ordered.size())
	for i in range(first):
		_spawn_hero_card(grid, str(ordered[i][0]), bool(ordered[i][1]))
	_bind_hero_cards(grid, 0, first)
	_set_hero_career(_hero_career)
	_build_hero_cards_deferred(grid, ordered, first, build_token)

# ============ FGUI 原件直载：门客列表（Patrons/Main）+ 详情（Patrons/Info） ============
# 口径（2026-11-04）：列表/卡片/详情全部是原作控件，本脚本只灌数据与接线；
# 手搓版 hero_page.tscn / hero_card.tscn 保留，USE_FGUI_PAGES=false 可回退对照。
func _ensure_fgui_list() -> void:
	var host: Control = c.get_node_or_null("PageContainer/HeroPage")
	if host == null:
		return
	if USE_KIT_LIST:
		_ensure_kit_list(host)
		return
	if _fgui_list == null or not is_instance_valid(_fgui_list) or _fgui_list.obj == null or _fgui_list.obj.node == null:
		for child in host.get_children():
			child.queue_free()
		_fgui_list = PatronsMainPage.new(c)
		if not _fgui_list.ensure_built(host, FguiPage.MODE_PAGE):
			_fgui_list = null
			push_error("HeroPage: FGUI 门客列表建失败（Patrons/Main）")
			return
	_fgui_list.bind_with(_fgui_list_payload())


# 零件库原生列表：首次建壳，之后只刷数据（同一份 payload，交互回调一致）
func _ensure_kit_list(host: Control) -> void:
	if _kit_list == null or not is_instance_valid(_kit_list):
		for child in host.get_children():
			child.queue_free()
		var page: Control = PatronsListKit.new()
		page.setup(c)
		page.open(host, _fgui_list_payload())
		_kit_list = page
		return
	_kit_list.open(host, _fgui_list_payload())


func _fgui_list_payload() -> Dictionary:
	var rows: Array = []
	# 已拥有 + 未解锁全都要列（原作 88 个门客全在列表里，未拥有的灰着，m04555）
	var ids: Array = []
	for hid in data.heroes.keys():
		ids.append(str(hid))
	for hid in data.get_all_hero_ids():
		if not data.heroes.has(hid):
			ids.append(str(hid))
	for id in ids:
		var cfg: Dictionary = data.get_hero_config(id)
		var owned: bool = data.heroes.has(id)
		var lv: int = int(data.heroes[id].get("level", 1)) if owned else int(cfg.get("level", 1))
		if owned:
			var copy_lv: int = data.talent_system.get_copy_level(id)
			if copy_lv > 0:
				lv = maxi(lv, copy_lv)
		rows.append({
			"id": id,
			"owned": owned,
			"name": str(cfg.get("name", id)),
			"level": lv,
			"quality": int(data.heroes[id].get("quality", cfg.get("quality", 0))) if owned else int(cfg.get("quality", 0)),
			"category": str(cfg.get("category", "")),
			"star": int(data.talent_system.get_star(id)) if owned else 0,
			"portrait": id,
			"income": data.get_hero_income(id) if owned else 0,
		})
	rows.sort_custom(func(a, b):
		if bool(a["owned"]) != bool(b["owned"]):
			return bool(a["owned"])
		if a["quality"] != b["quality"]:
			return a["quality"] > b["quality"]
		return a["income"] > b["income"])
	return {
		"heroes": rows,
		"total_income": data.get_heroes_total_income(),
		"on_pick": Callable(self, "_open_fgui_detail"),
	}


# 点卡 → 原作详情窗（Patrons/Info）。MODE_POPUP 自带变暗底，列表留作背景可见。
func _open_fgui_detail(hero_id: String) -> void:
	if USE_KIT_DETAIL:
		_open_kit_detail(hero_id)
		return
	if not data.heroes.has(hero_id):
		_on_locked_hero_clicked(hero_id)
		return
	current_hero_id = hero_id
	# 详情是原作整屏页：藏列表 + 藏顶栏/底栏（m01485「是个弹窗…还能看到后面的底部栏」）。
	# 原件整窗自带顶栏/底栏，露着我们手搓的会被看穿。
	_hide_chrome(true)
	# 整屏详情期间把整个页面容器藏掉：原件详情背景靠运行时皮肤图，本地缺图会透出手搓列表页
	var pc: Control = c.get_node_or_null("PageContainer")
	if pc != null:
		pc.visible = false
	_ensure_detail_backdrop()
	if _fgui_detail == null or not is_instance_valid(_fgui_detail) or _fgui_detail.obj == null:
		_fgui_detail = PatronsInfoPage.new(c)
		if not _fgui_detail.ensure_built(c, FguiPage.MODE_FULL):
			_fgui_detail = null
			_hide_chrome(false)
			push_error("HeroPage: FGUI 门客详情建失败（Patrons/Info）")
			return
	_fgui_detail_hero = hero_id
	_fgui_detail.bind_with(_fgui_detail_payload(hero_id))


# 零件库原生详情：首次建壳，之后只重灌数据（payload 与 FGUI 版完全同构）
func _open_kit_detail(hero_id: String) -> void:
	if not data.heroes.has(hero_id):
		_on_locked_hero_clicked(hero_id)
		return
	current_hero_id = hero_id
	_hide_chrome(true)
	var pc: Control = c.get_node_or_null("PageContainer")
	if pc != null:
		pc.visible = false
	_ensure_detail_backdrop()
	var payload: Dictionary = _fgui_detail_payload(hero_id)
	if _kit_detail == null or not is_instance_valid(_kit_detail):
		var page: Control = PatronsInfoKit.new()
		page.setup(c)
		page.open(c, payload)
		_kit_detail = page
	else:
		_kit_detail.open(_kit_detail.get_parent() as Control, payload)
	_fgui_detail_hero = hero_id


# 详情整屏时藏掉手搓顶栏/底栏，关闭时按原样恢复
var _chrome_saved: Dictionary = {}
func _hide_chrome(p_hide: bool) -> void:
	# Background/BottomNavBg 也在 c 上、且排在详情暗底之前（z 靠后），不一起藏会把 bg1 木屋背景整个盖掉
	var bars: Array = ["TopBar", "BottomNav", "Background", "BottomNavBg"]
	if p_hide:
		# 二次进入详情（上一页/下一页/换装回来）不能把「已隐藏」当原值存进 _chrome_saved，
		# 否则关闭后顶栏/底栏永远不回来（m04555「返回后底部栏消失了」）
		if _chrome_saved.is_empty():
			for bar_name in bars:
				if c.has_node(bar_name):
					_chrome_saved[bar_name] = (c.get_node(bar_name) as Control).visible
		for bar_name in bars:
			if c.has_node(bar_name):
				(c.get_node(bar_name) as Control).visible = false
	else:
		for bar_name in bars:
			if c.has_node(bar_name):
				var was_visible: bool = bool(_chrome_saved.get(bar_name, true))
				(c.get_node(bar_name) as Control).visible = was_visible
		_chrome_saved.clear()


# 详情整屏的暗木色底：原件靠运行时皮肤图铺满，本地缺图时必须自己垫一层，
# 否则会透出手搓列表页/底栏（m01485 用户点名的问题）。
const DETAIL_BG_PATH := "res://assets/ui/hero_detail_bg.png"


func _ensure_detail_backdrop() -> void:
	var bd: Control = c.get_node_or_null("HeroDetailBackdrop")
	if bd == null:
		var tex_rect := TextureRect.new()
		tex_rect.name = "HeroDetailBackdrop"
		var room_tex: Texture2D = _detail_bg_texture()
		if room_tex != null:
			# 原件木屋背景（大掌柜_assets/clean/backgrounds/newGui/Frame/bg1.png），cover 裁切铺满
			tex_rect.texture = room_tex
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		else:
			var grad := Gradient.new()
			grad.set_color(0, Color(0.22, 0.16, 0.11))
			grad.set_color(1, Color(0.06, 0.045, 0.035))
			var gt := GradientTexture2D.new()
			gt.gradient = grad
			gt.fill_from = Vector2(0, 0)
			gt.fill_to = Vector2(0.3, 1)
			gt.width = 16
			gt.height = 256
			tex_rect.texture = gt
			tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.add_child(tex_rect)
		bd = tex_rect
	bd.visible = true
	c.move_child(bd, 0)


# 详情页左右箭头：在已拥有的门客里前后翻（顺序 = 列表页同口径：品质降序 → 赚速降序）
# 未导入的 png 直读解码（编辑器没 import 也能显示，同 ui_package._decode_image_file 思路）
func _detail_bg_texture() -> Texture2D:
	if not FileAccess.file_exists(DETAIL_BG_PATH):
		return null
	var fh := FileAccess.open(DETAIL_BG_PATH, FileAccess.READ)
	if fh == null:
		return null
	var bytes := fh.get_buffer(fh.get_length())
	fh.close()
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	return ImageTexture.create_from_image(img)


func fgui_detail_nav(p_dir: int) -> void:
	if _fgui_detail_hero == "":
		return
	var ids: Array = []
	for hid in data.heroes.keys():
		ids.append(str(hid))
	ids.sort_custom(func(a, b): return data.get_hero_income(a) > data.get_hero_income(b))
	var idx: int = ids.find(_fgui_detail_hero)
	if idx < 0:
		return
	var nxt: int = clampi(idx + p_dir, 0, ids.size() - 1)
	if nxt == idx:
		return
	_open_fgui_detail(str(ids[nxt]))


# 信物：原件 Patrons/Token（750×1334 全屏页；m04673 第 4 条「要原作的」）
# 打开时把门客详情页藏起来但保留实例，关掉信物页再显回来（原作是详情页上覆盖一层）
var _fgui_token: PatronsTokenPage = null
func _open_fgui_token(hero_id: String) -> void:
	if USE_KIT_TOKEN:
		_open_kit_token(hero_id)
		return
	_set_detail_visible(false)
	if _fgui_token == null or not is_instance_valid(_fgui_token) or _fgui_token.obj == null:
		_fgui_token = PatronsTokenPage.new(c)
		if not _fgui_token.ensure_built(c, FguiPage.MODE_FULL):
			_fgui_token = null
			push_error("HeroPage: FGUI 信物页建失败（Patrons/Token）")
			return
	_fgui_token.bind_with({"hero_id": hero_id, "on_close": Callable(self, "_close_fgui_token")})


func _open_kit_token(hero_id: String) -> void:
	_set_detail_visible(false)
	if _kit_token == null or not is_instance_valid(_kit_token):
		_kit_token = PatronsTokenKit.new()
		_kit_token.setup(c)
	_kit_token.open(c, {"hero_id": hero_id, "on_close": Callable(self, "_close_fgui_token")})


func _close_fgui_token() -> void:
	if USE_KIT_TOKEN:
		if _kit_token != null and is_instance_valid(_kit_token):
			_kit_token.queue_free()
		_kit_token = null
		_set_detail_visible(true)
		return
	if _fgui_token != null and is_instance_valid(_fgui_token):
		_fgui_token.close()
	_fgui_token = null
	_set_detail_visible(true)


# 详情页（FGUI 版 / 零件库版）整页显隐：信物页盖在上面时用
func _set_detail_visible(p_vis: bool) -> void:
	if _fgui_detail != null and is_instance_valid(_fgui_detail) and _fgui_detail.obj != null:
		_fgui_detail.obj.node.visible = p_vis
	if _kit_detail != null and is_instance_valid(_kit_detail):
		_kit_detail.visible = p_vis


func _close_fgui_detail() -> void:
	_hide_chrome(false)
	if _fgui_token != null and is_instance_valid(_fgui_token):
		_fgui_token.close()
	_fgui_token = null
	if _kit_token != null and is_instance_valid(_kit_token):
		_kit_token.queue_free()
	_kit_token = null
	if _fgui_detail != null and is_instance_valid(_fgui_detail):
		_fgui_detail.close()
	_fgui_detail = null
	# 零件库版：直接销毁节点（它的 _on_close 回调就是本函数，不能再调 close 递归）
	if _kit_detail != null and is_instance_valid(_kit_detail):
		_kit_detail.queue_free()
	_kit_detail = null
	_fgui_detail_hero = ""
	current_hero_id = ""
	var pc: Control = c.get_node_or_null("PageContainer")
	if pc != null:
		pc.visible = true
	var bd: Control = c.get_node_or_null("HeroDetailBackdrop")
	if bd != null:
		bd.visible = false


func _fgui_detail_payload(hero_id: String) -> Dictionary:
	var cfg: Dictionary = data.get_hero_config(hero_id)
	var h = data.heroes.get(hero_id, {})
	var lv: int = int(h.get("level", 1))
	var copy_lv: int = data.talent_system.get_copy_level(hero_id)
	if copy_lv > 0:
		lv = maxi(lv, copy_lv)
	var cat := str(cfg.get("category", ""))
	var job: String = str(FGUI_JOBS.get(cat, cat))
	# 等级上限与 _get_level_up_cost 同口径（突破一次 +50 级）
	var lv_max: int = 50 + int(h.get("breakthrough_count", 0)) * 50
	# 珍兽/渔获/促织名（详情页四格圆图标下的名字，原作也是运行时填的）
	var beast_name := ""
	var beast_id := str(h.get("equipped_beast", ""))
	if beast_id != "":
		beast_name = str(data.beast_system.get_beast_config(beast_id).get("name", ""))
	var fish_id := str(data.fishing_system.get_hero_fish(hero_id))
	var fish_name: String = data.fishing_system.get_fish_name(fish_id) if fish_id != "" else ""
	var cricket_id := str(data.cuzhi_system.get_equipped_cricket(hero_id))
	var cricket_name: String = str(data.cuzhi_system.get_cricket_data(cricket_id).get("name", "")) if cricket_id != "" else ""
	# 晋升机制（赋诗/厨艺/摸金…）：原件右列上方那颗印章按钮的名字与图案都按它决定（m02190）
	var promo_info: Dictionary = h.get("promotion", {}) if h.get("promotion") is Dictionary else {}
	# 晋升入口种类（判定与 update_hero_panel 的 PromoBtn 同口径）：凤魁 > 简单晋升（服装一键）> 普通晋升
	# m02910 用户：「赋诗系统还没接入」——印章点了要真开既有面板，不能只弹「后续版本开放」
	var promo_kind := ""
	var sp_cfg: Dictionary = h.get("simple_promotion", {})
	var simple_ready: bool = false
	if not sp_cfg.is_empty():
		if sp_cfg.has("stages"):
			simple_ready = not data.hero_system.get_simple_promote_stage(hero_id).is_empty()
		else:
			simple_ready = int(h.get("quality", 0)) < int(sp_cfg.get("target_quality", 2))
	var fk_now: bool = data.hero_system.get_fengkui_id() == hero_id
	var fk_candidate: bool = (not fk_now) and data.hero_system.is_wuyan(hero_id) \
		and int(h.get("quality", 0)) == 2 and data.hero_system.get_fengkui_id() == ""
	if fk_now or fk_candidate:
		promo_kind = "fengkui"
	elif simple_ready:
		promo_kind = "simple"
	elif not promo_info.is_empty():
		promo_kind = "promotion"
	# 等级三态（原作口径，模拟器小舞 Lv100「修炼+突破」/李白 765「已满级」）：
	# 未到本次突破上限=升级；到了上限但没到 765=突破；765=已满级
	var need_break: bool = lv >= lv_max and lv < MAX_HERO_LEVEL
	var is_max_lv: bool = lv >= MAX_HERO_LEVEL
	# 珍兽四格装填时名条显示等级字（原作：兽「40级」/鱼「26阶」/促织「150级」/守护「229级」），空槽才显示分类名
	var beast_lv := ""
	if beast_id != "":
		beast_lv = "%d级" % int(data.beast_system.get_beast_level(beast_id, int(h.get("equipped_beast_index", 0))))
	var fish_lv: String = "%d阶" % int(data.fishing_system.get_fish_tier(fish_id)) if fish_id != "" else ""
	var cricket_lv: String = "%d级" % int(data.cuzhi_system.get_cricket_level(cricket_id)) if cricket_id != "" else ""
	var has_guardian: bool = int(h.get("quality", cfg.get("quality", 0))) >= 3
	var guardian_lv := ""
	if has_guardian:
		data.guardian_system.init_guardian(hero_id)
		guardian_lv = "%d级" % int(data.guardian_system.get_guardian(hero_id).get("level", 1))
	return {
		"hero_id": hero_id,
		"name": str(cfg.get("name", hero_id)),
		"portrait": hero_id,
		"quality": int(h.get("quality", cfg.get("quality", 0))),
		"star": int(data.talent_system.get_star(hero_id)),
		"level": str(lv),
		"level_max": str(lv_max),
		"is_max_level": is_max_lv,
		"need_break": need_break,
		"cost": str(_get_level_up_cost(h)),
		"income": data.get_hero_income(hero_id),
		"job": job,
		"qual": str(HeroData.get_total_aptitude(data, hero_id)),
		# 交情 = 酒馆交情经验（winery_system.get_bond_exp），原来错取了全局贡献（m02910「这交情对吗」）
		"friend": str(data.winery_system.get_bond_exp(hero_id)),
		"beast": beast_name,
		"fish": fish_name,
		"cricket": cricket_id,
		"cricket_name": cricket_name,
		"guardian": "",
		"beast_lv": beast_lv,
		"fish_lv": fish_lv,
		"cricket_lv": cricket_lv,
		"guardian_lv": guardian_lv,
		# 守护灵槽只有无双及以上门客才有（原件：孙膑/小舞只有三格）
		"has_guardian": has_guardian,
		"promotion": promo,
		"promo_kind": promo_kind,
		# 技能升级消耗行的库存（资质丹 / 百业经验），口径同手搓面板 _render_skill_tab
		"pills": int(data.items.get("aptitude_pill", 0)),
		"baiye": int(data.hero_system.get_baiye(hero_id)),
		"baiye_per_pill": int(data.hero_system.get_baiye_per_pill()),
		"use_baiye": _use_baiye,
		# 「连续十次」勾选态 + 见识库存（原件升级牌下方那行「拥有/需求」）
		"batch": _fgui_batch,
		"exp": int(data.items.get("experience", 0)),
		"on_close": Callable(self, "_close_fgui_detail"),
	}


# FGUI 详情页的消耗行勾选：只改开关，页面自己重画两行（不重建页面，免得点在自己身上被打断）
func fgui_set_use_baiye(p_use: bool) -> void:
	_use_baiye = p_use


# 升级是否走十连：FGUI 详情页开着时以页面勾选为准，否则读手搓面板的复选框（两处共用同一份消耗/实扣口径）
func _is_batch_on() -> bool:
	if _fgui_detail != null or (_kit_detail != null and is_instance_valid(_kit_detail)):
		return _fgui_batch
	if c.has_node("HeroPanel/RightArtBar/BatchCheck"):
		return c.get_node("HeroPanel/RightArtBar/BatchCheck").button_pressed
	return false


# FGUI 页面点「连续十次」：切开关后重绑详情（消耗数字、按钮文案都按新口径重算）
func fgui_toggle_batch() -> void:
	_fgui_batch = not _fgui_batch
	update_hero_panel()



# 取某个页签的完整条目（与手搓面板同一份构建代码，口径绝不跑偏——m01547 用户要求）。
# 手法：临时置 current_hero_id 走一遍 _fill_*，靠 _render_skill_tab 的采集分支把 items 拿回来。
func collect_tab_items(hero_id: String, tab_id: String) -> Array:
	if not data.heroes.has(hero_id):
		return []
	var prev_hero: String = current_hero_id
	current_hero_id = hero_id
	_collect_mode = true
	_collect_bucket = []
	var scratch := VBoxContainer.new()
	match tab_id:
		"skill": _fill_skill_tab(scratch)
		"shop": _fill_shop_tab(scratch)
		"costume": _fill_costume_tab(scratch)
		"halo": _fill_halo_tab(scratch)
	_collect_mode = false
	current_hero_id = prev_hero
	scratch.free()
	var out: Array = _collect_bucket
	_collect_bucket = []
	out.sort_custom(func(a, b): return (1 if a.get("is_max", false) else 0) < (1 if b.get("is_max", false) else 0))
	return out


# 建一张卡并接线（meta 在绑数据前就位；筛选态直接套用，分帧建卡也不会闪出错误职业）
func _spawn_hero_card(grid: GridContainer, hero_id: String, locked: bool) -> Button:
	var cell: Button = CARD_SCENE.instantiate()
	cell.custom_minimum_size.y = _hero_card_h
	cell.set_meta("hero_id", hero_id)
	cell.set_meta("locked", locked)
	grid.add_child(cell)   # 先入树触发 _ready（@onready 就位）
	# 【修】不能在建卡时按当时的 locked 写死回调：门客后来解锁了，卡片仍指向“锁定提示”，
	#       表现就是已解锁门客点不开详情、只弹“需要 VIP 解锁”。改为点击时按实时数据分流。
	cell.pressed.connect(_on_hero_card_pressed.bind(hero_id))
	cell.visible = (_hero_career == "" or str(data._hero_configs.get(hero_id, {}).get("category", "")) == _hero_career)
	return cell

# 同步绑定 [from, to) 区间；区间越界自动截断
func _bind_hero_cards(grid: GridContainer, from: int, to: int) -> void:
	var cells := grid.get_children()
	var end := mini(to, cells.size())
	for i in range(maxi(from, 0), end):
		var cell = cells[i]
		if not is_instance_valid(cell) or not cell.has_method("bind_data"):
			continue
		var hid := str(cell.get_meta("hero_id", ""))
		if hid == "":
			continue
		cell.bind_data(hid, data, not data.heroes.has(hid))

# 分帧建卡：每帧 HERO_CREATE_CHUNK 张，建完立即绑定；代次变化（重建/刷新）或场景失效即退出
func _build_hero_cards_deferred(grid: GridContainer, ordered: Array, from: int, build_token: int) -> void:
	var idx := from
	# 首帧先让出去：调用方（generate）已同步建好首屏，这里再同步跑一批会把耗时叠回同一帧
	await c.get_tree().process_frame
	while true:
		if build_token != _list_token:
			return   # 新一代构建已接管（_list_building 归它管，不能在这里清）
		if not is_instance_valid(grid):
			_list_building = false   # 场景被释放：必须复位，否则 ensure 会永远早退
			return
		if idx >= ordered.size():
			break
		var end := mini(idx + HERO_CREATE_CHUNK, ordered.size())
		for i in range(idx, end):
			var hero_id := str(ordered[i][0])
			var cell := _spawn_hero_card(grid, hero_id, bool(ordered[i][1]))
			if is_instance_valid(cell):
				cell.bind_data(hero_id, data, not data.heroes.has(hero_id))
		idx = end
		await c.get_tree().process_frame
	if build_token == _list_token:
		_list_building = false
		if _pending_refresh:
			_pending_refresh = false
			update_hero_list()   # 建卡期间数据变过：补一次全量绑定+重排

func _on_locked_hero_clicked(hero_id: String):
	var vip_level = data.get_hero_unlock_vip(hero_id)
	var cfg = data.get_hero_config(hero_id)
	var hero_name = cfg.get("name", "未知门客")
	c._show_unlock_hint("门客 " + hero_name, vip_level)

# 门客卡点击：按**实时**是否拥有分流（建卡时的 locked 只是建卡瞬间的快照，不可作为判定依据）
func _on_hero_card_pressed(hero_id: String):
	if data.heroes.has(hero_id):
		open_hero_detail(hero_id)
	else:
		_on_locked_hero_clicked(hero_id)

func open_hero_panel(hero_id: String):
	current_hero_id = hero_id
	current_skill_tab = "skill"   # 【v4】切换门客时标签重置回技能页，避免串数据误会
	_ensure_hero_panel_scene()   # 【第8批新增】首次打开时把场景旧面板替换为代码构建的全屏面板
	if c.has_node("HeroPanel"):
		c.open_popup(c.get_node("HeroPanel"))
		update_hero_panel()

func close_hero_panel():
	if USE_FGUI_PAGES:
		_close_fgui_detail()
		return
	c.close_popup()
	current_hero_id = ""
	update_hero_list()

# 【第8批新增】确保 HeroPanel 为代码构建的全屏版本
# 布局v3（2026-08-27 按手绘图重排）：
#   顶部居中：门客名 + 赚速/资质
#   左列：第1行 缘分；第2行 珍兽+渔获 并排（该行预留2个按钮位，后续扩展 x 依次+128）
#   右列：赋诗/晋升按钮（有才显示）在上，升级区在下，固定于技能栏上方
#   底部：全宽技能列表（资质/店铺技能）
# 所有子节点名与场景版一致，update_hero_panel 等逻辑零改动
func _ensure_hero_panel_scene():
	if c.has_node("HeroPanel") and c.get_node("HeroPanel").has_meta("scene_built"):
		return
	if c.has_node("HeroPanel"):
		var old_panel = c.get_node("HeroPanel")
		c.remove_child(old_panel)
		old_panel.free()
	var panel: Panel = HERO_PANEL_SCENE.instantiate()
	panel.set_meta("scene_built", true)
	c.add_child(panel)
	# 信号接线+tab_id meta（tscn 纯结构，接线归脚本；节点名=跨文件契约）
	panel.get_node("HeroCloseBtn").pressed.connect(close_hero_panel)
	panel.get_node("StatsBar/AttrInfoBtn").pressed.connect(_show_attr_breakdown)
	panel.get_node("RightArtBar/BatchCheck").toggled.connect(func(_on): update_hero_panel())
	panel.get_node("ShenfenBtn").pressed.connect(func(): c._show_success_popup("身份系统后续版本开放", 0, "info"))
	var tab_ids := {"TabSkill": "skill", "TabShop": "shop", "TabCostume": "costume", "TabAura": "halo"}
	for tab_name in tab_ids:
		var tab_btn := panel.get_node("SkillTabBar/" + tab_name) as Button
		tab_btn.set_meta("tab_id", tab_ids[tab_name])   # update 高亮按 meta 识别当前页
		tab_btn.pressed.connect(_on_skill_tab_clicked.bind(tab_ids[tab_name]))

func update_hero_panel():
	# 【改】2026-10-13 面板对账前先置脏收入缓存：根治"先刷面板、后随 update_all_ui 才置脏"的顺序病
	# （症状：升级后赚钱标签仍旧值，任意二次刷新才冒新值；30+ 处调用点统一在此兜底）
	HeroData.invalidate_income_cache()
	if USE_FGUI_PAGES:
		# 原件详情窗：重灌一次数据即可（不再重建手搓面板）
		if USE_KIT_DETAIL:
			if _kit_detail != null and is_instance_valid(_kit_detail) and _fgui_detail_hero != "":
				_kit_detail.open(_kit_detail.get_parent() as Control, _fgui_detail_payload(_fgui_detail_hero))
			return
		if _fgui_detail != null and is_instance_valid(_fgui_detail) and _fgui_detail_hero != "":
			_fgui_detail.bind_with(_fgui_detail_payload(_fgui_detail_hero))
		return
	if current_hero_id == "" or not data.heroes.has(current_hero_id): return
	var h = data.heroes[current_hero_id]
	var income = data.get_hero_income(current_hero_id)
	var total_aptitude = HeroData.get_total_aptitude(data, current_hero_id)   # 面板资质 = 总资质（含珍兽），与赚速同口径
	# 立绘底图（详情页全幅版；缺素材露面板底色）
	var panel = c.get_node("HeroPanel")
	# 设计稿 600×1067 等比缩放居中适配视口（编辑器手调=运行时所见，修"调了没用"根因）
	var vw_fit: Vector2 = c.get_viewport_rect().size
	var design := Vector2(600, 1067)
	panel.size = design
	var fit_s: float = min(vw_fit.x / design.x, vw_fit.y / design.y)
	panel.scale = Vector2(fit_s, fit_s)
	panel.position = (vw_fit - design * fit_s) * 0.5
	if panel.has_node("Portrait"):
		var art = panel.get_node("Portrait")
		art.texture = null
		# 【改】2026-10-13 穿戴优先：非默认穿戴且有服装图→显示服装，否则回落立绘
		var cos_p: String = data.costume_system.get_worn_cos_path(current_hero_id)
		if cos_p != "":
			art.texture = load(cos_p)
		else:
			var p_path := "res://assets/portraits/heroes/%s.png" % current_hero_id
			if ResourceLoader.exists(p_path):
				art.texture = load(p_path)
	var star_txt = data.talent_system.get_star_text(current_hero_id)
	# 【改】copy_max_level 持有者：显示有效等级=max(自身, 复制等级)，与赚钱口径一致
	var show_lv = int(h.level)
	var copy_lv = data.talent_system.get_copy_level(current_hero_id)
	if copy_lv > 0:
		show_lv = maxi(show_lv, copy_lv)
	# 品质竖签（档位词在 art 上）+ 门客名（品质色）+ 精进星
	var hero_q := int(h.get("quality", 0))
	if panel.has_node("BannerBox/HeroBanner"):
		var banner_path := "res://assets/heroes/banner_q%d.png" % hero_q
		if ResourceLoader.exists(banner_path):
			panel.get_node("BannerBox/HeroBanner").texture = load(banner_path)
	if panel.has_node("BannerBox/HeroName"):
		var name_lbl = panel.get_node("BannerBox/HeroName")
		var name_parts := PackedStringArray()
		for ch in str(h.name):
			name_parts.append(ch)
		name_lbl.text = "\n".join(name_parts)
		# 【改】2026-10-13 拍板二改：金字红签底太花，深棕红描边压不住→米白+近黑描边3px
		name_lbl.add_theme_color_override("font_color", Color(0.95, 0.91, 0.8))
		name_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.04))
		name_lbl.add_theme_constant_override("font_outline_size", 5)
	if panel.has_node("BannerBox/HeroStars"):
		panel.get_node("BannerBox/HeroStars").text = star_txt
	# 中央赚钱大数字（牌上"赚钱"二字为 art）
	if panel.has_node("IncomePlate/HeroIncome"):
		# 【改】2026-10-12 拍板：门客赚钱不取万/亿大数，精确个位+千分位逗号（仅此展示，全局 format_number 不动）
		var inc_str: String = "%d" % int(income)
		var inc_neg: bool = inc_str.begins_with("-")
		if inc_neg:
			inc_str = inc_str.substr(1)
		var inc_parts := PackedStringArray()
		while inc_str.length() > 3:
			inc_parts.insert(0, inc_str.right(3))
			inc_str = inc_str.left(inc_str.length() - 3)
		inc_parts.insert(0, inc_str)
		panel.get_node("IncomePlate/HeroIncome").text = ("-" if inc_neg else "") + ",".join(inc_parts)
	# 底部统计条（交情无数据字段，未上）
	if panel.has_node("StatsBar/StatLevel"):
		panel.get_node("StatsBar/StatLevel").text = "等级：%d" % show_lv
	if panel.has_node("StatsBar/StatJob"):
		panel.get_node("StatsBar/StatJob").text = "职业：%s" % str(h.category)
	if panel.has_node("StatsBar/StatApt"):
		panel.get_node("StatsBar/StatApt").text = "资质：%d" % total_aptitude
	# 清理旧布局（如果有）
	if c.has_node("HeroPanel/BeastInfoBox"):
		c.get_node("HeroPanel/BeastInfoBox").queue_free()
	
	# ========== 左列图文钮（壳在 hero_panel.tscn，只灌信号：换装/天赋/缘分）==========
	var beast_id = data.heroes[current_hero_id].get("equipped_beast", "")
	var beast_idx = data.heroes[current_hero_id].get("equipped_beast_index", 0)
	var cos_btn = c.get_node("HeroPanel/LeftBar/CostumeBtn")
	for conn in cos_btn.pressed.get_connections():
		cos_btn.pressed.disconnect(conn.callable)
	cos_btn.pressed.connect(c.costume_view.show_hero_costume_popup.bind(current_hero_id))
	var fate_btn = c.get_node("HeroPanel/LeftBar/FateBtn")
	for conn in fate_btn.pressed.get_connections():
		fate_btn.pressed.disconnect(conn.callable)
	fate_btn.pressed.connect(_on_fate_btn_clicked.bind(current_hero_id))
	var talent_btn = c.get_node("HeroPanel/LeftBar/TalentBtn")
	for conn in talent_btn.pressed.get_connections():
		talent_btn.pressed.disconnect(conn.callable)
	talent_btn.pressed.connect(_on_talent_btn_clicked)
	
	# ========== 系统位一排（圆槽壳在 tscn；信物/珍兽/渔获/促织/守护灵）==========
	var sys_row = c.get_node("HeroPanel/SysRow")
	var beast_slot = sys_row.get_node("SlotBeast")
	var beast_b = beast_slot.get_node("Btn")
	for conn in beast_b.pressed.get_connections():
		beast_b.pressed.disconnect(conn.callable)
	beast_b.text = "+"
	beast_slot.get_node("Btn/Icon").texture = null
	if beast_id != "":
		beast_b.text = ""
		beast_slot.get_node("Label").text = "%d级" % data.beast_system.get_beast_level(beast_id, beast_idx)
		beast_b.pressed.connect(_on_hero_beast_btn_clicked.bind(beast_id, beast_idx))
	else:
		beast_slot.get_node("Label").text = "珍兽"
		beast_b.pressed.connect(_show_beast_selector_for_hero)
	var fish_slot = sys_row.get_node("SlotFish")
	var fish_b = fish_slot.get_node("Btn")
	for conn in fish_b.pressed.get_connections():
		fish_b.pressed.disconnect(conn.callable)
	fish_b.text = "+"
	var equipped_fish = data.fishing_system.get_hero_fish(current_hero_id)
	fish_b.pressed.connect(c.show_view.bind("fish_equip", [current_hero_id]))
	if equipped_fish != "":
		fish_b.text = ""
		fish_slot.get_node("Label").text = "%d阶" % data.fishing_system.get_fish_tier(equipped_fish)
	else:
		fish_slot.get_node("Label").text = "渔获"
	var cuzhi_slot = sys_row.get_node("SlotCuzhi")
	var cuzhi_b = cuzhi_slot.get_node("Btn")
	for conn in cuzhi_b.pressed.get_connections():
		cuzhi_b.pressed.disconnect(conn.callable)
	cuzhi_b.text = "+"
	var equipped_cuzhi = data.cuzhi_system.get_equipped_cricket(current_hero_id)
	if equipped_cuzhi != "":
		var cuzhi_lv = data.cuzhi_system.get_equip_level(equipped_cuzhi)
		cuzhi_b.text = ""
		cuzhi_slot.get_node("Label").text = "%d级" % cuzhi_lv
	else:
		cuzhi_slot.get_node("Label").text = "促织"
	cuzhi_b.pressed.connect(_on_cuzhi_btn_clicked)
	var guardian_slot = sys_row.get_node("SlotGuardian")
	var guardian_b = guardian_slot.get_node("Btn")
	for conn in guardian_b.pressed.get_connections():
		guardian_b.pressed.disconnect(conn.callable)
	guardian_b.text = "+"
	guardian_slot.get_node("Btn/Icon").texture = null
	# 守护灵：无双档解锁（早先约定口径；卓越档李白本就不显示——口径问题先商量再动）
	var is_wushuang = h.get("quality", 0) == 3
	guardian_slot.visible = is_wushuang
	if is_wushuang:
		data.guardian_system.init_guardian(current_hero_id)
		var gs: Dictionary = data.guardian_system.get_guardian(current_hero_id)
		guardian_b.text = ""
		if ResourceLoader.exists("res://assets/heroes/icon_guardian.png"):
			guardian_slot.get_node("Btn/Icon").texture = load("res://assets/heroes/icon_guardian.png")
		guardian_slot.get_node("Label").text = "Lv.%d" % int(gs.get("level", 1))
		guardian_b.pressed.connect(_on_guardian_btn_clicked)
	else:
		guardian_slot.get_node("Label").text = "守护灵"
	# 【改】2026-10-13 拍板回归：四槽红笔刷名字签（图三素材，file 本就在 assets/heroes/slot_label.png）
	var slot_tag: StyleBoxTexture = null
	if ResourceLoader.exists("res://assets/heroes/slot_label.png"):
		slot_tag = StyleBoxTexture.new()
		slot_tag.texture = load("res://assets/heroes/slot_label.png")
		slot_tag.content_margin_left = 10
		slot_tag.content_margin_right = 10
	if slot_tag:
		for sl in [beast_slot, fish_slot, cuzhi_slot, guardian_slot]:
			var sl_lbl = sl.get_node("Label")
			sl_lbl.add_theme_stylebox_override("normal", slot_tag)
			sl_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	

	
	# 信物槽（tscn 壳；无信物隐藏槽位；李白专用信物剑图标）
	var token_slot2 = c.get_node("HeroPanel/TokenSlot")
	var token_b2 = token_slot2.get_node("Btn")
	for conn in token_b2.pressed.get_connections():
		token_b2.pressed.disconnect(conn.callable)
	token_b2.text = "+"
	token_slot2.get_node("Btn/Icon").texture = null
	if data.token_system.has_token(current_hero_id):
		var _t_cfg = data.token_system.get_token_cfg(current_hero_id)
		token_b2.text = ""
		# 有图标=无框（参考图口径：信物图标直接悬浮）
		var t_trans := StyleBoxFlat.new()
		t_trans.bg_color = Color(0, 0, 0, 0)
		for st_name in ["normal", "hover", "pressed", "focus"]:
			token_b2.add_theme_stylebox_override(st_name, t_trans)
		# 文件名去下划线对齐历史命名（li_bai→token_libai、wang_zhaojun→token_wangzhaojun）
		var token_icon_path := "res://assets/heroes/token_%s.png" % current_hero_id.replace("_", "")
		if ResourceLoader.exists(token_icon_path):
			token_slot2.get_node("Btn/Icon").texture = load(token_icon_path)
		token_slot2.visible = true
		token_b2.pressed.connect(token._on_token_btn_clicked)
	else:
		token_slot2.visible = false
	
	# 【v3新增】赋诗/晋升按钮（右列上方）：有晋升内容的门客才显示，点击弹窗升级
	# 【改】2026-09-24 服装一键晋升（simple_promotion，解鲁/四郎）：集齐任一已解锁服装→红点，点击直接晋升，晋升后按钮消失
	var promo_btn = c.get_node_or_null("HeroPanel/RightArtBar/PromoBtn")
	if promo_btn:
		for conn in promo_btn.pressed.get_connections():
			promo_btn.pressed.disconnect(conn.callable)
		var sp_cfg: Dictionary = h.get("simple_promotion", {})
		# 【改】2026-09-24 stages 道具分档（兰飞鸿）：还有未晋档位才显示；legacy 服装形式维持原判断
		var simple_ready: bool = false
		if not sp_cfg.is_empty():
			if sp_cfg.has("stages"):
				simple_ready = not data.hero_system.get_simple_promote_stage(current_hero_id).is_empty()
			else:
				simple_ready = int(h.get("quality", 0)) < int(sp_cfg.get("target_quality", 2))
		# 【新增】2026-09-25 凤魁（秦淮五艳）：选定前五人各出"凤魁"钮（确认选定）；选定后仅凤魁保留钮→凤魁页面
		var fk_now: bool = data.hero_system.get_fengkui_id() == current_hero_id
		var fk_candidate: bool = (not fk_now) and data.hero_system.is_wuyan(current_hero_id) \
			and int(h.get("quality", 0)) == 2 and data.hero_system.get_fengkui_id() == ""
		if fk_now or fk_candidate:
			promo_btn.text = "凤魁"
			promo_btn.visible = true
			var pp_fk = c.get_node("HeroPanel/RightArtBar/PromoPlate")
			pp_fk.visible = false
			var sty_fk := StyleBoxFlat.new()
			sty_fk.bg_color = Color(0, 0, 0, 0.55)
			sty_fk.set_corner_radius_all(8)
			for st_name in ["normal", "hover", "pressed"]:
				promo_btn.add_theme_stylebox_override(st_name, sty_fk)
			promo_btn.pressed.connect(promo._on_fengkui_btn_clicked)
		elif simple_ready or h.has("promotion"):
			# 字牌 art 自带玩法名（通用 plate_promo_<去下划线id>.png 查找见下），按钮仅作点击层
			promo_btn.text = ""
			promo_btn.visible = true
			var pp = c.get_node("HeroPanel/RightArtBar/PromoPlate")
			# 文件名去下划线对齐历史命名（li_bai→plate_promo_libai、wang_zhaojun→plate_promo_wangzhaojun）
			var plate_path := "res://assets/heroes/plate_promo_%s.png" % current_hero_id.replace("_", "")
			if ResourceLoader.exists(plate_path):
				pp.visible = true
				pp.texture = load(plate_path)
				for st_name in ["normal", "hover", "pressed"]:
					promo_btn.remove_theme_stylebox_override(st_name)
			else:
				pp.visible = false
				var sty_p := StyleBoxFlat.new()
				sty_p.bg_color = Color(0, 0, 0, 0.55)
				sty_p.set_corner_radius_all(8)
				for st_name in ["normal", "hover", "pressed"]:
					promo_btn.add_theme_stylebox_override(st_name, sty_p)
			# 红点：服装一键晋升条件满足才亮（● Label 节点查重复用，防 update_hero_panel 高频重入叠点）；赋诗分支维持原无红点
			var dot: Label = null
			for ch2 in promo_btn.get_children():
				if ch2 is Label and str(ch2.text) == "●":
					dot = ch2 as Label   # 【修】Node→Label 显式收窄（静态类型安全）
			if dot == null:
				dot = Label.new()
				dot.text = "●"
				promo_btn.add_child(dot)
			dot.visible = data.hero_system.can_simple_promote(current_hero_id) if simple_ready else false
			dot.anchor_left = 1.0
			dot.anchor_right = 1.0
			dot.anchor_top = 0.0
			dot.anchor_bottom = 0.0
			dot.offset_left = -18
			dot.offset_right = -2
			dot.offset_top = 2
			dot.offset_bottom = 18
			dot.add_theme_color_override("font_color", Color("#e74c3c"))
			dot.add_theme_font_size_override("font_size", 14)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if simple_ready:
				promo_btn.pressed.connect(promo._on_simple_promote_clicked)
			else:
				promo_btn.pressed.connect(promo._on_promo_btn_clicked)
		else:
			# 无晋升内容：留空（上方区域预留门客立绘位）
			promo_btn.visible = false
			c.get_node("HeroPanel/RightArtBar/PromoPlate").visible = false
	
	# ========== 升级区（右列下方；v3：消耗数字显示在按钮内部，不再用文本标签） ==========
	var art_bar = c.get_node("HeroPanel/RightArtBar")
	var max_lv = 50 + h.breakthrough_count * 50
	var need_bt = h.level >= max_lv
	var bt_cost = h.breakthrough_count * 10
	
	var lv_btn = art_bar.get_node("LevelUpBtn")
	var batch_check = art_bar.get_node("BatchCheck")
	
	# 【新增】copy_max_level 持有者：真实等级不用手动升（等级随全门客最高复制），整个升级区隐藏
	# （突破按钮一并隐藏：突破要求真实等级到节点 50+突破×50，复制档升不了级永远点不亮，留死按钮更糟）
	var is_copy_holder = data.talent_system.get_copy_level(current_hero_id) > 0
	# 【改】复制档（王昭君宁胡和议/花木兰替父从军等）：升级位改天赋名按钮，点击弹天赋详情（2026-09-24 用户拍板）
		# 升级/突破字牌切换：复制档隐藏牌给按钮半透明底，突破档换突破牌
	var lv_plate = art_bar.get_node("LevelPlate")
	if is_copy_holder:
		lv_plate.visible = false
		var sty_c := StyleBoxFlat.new()
		sty_c.bg_color = Color(0, 0, 0, 0.55)
		sty_c.set_corner_radius_all(8)
		for st_name in ["normal", "hover", "pressed"]:
			lv_btn.add_theme_stylebox_override(st_name, sty_c)
	elif need_bt:
		lv_plate.visible = true
		if ResourceLoader.exists("res://assets/heroes/plate_break.png"):
			lv_plate.texture = load("res://assets/heroes/plate_break.png")
		for st_name in ["normal", "hover", "pressed"]:
			lv_btn.remove_theme_stylebox_override(st_name)
	else:
		lv_plate.visible = true
		if ResourceLoader.exists("res://assets/heroes/plate_levelup.png"):
			lv_plate.texture = load("res://assets/heroes/plate_levelup.png")
		for st_name in ["normal", "hover", "pressed"]:
			lv_btn.remove_theme_stylebox_override(st_name)
	if is_copy_holder:
		batch_check.visible = false
		var ct: Dictionary = promo._get_copy_talent_info(current_hero_id)
		var talent_icon_path := "res://assets/skill_icons/%s.png" % str(ct.get("name", ""))
		if ResourceLoader.exists(talent_icon_path):
			lv_btn.text = ""
			lv_btn.icon = load(talent_icon_path)
			lv_btn.expand_icon = true
		else:
			lv_btn.text = ct.get("name", "天赋详情")
		lv_btn.visible = true
		lv_btn.disabled = false
		lv_btn.remove_theme_color_override("font_color")   # 【新增】批次②③④-B4：复用钮清掉升级/突破分支的消耗着色
		for conn in lv_btn.pressed.get_connections():
			lv_btn.pressed.disconnect(conn.callable)
		lv_btn.pressed.connect(promo._on_copy_talent_btn_clicked)
	elif need_bt:
		# 到达突破节点：按钮显示 突破+风雅颂数量，隐藏勾选框
		lv_btn.text = ""   # 突破字牌 art 自带词，消耗见下方见识
		# 【改】批次②③④-B9：按钮内嵌成本不适用统一消耗行，按 B6 边界保持整钮红绿
		lv_btn.add_theme_color_override("font_color", c._cost_color(int(data.items.get("fengyasong", 0)), int(bt_cost)))
		batch_check.visible = false
		#关闭升级
		if lv_btn.pressed.is_connected(on_hero_level_upgrade):
			lv_btn.pressed.disconnect(on_hero_level_upgrade)
		#连接突破
		if not lv_btn.pressed.is_connected(on_hero_breakthrough):
			lv_btn.pressed.connect(on_hero_breakthrough)
	else:
		# 【改】消耗数字交给统一函数：未勾选显示下一级消耗，勾选十连显示十连总价
		lv_btn.text = ""   # 升级字牌 art 自带词，消耗见下方见识
		# 【改】批次②③④-B9：按钮内嵌成本不适用统一消耗行，按 B6 边界保持整钮红绿
		lv_btn.add_theme_color_override("font_color", c._cost_color(int(data.items.get("experience", 0)), _get_level_up_cost(h)))
		batch_check.visible = true
		#关闭突破
		if lv_btn.pressed.is_connected(on_hero_breakthrough):
			lv_btn.pressed.disconnect(on_hero_breakthrough)
		#连接升级
		if not lv_btn.pressed.is_connected(on_hero_level_upgrade):
			lv_btn.pressed.connect(on_hero_level_upgrade)
	
	# 升级见识：拥有/消耗（升级牌下方独立显示，随十连勾选联动）
	if c.has_node("HeroPanel/RightArtBar/LevelUpInfo"):
		var lv_info = c.get_node("HeroPanel/RightArtBar/LevelUpInfo")
		# 复制档（王昭君）天赋直接复制等级，无需升级，见识行整体隐藏；须显式关，否则切门客残留
		lv_info.visible = not is_copy_holder
		if not is_copy_holder:
			var own_exp: int = int(data.items.get("experience", 0))
			var need_exp: int = _get_level_up_cost(h)
			lv_info.text = "见识：%s/%s" % [c.format_number(own_exp), c.format_number(need_exp)]
			lv_info.add_theme_color_override("font_color", c._cost_color(own_exp, need_exp))
			# 【改】2026-10-13 拍板：见识黑底贴身——按文本实宽收紧标签、居中于升级牌（牌心 x≈63），黑底不延长
			var lv_f: Font = lv_info.get_theme_font("font", "Label")
			var lv_sz: int = lv_info.get_theme_font_size("font_size", "Label")
			var lv_w: float = lv_f.get_string_size(lv_info.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lv_sz).x + 16
			lv_info.size.x = lv_w
			lv_info.position.x = 63.0 - lv_w / 2.0
	if not c.has_node("HeroPanel/ScrollContainer/SkillList"): return
	var list = c.get_node("HeroPanel/ScrollContainer/SkillList")
	
	# 清空
	for child in list.get_children():
		child.queue_free()
	
	# 【v4】按当前标签页填充列表（资质/店铺技能行移入独立填充函数，便于扩展服装/光环页）
	match current_skill_tab:
		"skill":
			_fill_skill_tab(list)
		"shop":
			_fill_shop_tab(list)
		"costume":
			_fill_costume_tab(list)   # 【服装系统】服装技能页
		"halo":
			_fill_halo_tab(list)      # 【服装系统】服装光环页
		_:
			# 预留占位（新标签页用）
			_fill_placeholder_tab(list)
	# 标签按钮高亮：全部深棕字；选中=纸黄变亮（不再金字）
	var tab_bar = c.get_node("HeroPanel").get_node_or_null("SkillTabBar")
	if tab_bar:
		for tab_btn in tab_bar.get_children():
			for cname in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				tab_btn.add_theme_color_override(cname, Color(0.25, 0.18, 0.1))
			var tab_sty := StyleBoxFlat.new()
			if tab_btn.get_meta("tab_id", "") == current_skill_tab:
				tab_sty.bg_color = Color(0.97, 0.91, 0.76)   # 选中变亮
			else:
				tab_sty.bg_color = Color(0.88, 0.81, 0.64)   # 纸黄（同 tscn paper_sty）
			tab_sty.border_color = Color(0.6, 0.5, 0.35)
			tab_sty.set_border_width_all(1)
			tab_sty.set_corner_radius_all(4)
			for st in ["normal", "hover", "pressed", "focus"]:
				tab_btn.add_theme_stylebox_override(st, tab_sty)

func on_hero_level_upgrade():
	# 十连开关统一走 _is_batch_on()：FGUI 详情页的「连续十次」勾选也生效（原来只认手搓面板的复选框）
	var batch: bool = _is_batch_on()
	
	var upgraded = data.upgrade_hero_level(current_hero_id, batch)
	if upgraded > 0:
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup("见识不足", 0.0, "warn")   # 【新增】批次②③④-B4：升级失败反馈（门客升级耗见识）   # 【改】飘字退休→warn 弹窗

# 【新增】升级按钮文本：未勾选十连显示下一级消耗；勾选十连显示接下来最多10级（不超突破上限）的总消耗
# 【改】批次②③④-B4：消耗数值拆出 _get_level_up_cost，按钮文本与批次③着色共用同一口径
func _get_level_up_btn_text(h) -> String:
	var cost: int = _get_level_up_cost(h)
	if _is_batch_on():
		return "十连\n%d" % cost
	return "升级\n%d" % cost

# 升级消耗：单级=ceil(900×1.0158^lv)；十连=接下来最多10级（不超突破上限）逐级累加（每级×10）
# 十连每级×10 与 hero_system.upgrade_hero_level 实扣口径一致（2026-09-26 用户拍板：实扣对齐显示）
func _get_level_up_cost(h) -> int:
	if not _is_batch_on():
		return int(ceil(900 * pow(1.0158, h.level)))
	var max_lv = 50 + h.breakthrough_count * 50
	var total = 0
	for lv in range(h.level, min(h.level + 10, max_lv)):
		total += int(ceil(900 * pow(1.0158, lv))) * 10
	return total

func on_hero_breakthrough():
	if data.breakthrough_hero(current_hero_id):
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup("风雅颂不足", 0.0, "warn")   # 【新增】批次②③④-B4：突破失败反馈   # 【改】飘字退休→warn 弹窗

func _on_hero_beast_btn_clicked(beast_id: String, beast_idx: int):
	var panel = c._create_base_popup("珍兽操作", Vector2(360, 240), Vector2(396, 200))
	panel.name = "BeastActionPanel"
	
	var vbox = panel.get_child(0)
	
	var replace_btn = Button.new()
	replace_btn.text = "替换珍兽"
	replace_btn.pressed.connect(func():
		c._safe_close("BeastActionPanel")
		_show_beast_selector_for_hero()
	)
	vbox.add_child(replace_btn)
	
	var detail_btn = Button.new()
	detail_btn.text = "培养珍兽"
	detail_btn.pressed.connect(func():
		c._safe_close("BeastActionPanel")
		c.open_beast_detail(beast_id, beast_idx)
	)
	vbox.add_child(detail_btn)
	
	var unequip_btn = Button.new()
	unequip_btn.text = "卸下珍兽"
	unequip_btn.pressed.connect(func():
		data.unequip_beast(current_hero_id)
		c._safe_close("BeastActionPanel")
		update_hero_panel()
		c.update_all_ui()
	)
	vbox.add_child(unequip_btn)
	# 【新增】2026-09-24 绑定兽（魅影兔）：隐藏替换/卸下按钮，只留培养（用户拍板）
	if data.get_beast_config(beast_id).get("locked", false):
		replace_btn.visible = false
		unequip_btn.visible = false
	
	
	c.add_child(panel)

func _show_beast_selector_for_hero():
	if current_hero_id == "": return
	
	var panel = c._create_base_popup("选择珍兽装备", Vector2(460, 400), Vector2(346, 120))
	panel.name = "BeastSelectForHero"
	var vbox = panel.get_child(0)
	
	var list: VBoxContainer = c.popup_scroll(vbox)
	list.custom_minimum_size = Vector2(440, 280)   # 列表固定显示高度（组件滚动区默认无下限高）
	
	var has_beast = false
	for beast_id in data.beasts.keys():
		var cfg = data.get_beast_config(beast_id)
		var count = data.get_beast_instance_count(beast_id)
		for i in range(count):
			var instance = data.get_beast_instance(beast_id, i)
			if instance == null: continue
			var btn = Button.new()
			# 【修】手机端：按钮默认 STOP 拦截触摸滚动，改 PASS 让滑动事件穿透到 ScrollContainer
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			var apt = data.get_beast_aptitude(beast_id, i)
			var bonus = data.get_beast_skill_bonus(beast_id, i) + data.get_beast_aura_bonus(beast_id, i)
			
			var equipped_hero = instance.get("equipped_hero", "")
			var status = ""
			if equipped_hero == current_hero_id:
				status = " [当前装备]"
				btn.disabled = true
			elif equipped_hero != "" and data.heroes.has(equipped_hero):
				status = " [%s已装备]" % data.heroes[equipped_hero].name
			# 【新增】2026-09-24 绑定兽双向锁死：非小舞门客不可选魅影兔；小舞已带绑定兽不可再选其他兽
			if cfg.get("locked", false) and str(cfg.get("bound_hero", "")) != current_hero_id:
				status = " [小舞专属]"
				btn.disabled = true
			elif data.heroes[current_hero_id].get("equipped_beast", "") != "" and data.get_beast_config(data.heroes[current_hero_id].get("equipped_beast", "")).get("locked", false):
				status = " [专属绑定]"
				btn.disabled = true
			
			# 【改】2026-09-24 绑定兽显示形态名+有效等级
			btn.text = "【%s】Lv.%d 资质+%d 加成+%.0f%%%s" % [data.beast_system.get_beast_display_name(beast_id), data.beast_system.get_beast_level(beast_id, i), apt, bonus * 100, status]
			
			if not btn.disabled:
				btn.pressed.connect(_on_equip_beast_to_hero.bind(beast_id, i))
			list.add_child(btn)
			has_beast = true
	
	if not has_beast:
		var empty = Label.new()
		empty.text = "暂无可装备珍兽"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	
	
	c.add_child(panel)

# 渔获槽（原件 fishItem）：项目原本没有「给门客挑鱼」的入口（垂钓只在闯荡页里），
# 四槽要求可点（m03910）⇒ 按珍兽选择器同一套写法补一个
func _show_fish_selector_for_hero():
	if current_hero_id == "": return
	var panel = c._create_base_popup("选择渔获装备", Vector2(460, 460), Vector2(346, 120))
	panel.name = "FishSelectForHero"
	var vbox = panel.get_child(0)
	var list: VBoxContainer = c.popup_scroll(vbox)
	list.custom_minimum_size = Vector2(440, 300)
	var fs = data.fishing_system
	var cur_fish: String = fs.get_hero_fish(current_hero_id)
	var has_any := false
	for fid in data.fishing_storage.keys():
		var sid := str(fid)
		if int(data.fishing_storage[fid]) <= 0: continue
		if not fs.is_fish_equippable(sid): continue
		var btn := Button.new()
		# 手机端：按钮默认 STOP 会拦掉滚动，改 PASS 让手势穿透到 ScrollContainer
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var holder: String = fs.get_fish_equipped_hero(sid)
		var status := ""
		if sid == cur_fish:
			status = " [当前装备]"
		elif holder != "" and data.heroes.has(holder):
			status = " [%s已装备]" % data.heroes[holder].name
		btn.text = "【%s】%d阶%s" % [fs.get_fish_name(sid), fs.get_fish_tier(sid), status]
		btn.pressed.connect(_on_equip_fish_to_hero.bind(sid))
		list.add_child(btn)
		has_any = true
	if not has_any:
		var empty := Label.new()
		empty.text = "仓库暂无可装备渔获（去「闯荡-垂钓」）"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	if cur_fish != "":
		var un := Button.new()
		un.text = "卸下当前渔获"
		un.pressed.connect(func():
			data.fishing_system.unequip_fish(current_hero_id)
			c._safe_close("FishSelectForHero")
			update_hero_panel()
			c.update_all_ui())
		vbox.add_child(un)
	c.add_child(panel)


func _on_equip_fish_to_hero(p_fish_id: String) -> void:
	var res: Dictionary = data.fishing_system.equip_fish(current_hero_id, p_fish_id)
	if not bool(res.get("ok", false)):
		c._show_success_popup(str(res.get("reason", "无法装备")), 0.0, "warn")
		return
	c._safe_close("FishSelectForHero")
	update_hero_panel()
	c.update_all_ui()


func _on_equip_beast_to_hero(beast_id: String, index: int):
	data.equip_beast(current_hero_id, beast_id, index)
	c._safe_close("BeastSelectForHero")
	update_hero_panel()
	c.update_all_ui()

func _on_hero_unequip_beast():
	data.unequip_beast(current_hero_id)
	update_hero_panel()
	c.update_all_ui()

# 【改】升级资质技能（勾选「百业经验」时从该门客个人池抵扣，每级=300×每级丹数；否则吃资质丹）
# 【第35节】bulk 语义=升级10次：最多10级，资源/上限不够时升剩余可升级数
func on_aptitude_skill_upgrade(skill_index: int, mode: String = "single"):
	if current_hero_id == "" or not data.heroes.has(current_hero_id): return
	var hero = data.heroes[current_hero_id]
	var skill = hero.aptitude_skills[skill_index]
	# 勋章初始技能上限=读取式叠加：存档存基础上限，升级判定与显示读时加三玩法勋章聚合加成（2026-10-02 用户拍板接入）
	var cap_max: int = int(skill.max_level) + data.get_initial_skill_cap_bonus()

	# 已满级
	if skill.level >= cap_max:
		return

	# 【新增】2026-09-25 极·XX之道：技能带 cost_item 只吃对应职业之道书（不吃资质丹/百业经验）
	if skill.has("cost_item") and str(skill.get("cost_item", "")) != "":
		var book_id: String = str(skill.get("cost_item", ""))
		var cost_num: int = int(skill.get("cost_num", 300))
		var stock: int = int(data.items.get(book_id, 0))
		var can_up: int = 1 if mode == "single" else min(mini(floori(stock / float(cost_num)), cap_max - skill.level), 10)
		if can_up > 0:
			data.items[book_id] = stock - can_up * cost_num
			skill.level += can_up
			update_hero_panel()
			c.update_all_ui()
			c.update_bag_list()
		else:
			c._show_success_popup("%s不足" % str(data.ITEM_CONFIG.get(book_id, {}).get("name", book_id)), 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗
		return

	var cost_per_level = int(skill.get("aptitude_per_level", 1))  # 每级固定消耗=每级加的资质数
	var remaining = cap_max - skill.level
	var levels_to_upgrade: int = 1 if mode == "single" else 0

	# 百业经验抵扣路径：池够升多少升多少（single=1级，bulk 封顶10级）
	if _use_baiye:
		var baiye_per_level: int = cost_per_level * data.hero_system.get_baiye_per_pill()
		if mode != "single":
			levels_to_upgrade = min(mini(floori(data.hero_system.get_baiye(current_hero_id) / float(baiye_per_level)), remaining), 10)
		if levels_to_upgrade > 0 and data.hero_system.spend_baiye_for_pills(current_hero_id, levels_to_upgrade * cost_per_level):
			skill.level += levels_to_upgrade
			update_hero_panel()
			c.update_all_ui()
			c.update_bag_list()
		else:
			c._show_success_popup("百业经验不足", 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗
		return

	var pill_count = data.items.get("aptitude_pill", 0)
	if pill_count < cost_per_level:
		c._show_success_popup("资质丹不足", 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗
		return

	if mode == "single":
		levels_to_upgrade = 1
	else:  # bulk=升级10次：按每级N丹折算可升级数（float 除法防整数除法告警）
		levels_to_upgrade = min(mini(floori(pill_count / float(cost_per_level)), remaining), 10)

	if levels_to_upgrade > 0:
		data.items.aptitude_pill -= levels_to_upgrade * cost_per_level  # 扣 级数×每级N丹
		skill.level += levels_to_upgrade
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()

func on_shop_skill_upgrade(skill_index: int, mode: String = "single"):
	if data.upgrade_hero_shop_skill(current_hero_id, skill_index, mode):
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup("算盘不足", 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗

# 【新增】钱庄财源广进升级（独立技能，走筹算值；single=升1级，bulk=筹算值够升多少升多少）
func on_shop_skill_chousuan_upgrade(mode: String = "single"):
	if data.bank_system.upgrade_caiyuan_skill(current_hero_id, mode):
		update_hero_panel()
		c.update_all_ui()   # 店铺技能加成↑ → 派遣赚速/全局赚速飘字
		c.update_bag_list()
	else:
		c._show_success_popup("筹算值不足", 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗

# 【新增】虫师副业技能升级（促织园体系走 cuzhi_system；single=升1级，bulk=升级10次）
# 【第35节】支持百业经验抵扣（勾选状态共享 _use_baiye）
func on_side_skill_upgrade(skill_idx: int, mode: String = "single"):
	if data.cuzhi_system.upgrade_side_skill(current_hero_id, skill_idx, mode == "bulk", _use_baiye):
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup("百业经验不足" if _use_baiye else "资质丹不足", 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗

# 【新增】副业资质技能升级（side_skill_system；single=升1级，bulk=升级10次）【第35节】
func on_side_sys_upgrade(key: String, mode: String = "single"):
	if data.side_skill_system.upgrade(current_hero_id, key, mode) > 0:
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		# 【新增】批次②③④-B4：失败反馈（按该技能自身货币名提示，不写模糊文案）
		for r in data.side_skill_system.get_hero_skill_rows(current_hero_id):
			if str(r["key"]) == key:
				c._show_success_popup("%s不足" % str(r["currency"]), 0.0, "warn")   # 【改】飘字退休→warn 弹窗
				break

func open_hero_detail(hero_id: String):
	open_hero_panel(hero_id)

func update_hero_list():
	if USE_FGUI_PAGES:
		if USE_KIT_LIST:
			if _kit_list != null and is_instance_valid(_kit_list):
				_kit_list.open(_kit_list.get_parent() as Control, _fgui_list_payload())
			return
		if _fgui_list != null and is_instance_valid(_fgui_list) and _fgui_list.obj != null:
			_fgui_list.bind_with(_fgui_list_payload())
		return
	# 分帧建卡未完成：不能在这里取消构建（会漏掉后半段卡片，列表永远不完整），
	# 先记一笔，等建完由 _build_hero_cards_deferred 统一全量刷新一次。
	if _list_building:
		_pending_refresh = true
		return
	_pending_refresh = false
	var grid: GridContainer = c.get_node_or_null("PageContainer/HeroPage/HeroScene/HeroScroll/HeroGrid")
	if grid == null:
		return
	_refresh_hero_top_bar()
	for cell in grid.get_children():
		if not cell.has_method("bind_data"):
			continue
		var hid := str(cell.get_meta("hero_id", ""))
		if hid == "":
			# 兼容旧卡：早期版本靠节点名承载 hero_id
			hid = str(cell.name).replace("_hero_locked", "").replace("_hero", "")
			if hid == "":
				continue
			cell.set_meta("hero_id", hid)
		cell.bind_data(hid, data, not data.heroes.has(hid))
	_sort_hero_grid(grid)
	_apply_hero_filter()   # 刷新后保持当前职业页签（原实现只在 generate 尾部套筛选）

func _sort_hero_grid(grid):
	var unlocked = []   # 已解锁：[cell, 品质, 实时赚速]
	var locked = []     # 未解锁VIP门客：保持原相对顺序
	for cell in grid.get_children():
		if not cell is Button: continue
		# 【修】优先用 bind_data 写的 meta：卡片节点名是 HeroCard/@Button@N，不含 hero_id，
		# 旧实现按名字解析导致所有卡都被判成"未解锁"，品质/赚速排序从未真正生效。
		var hero_id := str(cell.get_meta("hero_id", ""))
		if hero_id == "":
			hero_id = str(cell.name).replace("_hero_locked", "").replace("_hero", "")
		if data.heroes.has(hero_id):
			var h: Dictionary = data.heroes[hero_id]
			unlocked.append([cell, int(h.get("quality", 0)), data.get_hero_income(hero_id)])
		else:
			locked.append(cell)
	# 【改】2026-09-24 排序口径：品质降序优先，同品质按实时赚速降序
	unlocked.sort_custom(func(a, b):
		if a[1] != b[1]: return a[1] > b[1]
		return a[2] > b[2])
	# 用 move_child 原位重排：先排已解锁，未解锁依次排到末尾（不销毁重建，保留卡片信号连接）
	# 【性能】先比对目标顺序，已一致就完全不动：move_child 每次都会触发容器重排，
	# 109 张卡即使顺序没变也要付 ~20ms；重进页面绝大多数情况顺序不变。
	var target: Array = []
	for pair in unlocked:
		target.append(pair[0])
	for cell in locked:
		target.append(cell)
	var current: Array = grid.get_children()
	var same: bool = current.size() == target.size()
	if same:
		for i in range(target.size()):
			if current[i] != target[i]:
				same = false
				break
	if same:
		return
	for i in range(target.size()):
		grid.move_child(target[i], i)

# 【新增】获取指定门客的全部缘分挚友id（friends.json 中 bound_heroes 数组包含该门客的挚友）
func _get_fate_friends(hero_id: String) -> Array:
	var result = []
	for fid in data.get_all_friend_ids():
		var cfg = data.get_friend_config(fid)
		if cfg.get("bound_heroes", []).has(hero_id):
			result.append(fid)
	return result

# 【新增】缘分按钮点击：弹窗列出该门客全部缘分挚友
# 已拥有=金色（带友好度）；未拥有=灰色默认色，附获取途径（VIP解锁 / 游历好感进度 / 仅显示未拥有）
func _on_fate_btn_clicked(hero_id: String):
	var fate_ids = _get_fate_friends(hero_id)
	if fate_ids.is_empty():
		c._show_success_popup("该门客没有缘分挚友", 0.0, "warn")   # 【改】飘字退休→warn 弹窗
		return
	var popup = c._create_base_popup("缘分挚友", Vector2(420, 400), Vector2(366, 120))
	popup.name = "FatePopup"
	var vb = popup.get_child(0)
	# 列表可滚动，挚友多时不超窗
	var list: VBoxContainer = c.popup_scroll(vb)
	list.custom_minimum_size = Vector2(0, 280)   # 列表固定显示高度（组件滚动区默认无下限高）
	for fid in fate_ids:
		var cfg = data.get_friend_config(fid)
		var lbl = Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if data.friends.has(fid):
			# 已拥有：点亮态（金→达标绿，纸面金字不可读）+ 当前友好度
			lbl.text = "【%s】已拥有（友好%d）" % [cfg.get("name", fid), data.friends[fid].friendly]
			lbl.add_theme_color_override("font_color", UiHelpers.PAPER_OK)
		else:
			# 未拥有：按获取途径显示提示（VIP解锁 > 游历好感 > 仅标未拥有）
			var vip_lv = data.get_friend_unlock_vip(fid)
			if vip_lv > 0:
				lbl.text = "【%s】未拥有（VIP%d解锁）" % [cfg.get("name", fid), vip_lv]
			elif data.TRAVEL_AFFECTION.has(fid):
				lbl.text = "【%s】未拥有（游历好感%d/%d）" % [cfg.get("name", fid), data.friend_affection.get(fid, 0), data.TRAVEL_AFFECTION[fid]]
			else:
				lbl.text = "【%s】未拥有" % cfg.get("name", fid)
		list.add_child(lbl)
	c.add_child(popup)

# 【v4新增】技能栏标签点击：记录当前标签页并刷新面板
func _on_skill_tab_clicked(tab_id: String):
	current_skill_tab = tab_id
	update_hero_panel()

# ============ 【第35节】技能栏统一框架：按钮排 + 详情区 ============
# 条目结构：{name, stars, is_max, info, pill(每级资质丹消耗,>0出抵扣勾选框对),
#           own_name+own=[消耗,库存](单一勾选框文案与数值，只用自身货币的技能),
#           on_single/on_bulk(Callable，构建时预绑定参数与模式，按钮直连)}

# 星级行：星级=每级增加的资质（非资质类技能默认1星）；最多显示5颗，超出部分从最左边开始变红
func _build_star_row(stars: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	var shown: int = clampi(stars, 1, 5)
	var overflow: int = maxi(stars - 5, 0)
	for i in range(shown):
		var star := Label.new()
		star.text = "★"
		star.add_theme_font_size_override("font_size", 11)
		if i < overflow:
			star.add_theme_color_override("font_color", Color(0.85, 0.15, 0.1))   # 溢出星级：红（米色底保对比）
			star.add_theme_color_override("font_outline_color", Color(0.4, 0.28, 0.12))
			star.add_theme_constant_override("font_outline_size", 1)
		else:
			star.add_theme_color_override("font_color", Color(1, 0.71, 0.02))   # 亮黄（替换偏暗的金）
			star.add_theme_color_override("font_outline_color", Color(0.4, 0.28, 0.12))
			star.add_theme_constant_override("font_outline_size", 1)
		box.add_child(star)
	return box

# 技能按钮：矩形，上=技能名，下=星级；已满级金色边框，选中蓝色边框
# 技能按钮：矩形，上=技能名，下=星级；已满级金色边框，选中蓝色边框
# 【图标化】有图标时上图标（TextureRect 子节点定绘制区，绕开 Button.icon 渲染尺寸不可靠问题）；
# 缺图回落品质色圆点（服装词条图标按服装名.png 命名，2026-10-17 拍板，缺图不得崩）
# 技能按钮：圆形图标钮（2026-10-14 用户按参考图二拍板）——图标即按钮本体，星数压圆底内缘，不显示名字；
# 选中=白光环、满级=金光环（halo 压图标下层露 3px 边）；缺图回落品质色圆底；全程显式 anchor/offset，不碰 preset
func _build_skill_button(_sname: String, stars: int, is_max: bool, is_sel: bool, on_click: Callable, icon_tex: Texture2D = null, qual: String = "") -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(60, 64)
	btn.mouse_filter = Control.MOUSE_FILTER_PASS   # 穿透触摸滑动
	var transparent := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", transparent)
	btn.add_theme_stylebox_override("hover", transparent)
	btn.add_theme_stylebox_override("pressed", transparent)
	btn.add_theme_stylebox_override("focus", transparent)
	# 光环：选中白 / 满级金（同时满足=选中白优先），直径 60 居中露 1px（拍板：肉眼可见即可）
	if is_sel or is_max:
		var halo := Panel.new()
		var hs := StyleBoxFlat.new()
		if is_sel:
			hs.bg_color = Color(1, 1, 1)
		else:
			hs.bg_color = Color("#ffd700")
		hs.set_corner_radius_all(30)
		halo.add_theme_stylebox_override("panel", hs)
		halo.anchor_left = 0.5
		halo.anchor_top = 0.5
		halo.anchor_right = 0.5
		halo.anchor_bottom = 0.5
		halo.offset_left = -30
		halo.offset_top = -30
		halo.offset_right = 30
		halo.offset_bottom = 30
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(halo)
	# 图标圆 58 与光环严格同心（修歪：上一版图标中心偏上2px致露边不均）；缺图=品质色圆底 50
	if icon_tex != null:
		var icon_tr := TextureRect.new()
		icon_tr.texture = icon_tex
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tr.anchor_left = 0.5
		icon_tr.anchor_top = 0.5
		icon_tr.anchor_right = 0.5
		icon_tr.anchor_bottom = 0.5
		icon_tr.offset_left = -29
		icon_tr.offset_top = -29
		icon_tr.offset_right = 29
		icon_tr.offset_bottom = 29
		icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon_tr)
	elif qual != "":
		var disc := Panel.new()
		var ds := StyleBoxFlat.new()
		ds.bg_color = _skill_qual_color(qual)
		ds.set_corner_radius_all(25)
		disc.add_theme_stylebox_override("panel", ds)
		disc.anchor_left = 0.5
		disc.anchor_top = 0.5
		disc.anchor_right = 0.5
		disc.anchor_bottom = 0.5
		disc.offset_left = -25
		disc.offset_top = -25
		disc.offset_right = 25
		disc.offset_bottom = 25
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(disc)
	# 星数压圆底内缘（最上层后挂）；等级语义全在星级里，名字只进详情区
	var star_wrap := Control.new()
	star_wrap.anchor_left = 0.0
	star_wrap.anchor_top = 0.0
	star_wrap.anchor_right = 1.0
	star_wrap.anchor_bottom = 0.0
	star_wrap.offset_top = 42
	star_wrap.offset_bottom = 58
	star_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(star_wrap)
	var star_row := _build_star_row(stars)
	star_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	star_wrap.add_child(star_row)
	btn.pressed.connect(on_click)
	return btn

# 副业行图标：zhidao 之道路线与换装页同源 career_<拼音>（行 currency 是道书显示名不是 career_book，按 key 判）；其余行按显示名拼路径
func _side_icon_path(r: Dictionary) -> String:
	if str(r.get("key", "")) == "zhidao":
		# 五种职业共用士系图标（用户拍板 2026-10-17）
		return "res://assets/skill_icons/career_shi.png"
	return "res://assets/skill_icons/%s.png" % str(r["name"])

# 之道技能图标：与换装页同源 career_<拼音>[_ji]（全库唯一一份素材，不复制）；
# 反查 cost_item=职业道书→职业→拼音（现有素材仅士系，其余职业回落按技能名）；极·前缀=金色 _ji 档
# 五种职业共用士系图标（用户拍板 2026-10-17 农工商侠都用士的图）；极·前缀=金色 _ji 档
func _way_icon_path(skill: Dictionary) -> String:
	var pin := "shi"
	if str(skill.get("name", "")).begins_with("极·"):
		pin += "_ji"
	return "res://assets/skill_icons/career_%s.png" % pin

# 技能图标加载：契约目录 assets/skill_icons（换装批次素材共位规范），缺图返回 null 走品质圆底回落

func _load_skill_icon(it: Dictionary) -> Texture2D:
	var p: String = str(it.get("icon", ""))
	if p == "" or not ResourceLoader.exists(p):
		return null
	return load(p) as Texture2D

# 服装品质→圆点回落色（素装=普通白/华服=卓越紫/锦衣=传奇橙，全仓品质色规范）
func _skill_qual_color(qual: String) -> Color:
	if qual == "华服":
		return Color("#9b59b6")
	if qual == "锦衣":
		return Color("#e67e22")
	return Color("#f2f2f2")

# 按钮排：ScrollContainer 只包裹按钮排（横向滑动不影响下方详情区）
# 【热修】4.7 已移除 HScrollContainer/VScrollContainer，用 ScrollContainer + 滚动模式（同 game_controller 商铺地图先例）
func _render_skill_buttons(list: VBoxContainer, items: Array, sel: int, tab_id: String) -> void:
	var hscroll := ScrollContainer.new()
	hscroll.custom_minimum_size = Vector2(0, 66)
	hscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 【修】SHOW_NEVER=可滑动但永不显示滚动条（visible=false 会被 ScrollContainer 每次布局强制覆盖，无效）
	hscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	hscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED      # 纵向锁死
	list.add_child(hscroll)   # 先入树（滚动条仍正常运作，value_changed 存档不受影响）
	# 滚动进度按页签记忆：滑动的每一帧都存档，重建（点按钮/升级）后 deferred 恢复，不跳回最左
	hscroll.get_h_scroll_bar().value_changed.connect(func(v):
		_btn_scroll[tab_id] = int(v))
	hscroll.set_deferred("scroll_horizontal", int(_btn_scroll.get(tab_id, 0)))
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	hscroll.add_child(btn_row)
	for i in range(items.size()):
		var it: Dictionary = items[i]
		btn_row.add_child(_build_skill_button(it["name"], it["stars"], it["is_max"], i == sel,
			_on_skill_btn_clicked.bind(tab_id, i), _load_skill_icon(it), str(it.get("qual", ""))))

func _on_skill_btn_clicked(tab_id: String, idx: int):
	_sel_idx[tab_id] = idx
	update_hero_panel()
	# 【修】2026-09-25 凤魁弹窗技能卡点击：update_hero_panel 只重建门客面板层，凤魁弹窗需同步重建（否则点卡片详情区不刷新，未解锁卡看似无反应）
	if tab_id == "fengkui_skill" and c.has_node("FengkuiPanel"):
		promo._show_fengkui_panel("skill")
	if tab_id == "fengkui_wuyue" and c.has_node("FengkuiPanel"):
		promo._show_fengkui_panel("wuyue")

# 详情区：左=信息（技能名/等级/当前加成/下级数值），右=勾选框+升级+升级10次；已满级右侧全藏只盖印章图标
func _render_skill_detail(list: VBoxContainer, item: Dictionary) -> void:
	var detail_wrap := Control.new()
	detail_wrap.custom_minimum_size = Vector2(0, 108)
	detail_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 底色面板
	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.89, 0.84, 0.74)   # 米色框（技能与升级同框）
	style.set_corner_radius_all(6)
	style.border_color = Color(0.6, 0.53, 0.4)
	style.set_border_width_all(1)
	bg.add_theme_stylebox_override("panel", style)
	detail_wrap.add_child(bg)
	# 青色半透明蒙层（参考图：升级区蒙青）
	var tint := Panel.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tint_sty := StyleBoxFlat.new()
	tint_sty.bg_color = Color(0.45, 0.68, 0.68, 0.28)
	tint.add_theme_stylebox_override("panel", tint_sty)
	detail_wrap.add_child(tint)
	# 内容行
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_top = 6
	row.offset_right = -10
	row.offset_bottom = -6
	row.add_theme_constant_override("separation", 12)
	detail_wrap.add_child(row)
	var info_lines: Array = str(item["info"]).split("\n")
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.custom_minimum_size = Vector2(200, 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.fit_content = true
	info.scroll_active = false
	var head: String = info_lines[0] if info_lines.size() > 0 else ""
	var body: String = info_lines[1] if info_lines.size() > 1 else ""
	# 【改】2026-10-12 拍板：「（下级+…）」提词转强绿（与消耗"够"同色族 #0a9929），「（已满级）」保持原色
	var cut: int = body.find("（下级")
	if cut != -1:
		body = body.substr(0, cut) + "[color=#0a9929]" + body.substr(cut) + "[/color]"
	info.text = "[color=#3d2b17][font_size=18]%s[/font_size][/color]\n[color=#14100b][font_size=16]%s[/font_size][/color]" % [head, body]
	row.add_child(info)
	var is_max: bool = bool(item["is_max"])
	# 已满级、或纯展示条目（no_action）：右侧什么都不显示，只盖红章（见底部）
	if not is_max and not item.get("no_action", false):
		var right := VBoxContainer.new()
		right.add_theme_constant_override("separation", 4)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # 【改】右侧整体垂直居中（道具文本+按钮不再偏上）
		row.add_child(right)
		# 勾选框：吃资质丹的技能=资质丹/百业经验互斥对（格式：货币名(消耗/库存)）
		# 单一货币技能不做勾选框，直接纯文本，避免灰框看起来像没选中
		if int(item.get("pill", 0)) > 0:
			var chk_col := VBoxContainer.new()   # 【改】两个勾选框竖向排列
			chk_col.add_theme_constant_override("separation", 2)
			right.add_child(chk_col)
			var per_level: int = int(item["pill"])
			var pill_stock: int = int(data.items.get("aptitude_pill", 0))
			var pool_stock: int = int(data.hero_system.get_baiye(current_hero_id))
			var chk_pill := CheckBox.new()
			var chk_baiye := CheckBox.new()   # 【修】2026-09-25 声明前置：GDScript lambda 不得引用后声明变量（parse error），原顺序 pill 回调引用 chk_baiye 报错
			chk_pill.text = ""   # 【改】批次②③④-B9：勾选框只保留勾选态，道具名/消耗数走统一消耗行
			chk_pill.button_pressed = not _use_baiye
			chk_pill.add_theme_font_size_override("font_size", 12)
			chk_pill.toggled.connect(func(pressed):
				if _cos_chk_syncing: return   # 【修】2026-09-25 同步守卫：互设 button_pressed 会重入对端回调，无守卫则两回调互相纠偏死循环（栈溢出）
				if pressed:
					_use_baiye = false
					_cos_chk_syncing = true
					chk_baiye.button_pressed = false   # 真互斥：取消兄弟勾选（原实现只靠 update_hero_panel 重建同步，弹窗内不重建会双勾/脱节）
					_cos_chk_syncing = false
					update_hero_panel()
				elif _use_baiye:   # 互斥：不允许全不选
					_cos_chk_syncing = true
					chk_pill.button_pressed = true
					_cos_chk_syncing = false
			)
			chk_baiye.text = ""   # 【改】批次②③④-B9：勾选框只保留勾选态，道具名/消耗数走统一消耗行
			chk_baiye.button_pressed = _use_baiye
			chk_baiye.add_theme_font_size_override("font_size", 12)
			chk_baiye.toggled.connect(func(pressed):
				if _cos_chk_syncing: return   # 同步守卫（同上）
				if pressed:
					_use_baiye = true
					_cos_chk_syncing = true
					chk_pill.button_pressed = false   # 真互斥（同上）
					_cos_chk_syncing = false
					update_hero_panel()
				elif not _use_baiye:
					_cos_chk_syncing = true
					chk_baiye.button_pressed = true
					_cos_chk_syncing = false
			)
			# 【改】批次②③④-B9：勾选框与统一消耗行同排；道具名默认色，数字固定（拥有/消耗）并红绿着色
			var pill_row := HBoxContainer.new()
			pill_row.add_theme_constant_override("separation", 2)
			pill_row.add_child(chk_pill)
			var pill_cost_row: HBoxContainer = c._add_cost_row(pill_row, "资质丹", pill_stock, per_level)
			for pill_lbl in pill_cost_row.get_children():
				if pill_lbl is Label:
					pill_lbl.add_theme_font_size_override("font_size", 14)
					var _pc: Color = pill_lbl.get_theme_color("font_color")
					if _pc.g > _pc.r and _pc.g > 0.3:
						pill_lbl.add_theme_color_override("font_color", Color(0.04, 0.6, 0.16))
				elif pill_lbl is CheckBox:
					pill_lbl.add_theme_icon_override("checked", load("res://assets/common/check_on.png"))
					pill_lbl.add_theme_icon_override("unchecked", load("res://assets/common/check_off.png"))
					pill_lbl.add_theme_constant_override("icon_max_width", 20)

			chk_col.add_child(pill_row)
			var baiye_need: int = per_level * data.hero_system.get_baiye_per_pill()
			var baiye_row := HBoxContainer.new()
			baiye_row.add_theme_constant_override("separation", 2)
			baiye_row.add_child(chk_baiye)
			var baiye_cost_row: HBoxContainer = c._add_cost_row(baiye_row, "百业经验", pool_stock, baiye_need)
			for baiye_lbl in baiye_cost_row.get_children():
				if baiye_lbl is Label:
					baiye_lbl.add_theme_font_size_override("font_size", 14)
					var _bc: Color = baiye_lbl.get_theme_color("font_color")
					if _bc.g > _bc.r and _bc.g > 0.3:
						baiye_lbl.add_theme_color_override("font_color", Color(0.04, 0.6, 0.16))
				elif baiye_lbl is CheckBox:
					baiye_lbl.add_theme_icon_override("checked", load("res://assets/common/check_on.png"))
					baiye_lbl.add_theme_icon_override("unchecked", load("res://assets/common/check_off.png"))
					baiye_lbl.add_theme_constant_override("icon_max_width", 20)

			chk_col.add_child(baiye_row)
		elif item.has("own"):
			var own: Array = item["own"]
			# 【改】批次②③④-B9：统一（库存/消耗）格式；own=[消耗,库存]，数字红绿、道具名默认色
			var own_cost_row: HBoxContainer = c._add_cost_row(right, str(item["own_name"]), int(own[1]), int(own[0]))
			for own_lbl in own_cost_row.get_children():
				if own_lbl is Label:
					own_lbl.add_theme_font_size_override("font_size", 15)
					var _oc: Color = own_lbl.get_theme_color("font_color")
					if _oc.g > _oc.r and _oc.g > 0.3:
						own_lbl.add_theme_color_override("font_color", Color(0.04, 0.6, 0.16))
				elif own_lbl is CheckBox:
					own_lbl.add_theme_icon_override("checked", load("res://assets/common/check_on.png"))
					own_lbl.add_theme_icon_override("unchecked", load("res://assets/common/check_off.png"))
					own_lbl.add_theme_constant_override("icon_max_width", 20)
		# 【新增】可选"?"说明钮（光环.极档：升级钮上方，点击显示各门客对应技能等级需求）
		if item.has("on_hint"):
			var hbtn := Button.new()
			hbtn.text = "i"   # 【改】2026-09-26 用户约定：门客面板补充信息入口用 i
			hbtn.custom_minimum_size = Vector2(84, 20)
			hbtn.add_theme_font_size_override("font_size", 12)
			hbtn.pressed.connect(item["on_hint"])
			right.add_child(hbtn)
		# 升级按钮：升级 / 升级10次（bulk 语义=最多10级）
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		right.add_child(btn_row)
		# 【改】2026-10-12 升级钮绿色皮（拍板）：normal/hover 同绿、pressed 加深，白字
		var up_sty := StyleBoxFlat.new()
		up_sty.bg_color = Color(0.04, 0.6, 0.16)
		up_sty.set_corner_radius_all(4)
		var up_sty_p := StyleBoxFlat.new()
		up_sty_p.bg_color = Color(0.03, 0.47, 0.12)
		up_sty_p.set_corner_radius_all(4)
		# 【新增】2026-09-24 免费门槛卡（师徒光环广结良缘/日进斗金）：无消耗，仅单个升级钮
		if item.get("free_action", false):
			var up_free := Button.new()
			up_free.text = "升级"
			up_free.custom_minimum_size = Vector2(84, 34)
			up_free.add_theme_stylebox_override("normal", up_sty)
			up_free.add_theme_stylebox_override("hover", up_sty)
			up_free.add_theme_stylebox_override("pressed", up_sty_p)
			up_free.add_theme_color_override("font_color", Color(1, 1, 1))
			up_free.pressed.connect(item["on_single"])
			btn_row.add_child(up_free)
		else:
			# 【修】4.x bind 参数追加在调用参数后，链式 bind 顺序不可控；
			#       条目构建时预绑定 on_single/on_bulk（单 bind 顺序稳定），按钮直连
			var up1 := Button.new()
			up1.text = "升级"
			up1.custom_minimum_size = Vector2(84, 34)
			up1.add_theme_stylebox_override("normal", up_sty)
			up1.add_theme_stylebox_override("hover", up_sty)
			up1.add_theme_stylebox_override("pressed", up_sty_p)
			up1.add_theme_color_override("font_color", Color(1, 1, 1))
			up1.pressed.connect(item["on_single"])
			btn_row.add_child(up1)
			var up10 := Button.new()
			up10.text = "升级10次"
			up10.custom_minimum_size = Vector2(84, 34)
			up10.add_theme_stylebox_override("normal", up_sty)
			up10.add_theme_stylebox_override("hover", up_sty)
			up10.add_theme_stylebox_override("pressed", up_sty_p)
			up10.add_theme_color_override("font_color", Color(1, 1, 1))
			up10.pressed.connect(item["on_bulk"])
			btn_row.add_child(up10)
	# 已满级用印章图标盖在详情区上，比文字更醒目且各页统一
	if is_max:
		var stamp := TextureRect.new()
		stamp.texture = load("res://assets/common/manji.png")
		stamp.custom_minimum_size = Vector2(64, 64)
		stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stamp.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		stamp.offset_left = -92
		stamp.offset_top = -32
		stamp.offset_right = -28
		stamp.offset_bottom = 32
		detail_wrap.add_child(stamp)
	list.add_child(detail_wrap)

# 页签渲染入口：满级技能沉底 + 选中索引回退 + 按钮排 + 详情区
func _render_skill_tab(list: VBoxContainer, items: Array, tab_id: String) -> void:
	# 采集模式（FGUI 详情页复用同一份数据构建）：不画手搓控件，只把条目交出去
	if _collect_mode:
		_collect_bucket = items
		return
	if items.is_empty():
		var empty := Label.new()
		empty.text = "暂无可升级技能"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
		return
	# 满级沉底（稳定排序：不满级在前保持原相对顺序）
	items.sort_custom(func(a, b): return (1 if a["is_max"] else 0) < (1 if b["is_max"] else 0))
	# 选中索引回退（技能数变化/满级沉底后防越界）
	var sel: int = clampi(int(_sel_idx.get(tab_id, 0)), 0, items.size() - 1)
	_sel_idx[tab_id] = sel
	_render_skill_buttons(list, items, sel, tab_id)
	_render_skill_detail(list, items[sel])

# 【删】批次②③④-B4：局部 _cost_color 删除，全仓统一走 c._cost_color 公共委托（ui_helpers；够绿 #7ee787 / 不够红 #ff6666）

# 【第35节】填充「技能」页：资质技能 + 守护灵技能，统一按钮排+详情区（资质类格式：资质+X（下级+Y））
func _fill_skill_tab(list):
	var h = data.heroes[current_hero_id]
	var items: Array = []
	for i in range(h.aptitude_skills.size()):
		var skill = h.aptitude_skills[i]
		var per: int = int(skill.get("aptitude_per_level", 1))
		# 满级判定/上限显示与升级判定同口径：基础上限+三勋章聚合加成（读取式，见 on_aptitude_skill_upgrade）
		var cap_max: int = int(skill.max_level) + data.get_initial_skill_cap_bonus()
		var is_max: bool = skill.level >= cap_max
		var info: String = "【%s】  Lv.%d/%d\n资质+%d" % [skill.name, skill.level, cap_max, skill.level * per]
		if not is_max:
			info += "（下级+%d）" % [(skill.level + 1) * per]
		if skill.has("cost_item") and str(skill.get("cost_item", "")) != "":
			# 【新增】2026-09-25 极·XX之道：只吃对应职业之道书，走 own 单货币显示（自动红绿着色；无资质丹/百业经验勾选对）
			var bid: String = str(skill.get("cost_item", ""))
			var cnum: int = int(skill.get("cost_num", 300))
			var way_icon := _way_icon_path(skill)
			items.append({
				"name": skill.name, "stars": per, "is_max": is_max, "info": info,
				"icon": way_icon if way_icon != "" else "res://assets/skill_icons/%s.png" % str(skill.name),
				"own": [cnum, int(data.items.get(bid, 0))], "own_name": str(data.ITEM_CONFIG.get(bid, {}).get("name", bid)),
				"on_single": on_aptitude_skill_upgrade.bind(i, "single"), "on_bulk": on_aptitude_skill_upgrade.bind(i, "bulk")
			})
		else:
			items.append({
				"name": skill.name, "stars": per, "is_max": is_max, "info": info,
			"icon": "res://assets/skill_icons/%s.png" % str(skill.name),
				"pill": per, "on_single": on_aptitude_skill_upgrade.bind(i, "single"), "on_bulk": on_aptitude_skill_upgrade.bind(i, "bulk")
			})

	# 守护灵技能（仅无双门客，阶段注满才显示；同样吃资质丹→抵扣勾选框对）
	# 【改】品质四档改造：无双档 2→3
	if h.get("quality", 0) == 3:
		data.guardian_system.init_guardian(current_hero_id)
		var gs = data.guardian_system.get_guardian(current_hero_id)
		if not gs.is_empty():
			for i in range(data.guardian_system.PHASES.size()):
				if not data.guardian_system.is_phase_full(current_hero_id, i):
					continue
				var skill = gs.skills[i]
				var per: int = int(skill.aptitude_per_level)
				var is_max: bool = skill.level >= skill.max_level
				var info: String = "【%s】  Lv.%d/%d\n资质+%d" % [skill.name, skill.level, skill.max_level, skill.level * per]
				if not is_max:
					info += "（下级+%d）" % [(skill.level + 1) * per]
				items.append({
					"name": skill.name, "stars": per, "is_max": is_max, "info": info,
				"icon": "res://assets/skill_icons/%s.png" % str(skill.name),
					"pill": per, "on_single": _on_guardian_skill_upgrade.bind(i, "single"), "on_bulk": _on_guardian_skill_upgrade.bind(i, "bulk")
				})
	# 【批次④】信物伴生技能（全信物通用；星级=每级资质；未解锁纯展示）
	for d in data.token_system.get_token_skills(current_hero_id):
		# 【改】2026-09-24 拍板：技能栏只显示已解锁伴生技能；锁定状态只在信物页展示
		if int(d["token_lv"]) < int(d["unlock"]):
			continue
		var t_name: String = str(d["name"])
		var t_star: int = int(d["star"])
		var t_lv: int = int(d["level"])
		var t_cap: int = int(d["cap"])
		var is_lock: bool = false
		var t_info: String
		if is_lock:
			t_info = "【%s】\n信物达到%d级解锁（当前信物Lv.%d）" % [t_name, int(d["unlock"]), int(d["token_lv"])]
		elif t_lv >= t_cap:
			t_info = "【%s】  Lv.%d/%d\n资质+%d" % [t_name, t_lv, t_cap, t_lv * t_star]
		else:
			t_info = "【%s】  Lv.%d/%d\n资质+%d（下级+%d）" % [t_name, t_lv, t_cap, t_lv * t_star, (t_lv + 1) * t_star]
		items.append({
			"name": t_name, "stars": t_star, "is_max": (not is_lock and t_lv >= t_cap), "info": t_info,
			"icon": "res://assets/skill_icons/%s.png" % t_name,
			"no_action": is_lock,
			"pill": t_star, "on_single": token._on_token_skill_upgrade.bind(t_name, "single"), "on_bulk": token._on_token_skill_upgrade.bind(t_name, "bulk")
		})
	_render_skill_tab(list, items, "skill")

# 【第35节】填充「副业」页：店铺技能/财源广进/副业资质技能/虫师副业技能，统一按钮排+详情区
# 店铺类格式：店铺赚速+X%（下级+Y%）；副业资质技能=单一勾选框（只用自身货币）
func _fill_shop_tab(list):
	var h = data.heroes[current_hero_id]
	data.bank_system.ensure_caiyuan_skill(current_hero_id)
	var items: Array = []
	for i in range(h.shop_skills.size()):
		var skill = h.shop_skills[i]
		var is_caiyuan := str(skill.get("name", "")) == "财源广进"
		var current_percent = skill.base_percent + (skill.level - 1) * skill.percent_per_level
		var is_max: bool = skill.level >= skill.max_level
		# 店铺类显示格式：店铺赚速+X%（下级+Y%）
		var info: String = "【%s】  Lv.%d/%d\n店铺赚速+%.0f%%" % [skill.name, skill.level, skill.max_level, current_percent * 100]
		if not is_max:
			info += "（下级+%.0f%%）" % [(current_percent + skill.percent_per_level) * 100]
		if is_caiyuan:
			# 货币(消耗/库存) 由勾选框显示，信息区不再写每级消耗
			items.append({"name": skill.name, "stars": 1, "is_max": is_max, "info": info,
			"icon": "res://assets/skill_icons/%s.png" % str(skill.name),
				"own_name": "筹算值", "own": [data.bank_system.get_chousuan_cost(skill.level), data.bank_system.get_chousuan(current_hero_id)],
				"on_single": on_shop_skill_chousuan_upgrade.bind("single"), "on_bulk": on_shop_skill_chousuan_upgrade.bind("bulk")})
		else:
			var abacus_cost: int = max(1, int(ceil(pow(1.05, skill.level - 1))))
			items.append({"name": skill.name, "stars": 1, "is_max": is_max, "info": info,
			"icon": "res://assets/skill_icons/%s.png" % str(skill.name),
				"own_name": "算盘", "own": [abacus_cost, int(data.items.get("abacus", 0))],
				"on_single": on_shop_skill_upgrade.bind(i, "single"), "on_bulk": on_shop_skill_upgrade.bind(i, "bulk")})

	# 副业资质技能（side_skill_system：只用自身货币→单一勾选框，货币(消耗/库存)）
	for r in data.side_skill_system.get_hero_skill_rows(current_hero_id):
		var is_max: bool = int(r["cost"]) < 0
		var lv: int = int(r["level"])
		var info: String = "【%s】  Lv.%d/%d\n资质+%d" % [r["name"], lv, int(r["max"]), lv]
		var it := {"name": r["name"], "stars": 1, "is_max": is_max, "info": info,
			"icon": _side_icon_path(r),
			"on_single": on_side_sys_upgrade.bind(str(r["key"]), "single"), "on_bulk": on_side_sys_upgrade.bind(str(r["key"]), "bulk")}
		if not is_max:
			info += "（下级+%d）" % (lv + 1)
			it["own_name"] = str(r["currency"])
			it["own"] = [int(r["cost"]), data.side_skill_system.get_stock(current_hero_id, str(r["key"]))]
		items.append(it)

	# 虫师副业技能（促织园；吃资质丹→抵扣勾选框对，上限=虫书等级×10）
	for s in data.cuzhi_system.get_hero_side_skills(current_hero_id):
		var lv: int = int(s.level)
		var star: int = int(s.star)
		var is_max: bool = lv >= int(s.max_level)
		var info: String = "【虫师】%s  Lv.%d/%d\n资质+%d" % [s.name, lv, int(s.max_level), lv * star]
		if not is_max:
			info += "（下级+%d）" % [(lv + 1) * star]
		items.append({"name": s.name, "stars": star, "is_max": is_max, "info": info,
			"icon": "res://assets/skill_icons/%s.png" % str(s.name),
			"pill": star, "on_single": on_side_skill_upgrade.bind(int(s.idx), "single"), "on_bulk": on_side_skill_upgrade.bind(int(s.idx), "bulk")})
	_render_skill_tab(list, items, "shop")

# 【v4新增】填充占位页（服装/光环待开发，后续做功能时换成对应的 _fill_xxx_tab）
func _fill_placeholder_tab(list):
	var lbl = Label.new()
	lbl.text = "敬请期待"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(lbl)

# 【第35节·改】填充「服装」页签：base 部分（解锁服装附带的门客技能，固定200级，资质丹/百业经验升级）
# extra 部分（重复兑换提升）在服装按钮弹窗里展示
func _fill_costume_tab(list):
	var cs = data.costume_system
	var items: Array = []
	for cfg in cs.get_hero_costume_cfgs(current_hero_id):
		var cos_id = cfg.get("id", "")
		if str(cfg.get("series", "")) == "山河五岳": continue   # 【凤魁】山河五岳集中到凤魁晋升页面，门客服装页签不再显示（光环页签保留，2026-09-25）
		if not cs.is_hero_cos_unlocked(current_hero_id, cos_id): continue
		var st = cs.get_hero_cos_state(current_hero_id, cos_id)
		var base = int(st.get("base", 1))
		var max_lv = int(cs._settings().get("skill_max_level", 200))
		var per = int(cs._settings().get("apt_per_level", {}).get(cfg.get("quality", "素装"), 2))
		var is_max: bool = base >= max_lv
		var info: String = "【%s】%s  Lv.%d/%d\n资质+%d" % [cfg.get("quality", ""), cfg.get("name", cos_id), base, max_lv, base * per]
		if not is_max:
			info += "（下级+%d）" % [(base + 1) * per]
		items.append({"name": cfg.get("name", cos_id), "stars": per, "is_max": is_max, "info": info,
			# 服装技能图标按服装名查找（用户拍板，与换装页同源；缺图回落品质圆点）
			"icon": "res://assets/skill_icons/%s.png" % str(cfg.get("name", cos_id)), "qual": str(cfg.get("quality", "")),
			"pill": per, "on_single": _on_cos_skill_upgrade.bind(cos_id, "single"), "on_bulk": _on_cos_skill_upgrade.bind(cos_id, "bulk")})
	if items.is_empty():
		var lbl = Label.new()
		lbl.text = "暂未解锁服装（点左侧【服装】按钮兑换）"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(lbl)
		return
	_render_skill_tab(list, items, "costume")

# 【服装系统】服装技能升级回调
func _on_cos_skill_upgrade(cos_id: String, mode: String):
	var res = data.costume_system.upgrade_cos_skill(current_hero_id, cos_id, mode, _use_baiye)
	if not res.get("ok", false):
		c._show_success_popup(res.get("msg", "无法升级"), 0.0, "warn")   # 【改】飘字退休→warn 弹窗
		return
	update_hero_panel()   # 资质变化，面板对账
	c.update_all_ui()
	c.update_bag_list()

# 【第35节】填充「光环」页：光环类格式=【类】门客资质+X，上限=min(100, 服装总等级×10)
# 【改】光环页签（批次②重构）：服装光环+系列光环全部并入卡片按钮排，上排技能按钮+下栏固定升级区；
# 人数档/flat 为只读卡片（无升级交互）；不再单独渲染系列段
func _fill_halo_tab(list):
	var cs = data.costume_system
	var my_cat = data.heroes[current_hero_id].get("category", "")
	var items: Array = []
	for cfg in cs.get_hero_costume_cfgs(current_hero_id):
		var cos_id = cfg.get("id", "")
		if not cs.is_hero_cos_unlocked(current_hero_id, cos_id): continue
		var st = cs.get_hero_cos_state(current_hero_id, cos_id)
		var lv = int(st.get("halo", 0))
		var cap = cs.get_halo_cap(current_hero_id, cos_id)
		var per = int(cs._settings().get("halo_apt_per_level", 1))
		var is_max: bool = lv >= cap
		# 光环类显示格式：【类】门客资质+X
		var info: String = "【%s】  Lv.%d/%d\n【%s】类门客资质+%d" % [cfg.get("name", cos_id), lv, cap, my_cat, lv * per]
		items.append({"name": cfg.get("name", cos_id), "stars": per, "is_max": is_max, "info": info,
			# 光环词条图标同服装名款
			"icon": "res://assets/skill_icons/%s.png" % str(cfg.get("name", cos_id)), "qual": str(cfg.get("quality", "")),
			"own_name": "玉璜", "own": [cs.get_halo_cost(lv + 1), int(data.items.get("yu_huang", 0))],
			"on_single": _on_halo_upgrade.bind(cos_id, "single"), "on_bulk": _on_halo_upgrade.bind(cos_id, "bulk")})
		# 职业光环（2026-10-16 拍板）：锦衣专属第二光环；同名光环满100级解锁，上限100，玉璜100/级；同职业门客赚钱+5%/级（等级=星级可视化）
		if str(cfg.get("quality", "")) == "锦衣":
			var ch_lv: int = cs.get_career_halo_level(st)
			var ch_info: String = "【%s：%s】  Lv.%d/%d\n同职业门客赚钱+%d%%" % [cfg.get("name", cos_id), my_cat, ch_lv, cs.CAREER_HALO_CAP, ch_lv * 5]
			if cs.is_career_halo_unlocked(st):
				items.append({"name": "%s：%s" % [cfg.get("name", cos_id), my_cat], "stars": ch_lv, "is_max": ch_lv >= cs.CAREER_HALO_CAP, "info": ch_info,
					# 职业光环词条图标同服装名款
					"icon": "res://assets/skill_icons/%s.png" % str(cfg.get("name", cos_id)), "qual": "锦衣",
					"own_name": "玉璜", "own": [cs.CAREER_HALO_COST, int(data.items.get("yu_huang", 0))],
					"on_single": _on_career_halo_upgrade.bind(cos_id, "single"), "on_bulk": _on_career_halo_upgrade.bind(cos_id, "bulk")})
			else:
				# 详情渲染只取 info 前两行（head/body），激活条件并入 body 效果行尾部（绿色 BBCode）
				ch_info += "[color=#0a9929]（光环%s满级解锁）[/color]" % cfg.get("name", cos_id)
				items.append({"name": "%s：%s" % [cfg.get("name", cos_id), my_cat], "stars": ch_lv, "is_max": false, "info": ch_info,
					"icon": "res://assets/skill_icons/%s.png" % str(cfg.get("name", cos_id)), "qual": "锦衣", "no_action": true})
	# 系列光环：全部技能并入卡片（与服装光环同排同详情区）
	var ts = data.talent_system
	var acfg = ts.get_hero_aura_cfg(current_hero_id)
	if not acfg.is_empty():
		for skill in acfg.get("skills", []):
			items.append(_build_aura_card(skill))
	# 【新增】2026-09-24 师徒光环（小八）：四张卡追加在服装/系列光环之后
	for aura in data.hero_system.get_master_aura_cfgs(current_hero_id):
		items.append(promo._build_master_aura_card(aura))
	# 【新增】2026-09-24 双人光环（小舞）：两张卡追加在师徒光环之后；
	# 仅配置主（小舞）面板显示；效果对 partner（杨戬）同生生效，杨戬面板不加卡
	for aura in data.hero_system.get_pair_aura_cfgs(current_hero_id):
		items.append(promo._build_pair_aura_card(aura))
	# 【新增】2026-09-25 自带光环（小柒）：三张卡追加在双人光环之后（闸门=五艳对应光环总等级，free_action 无消耗）
	for aura in data.hero_system.get_self_aura_cfgs(current_hero_id):
		items.append(promo._build_self_aura_card(aura))
	if items.is_empty():
		var lbl = Label.new()
		lbl.text = "暂未解锁光环（解锁服装后获得同名光环技能）"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(lbl)
	else:
		_render_skill_tab(list, items, "halo")

# 【新增】系列光环卡片条目（接 _render_skill_tab 协议）：
# item 档=消耗+升级/十连；.极档=总和需求+"？"钮+手动逐级升级；人数档/flat=只读卡片（no_action，无右侧交互）
func _build_aura_card(skill: Dictionary) -> Dictionary:
	var ts = data.talent_system
	var mode: String = str(skill.get("mode", "item"))
	var sname: String = str(skill.get("name", ""))
	var lv = ts.get_aura_level(current_hero_id, skill)
	var effect: Dictionary = skill.get("effect", {})
	if effect == null: effect = {}
	var per = int(effect.get("per", 0))
	var max_lv = int(skill.get("max_level", 1))
	var series_key = str(ts.get_hero_aura_cfg(current_hero_id).get("series", ""))
	var eff: String = ""
	match str(effect.get("kind", "")):
		"self_pct":
			eff = "自身赚钱+%d%%" % (per * lv)
		"career_pct":
			eff = "同职业门客赚钱+%d%%" % (per * lv)
		"series_aptitude":
			eff = "全系列资质+%d" % (per * lv)
	var card := {"name": sname, "stars": per, "is_max": false, "info": "", "no_action": false,
		"on_single": Callable(), "on_bulk": Callable()}
	match mode:
		"series_count":
			# 人数档：等级=已招募系列门客数（实时），只读
			max_lv = ts.get_series_recruited_count(series_key)
			card["info"] = "【%s】  Lv.%d/%d\n%s（已招募 %d 名系列门客）" % [sname, lv, max_lv, eff, max_lv]
			card["no_action"] = true
		"flat":
			card["info"] = "【%s】  Lv.%d/%d\n%s\n（固定效果，不可升级）" % [sname, lv, max_lv, eff]
			card["no_action"] = true
		"item":
			card["info"] = "【%s】  Lv.%d/%d\n%s" % [sname, lv, max_lv, eff]
			card["is_max"] = lv >= max_lv
			var check = ts.get_aura_upgrade_check(current_hero_id, skill)
			var iname = str(data.ITEM_CONFIG.get(str(check.get("item_id", "")), {}).get("name", ""))
			card["own_name"] = iname
			card["own"] = [int(check.get("cost", 0)), int(data.items.get(str(check.get("item_id", "")), 0))]
			card["on_single"] = _on_aura_upgrade.bind(sname, "single")
			card["on_bulk"] = _on_aura_upgrade.bind(sname, "bulk")
		"series_total_level":
			# .极档：等级存 hero_aura_levels，手动逐级升；右侧=对应技能等级总和 现有/下级需求 +"？"钮
			card["info"] = "【%s】  Lv.%d/%d\n%s" % [sname, lv, max_lv, eff]
			var p = ts.get_aura_extreme_progress(current_hero_id, skill)
			card["own_name"] = "对应技能等级总和"
			card["own"] = [p.total, maxi(p.next_need, 0)]
			card["on_hint"] = _on_aura_extreme_hint.bind(sname)
			card["is_max"] = p.next_need < 0
			card["on_single"] = _on_aura_upgrade.bind(sname, "single")
			card["on_bulk"] = _on_aura_upgrade.bind(sname, "bulk")
	return card

# 【新增】.极档"？"说明弹窗：各特级厨师对应技能等级明细 + 总和/下级需求（固定尺寸面板，防过长）
func _on_aura_extreme_hint(skill_name: String):
	var lines = data.talent_system.get_aura_extreme_detail(current_hero_id, skill_name)
	if lines.is_empty():
		c._show_success_popup("暂无升级需求明细", 0.0, "warn")   # 【新增】批次②③④-B4：空明细反馈   # 【改】飘字退休→warn 弹窗
		return
	if c.has_node("AuraHintPanel"):
		var old = c.get_node("AuraHintPanel")
		c.remove_child(old)
		old.queue_free()
	var popup = c._create_base_popup("【%s】升级需求" % skill_name, Vector2(380, 300))
	popup.name = "AuraHintPanel"
	popup.z_index = 30
	c.add_child(popup)
	var vb = popup.get_child(0)
	for ln in lines:
		var l = Label.new()
		l.text = ln
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(l)

# 【新增】系列光环升级回调：扣道具/写 hero_aura_levels → 原地重建光环页 + 全局对账
func _on_aura_upgrade(skill_name: String, mode: String):
	var res = data.talent_system.upgrade_aura(current_hero_id, skill_name, mode)
	if not res.get("ok", false):
		c._show_success_popup(res.get("msg", "无法升级"), 0.0, "warn")   # 【改】飘字退休→warn 弹窗
		return
	update_hero_panel()   # 光环页 SkillList 原地重建（等级行即时刷新）
	c.update_all_ui()     # 全局对账（光环效果批次③接线后此处产生真实 diff）
	c.update_bag_list()

# 【服装系统】光环升级回调（同类门客资质都变化，需全局对账）
func _on_halo_upgrade(cos_id: String, mode: String):
	var res = data.costume_system.upgrade_halo(current_hero_id, cos_id, mode)
	if not res.get("ok", false):
		c._show_success_popup(res.get("msg", "无法升级"), 0.0, "warn")   # 【改】飘字退休→warn 弹窗
		return
	update_hero_panel()
	c.update_all_ui()
	c.update_bag_list()

# 【新增】促织按钮点击：已装备弹操作面板，未装备弹选择器
# 【新增】职业光环升级回调（锦衣专属第二光环；同职业门客赚钱变化，全局对账口径同同名光环）
func _on_career_halo_upgrade(cos_id: String, mode: String):
	var res = data.costume_system.upgrade_career_halo(current_hero_id, cos_id, mode)
	if not res.get("ok", false):
		c._show_success_popup(res.get("msg", "无法升级"), 0.0, "warn")
		return
	c._show_success_popup("职业光环升级成功！")
	update_hero_panel()
	c.update_all_ui()
	c.update_bag_list()

func _on_cuzhi_btn_clicked():
	var equipped = data.cuzhi_system.get_equipped_cricket(current_hero_id)
	if equipped != "":
		_show_cuzhi_action_panel(equipped)
	else:
		_show_cuzhi_selector()

# 【新增】促织选择器：列出所有已拥有的无双/极无双促织
func _show_cuzhi_selector():
	# 【修复】立即删除旧选择器，避免同名冲突
	_close_cuzhi_selector()
	
	var panel = c._create_base_popup("选择促织装备", Vector2(460, 400))
	panel.name = "CuzhiSelector"
	var vbox = panel.get_child(0)
	
	var list: VBoxContainer = c.popup_scroll(vbox)
	list.custom_minimum_size = Vector2(440, 280)   # 列表固定显示高度（组件滚动区默认无下限高）
	
	var crickets = data.cuzhi_system.get_equipable_crickets()
	var has_any = false
	for info in crickets:
		var cid = info.id
		var cdata = info.data
		var btn = Button.new()
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		
		var equip_level = info.equip_level
		var max_level = data.cuzhi_system.get_equip_max_level(cid)
		var equipped_hero = data.cuzhi_system.get_hero_by_cricket(cid)
		
		var status = ""
		if equipped_hero == current_hero_id:
			status = " [当前装备]"
			btn.disabled = true
		elif equipped_hero != "" and data.heroes.has(equipped_hero):
			status = " [%s已装备]" % data.heroes[equipped_hero].name
			btn.disabled = true
		
		var q_name = data.cuzhi_system.get_quality_name(int(cdata.quality))
		btn.text = "【%s】%s 装备Lv.%d/%d%s" % [cdata.name, q_name, equip_level, max_level, status]
		
		if not btn.disabled:
			btn.pressed.connect(_on_cuzhi_equipped.bind(cid))
		list.add_child(btn)
		has_any = true
	
	if not has_any:
		var empty = Label.new()
		empty.text = "暂无可装备促织（需拥有无双或极.无双促织）"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	
	
	c.add_child(panel)

# 【新增】选择促织后装备
func _on_cuzhi_equipped(cid: String):
	data.cuzhi_system.equip_cricket(current_hero_id, cid)
	_close_cuzhi_selector()
	update_hero_panel()
	c.update_all_ui()

# 【新增】促织操作面板：显示信息 + 升级 + 替换/卸下/回收
func _show_cuzhi_action_panel(cid: String):
	var cdata = data.cuzhi_system.get_cricket_data(cid)
	if cdata.is_empty(): return
	
	# 【修复】立即删除旧面板，彻底避免同名节点冲突导致关闭按钮失效
	_close_cuzhi_panel()
	
	var panel = c._create_base_popup("促织装备", Vector2(420, 560))
	panel.name = "CuzhiActionPanel"
	var vb = panel.get_child(0)
	
	# 促织信息 + 当前材料数量
	var info_lbl = Label.new()
	info_lbl.name = "CuzhiInfoLbl"
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var q_name = data.cuzhi_system.get_quality_name(int(cdata.quality))
	var equip_level = data.cuzhi_system.get_equip_level(cid)
	var max_level = data.cuzhi_system.get_equip_max_level(cid)
	var apt = data.cuzhi_system.get_equip_aptitude_per_level(cid)
	# 【修复】显示当前拥有的材料数量
	var bf_have = data.items.get("beast_fruit", 0)
	var jh_have = data.items.get("cuzhi_jinghua", 0)
	info_lbl.text = "【%s】%s\n装备等级：Lv.%d / %d\n每级资质+%d\n拥有：珍兽果 %d  |  促织精华 %d" % [
		cdata.name, q_name, equip_level, max_level, apt, bf_have, jh_have
	]
	vb.add_child(info_lbl)
	
	# 升级区
	var can_up = data.cuzhi_system.can_upgrade_equip(cid)
	if can_up:
		var cost_bf = data.cuzhi_system.get_equip_cost_beast_fruit(cid)
		var cost_jh = data.cuzhi_system.get_equip_cost_jinghua(cid)
		
		# 勾选框（互斥）
		var check_box = HBoxContainer.new()
		check_box.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(check_box)
		
		var check_bf = CheckBox.new()
		check_bf.name = "CheckBeastFruit"
		check_bf.text = ""   # 【改】批次②③④-B9：勾选框只保留勾选态，道具名/消耗数走统一消耗行
		# 【修复】根据上次选择恢复勾选状态
		check_bf.button_pressed = not _cuzhi_last_use_jinghua
		check_bf.add_theme_icon_override("checked", load("res://assets/common/check_on.png"))
		check_bf.add_theme_icon_override("unchecked", load("res://assets/common/check_off.png"))
		check_bf.add_theme_constant_override("icon_max_width", 20)
		check_box.add_child(check_bf)
		c._add_cost_row(check_box, "珍兽果", int(bf_have), int(cost_bf))   # 【改】批次②③④-B9：默认道具名 + （拥有/消耗）红绿数字
		
		var check_jh = CheckBox.new()
		check_jh.name = "CheckJinghua"
		check_jh.text = ""   # 【改】批次②③④-B9：勾选框只保留勾选态，道具名/消耗数走统一消耗行
		check_jh.button_pressed = _cuzhi_last_use_jinghua
		check_jh.add_theme_icon_override("checked", load("res://assets/common/check_on.png"))
		check_jh.add_theme_icon_override("unchecked", load("res://assets/common/check_off.png"))
		check_jh.add_theme_constant_override("icon_max_width", 20)
		check_box.add_child(check_jh)
		c._add_cost_row(check_box, "促织精华", int(jh_have), int(cost_jh))   # 【改】批次②③④-B9：默认道具名 + （拥有/消耗）红绿数字
		
		# 互斥逻辑：必须勾选一个且只能勾选一个 + 记录选择
		check_bf.toggled.connect(func(pressed):
			if pressed:
				check_jh.button_pressed = false
				_cuzhi_last_use_jinghua = false
			elif not check_jh.button_pressed:
				check_bf.button_pressed = true
		)
		check_jh.toggled.connect(func(pressed):
			if pressed:
				check_bf.button_pressed = false
				_cuzhi_last_use_jinghua = true
			elif not check_bf.button_pressed:
				check_jh.button_pressed = true
		)
		
		# 升级按钮
		var up_btn = Button.new()
		up_btn.text = "升级"
		up_btn.custom_minimum_size = Vector2(100, 40)
		up_btn.pressed.connect(func():
			var use_jh = check_jh.button_pressed
			_do_cuzhi_upgrade(cid, use_jh)
		)
		vb.add_child(up_btn)
	else:
		var limit_lbl = Label.new()
		limit_lbl.text = "已达等级上限（需提升促织军衔以解锁更高等级）"
		limit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		limit_lbl.add_theme_color_override("font_color", Color("#ff6666"))
		vb.add_child(limit_lbl)
	
	# 操作按钮行
	var btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btn_row)
	
	var replace_btn = Button.new()
	replace_btn.text = "替换"
	replace_btn.pressed.connect(func():
		_close_cuzhi_panel()
		_show_cuzhi_selector()
	)
	btn_row.add_child(replace_btn)
	
	var unequip_btn = Button.new()
	unequip_btn.text = "卸下"
	unequip_btn.pressed.connect(func():
		data.cuzhi_system.unequip_cricket(current_hero_id)
		_close_cuzhi_panel()
		update_hero_panel()
		c.update_all_ui()
	)
	btn_row.add_child(unequip_btn)
	
	var recycle_btn = Button.new()
	recycle_btn.text = "回收"
	recycle_btn.pressed.connect(func():
		_do_cuzhi_recycle(cid)
	)
	btn_row.add_child(recycle_btn)
	
	
	c.add_child(panel)

# 【新增】执行促织装备升级
func _do_cuzhi_upgrade(cid: String, use_jinghua: bool):
	# 【修复】记录本次消耗类型，下次打开面板时保持勾选
	_cuzhi_last_use_jinghua = use_jinghua
	
	var res = data.cuzhi_system.upgrade_equip(cid, use_jinghua)
	if res.ok:
		# 【改】成功反馈铺开：升级成功弹窗
		c._show_success_popup("升级成功\n当前等级 Lv.%d" % res.new_level)
		_close_cuzhi_panel()
		_show_cuzhi_action_panel(cid)
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup(res.get("reason", "升级失败"), 0.0, "warn")   # 【改】飘字退休→warn 弹窗

# 【新增】执行促织装备回收
func _do_cuzhi_recycle(cid: String):
	var res = data.cuzhi_system.recycle_equip(cid)
	if res.ok:
		# 【改】成功反馈铺开：回收成功弹窗
		c._show_success_popup("回收成功\n返还促织精华×%d" % res.return_jinghua)
		_close_cuzhi_panel()
		# 【修复】回收后促织仍装备但等级重置为1，刷新门客面板显示
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup(res.get("reason", "回收失败"), 0.0, "warn")   # 【改】飘字退休→warn 弹窗

# 【促织装备】从场景树移除并延迟删除（避免信号中断+避免同名冲突）
func _close_cuzhi_panel():
	if c.has_node("CuzhiActionPanel"):
		var old = c.get_node("CuzhiActionPanel")
		c.remove_child(old)   # 立即从树移除：视觉上关闭+名字释放
		old.queue_free()      # 延迟释放内存：信号发完再死，不崩溃

func _close_cuzhi_selector():
	if c.has_node("CuzhiSelector"):
		var old = c.get_node("CuzhiSelector")
		c.remove_child(old)
		old.queue_free()


# ============ 【新增】守护灵面板 ============

func _on_guardian_btn_clicked():
	_show_guardian_panel()

# 【新增】打开守护灵操作面板（弹窗）
func _show_guardian_panel():
	# 关闭旧面板防同名冲突
	if c.has_node("GuardianPanel"):
		var old = c.get_node("GuardianPanel")
		c.remove_child(old)
		old.queue_free()
	
	var vw = c.get_viewport_rect().size
	var panel = c._create_base_popup("守护灵", Vector2(min(vw.x - 40, 560), min(vw.y - 80, 720)))
	panel.name = "GuardianPanel"
	panel.z_index = 30
	c.add_child(panel)
	
	var vb = panel.get_child(0)
	
	# 确保初始化
	data.guardian_system.init_guardian(current_hero_id)
	var gs = data.guardian_spirits.get(current_hero_id, {})
	if gs.is_empty():
		c._show_success_popup("该门客没有守护灵", 0.0, "warn")   # 【改】飘字退休→warn 弹窗
		return
	
	# 等级与加成信息
	var level_lbl = Label.new()
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cap = data.guardian_system.get_level_cap(current_hero_id)
	if cap < 6000:
		level_lbl.text = "守护灵等级：Lv.%d / %d（阶段上限）" % [gs.level, cap]
	else:
		level_lbl.text = "守护灵等级：Lv.%d / 6000" % gs.level
	level_lbl.add_theme_font_size_override("font_size", 18)
	level_lbl.add_theme_color_override("font_color", UiHelpers.PAPER_TEXT)
	vb.add_child(level_lbl)
	
	var bonus_lbl = Label.new()
	bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var apt = data.get_hero_guardian_aptitude(current_hero_id)
	var pct = data.get_hero_guardian_percent(current_hero_id)
	bonus_lbl.text = "资质+%d  |  赚钱+%.0f%%" % [apt, pct * 100]
	vb.add_child(bonus_lbl)
	
	# 阶段列表（滚动）
	var list: VBoxContainer = c.popup_scroll(vb)
	list.custom_minimum_size = Vector2(0, 240)   # 列表固定显示高度（组件滚动区默认无下限高）
	
	for i in range(data.guardian_system.PHASES.size()):
		var phase = data.guardian_system.PHASES[i]
		var full = data.guardian_system.is_phase_full(current_hero_id, i)
		var unlocked = data.guardian_system.is_phase_unlocked(current_hero_id, i)
		
		
		var info = Label.new()
		var status_text = ""
		if full:
			status_text = "【已注满】"
			info.add_theme_color_override("font_color", UiHelpers.PAPER_OK)   # 【新增】点亮态（金→达标绿，纸面金字不可读）
		elif unlocked:
			status_text = "【已解锁】"
		else:
			status_text = "【未解锁】"
			info.add_theme_color_override("font_color", UiHelpers.PAPER_TEXT_SUB)   # 【新增】未解锁（灰→次级色）
		
		info.text = "%s %s  赚钱+%.0f%%  技能：%s(+%d/级)" % [
			phase.name, status_text, phase.income_pct * 100, phase.skill_name, phase.skill_apt
		]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(info)
	
	# 注灵区
	var cost = data.guardian_system.get_level_up_cost(gs.level)
	var has_yulin = data.items.get("yulin_jue", 0)
	
	var up_box = HBoxContainer.new()
	up_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(up_box)
	
	var up_btn = Button.new()
	up_btn.text = "注灵\n%d/%d" % [has_yulin, cost]
	# 【改】批次②③④-B9：按钮内嵌成本不适用统一消耗行，按 B6 边界保持整钮红绿
	up_btn.add_theme_color_override("font_color", c._cost_color(int(has_yulin), int(cost)))
	up_btn.custom_minimum_size = Vector2(120, 50)
	up_btn.pressed.connect(_on_guardian_level_up)
	up_box.add_child(up_btn)
	
	var batch_check = CheckBox.new()
	batch_check.text = "十连"
	batch_check.button_pressed = _guardian_batch   # 【新增】恢复上次勾选状态
	batch_check.add_theme_icon_override("checked", load("res://assets/common/check_on.png"))
	batch_check.add_theme_icon_override("unchecked", load("res://assets/common/check_off.png"))
	batch_check.add_theme_constant_override("icon_max_width", 20)
	batch_check.toggled.connect(func(pressed): _guardian_batch = pressed)  # 【新增】记录变化
	up_box.add_child(batch_check)
	
	# 【改】幻化区：一个按钮打开独立弹窗，避免面板挤出去
	var avatar_btn = Button.new()
	avatar_btn.text = "幻化形象"
	avatar_btn.custom_minimum_size = Vector2(120, 40)
	avatar_btn.pressed.connect(_show_guardian_avatar_popup)
	vb.add_child(avatar_btn)
	
	# 【改】UI统一批次①：底部关闭钮移除（右上✕接管）

# 【新增】注灵升级
func _on_guardian_level_up():
	var batch = false
	if c.has_node("GuardianPanel"):
		var panel = c.get_node("GuardianPanel")
		# 在面板子节点中找十连勾选框
		for child in panel.get_child(0).get_children():
			if child is HBoxContainer:
				for c2 in child.get_children():
					if c2 is CheckBox and c2.text == "十连":
						batch = c2.button_pressed
						break
	
	var upgraded = data.guardian_system.level_up(current_hero_id, batch)
	if upgraded > 0:
		_show_guardian_panel()  # 刷新面板
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		# 【新增】批次②③④-B4：失败反馈——阶段上限与蕴灵珏不足分开提示（不写模糊文案）
		var gs_now: Dictionary = data.guardian_system.get_guardian(current_hero_id)
		if int(gs_now.get("level", 0)) >= data.guardian_system.get_level_cap(current_hero_id):
			c._show_success_popup("已达当前阶段上限", 0.0, "warn")   # 【改】飘字退休→warn 弹窗
		else:
			c._show_success_popup("蕴灵珏不足", 0.0, "warn")   # 【改】飘字退休→warn 弹窗

# 【改】切换幻化后同步刷新弹窗（如果打开着）
func _on_guardian_avatar_selected(avatar_id: String):
	data.guardian_system.set_avatar(current_hero_id, avatar_id)
	_show_guardian_panel()  # 刷新主面板
	if c.has_node("GuardianAvatarPopup"):
		_show_guardian_avatar_popup()  # 刷新幻化弹窗
	update_hero_panel()
	c.update_all_ui()

# 【改】解锁幻化后同步刷新弹窗
func _on_guardian_avatar_unlock(avatar_id: String):
	var res = data.guardian_system.unlock_avatar(current_hero_id, avatar_id)
	if res:
		_show_guardian_panel()
		if c.has_node("GuardianAvatarPopup"):
			_show_guardian_avatar_popup()
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c.flash_red("GuardianAvatarPopup")   # 【新增】闪红审计：操作失败反馈（2026-09-19）
		c._show_success_popup("道具不足，无法解锁", 0.0, "warn")   # 【改】飘字退休→warn 弹窗

# 【新增】守护灵技能升级回调
func _on_guardian_skill_upgrade(skill_idx: int, mode: String):
	var upgraded = data.guardian_system.upgrade_skill(current_hero_id, skill_idx, mode == "bulk", _use_baiye)
	if upgraded > 0:
		update_hero_panel()
		c.update_all_ui()
		c.update_bag_list()
	else:
		c._show_success_popup("百业经验不足" if _use_baiye else "资质丹不足", 0.0, "warn")   # 【新增】批次②③④-B4：失败反馈   # 【改】飘字退休→warn 弹窗

# 【新增】打开幻化形象选择弹窗（从守护灵面板独立出来，避免内容过多挤出去）
func _show_guardian_avatar_popup():
	if c.has_node("GuardianAvatarPopup"):
		var old = c.get_node("GuardianAvatarPopup")
		c.remove_child(old)
		old.queue_free()
	
	var vw = c.get_viewport_rect().size
	var popup = c._create_base_popup("幻化形象", Vector2(min(vw.x - 40, 480), min(vw.y - 80, 600)))
	popup.name = "GuardianAvatarPopup"
	popup.z_index = 35  # 高于 GuardianPanel(30)
	c.add_child(popup)
	
	var vb = popup.get_child(0)
	
	data.guardian_system.init_guardian(current_hero_id)
	var gs = data.guardian_spirits.get(current_hero_id, {})
	
	for av in data.guardian_system.AVATARS:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var info: Label = null   # 【改】批次②③④-B9：未解锁形象不再用整行 Label 着色，改走统一消耗行
		var has_unlocked = gs.avatars.get(av.id, false)
		var is_current = gs.get("avatar", "mingling") == av.id
		var item_name = ""
		if av.unlock_item != "" and data.ITEM_CONFIG.has(av.unlock_item):
			item_name = data.ITEM_CONFIG[av.unlock_item].name   # 仅保留道具名，是否足够由消耗行红绿表达
		
		if is_current:
			info = Label.new()
			info.text = "【%s】当前形象" % av.name
			info.add_theme_color_override("font_color", UiHelpers.PAPER_OK)
		elif has_unlocked:
			info = Label.new()
			info.text = "【%s】已解锁" % av.name
		else:
			var have: int = int(data.items.get(av.unlock_item, 0))
			# 【改】批次②③④-B9：形象解锁消耗统一（拥有/消耗）；消耗行横向扩展，保持右侧操作钮贴行尾
			var avatar_cost_row: HBoxContainer = c._add_cost_row(row, "【%s】%s" % [av.name, item_name], have, 100)
			avatar_cost_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if info != null:
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(info)
		
		var btn = Button.new()
		# 【改】批次B13：形象行操作钮放大（旧 80×32 行尾小钮 → 120×44 主操作钮）
		btn.custom_minimum_size = Vector2(120, 44)
		btn.add_theme_font_size_override("font_size", 13)
		if is_current:
			btn.text = "使用中"
			btn.disabled = true
		elif has_unlocked:
			btn.text = "幻化"
			btn.pressed.connect(_on_guardian_avatar_selected.bind(av.id))
		else:
			btn.text = "解锁"
			btn.pressed.connect(_on_guardian_avatar_unlock.bind(av.id))
		row.add_child(btn)
		vb.add_child(row)
	


func _on_talent_btn_clicked():
	_show_talent_panel("talent")

# 【新增】天赋面板标签切换：关掉当前面板按新标签重建（按钮经 bind 传参，避开 GDScript 闭包捕获循环变量坑）
func _on_talent_tab_clicked(tab_id: String):
	_talent_tab = tab_id   # 【新增】页签类变量记忆（重建刷新不跳页）
	if c.has_node("TalentPanel"):
		var old = c.get_node("TalentPanel")
		c.remove_child(old)
		old.queue_free()
	_show_talent_panel(tab_id)

# 【改】天赋面板（批次①）：顶部=精进区（公共）；下部标签页【独有天赋】/【精进技能】
# 重建刷新模式沿用信物/风姿面板惯例（remove_child+queue_free 防同名冲突）
func _show_talent_panel(tab_id: String = "talent"):
	_talent_tab = tab_id   # 【新增】重建前先记忆页签（精进刷新沿用当前页）
	if current_hero_id == "" or not data.heroes.has(current_hero_id): return
	if c.has_node("TalentPanel"):
		var old = c.get_node("TalentPanel")
		c.remove_child(old)
		old.queue_free()
	data.talent_system.sync_skills(current_hero_id)   # 打开前幂等同步已解锁技能
	
	var popup = c._create_base_popup("【天赋】鬼斧神工", Vector2(460, 600))
	popup.name = "TalentPanel"
	popup.z_index = 30
	c.add_child(popup)
	var vb = popup.get_child(0)
	
	# ── 精进区（公共置顶：精进同时加成天赋与技能，不属于任一标签页）──
	_fill_talent_refine_area(vb)
	
	# ── 标签页切换：天赋 / 技能（选中金色高亮）──
	var tab_box = HBoxContainer.new()
	tab_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_box.add_theme_constant_override("separation", 16)
	vb.add_child(tab_box)
	# 【改】页签重命名（批次①）：原"天赋"占位页=独有天赋，"技能"页=精进技能
	for t in [["talent", "独有天赋"], ["skill", "精进技能"]]:
		var tbtn = Button.new()
		tbtn.text = t[1]
		tbtn.custom_minimum_size = Vector2(140, 36)
		if t[0] == tab_id:
			tbtn.add_theme_color_override("font_color", UiHelpers.PAPER_OK)
		tbtn.pressed.connect(_on_talent_tab_clicked.bind(t[0]))
		tab_box.add_child(tbtn)
	
	if tab_id == "talent":
		# ── 独有天赋页：品质天赋三段式（批次①实装）──
		_fill_unique_talent_tab(vb)
	else:
		_fill_talent_skill_tab(vb)
	

# 【改】天赋精进区（2026-09-24 用户拍板精简）：当前星级生效值一行 + 精进按钮；未满足仅红字原因
func _fill_talent_refine_area(vb):
	var ts = data.talent_system
	var star = ts.get_star(current_hero_id)
	var max_star = ts.get_max_star()
	var item_name = data.ITEM_CONFIG.get(ts.get_cost_item(), {}).get("name", ts.get_cost_item())

	# ── 当前星级生效值（替换制一行带过）──
	var info_lbl = Label.new()
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if star > 0:
		var cur = ts.get_star_cfg(star)
		info_lbl.text = "【鬼斧神工】%d星/%d星 · 固定赚钱+%s/秒 · 百分比赚钱+%d%%（替换制）" % [
			star, max_star,
			c.format_number(int(cur.get("flat_income", 0))),
			int(float(cur.get("income_pct", 0.0)) * 100)
		]
	else:
		info_lbl.text = "【鬼斧神工】未精进（0星）"
	vb.add_child(info_lbl)

	# ── 精进按钮（消耗在按钮上；未满足只红字原因，要求明细不再罗列——2026-09-24 用户拍板精简）──
	if star < max_star:
		var check = ts.get_refine_check(current_hero_id)
		if not check.ok:
			var reason_lbl = Label.new()
			reason_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			reason_lbl.add_theme_color_override("font_color", Color("#ff6666"))
			reason_lbl.text = "未满足：" + "；".join(check.reasons)
			vb.add_child(reason_lbl)
		var cfg = ts.get_star_cfg(star + 1)
		var refine_btn = Button.new()
		refine_btn.custom_minimum_size = Vector2(130, 48)
		refine_btn.text = "精进%d星\n%d【%s】" % [star + 1, int(cfg.get("cost", 0)), item_name]
		# 【改】批次②③④-B9：按钮内嵌成本不适用统一消耗行，按 B6 边界保持整钮红绿（置灰时同步）
		var refine_col: Color = c._cost_color(int(data.items.get(ts.get_cost_item(), 0)), int(cfg.get("cost", 0)))
		refine_btn.add_theme_color_override("font_color", refine_col)
		refine_btn.add_theme_color_override("font_disabled_color", refine_col)
		refine_btn.disabled = not check.ok
		refine_btn.pressed.connect(func():
			var res = ts.refine(current_hero_id)
			if res.get("ok", false):
				_show_talent_panel(_talent_tab)   # 原地页签重建刷新
				update_hero_panel()           # 星级/赚速变化，门客面板对账
				c.update_all_ui()
				c.update_bag_list()
		)
		vb.add_child(refine_btn)
	else:
		var full_lbl = Label.new()
		full_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		full_lbl.add_theme_color_override("font_color", UiHelpers.PAPER_OK)
		full_lbl.text = "已精进至满星（%d星）" % max_star
		vb.add_child(full_lbl)

# 【改】独有天赋页（2026-09-24 用户拍板精简）：只显示当前品质档效果，其余档不再展示；
# 未实装活动向效果维持灰显"后续版本开放"（口径不变）；玩家只看精进后当前实际数值（批次⑤渲染）
func _fill_unique_talent_tab(vb):
	var ts = data.talent_system
	var cfg = ts.get_hero_talent_cfg(current_hero_id)
	var cur_tier = ts.get_current_tier(current_hero_id)
	if cfg.is_empty() or cur_tier == "" or not cfg.get("tiers", {}).has(cur_tier):
		var tip = Label.new()
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.add_theme_color_override("font_color", UiHelpers.PAPER_TEXT_SUB)
		tip.text = "该门客没有天赋"
		vb.add_child(tip)
		return
	var list: VBoxContainer = c.popup_scroll(vb)
	list.custom_minimum_size = Vector2(420, 260)   # 列表固定显示高度（组件滚动区默认无下限高）
	list.add_theme_constant_override("separation", 6)   # 原列表行距覆写保留
	for t in cfg.get("tiers", {}).get(cur_tier, []):
		var row = Label.new()
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# 未实装活动向效果灰显"后续版本开放"，不显示数值文案（批次④收口口径不变）
		if ts.is_unwired_talent_kind(str(t.get("kind", ""))):
			row.add_theme_color_override("font_color", UiHelpers.PAPER_TEXT_SUB)
			row.text = "【%s】后续版本开放" % str(t.get("name", ""))
		else:
			row.add_theme_color_override("font_color", Color("#7ee787"))
			row.text = "【%s】%s" % [str(t.get("name", "")), ts.get_effect_desc(t, current_hero_id)]
		list.add_child(row)

# 【新增】天赋【技能】页内容：解锁技能列表 + 规则说明（精进区在面板顶部公共区）
func _fill_talent_skill_tab(vb):
	var h = data.heroes[current_hero_id]
	var ts = data.talent_system
	var star = ts.get_star(current_hero_id)
	var max_star = ts.get_max_star()
	
	# ── 解锁技能列表：已解锁显示当前等级（技能栏用资质丹升级），未解锁灰色显示星级门槛 ──
	var skill_title = Label.new()
	skill_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill_title.text = "—— 解锁技能 ——"
	vb.add_child(skill_title)
	var list: VBoxContainer = c.popup_scroll(vb)
	list.custom_minimum_size = Vector2(420, 200)   # 列表固定显示高度（组件滚动区默认无下限高）
	list.add_theme_constant_override("separation", 4)   # 原列表行距覆写保留
	for s in range(1, max_star + 1):
		var scfg = ts.get_star_cfg(s)
		var sname: String = scfg.get("skill_name", "")
		if sname == "": continue
		var apt = int(scfg.get("skill_aptitude_per_level", 1))
		var row = Label.new()
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if s <= star:
			# 已解锁：在门客技能栏按名字找当前等级/上限
			var found = null
			for sk in h.aptitude_skills:
				if sk.name == sname:
					found = sk
					break
			var lv = int(found.level) if found != null else 0
			var cap: int = int(found.max_level) if found != null else 200
			cap += data.get_initial_skill_cap_bonus()   # 天赋解锁技能也在资质技能栏升级，与技能栏同口径叠加勋章聚合上限
			row.text = "【%s】Lv.%d/%d  每级%d资质·%d资质丹" % [sname, lv, cap, apt, apt]
		else:
			row.text = "【%s】精进%d星解锁（每级%d资质）" % [sname, s, apt]
			row.add_theme_color_override("font_color", UiHelpers.PAPER_TEXT_SUB)
		list.add_child(row)
	
	# ── 规则说明 ──
	var hint_lbl = Label.new()
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_color_override("font_color", Color("#a89ec7"))
	hint_lbl.text = "按当前星级替换（不累加）；解锁技能在门客【技能】页用资质丹升级"
	vb.add_child(hint_lbl)

# ============ 【新增】门客属性构成弹窗（2026-09-25 用户拍板） ============
# 入口=面板资质行"?"小钮；资质/等级/赚钱三段全来源构成，零值行也显示（主要供测试对账，玩家同可见）。
# 数据=HeroData.get_attr_breakdown 打开时现场重算（单门客毫秒级，显示打开瞬间精确值，与生效口径同源）。
func _show_attr_breakdown():
	if current_hero_id == "" or not data.heroes.has(current_hero_id): return
	c._safe_close("AttrBreakdownPopup")
	var bd: Dictionary = HeroData.get_attr_breakdown(data, current_hero_id)
	var popup = c._create_base_popup("门客属性", Vector2(560, 920))
	popup.name = "AttrBreakdownPopup"
	c.add_child(popup)   # 弹窗工厂只创建不挂树，必须自行 add_child
	var vb = popup.get_child(0)
	# 长列表自加滚动区（弹窗工厂只给标题+VBox）
	var list: VBoxContainer = c.popup_scroll(vb)
	list.custom_minimum_size = Vector2(484, 0)   # 第七章：固定窗内容净宽 484；高度交给 ScrollContainer 自适应（原 520×780 会把窗撑大再整体缩 0.9）
	list.add_theme_constant_override("separation", 6)   # 原列表行距覆写保留
	# 资质段
	_bd_section(list, "资质 %d" % int(bd.get("apt_total", 0)))
	_bd_grid(list, bd.get("apt_rows", []), false)
	# 等级段（上限公式=50+突破×50，与 hero_system 升级处一致）
	_bd_section(list, "门客等级 %d" % int(bd.get("level", 0)))
	_bd_grid(list, [["等级", int(bd.get("level", 0))], ["突破次数", int(bd.get("bt", 0))]], false)
	_bd_section(list, "等级上限 %d" % int(bd.get("level_cap", 0)))
	_bd_grid(list, [["基础", 50], ["突破", int(bd.get("bt", 0)) * 50]], false)
	# 赚钱段：基础（资质×等级×突破）+ 固定组 + 百分比组
	_bd_section(list, "赚钱 %s/秒" % c.format_number(int(bd.get("income_total", 0))))
	_bd_grid(list, [["基础", int(bd.get("income_base", 0))]], false)
	_bd_grid(list, bd.get("flat_rows", []), false)
	_bd_grid(list, bd.get("pct_rows", []), true)

# 构成弹窗段标题（金色居中）
func _bd_section(parent: VBoxContainer, text: String):
	var lbl = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", UiHelpers.PAPER_TEXT)
	parent.add_child(lbl)

# 构成弹窗三列行格：rows=[[名, 值]…]；is_pct=true 时值按小数制百分比显示（0.02→+2.0%）
# 单元格钉死 153 宽（ScrollContainer 不把宽度分给子控件；第七章固定窗内容净宽 484 → 3×153+2×12=483 刚好塞满）
func _bd_grid(parent: VBoxContainer, rows: Array, is_pct: bool):
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(grid)
	for r in rows:
		var cell = Label.new()
		if is_pct:
			cell.text = "%s +%.1f%%" % [str(r[0]), float(r[1]) * 100.0]
		else:
			cell.text = "%s +%s" % [str(r[0]), c.format_number(int(r[1]))]
		cell.add_theme_font_size_override("font_size", 14)
		cell.add_theme_color_override("font_color", Color("#e8e4f3"))
		cell.custom_minimum_size = Vector2(153, 0)
		grid.add_child(cell)

# ============ 【新增】门客搜索（物品盒子同款，2026-10-06） ============

# 搜索行：固定在门客页顶部（只创建一次），输入实时过滤门客卡
# 底条=职业页签（全部/士农工商侠）+放大镜（弹搜索框）；此前这里是无内容空条（顶栏隐藏后露出）
func _refresh_hero_top_bar():
	var top = c.get_node_or_null("PageContainer/HeroPage/HeroScene/HeroTopBar")
	if top == null:
		return
	var cnt = top.get_node_or_null("CountLabel")
	if cnt:
		cnt.text = "门客数量：%d" % data.heroes.size()
	var tot = top.get_node_or_null("TotalLabel")
	if tot:
		tot.text = "门客总赚钱：%s" % c.format_number(data.get_heroes_total_income())

func _set_hero_career(career: String):
	_hero_career = career
	for k in _hero_career_btns.keys():
		_hero_career_btns[k].modulate = Color(1.25, 1.18, 0.85) if k == career else Color(1, 1, 1, 0.55)
	_apply_hero_filter()

func _apply_hero_filter():
	var grid: GridContainer = c.get_node_or_null("PageContainer/HeroPage/HeroScene/HeroScroll/HeroGrid")
	if grid == null:
		return
	for card in grid.get_children():
		var hid := str(card.get_meta("hero_id", str(card.name).trim_suffix("_hero_locked").trim_suffix("_hero")))
		var cfg: Dictionary = data._hero_configs.get(hid, {})
		card.visible = (_hero_career == "" or str(cfg.get("category", "")) == _hero_career)
