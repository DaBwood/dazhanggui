# 门客详情页·原件直载（2026-11-04 重写）
# 原件：Patrons/Info（96 个子件全部是原作控件），本页只绑数据 + 接线，不画任何控件。
# 数据来源一律走 hero_page.gd 既有逻辑（collect_tab_items 复用 _fill_*，m01547 用户要求），本页不另算。
# 对照基准：模拟器原作「门客 → 任一门客 → 门客培养」。
class_name PatronsInfoPage
extends FguiPage

const PORTRAIT_DIR := "res://assets/portraits/heroes/"
const ITEM_ICON_DIR := "res://assets/items/icons/"
# 技能条目原件（列表项）：Patrons/SkillItem
const SKILL_ITEM_URL := "ui://dpmcwa3bj03d5l"
const TAB_IDS: Array = ["skill", "shop", "costume", "halo"]
const TAB_TITLES: Array = ["技能", "副业", "服装", "光环"]
const PANEL_NAMES: Array = ["skillPanel", "byworkSkillPanel", "clothingSkillPanel", "combSkillPanel"]

var hero_id := ""
var _tab := 0
var _items: Array = []
var _sel: Dictionary = {"skill": 0, "shop": 0, "costume": 0, "halo": 0}
var _tabs_bound := false
var _overlay: Control = null
var _cur_single: Callable = Callable()
var _cur_bulk: Callable = Callable()


func _init(p_c: Node) -> void:
	super._init(p_c, "Patrons", "Info")


# ── 绑数据 ────────────────────────────────────────────────
func _bind() -> void:
	var p: Dictionary = {}
	if _payload is Dictionary:
		p = _payload
	hero_id = str(p.get("hero_id", ""))
	_bind_tabs()
	_bind_header(p)
	if hero_id == "":
		return
	_show_tab(_tab)


func _bind_header(p: Dictionary) -> void:
	# 名字竖牌（控制器 name 只有 0=正常 / 1=韩国空格显示 两页）
	text("name_item/txt_name", str(p.get("name", "")))
	ctrl("name_item", "name", 0)
	# 品阶竖牌：qualityItem 里 n0..n6 是六档现成竖牌（平凡/优秀/卓越/传奇/无双/神话），
	# 项目 quality 0..3 = 优秀/卓越/传奇/无双 ⇒ 用 n(quality+1)。原来只显示默认的 n0（平凡），
	# 所以传奇门客挂着「平凡」标签（m01485 用户当场指出）。
	_bind_quality(int(p.get("quality", 0)))
	# 精进星级：starItem 控制器 c1 = 星数0..5
	ctrl("star_item", "c1", clampi(int(p.get("star", 0)), 0, 5))
	# 横条：4 组「等级 / 职业 / 资质 / 交情」
	var names: Array = ["等级:", "职业:", "资质:", "交情:"]
	var vals: Array = [
		str(p.get("level", "")),
		str(p.get("job", "")),
		str(p.get("qual", "")),
		str(p.get("friend", "")),
	]
	for i in range(4):
		text("txt_attr_name_" + str(i + 1), names[i])
		text("txt_attr_" + str(i + 1), vals[i])
	# 珍兽四格（兽 / 渔获 / 促织 / 守护灵）
	text("txt_animals_name", str(p.get("beast", "")))
	text("txt_fish_name", str(p.get("fish", "")))
	text("txt_cricket_name", str(p.get("cricket", "")))
	text("txt_guardian_name", str(p.get("guardian", "")))
	_bind_portrait(str(p.get("portrait", "")))
	_bind_animals(p)
	_bind_promotion(p)
	_bind_level_plate(p)
	_bind_left_buttons()
	_bind_run_labels(p)


# 四种珍兽槽（兽 / 渔获 / 促织 / 守护灵）：
# 原件无论装没装都留着圆框 + 红漆名条——空槽名条写分类名（珍兽/鱼类/促织/守护），只有「+」浮在框上
# （m02910 用户：「珍兽的框和名字标签都没了」，对照模拟器 白月初/小舞 页面）
const ANIMAL_SLOTS: Array = [
	["animals_item", "bg_animals_name", "txt_animals_name", "珍兽"],
	["fish_item", "bg_fish_name", "txt_fish_name", "鱼类"],
	["cricket_item", "bg_cricket_name", "txt_cricket_name", "促织"],
	["guardian_item", "bg_guardian_name", "txt_guardian_name", "守护"],
]
# 装填时的名条字：原作写等级（兽/促织/守护「N级」、渔获「N阶」），空槽才写分类名（m03910 第六点）
const ANIMAL_LEVEL_KEYS: Array = ["beast_lv", "fish_lv", "cricket_lv", "guardian_lv"]


func _bind_animals(p: Dictionary) -> void:
	var equipped: Array = [
		str(p.get("beast", "")),
		str(p.get("fish", "")),
		str(p.get("cricket_name", p.get("cricket", ""))),
		str(p.get("guardian", "")),
	]
	var has_guardian: bool = bool(p.get("has_guardian", true))
	for i in range(ANIMAL_SLOTS.size()):
		var s: Array = ANIMAL_SLOTS[i]
		var slot := str(s[0])
		var bar := find(str(s[1]))
		var lbl := find(str(s[2]))
		var add := find(slot + "/img_add")
		var bg := find(slot + "/bg_item")
		var ico := find(slot + "/icon_item")
		var frame := find(slot + "/n0")
		# 守护灵槽：只有无双及以上门客才有（原件 孙膑/小舞 只有三格）
		if i == 3 and not has_guardian:
			for o in [bar, lbl, add, bg, ico, frame]:
				if o != null:
					o.visible = false
			continue
		var filled: bool = str(equipped[i]) != ""
		if frame != null:
			frame.visible = true
		if bar != null:
			bar.visible = true
		if lbl != null:
			lbl.visible = true
			if "text" in lbl:
				var lv_txt := str(p.get(str(ANIMAL_LEVEL_KEYS[i]), "")) if filled else ""
				lbl.set("text", lv_txt if lv_txt != "" else (str(equipped[i]) if filled else str(s[3])))
		if bg != null:
			bg.visible = filled
		if ico != null:
			ico.visible = filled
		if add != null:
			add.visible = not filled
		# 四个槽都可点（m03910）：珍兽→选兽、鱼类→选鱼、促织→选蛐蛐、守护→守护灵面板
		_bind_animal_click(slot, i)


# 槽点击：一律转给 hero_page 里既有的选择器/面板，本页不重复业务逻辑
func _bind_animal_click(p_slot: String, p_idx: int) -> void:
	var slot_o := find(p_slot)
	if slot_o == null:
		return
	var hp = c.get("hero_page")
	if hp == null:
		return
	on_obj(slot_o, func():
		match p_idx:
			0: hp._show_beast_selector_for_hero()
			1: hp._show_fish_selector_for_hero()
			2: hp._show_cuzhi_selector()
			3: hp._show_guardian_panel()
	)


# 晋升/赋诗印章：原件把每种机制做成一颗独立印章（btnPromotion/btnCookGod/btnXuYuan…），
# 同一坐标叠了十来颗、默认全显示 → 糊成一团还互相盖黑底。按 heroes.json 的 promotion.name 只留一颗，
# 并把印章图案换成对应机制的原件图（赋诗=btnFushi、厨艺=imgBtn1…）。
# 没有 promotion 字段的门客（如敦煌匠神）一颗都不显示 —— m02190 用户：「这个门客是没有晋升机制的」。
const PROMO_SEALS: Array = [
	"btn_xu_yuan", "btn_cook_god", "btn_promotion", "btn_practice", "btn_mojin",
	"btn_fu_zheng", "btn_mu_lan", "btn_zhen_huan", "btn_fengkui", "btn_breaking_devil",
	"btn_apprentice_ling_xi", "btn_follower_tong_chai",
]
const PROMO_ART: Dictionary = {
	"赋诗": "btnFushi", "厨艺": "imgBtn1", "晋升": "btnPromotion1", "修炼": "btnPractice",
	"摸金": "btnTomb", "辅政": "btnLevelUp", "军旅": "img_junlv", "续缘": "btnXuYuan1",
	"通财": "btn_Tongcai", "祈愿": "btnQiYue1", "易师": "btn_change", "破魔": "btnExorcism",
	"血战": "btnBlood", "突破": "btnBreak", "灵犀": "btnLingXi", "凤魁": "btnPractice2",
}


func _bind_promotion(p: Dictionary) -> void:
	for nm in PROMO_SEALS:
		var o := find(str(nm))
		if o != null:
			o.visible = false
	# promo_kind 由 hero_page 判好（凤魁 / 简单晋升 / 普通晋升，判定与旧面板 PromoBtn 同口径）
	var kind := str(p.get("promo_kind", ""))
	if kind == "":
		return
	var promo: Dictionary = p.get("promotion", {}) if p.get("promotion") is Dictionary else {}
	var promo_name := str(promo.get("name", ""))
	var btn := find("btn_promotion")
	if btn == null:
		return
	var art := ""
	if kind == "fengkui":
		art = str(PROMO_ART.get("凤魁", ""))
	elif kind == "simple":
		art = str(PROMO_ART.get("晋升", ""))
	else:
		art = str(PROMO_ART.get(promo_name, ""))
	btn.visible = true
	_set_seal_art("btn_promotion", art)
	# m02910 用户：「赋诗系统还没接入」→ 印章直接开既有面板（hero_panel_promo 那三套），不弹占位提示
	var hp = c.get("hero_page")
	if kind == "fengkui":
		on_obj(btn, func():
			if hp != null:
				hp.promo._on_fengkui_btn_clicked()
		)
	elif kind == "simple":
		on_obj(btn, func():
			if hp != null:
				hp.promo._on_simple_promote_clicked()
		)
	else:
		on_obj(btn, func():
			if hp != null:
				hp.promo._on_promo_btn_clicked()
			else:
				c._show_success_popup("%s系统后续版本开放" % promo_name, 0.0, "warn")
		)


# 印章渲染器。原件底板（n0）是「黑底 + 黄橙发光」的 ETC1 位图、不带 alpha：
# · 直接画 → 黑方块（m02190）
# · FGUI 加色混合 BLEND_ADD → 黑底没了，但压在亮背景上会把发光加成一块亮黄方块（m02910「升级按钮后面还有个图案」）
# 正解：隐藏原件底板，自建 TextureRect + 「亮度当 alpha」的 shader：黑底全透明，米色印章与柔光原样保留。
# 注意 FGUI 每帧会重置自己节点的 material/blend_mode，只有自建的普通节点能保住 ShaderMaterial。
const SEAL_ART_NAME := "SealArt"
const SEAL_SHADER_CODE := """shader_type canvas_item;

// 图集 UV 补齐：包里的印章是图集 AtlasTexture，画到 shader 里的 UV 是「整张 2048 图集」的坐标
// （实测只有 0..0.06 / 0.26..0.32 这么一小块），直接用 (UV-0.5) 算菱形会整块被切掉。
// 传入 region 在图集里的归一化矩形，先还原成「印章自身 0..1」再算遮罩。
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = max(c.r, max(c.g, c.b));
	// 印章位图是「方形底 + 45° 菱形印章」的 ETC1 无 alpha 图（黑底、方角、菱形边缘还有橙金光弧）。
	// ① 亮度当 alpha：黑底全透明；
	// ② 菱形遮罩：把 UV 旋转 45° 后取切比雪夫距离，方形四角（底色 + 光弧）整块切掉，
	//    只留 45° 菱形印面 —— 原件就是这么干净的一颗印章（m02910 第 3 条）。
	vec2 t = (UV - uv_rect.xy) / uv_rect.zw;
	vec2 p = (t - vec2(0.5)) * vec2(1.0, 1.008);
	vec2 rp = vec2(p.x - p.y, p.x + p.y) * 0.70710678;
	float d = max(abs(rp.x), abs(rp.y));
	float mask = 1.0 - smoothstep(0.33, 0.37, d);
	float a = smoothstep(0.30, 0.68, lum) * mask;
	COLOR = vec4(c.rgb, c.a * a);
}
"""
var _seal_shader: Shader = null


func _set_seal_art(p_btn: String, p_item: String) -> void:
	var btn := find(p_btn)
	if btn == null or btn.node == null:
		return
	var plate := find(p_btn + "/n0")
	if plate != null:
		plate.visible = false
		if plate.node is CanvasItem:
			(plate.node as CanvasItem).visible = false
	var host := btn.node as Control
	if host == null:
		return
	var old := host.get_node_or_null(SEAL_ART_NAME)
	if old != null:
		host.remove_child(old)
		old.queue_free()
	if p_item == "":
		return
	var tex := _pkg_texture(p_item)
	if tex == null:
		return
	if _seal_shader == null:
		_seal_shader = Shader.new()
		_seal_shader.code = SEAL_SHADER_CODE
	var tex_rect := TextureRect.new()
	tex_rect.name = SEAL_ART_NAME
	tex_rect.set_meta("page_extra", true)
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _seal_shader
	# 图集纹理：把 region 在图集里的归一化矩形喂给 shader，遮罩才能按「印章自身」算
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas != null:
			var asz: Vector2 = at.atlas.get_size()
			if asz.x > 0.0 and asz.y > 0.0:
				mat.set_shader_parameter("uv_rect", Vector4(
					at.region.position.x / asz.x,
					at.region.position.y / asz.y,
					at.region.size.x / asz.x,
					at.region.size.y / asz.y))
	tex_rect.material = mat
	host.add_child(tex_rect)


func _pkg_texture(p_item: String) -> Texture2D:
	var url: String = FGUIPackage.get_item_url("Patrons", p_item)
	if url == "":
		return null
	return FGUIPackage.get_item_asset_by_url(url) as Texture2D


# 品阶竖牌：原件 qualityItem 的 n1..n6（imgQuality2..7）图集不全，运行时会显示成白条。
# 改用项目里已验过的同套美术 assets/heroes/banner_q0..q4.png（优秀/卓越/传奇/无双/神话）
# 叠在 qualityItem 的原始矩形上，其余子件一律隐藏。
func _bind_quality(p_quality: int) -> void:
	var ni := find("name_item")
	var qi := find("name_item/quality_item") as FGUIComponent
	if qi == null:
		return
	for i in range(qi.num_children):
		var ch: FGUIObject = qi.get_child_at(i)
		ch.visible = false
	qi.visible = false
	if ni == null or ni.node == null:
		return
	var host := ni.node as Control
	for ch in host.get_children():
		if ch.has_meta("page_quality_plate"):
			ch.queue_free()
	var tex: Texture2D = null
	var path := "res://assets/heroes/banner_q%d.png" % clampi(p_quality, 0, 4)
	if ResourceLoader.exists(path):
		tex = load(path)
	if tex == null:
		return
	var tex_rect := TextureRect.new()
	tex_rect.name = "QualityPlate"
	tex_rect.set_meta("page_quality_plate", true)
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 注意：生成的包装类（UI_Basic3QualityItem）不暴露 position/size，只能取底层 Node
	var qnode := qi.node as Control
	if qnode == null:
		return
	tex_rect.position = qnode.position
	tex_rect.size = qnode.size
	host.add_child(tex_rect)
	host.move_child(tex_rect, 0)


# 立绘：原件这里挂 Spine 骨骼，项目暂无 Spine 运行时 → 用静态立绘占位（重绑时先清旧的）
func _bind_portrait(p_portrait: String) -> void:
	# skeletonDefault1/2 是骨架上场前的「深色渐变占位图」，原件在有真实立绘时会摘掉。
	# 不摘会把整页（含背景）压成一片黑棕渐变（m02190 用户给的 BG1 显示不出来就是它盖的）。
	for nm in ["skeleton_default_1", "skeleton_default_2"]:
		var sd := find(nm)
		if sd != null:
			sd.visible = false
	var sk := find("skeleton_container")
	if sk == null or sk.node == null:
		return
	for ch in (sk.node as Node).get_children():
		if ch.has_meta("page_extra"):
			ch.queue_free()
	if p_portrait == "":
		return
	var tex := _hero_texture(p_portrait)
	if tex == null:
		return
	var tex_rect := TextureRect.new()
	tex_rect.name = "PortraitPlaceholder"
	tex_rect.set_meta("page_extra", true)
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(sk.node as Node).add_child(tex_rect)


func _hero_texture(p_id: String) -> Texture2D:
	# 穿戴服装优先（与手搓面板 update_hero_panel 同口径）
	if data != null and data.has_method("costume_system") == false:
		pass
	if data != null:
		var cos_p: String = data.costume_system.get_worn_cos_path(p_id)
		if cos_p != "" and ResourceLoader.exists(cos_p):
			return load(cos_p)
	var p := PORTRAIT_DIR + p_id + ".png"
	if ResourceLoader.exists(p):
		return load(p)
	return null


# 右侧字牌三态（原作口径，模拟器实测）：
#   未到本次突破上限 → 米色「升级」章 + 见识消耗；到了上限未满 765 → 红色「突破」章；765 → 「已满级」红章
# 回调也归这里管（原来 _bind_left_buttons 又绑了一次会把它覆盖掉）
func _bind_level_plate(p: Dictionary) -> void:
	var is_max: bool = bool(p.get("is_max_level", false))
	var need_break: bool = bool(p.get("need_break", false))
	var hp = c.get("hero_page")
	var up := find("btn_upgrade")
	if up != null:
		up.visible = not is_max
		_set_seal_art("btn_upgrade", "btnBreak" if need_break else "btnUpgrade")
		on_obj(up, func():
			if hp == null:
				return
			if need_break:
				hp.on_hero_breakthrough()
			else:
				hp.on_hero_level_upgrade()
		)
	var brk := find("btn_break")
	if brk != null:
		brk.visible = false
	var mx := find("img_max_level")
	if mx != null:
		mx.visible = is_max
	# 消耗行（见识）：满级与突破态都不该出现——突破花的是风雅颂，原件该处显示「连续十次」勾选
	var show_cost: bool = (not is_max) and (not need_break)
	for nm in ["txt_cost", "img_cost", "bg_cost"]:
		var o := find(nm)
		if o != null:
			o.visible = show_cost
	# 「连续十次」勾选行（原件 tenUpgradeItem）：可升级态才出现，文案+勾选都在这里接
	_bind_ten_toggle(p, show_cost)
	if not show_cost:
		return
	# 原件那行是「拥有/需求」（模拟器 孙膑页：685.5亿/481.6万），只写需求对不上
	text("txt_cost", "%s/%s" % [c.format_number(int(p.get("exp", 0))), c.format_number(int(p.get("cost", 0)))])
	var ic := find("img_cost")
	if ic is FGUILoader:
		var icon_path := _item_icon_path("experience")
		if icon_path == "":
			icon_path = EXPERIENCE_ICON
		_paint_cost_icon(ic, icon_path)


# 原件那枚「见识」图标比数字大一圈；FGUI 每帧会重写子件尺寸，改 scale 无效 —— 藏原件图标，自绘一张与文字同高的图
const COST_ICON_NAME := "CostIcon"
const HERO_ART := "res://assets/heroes/"


# 原件左列三颗圆章的文字是印在位图里的，图集帧被裁 → 文字下半截丢失。
# 项目 assets/heroes 里已有自绘好的整套图标（换装/天赋/缘分/身份/信物），直接贴到原件按钮上盖住。
func _paint_art_over(p_btn: String, p_file: String) -> void:
	var o := find(p_btn)
	if o == null or not (o.node is Control):
		return
	var host := o.node as Control
	var tex := _file_texture(HERO_ART + p_file)
	if tex == null:
		return
	for ch in host.get_children():
		if ch is CanvasItem:
			(ch as CanvasItem).visible = false
	var old := host.get_node_or_null(NodePath("ArtOver"))
	if old != null:
		old.free()
	var tex_rect := TextureRect.new()
	tex_rect.name = "ArtOver"
	tex_rect.set_meta("page_extra", true)
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(tex_rect)


func _paint_cost_icon(p_loader: FGUIObject, p_path: String) -> void:
	if p_loader == null or not (p_loader.node is Control):
		return
	p_loader.visible = false
	(p_loader.node as CanvasItem).visible = false
	var host: Control = (p_loader.node as Control).get_parent() as Control
	if host == null:
		return
	var old := host.get_node_or_null(NodePath(COST_ICON_NAME))
	if old != null:
		old.free()
	if p_path == "":
		return
	var tex := _file_texture(p_path)
	if tex == null:
		return
	var tex_rect := TextureRect.new()
	tex_rect.name = COST_ICON_NAME
	tex_rect.set_meta("page_extra", true)
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 与 txt_cost 同高：原件数字设计字号 26，图标取 30 见方，并把数字右移给它腾位置
	var h := 30.0
	var base := (p_loader.node as Control).position
	tex_rect.position = base + Vector2(0, 4)
	tex_rect.size = Vector2(h, h)
	host.add_child(tex_rect)
	var tc := find("txt_cost")
	if tc != null and tc.node is Control:
		var tcn := tc.node as Control
		if not bool(tcn.has_meta("cost_shifted")):
			tcn.set_meta("cost_shifted", true)
			tcn.position += Vector2(10, 0)


func _file_texture(p_path: String) -> Texture2D:
	if ResourceLoader.exists(p_path):
		var res := load(p_path)
		if res is Texture2D:
			return res as Texture2D
	if not FileAccess.file_exists(p_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(p_path)
	var img := Image.new()
	var err := OK
	if p_path.to_lower().ends_with(".png"):
		err = img.load_png_from_buffer(bytes)
	elif p_path.to_lower().ends_with(".jpg") or p_path.to_lower().ends_with(".jpeg"):
		err = img.load_jpg_from_buffer(bytes)
	else:
		err = img.load_png_from_buffer(bytes)
	if err != OK:
		return null
	return ImageTexture.create_from_image(img)


# 原件「连续十次」行：n0=方框、n1=勾、txtToggle=文案；点整行切 hero_page 的十连开关
const TEN_TOGGLE_HINT := "连续十次"


func _bind_ten_toggle(p: Dictionary, p_show: bool) -> void:
	var t := find("ten_upgrade_item")
	if t == null:
		return
	t.visible = p_show
	var lab := find("ten_upgrade_item/txt_toggle")
	if lab != null and ("text" in lab):
		lab.set("text", TEN_TOGGLE_HINT)
	var batch_on := bool(p.get("batch", false))
	var box := find("ten_upgrade_item/btn_toggle/n0")
	if box != null:
		box.visible = true
	var mark := find("ten_upgrade_item/btn_toggle/n1")
	if mark != null:
		mark.visible = batch_on
	if not p_show:
		return
	var hp = c.get("hero_page")
	on_obj(find("ten_upgrade_item/btn_toggle"), func():
		if hp != null:
			hp.fgui_toggle_batch()
	)


func _item_icon_path(p_id: String) -> String:
	if data == null:
		return ""
	var cfg: Dictionary = data.ITEM_CONFIG.get(p_id, {})
	var icon_id: String = str(cfg.get("icon", ""))
	if icon_id == "":
		return ""
	var p := ITEM_ICON_DIR + icon_id + ".png"
	if ResourceLoader.exists(p):
		return p
	return ""


var _token_hot: Rect2 = Rect2()
var _token_hero: String = ""


# 信物章命中：FGUI 自己的 btn_token 打不中、原生 Button 也被 FGUI 输入层吃掉，
# 所以在本页 _input 里按屏幕矩形自己判（m04673 第 3/4 条）
func _input(event: InputEvent) -> void:
	if _token_hot.size.x <= 0.0:
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if not _token_hot.has_point(mb.position):
		return
	get_viewport().set_input_as_handled()
	var hp: Node = c.get("hero_page")
	if hp != null and hp.has_method("_open_fgui_token"):
		hp.call("_open_fgui_token", _token_hero)


# 整页只有 btn_bg_touch 能稳定收到 FGUI 点击（hit_test 落在它身上），
# 所以把「点信物章」的判定挂在它上面，按鼠标位置区分（m04673）
func _on_page_tap() -> void:
	if _token_hot.size.x <= 0.0:
		return
	if not _token_hot.has_point(get_viewport().get_mouse_position()):
		return
	var hp: Node = c.get("hero_page")
	if hp != null and hp.has_method("_open_fgui_token"):
		hp.call("_open_fgui_token", _token_hero)


# 左列 / 右侧 / 左右箭头 / 关闭：全部走 hero_page 既有实现，本页不重复逻辑
func _bind_left_buttons() -> void:
	var hp = c.get("hero_page")
	var on_close: Callable = close
	if _payload is Dictionary:
		on_close = _payload.get("on_close", close)
	on("close_item", on_close)
	var catcher := find("btn_close_skill_desc")
	if catcher != null:
		catcher.touchable = false
	if hp == null:
		return
	on_obj(find("btn_skin"), func(): c.costume_view.show_hero_costume_popup(hero_id))
	on_obj(find("btn_talent"), func(): hp._on_talent_btn_clicked())
	on_obj(find("btn_destiny"), func(): hp._on_fate_btn_clicked(hero_id))
	_paint_art_over("btn_skin", "icon_huanzhuang.png")
	_paint_art_over("btn_talent", "icon_tianfu.png")
	_paint_art_over("btn_destiny", "icon_yuanfen.png")
	on_obj(find("btn_token"), func(): hp._show_attr_breakdown())
	on_obj(find("btn_info"), func(): hp._show_attr_breakdown())
	# btn_upgrade 的回调归 _bind_level_plate 管（升级/突破三态在那里分支），这里再绑会覆盖掉。
	# btn_xu_yuan 同理归 _bind_promotion（赋诗等机制走既有面板）。
	on_obj(find("btn_prev"), func(): hp.fgui_detail_nav(-1))
	on_obj(find("btn_next"), func(): hp.fgui_detail_nav(1))


# 右上角两颗圆章：身份 + 信物。Patrons/Info 里没有这两个控件（btn_token 被摆在画布外 x=810 设计像素），
# 用项目自绘 icon_shenfen.png / token_<门客>.png 补（m04392 第 4 条）。
func _bind_top_badges(p_hero: String) -> void:
	var ov := _ensure_overlay()
	if ov == null:
		return
	_add_art(ov, HERO_ART + "icon_shenfen.png", Vector2(636, 6), Vector2(92, 92))
	var tok_path := HERO_ART + "token_%s.png" % p_hero.replace("_", "")
	if ResourceLoader.exists(tok_path) or FileAccess.file_exists(tok_path):
		_add_art(ov, tok_path, Vector2(636, 104), Vector2(80, 80))
	# 左列三颗圆章下方补文字（原件文字印在位图里、图集帧被裁，m04455）。
	# 位置按按钮实际矩形换算到 overlay 坐标，别写死 y（写死会错位，实测三次）。
	var ov_g := ov.get_global_rect()
	var sx: float = ov_g.size.x / maxf(ov.size.x, 1.0)
	# 信物章点击热区：FGUI 的 btn_token（原件把它摆在画布外 x=810）挪到章位后仍然打不中
	# （整页 hit_test 被 page 内其它层吃掉），改用 c 层原生 Button 压在 FGUI 之上（m04673）
	# 原生 Button 放在 c 上会被 FGUI 的输入层吃掉（实测 pressed 不触发），改挂到能收到点击的 btn_bg_touch 上
	_token_hot = Rect2(ov_g.position + Vector2(636, 104) * sx, Vector2(80, 80) * sx)
	_token_hero = p_hero
	on("btn_bg_touch", _on_page_tap)
	var names: Array = ["换装", "天赋", "缘分"]
	var btns: Array = ["btn_skin", "btn_talent", "btn_destiny"]
	for i in range(3):
		var bo := find(str(btns[i]))
		if bo == null or not (bo.node is Control):
			continue
		var gr := (bo.node as Control).get_global_rect()
		var lp := (gr.position - ov_g.position) / sx
		var lsz := gr.size / sx
		var lbl := _make_label(str(names[i]), lp + Vector2(0.0, lsz.y * 0.86), Vector2(maxf(lsz.x, 60.0), 26.0), 19,
			Color(0.99, 0.93, 0.80), Color(0.22, 0.10, 0.03), HORIZONTAL_ALIGNMENT_CENTER)
		lbl.z_index = 5
		ov.add_child(lbl)


# 原作由业务代码画的文字（不在 FGUI 子件里）：赚钱大数字 + 左上标题。
# 只补文字，不补任何框/底图，避免「硬切拼接感」。
func _bind_run_labels(p: Dictionary) -> void:
	var ov := _ensure_overlay()
	if ov == null:
		return
	for ch in ov.get_children():
		ch.queue_free()
	# 赚钱：原件是红漆匾 + 金色描边大数字。改用项目自绘 income_plate.png 做底（m04409 第 1 条）
	var income: int = int(p.get("income", 0))
	var income_lbl := _make_label(_comma(income), Vector2(268, 706), Vector2(258, 50), 34,
		Color(1.0, 0.84, 0.45), Color(0.30, 0.08, 0.02), HORIZONTAL_ALIGNMENT_CENTER)
	ov.add_child(income_lbl)
	# 顶栏标题：原件是描金标题，默认字号偏细（m03909 第 1 条）
	var title := _make_label("门客培养", Vector2(66, 4), Vector2(280, 52), 30,
		Color(0.98, 0.87, 0.66), Color(0.25, 0.11, 0.03), HORIZONTAL_ALIGNMENT_LEFT)
	ov.add_child(title)
	_bind_stars(p)
	_bind_top_badges(str(p.get("portrait", p.get("id", ""))))


# 精进星级：原件 starItem 的星图取自图集帧，本项目图集缺该帧（实测写 visible 也画不出来），
# 改为在原件同一格位置自绘「★」列，颜色与原件原生星一致（m03909 第 3 条：竖牌旁边没星）
func _bind_stars(p: Dictionary) -> void:
	var ov := _ensure_overlay()
	if ov == null:
		return
	var si := find("star_item")
	if si == null or si.node == null:
		return
	var n: int = clampi(int(p.get("star", 0)), 0, 5)
	if n <= 0:
		return
	var cn := si.node as Control
	var txt := ""
	for i in range(n):
		txt += "★" + ("
" if i < n - 1 else "")
	var lbl := _make_label(txt, cn.position + Vector2(4, 2), Vector2(46, 140), 24,
		Color(1.0, 0.82, 0.36), Color(0.32, 0.13, 0.02), HORIZONTAL_ALIGNMENT_CENTER)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	ov.add_child(lbl)




func _ensure_overlay() -> Control:
	if obj == null or obj.node == null:
		return null
	if _overlay != null and is_instance_valid(_overlay) and _overlay.get_parent() != null:
		return _overlay
	_overlay = Control.new()
	_overlay.name = "PageOverlay"
	_overlay.set_meta("page_extra", true)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	obj.node.add_child(_overlay)
	return _overlay


# 在 overlay 上贴一张项目自绘图（income_plate / icon_* / token_*），失败返回 null。
func _add_art(p_parent: Node, p_path: String, p_pos: Vector2, p_size: Vector2) -> TextureRect:
	var tex := _file_texture(p_path)
	if tex == null:
		return null
	var tex_rect := TextureRect.new()
	tex_rect.set_meta("page_extra", true)
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_parent.add_child(tex_rect)
	tex_rect.position = p_pos
	tex_rect.size = p_size
	return tex_rect


func _make_label(p_text: String, p_pos: Vector2, p_size: Vector2, p_font: int, p_color: Color, p_outline: Color, p_align: int) -> Label:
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


func _comma(p_v: int) -> String:
	var s := str(absi(p_v))
	var parts: Array = []
	while s.length() > 3:
		parts.insert(0, s.right(3))
		s = s.left(s.length() - 3)
	parts.insert(0, s)
	return ("-" if p_v < 0 else "") + ",".join(parts)


# ── 页签 ──────────────────────────────────────────────────
func _bind_tabs() -> void:
	if _tabs_bound:
		return
	_tabs_bound = true
	# 原件页签文字是「技能/缘分/精进/光环」（旧版遗留），按 tab 控制器页名覆盖为原作的「技能/副业/服装/光环」
	for i in range(4):
		text("btn_tab_selected_%d/title" % (i + 1), TAB_TITLES[i])
		text("btn_tab_un_select_%d/title" % (i + 1), TAB_TITLES[i])
		var cb := _on_tab_pressed.bind(i)
		on("btn_tab_selected_%d" % (i + 1), cb)
		on("btn_tab_un_select_%d" % (i + 1), cb)


func _on_tab_pressed(p_idx: int) -> void:
	if p_idx == _tab:
		return
	_show_tab(p_idx)


func _show_tab(p_tab: int) -> void:
	_tab = clampi(p_tab, 0, 3)
	ctrl("", "tab", _tab)
	for i in range(4):
		var po: FGUIObject = find(PANEL_NAMES[i])
		if po != null:
			po.visible = (i == _tab)
			# 原件面板里 n0 是一整块深橄榄色遮罩（677×138，盖住米色卡）→ 关掉才和原作一致
			var n0: FGUIObject = find(PANEL_NAMES[i] + "/n0")
			if n0 != null:
				n0.visible = false
	_fill_tab()


# ── 列表 + 详情区 ─────────────────────────────────────────
func _fill_tab() -> void:
	var panel := find(PANEL_NAMES[_tab]) as FGUIComponent
	if panel == null:
		return
	var hp = c.get("hero_page")
	_items = []
	if hp != null and hero_id != "":
		_items = hp.collect_tab_items(hero_id, TAB_IDS[_tab])
	var lst := panel.get_child("list") as FGUIList
	if lst != null:
		lst.remove_children_to_pool()
		for it in _items:
			var obj_it: FGUIObject = lst.add_item(SKILL_ITEM_URL)
			if obj_it != null:
				_bind_skill_item(obj_it, it)
	var tab_id: String = TAB_IDS[_tab]
	if _items.is_empty():
		_bind_detail(panel, {})
		return
	var sel: int = clampi(int(_sel.get(tab_id, 0)), 0, _items.size() - 1)
	_sel[tab_id] = sel
	_mark_selected(lst, sel)
	_bind_detail(panel, _items[sel])


func _bind_skill_item(p_it: FGUIObject, p_item: Dictionary) -> void:
	var comp := p_it as FGUIComponent
	if comp == null:
		return
	var icon_o: FGUIObject = comp.get_child("icon")
	if icon_o is FGUILoader:
		var ip := str(p_item.get("icon", ""))
		if ip != "" and ResourceLoader.exists(ip):
			(icon_o as FGUILoader).url = ip
			_paint_icon_fallback(icon_o, false, int(p_item.get("stars", 1)))
		else:
			# 原件 skill_icons 有 106 名缺图（见 docs/开发档案.md）；资质系各阶图标同族，缺高阶图时先用已有的「非凡资质」顶上，
			# 其它缺图才退到空槽（空槽由 _paint_icon_fallback 画），不留满屏占位色块
			var nm_fb := str(p_item.get("name", ""))
			if nm_fb.ends_with("资质"):
				var fb := "res://assets/skill_icons/非凡资质.png"
				if ResourceLoader.exists(fb):
					(icon_o as FGUILoader).url = fb
					_paint_icon_fallback(icon_o, false, int(p_item.get("stars", 1)))
				else:
					_paint_icon_fallback(icon_o, true, int(p_item.get("stars", 1)))
			else:
				_paint_icon_fallback(icon_o, true, int(p_item.get("stars", 1)))
	var star_o: FGUIObject = comp.get_child("starItem")
	if star_o != null:
		var ctl = star_o.get_controller("c1")
		if ctl != null:
			# starItem 的 c1 页索引 = 显示星数（-1 会让 3 星画成 2 星，m02190）
			ctl.selected_index = clampi(int(p_item.get("stars", 0)), 0, 5)
			star_o.visible = true
	var eff: FGUIObject = comp.get_child("imgEffect")
	if eff != null:
		eff.visible = false


# 技能图标缺图回落：原件 loader 是空环 → 盖一个星级配色的圆底（与旧手搓版「品质圆底回落」同口径）
const ICON_FALLBACK_NAME := "IconFallback"


func _paint_icon_fallback(p_loader: FGUILoader, p_show: bool, _p_stars: int) -> void:
	var node: Node = p_loader.node
	if not (node is Control):
		return
	var ctl := node as Control
	ctl.visible = not p_show
	var parent: Node = ctl.get_parent()
	if parent == null:
		return
	var old: Node = parent.get_node_or_null(ICON_FALLBACK_NAME)
	if old != null:
		parent.remove_child(old)
		old.queue_free()
	if not p_show:
		return
	var disc := Panel.new()
	disc.name = ICON_FALLBACK_NAME
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.position = ctl.position
	disc.size = ctl.size
	var sb := StyleBoxFlat.new()
	# 缺图不是「画错图」——用米纸底 + 暗金牌心的空槽，避免高饱和色块抢视线（真实图标待补，见 docs/页面清单.md 缺口）
	sb.bg_color = Color("#d8c9a8")
	sb.border_color = Color("#7a6134")
	sb.set_border_width_all(2)
	var r: int = int(min(ctl.size.x, ctl.size.y) * 0.5)
	sb.set_corner_radius_all(r)
	disc.add_theme_stylebox_override("panel", sb)
	parent.add_child(disc)
	parent.move_child(disc, ctl.get_index() + 1)


func _mark_selected(p_lst: FGUIList, p_sel: int) -> void:
	if p_lst == null:
		return
	for i in range(p_lst.num_items):
		var it: FGUIObject = p_lst.get_child_at(i)
		if it == null:
			continue
		var eff: FGUIObject = (it as FGUIComponent).get_child("imgEffect")
		if eff != null:
			eff.visible = (i == p_sel)
		var idx := i
		var cb := func(): _select_item(idx)
		on_obj(it, cb)


func _select_item(p_idx: int) -> void:
	_sel[TAB_IDS[_tab]] = p_idx
	_fill_tab()


# 详情区：技能名 / 等级 / 当前加成 / 消耗 / 升级按钮；满级只盖 maxSpr 印章
func _bind_detail(p_panel: FGUIComponent, p_item: Dictionary) -> void:
	var has_item: bool = not p_item.is_empty()
	var is_max: bool = bool(p_item.get("is_max", false)) if has_item else true
	var no_action: bool = bool(p_item.get("no_action", false)) if has_item else true
	var nm := str(p_item.get("name", ""))
	var info := str(p_item.get("info", ""))
	var lines: Array = info.split("\n")
	var head: String = str(lines[0]) if lines.size() > 0 else ""
	var body: String = str(lines[1]) if lines.size() > 1 else ""
	var lv_txt: String = head.replace("【%s】" % nm, "").strip_edges()
	_panel_text(p_panel, "txtName", nm if has_item else "暂无可升级技能")
	_panel_text(p_panel, "txtAttr", lv_txt)
	_panel_text(p_panel, "txtAttrNext", body)
	# 消耗行：原件 upgradeList（列表项 Patrons/upgradeItem）——每行「勾选 + 图标 + 库存/需求」
	# 资质丹与百业经验互斥两行，其它货币（算盘/筹算值…）单行，满级/纯展示无行
	_bind_cost_rows(p_panel, p_item)
	# 满级：印章（maxSpr）盖住升级区；未满级反之
	var mx: FGUIObject = p_panel.get_child("maxSpr")
	if mx != null:
		mx.visible = is_max
	var one: FGUIObject = p_panel.get_child("btnOneSkillUpgrade")
	if one != null:
		_set_one_skill_upgrade_visible(p_panel, has_item and not is_max and not no_action)
		# 按钮本体是绿底图，但不带文字时只剩一条空绿条（原作写「升级」）；title 是内层文本组件
		if one.visible:
			var ttl: FGUIObject = (one as FGUIComponent).get_child("title")
			if ttl != null and ("text" in ttl):
				ttl.set("text", "升级")
			elif ttl is FGUIComponent:
				for i in range((ttl as FGUIComponent).num_children):
					var g := (ttl as FGUIComponent).get_child_at(i)
					if g != null and ("text" in g):
						g.set("text", "升级")
	# 技能十连按钮（原件 btnTenUpgrade）：点击单次升级时材料够十连才出现，位置在升级按钮右边。
	# 原件两者同坐标（511,238），同时显示会盖住 ⇒ 十连按钮左移一格并排常驻（用户：做不到就常驻）
	var ten: FGUIObject = p_panel.get_child("btnTenUpgrade")
	var bulk_cb: Callable = p_item.get("on_bulk", Callable())
	var can_bulk: bool = has_item and not is_max and not no_action and bulk_cb.is_valid()
	if ten != null:
		if can_bulk:
			_show_group_of(ten)
			# btnTenUpgrade 的显隐由 FGUIDisplay 齿轮控制（gear pages 不含当前页 ⇒ internal_visible=false，
			# 只写 visible 节点会画出来但命中被跳过，同踩坑 77），给它加显示锁让 connected 恒真
			_force_gear_visible(ten)
		ten.visible = can_bulk
		if ten.node is CanvasItem:
			(ten.node as CanvasItem).visible = can_bulk
		if can_bulk and one != null and one.node is Control and ten.node is Control:
			# 并排左移会盖住左下那句「Lv.x/218 资质+xx（下级+xx）」；
			# 改成正上方一层（同一右对齐），文字行保持原样不被挡
			(ten.node as Control).position = (one.node as Control).position + Vector2(-137, 0)
			# 十连挪到「升级」左边后，会压住技能等级那两行；把名称+等级+加成整块上移一格腾位置
			for shift_name in ["txtName", "txtAttr", "txtAttrNext"]:
				var nx: FGUIObject = p_panel.get_child(shift_name)
				if nx != null and nx.node is Control and not bool(nx.has_meta("ten_shifted")):
					nx.set_meta("ten_shifted", true)
					(nx.node as Control).position -= Vector2(0, 40)
			var ttl2: FGUIObject = (ten as FGUIComponent).get_child("title")
			if ttl2 != null and ("text" in ttl2):
				ttl2.set("text", "十连")
	var two: FGUIObject = p_panel.get_child("btnTwoSkillUpgrade")
	if two != null:
		two.visible = false
	var need_lv: FGUIObject = p_panel.get_child("btnSkillNeedLevelUpgrade")
	if need_lv != null:
		need_lv.visible = false
	for hide_name in ["twoSkill", "oneSkill", "skillNeedLevel", "txtUnlock", "txtUnlock2", "btnInfo", "btnInfo1"]:
		var ho: FGUIObject = p_panel.get_child(hide_name)
		if ho != null:
			ho.visible = false
	_panel_text(p_panel, "txtSkillNeedCondition", "")
	_panel_text(p_panel, "txtSkillNeedLevel", "")
	# 回调：升级按钮 → 该条目既有的 on_single（数据/扣费/刷新全在 hero_page 里，本页不算逻辑）
	_cur_single = p_item.get("on_single", Callable())
	_cur_bulk = p_item.get("on_bulk", Callable())
	if one != null:
		on_obj(one, _on_upgrade_pressed)
	if ten != null and can_bulk:
		on_obj(ten, _on_bulk_pressed)


# FGUI 的 display 齿轮：控件只在某些控制器页出现（gear pages）。要「常驻」就得给齿轮加锁，
# 让 connected 恒为真，再让控件按新的齿轮状态刷新一次 internal_visible。
func _force_gear_visible(p_obj: FGUIObject) -> void:
	if p_obj == null:
		return
	var gears = p_obj.get("_gears")
	if not (gears is Dictionary) or not gears.has(0):
		return
	var g = gears[0]
	if not (g is FGUIGearDisplay):
		return
	var gd := g as FGUIGearDisplay
	if not gd.connected:
		gd.add_lock()
	p_obj.check_gear_display()
	if p_obj.node is CanvasItem:
		(p_obj.node as CanvasItem).visible = bool(p_obj.visible)


# 十连升级：条目自带 on_bulk（hero_page 的 *_upgrade(..., "bulk")），本页不算逻辑
func _on_bulk_pressed() -> void:
	if _cur_bulk.is_valid():
		_cur_bulk.call()


# 绿按钮「升级」（技能详情区右下）：FGUI 构造完会在本帧末尾按控制器再刷一次节点可见性，
# 直接赋值会被盖掉（obj.visible 缓存 true 还会让 setter 早退），所以同步底部节点 + 下一帧补一次。
var _one_btn_sync_pending := false


# 每个页签各有自己的面板（skillPanel/byworkSkillPanel/clothingSkillPanel/combSkillPanel），
# 原来把路径写死成 skill_panel → 副业/服装/光环永远没有升级按钮（m02910「副业还是没有升级」）
func _set_one_skill_upgrade_visible(p_panel: FGUIComponent, p_show: bool) -> void:
	if p_panel == null:
		return
	var o: FGUIObject = p_panel.get_child("btnOneSkillUpgrade")
	if o == null:
		return
	if p_show:
		_show_group_of(o)
	o.visible = p_show
	if o.node is CanvasItem:
		(o.node as CanvasItem).visible = p_show
	if p_show and not _one_btn_sync_pending:
		_one_btn_sync_pending = true
		_sync_one_skill_upgrade.call_deferred()


func _sync_one_skill_upgrade() -> void:
	_one_btn_sync_pending = false
	var panel := find(PANEL_NAMES[_tab]) as FGUIComponent
	if panel == null:
		return
	var o: FGUIObject = panel.get_child("btnOneSkillUpgrade")
	if o == null:
		return
	if bool(o.visible):
		_show_group_of(o)
	if o.node is CanvasItem:
		(o.node as CanvasItem).visible = bool(o.visible)


# 原件把「一个技能升级」这组东西装进 FGUI 组（btnOneSkillUpgrade.group 名 oneSkill），组的 _visible 默认 false。
# FGUI 的命中判定用 internal_visible2 = 自己 _visible 且链上所有组的 _visible 都为真（gobject.gd:217），
# 所以只点节点的话按钮画得出来、却永远点不动：gcomponent.gd:475 hit_test 第一行直接跳过它（2026-11-04 实测）。
# 组只是逻辑容器，直接写 _visible 不会连带显示兄弟子件（兄弟仍各自 visible=false）。
func _show_group_of(p_obj: FGUIObject) -> void:
	if p_obj == null:
		return
	var grp: FGUIObject = p_obj.group
	if grp == null or grp == p_obj:
		return
	if not bool(grp.get("_visible")):
		grp.set("_visible", true)


# 开发期探针：把某个子件的子树（名字/可见/坐标/尺寸）拍平成字符串，供 godot_command eval 单表达式取回
func dev_dump(p_obj: FGUIObject, p_depth: int = 0) -> String:
	if p_obj == null:
		return "<null>
"
	var s := ""
	var rect := ""
	var node: Node = p_obj.node
	if node is Control:
		var cc := node as Control
		rect = " pos=(%d,%d) size=(%d,%d)" % [int(cc.position.x), int(cc.position.y), int(cc.size.x), int(cc.size.y)]
	s += "%s%s %s vis=%s touch=%s%s
" % ["  ".repeat(p_depth), p_obj.name, p_obj.get_class(), str(p_obj.visible), str(p_obj.touchable), rect]
	if p_obj is FGUIComponent:
		var comp := p_obj as FGUIComponent
		for i in range(comp.num_children):
			s += dev_dump(comp.get_child_at(i), p_depth + 1)
	return s


# ── 消耗行（原件 InfoSkillPanel/upgradeList → 列表项 Patrons/upgradeItem）──────────
# 原件行结构只有 3 个子件：icon(Loader) / txtCost(文本) / btnToggle(空点击区)，
# 勾选图标原件没有，用项目手搓版同一套 assets/common/check_on.png / check_off.png 自绘。
const UPGRADE_ITEM_URL := "ui://dpmcwa3bp0xa8b"
const BAIYE_ICON := "res://assets/items/icons/101027.png"
# 见识：item_icons.json 里 id=101002（门客升级消耗），items.json 的 experience 条目没有 icon 字段
const EXPERIENCE_ICON := "res://assets/items/icons/101002.png"
# 资质丹：道具表 item_id=110005（items.json / item_icons.json 同名），图标按 item_id 落盘
const APTITUDE_PILL_ICON := "res://assets/items/icons/110005.png"
const CHECK_ON_ICON := "res://assets/common/check_on.png"
const CHECK_OFF_ICON := "res://assets/common/check_off.png"
const ROW_CHECK_NAME := "RowCheck"
var _name_icon_cache: Dictionary = {}


func _bind_cost_rows(p_panel: FGUIComponent, p_item: Dictionary) -> void:
	var lst := p_panel.get_child("upgradeList") as FGUIList
	if lst == null:
		return
	lst.remove_children_to_pool()
	var rows := _cost_rows(p_item)
	lst.visible = not rows.is_empty()
	# FGUIObject.visible 有缓存早退（见踩坑 73），必须同时写底层节点，否则整块列表不渲染
	if lst.node is CanvasItem:
		(lst.node as CanvasItem).visible = not rows.is_empty()
	# 原件另有一套「单图标 + 数字」窄版消耗行（icon/txtCost/n38 三个子件），有多行货币时让位
	for nm in ["icon", "txtCost", "n38"]:
		var o: FGUIObject = p_panel.get_child(nm)
		if o != null:
			o.visible = rows.is_empty()
	if rows.is_empty():
		_panel_text(p_panel, "txtCost", "")
		return
	for r in rows:
		var it: FGUIObject = lst.add_item(UPGRADE_ITEM_URL)
		if it != null:
			if it.node is CanvasItem:
				(it.node as CanvasItem).visible = true
			_bind_cost_row(it, r)
	# add_item 会把列表节点重新藏起来，全部填完后再强制一次，并下一帧补一次（同绿按钮的套路）
	_force_cost_list_visible(lst, true)
	_sync_cost_list_visible.call_deferred(lst)


# 行数据：资质丹/百业经验互斥两行（pill 条目）；其它货币一行（own=[消耗,库存]）
func _force_cost_list_visible(p_lst: FGUIList, p_show: bool) -> void:
	if p_lst == null:
		return
	p_lst.visible = p_show
	if p_lst.node is CanvasItem:
		(p_lst.node as CanvasItem).visible = p_show
	for i in range(p_lst.num_items):
		var it: FGUIObject = p_lst.get_child_at(i)
		if it != null and it.node is CanvasItem:
			(it.node as CanvasItem).visible = p_show


func _sync_cost_list_visible(p_lst: FGUIList) -> void:
	_force_cost_list_visible(p_lst, p_lst.num_items > 0)


func _cost_rows(p_item: Dictionary) -> Array:
	if p_item.is_empty() or bool(p_item.get("is_max", false)) or bool(p_item.get("no_action", false)):
		return []
	var pay: Dictionary = _payload if _payload is Dictionary else {}
	var pill := int(p_item.get("pill", 0))
	if pill > 0:
		var per := maxi(1, int(pay.get("baiye_per_pill", 300)))
		var use_baiye := bool(pay.get("use_baiye", false))
		return [
			{"icon": APTITUDE_PILL_ICON, "stock": int(pay.get("pills", 0)), "need": pill,
				"check": true, "on": not use_baiye, "baiye": false, "suffix": ""},
			{"icon": BAIYE_ICON, "stock": int(pay.get("baiye", 0)), "need": pill * per,
				"check": true, "on": use_baiye, "baiye": true, "suffix": ""},
		]
	if p_item.has("own"):
		var own: Array = p_item["own"]
		if own.size() >= 2:
			var nm := str(p_item.get("own_name", ""))
			return [
				{"icon": _icon_for_name(nm), "stock": int(own[1]), "need": int(own[0]),
					"check": false, "on": true, "baiye": false, "suffix": nm},
			]
	return []


func _bind_cost_row(p_it: FGUIObject, p_row: Dictionary) -> void:
	var comp := p_it as FGUIComponent
	if comp == null:
		return
	var icon_o: FGUIObject = comp.get_child("icon")
	if icon_o != null:
		var ip := str(p_row.get("icon", ""))
		if ip != "" and not ResourceLoader.exists(ip):
			ip = ""
		if icon_o is FGUILoader:
			(icon_o as FGUILoader).url = ip
		elif "url" in icon_o:
			icon_o.set("url", ip)
		if icon_o.node is CanvasItem:
			(icon_o.node as CanvasItem).visible = ip != ""
	var txt: FGUIObject = comp.get_child("txtCost")
	var stock := int(p_row.get("stock", 0))
	var need := int(p_row.get("need", 0))
	var body := "%d/%d" % [stock, need]
	var suffix := str(p_row.get("suffix", ""))
	if suffix != "":
		body = suffix + " " + body
	if txt != null and ("text" in txt):
		txt.set("text", body)
		# 够用绿、不够红（与手搓版 _add_cost_row 同口径）
		if "color" in txt:
			txt.set("color", Color(0.16, 0.55, 0.22) if stock >= need else Color(0.72, 0.18, 0.12))
		if txt.node is CanvasItem:
			(txt.node as CanvasItem).visible = true
	if not bool(p_row.get("check", false)):
		# 单货币行（算盘/筹算值…）原件也会带一个空的勾选框位；只保留图标 + 数字
		var no_toggle: FGUIObject = comp.get_child("btnToggle")
		if no_toggle != null:
			no_toggle.visible = false
			if no_toggle.node is CanvasItem:
				(no_toggle.node as CanvasItem).visible = false
		return
	_paint_row_check(comp, bool(p_row.get("on", false)))
	var toggle: FGUIObject = comp.get_child("btnToggle")
	if toggle == null:
		toggle = p_it
	var is_baiye := bool(p_row.get("baiye", false))
	on_obj(toggle, func(): _on_cost_row_toggle(is_baiye))


func _paint_row_check(p_comp: FGUIComponent, p_on: bool) -> void:
	var host := p_comp.node as Control
	if host == null:
		return
	var old := host.get_node_or_null(ROW_CHECK_NAME)
	if old != null:
		host.remove_child(old)
		old.queue_free()
	var path := CHECK_ON_ICON if p_on else CHECK_OFF_ICON
	if not ResourceLoader.exists(path):
		return
	var tex_rect := TextureRect.new()
	tex_rect.name = ROW_CHECK_NAME
	tex_rect.set_meta("page_extra", true)
	tex_rect.texture = load(path)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = Vector2(14, 4)
	tex_rect.size = Vector2(32, 32)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(tex_rect)


func _on_cost_row_toggle(p_use_baiye: bool) -> void:
	var hp = c.get("hero_page")
	if hp != null:
		hp.fgui_set_use_baiye(p_use_baiye)
	# 勾选态在 _cost_rows 里读页自己的 payload，不跟着 payload 改的话重建出来的行还是旧的勾
	if _payload is Dictionary:
		_payload["use_baiye"] = p_use_baiye
	# 重建整块详情区（就地换勾选态）——点在自己身上，同步 free 会打断信号派发，延到帧末
	_fill_tab.call_deferred()


# 非资质丹货币（算盘 / 筹算值 / 玉璜…）按道具名反查图标：item_icons.json 里没有名称字段，
# 只能扫 ITEM_CONFIG 找同名项（只查一次，结果缓存）
func _icon_for_name(p_name: String) -> String:
	if p_name == "" or data == null:
		return ""
	if _name_icon_cache.has(p_name):
		return str(_name_icon_cache[p_name])
	var found := ""
	for k in data.ITEM_CONFIG.keys():
		var cfg = data.ITEM_CONFIG[k]
		if not (cfg is Dictionary):
			continue
		if str(cfg.get("name", "")) != p_name:
			continue
		var icon_id := str(cfg.get("icon", ""))
		if icon_id != "":
			var ip := ITEM_ICON_DIR + icon_id + ".png"
			if ResourceLoader.exists(ip):
				found = ip
		break
	_name_icon_cache[p_name] = found
	return found


func _panel_text(p_panel: FGUIComponent, p_child: String, p_text: String) -> void:
	var o: FGUIObject = p_panel.get_child(p_child)
	if o != null and ("text" in o):
		o.set("text", p_text)


func _on_upgrade_pressed() -> void:
	if _cur_single.is_valid():
		_cur_single.call()
