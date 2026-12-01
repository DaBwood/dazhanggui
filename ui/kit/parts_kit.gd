class_name PartsKit
extends RefCounted

## 零件库工具（2026-12-01）：把 FGUI 图集切出来的独立 PNG 当普通贴图用，
## 页面自己用 Control 拼布局，不再经过 FairyGUI 运行时。
## 零件来源：tools/parts_export（项目外）导出到 res://assets/parts/<包>/<项>.png + manifest.json
## 用法：
##   var bg := PartsKit.nine("Basic3/patronsItemBg1", Rect2(0, 8, 194, 316))   # 九宫格
##   var ic := PartsKit.img("Basic/smallImgOccupation1")                        # 普通图
##   PartsKit.tint(ic, Color(1, 1, 1, 0.5))

const PARTS_DIR := "res://assets/parts/"
const MANIFEST_PATH := "res://assets/parts/manifest.json"

static var _tex_cache: Dictionary = {}
static var _meta: Dictionary = {}
static var _meta_loaded: bool = false

# ---------- 元数据 ----------

static func _load_meta() -> void:
	if _meta_loaded:
		return
	_meta_loaded = true
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary and parsed.has("packages"):
		_meta = parsed["packages"]

static func has_part(part: String) -> bool:
	_load_meta()
	var slash := part.find("/")
	if slash <= 0:
		return false
	var pkg := part.substr(0, slash)
	var nm := part.substr(slash + 1)
	if not _meta.has(pkg):
		return false
	return (_meta[pkg] as Dictionary).has(nm)

static func meta(part: String) -> Dictionary:
	_load_meta()
	var slash := part.find("/")
	if slash <= 0:
		return {}
	var pkg := part.substr(0, slash)
	var nm := part.substr(slash + 1)
	if not _meta.has(pkg):
		return {}
	return (_meta[pkg] as Dictionary).get(nm, {})

static func is_additive(part: String) -> bool:
	var m := meta(part)
	return bool(m.get("opaque", false)) and bool(m.get("dark_corners", false))

# ---------- 贴图 ----------

static func texture(part: String) -> Texture2D:
	if _tex_cache.has(part):
		return _tex_cache[part]
	var path := PARTS_DIR + part + ".png"
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		tex = _load_png_direct(path)
	_tex_cache[part] = tex
	return tex

## 任意 res:// 贴图（立绘/缩略图/背景）统一的磁盘缓存：同一个 path 只解码一次。
## 列表页原来每张卡都 Image.load_from_file + ImageTexture.create_from_image，109 张卡重绑一次要 2.5 秒。
static var _file_cache: Dictionary = {}

static func file_texture(path: String) -> Texture2D:
	if _file_cache.has(path):
		return _file_cache[path]
	var tex: Texture2D = null
	if path != "":
		if ResourceLoader.exists(path):
			tex = ResourceLoader.load(path) as Texture2D
		if tex == null and FileAccess.file_exists(path):
			tex = _load_png_direct(path)
	_file_cache[path] = tex
	return tex

static func _load_png_direct(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		push_warning("[PartsKit] 缺零件: " + path)
		return null
	var abs_path := ProjectSettings.globalize_path(path)
	var im := Image.load_from_file(abs_path)
	if img == null:
		push_warning("[PartsKit] 图片解码失败: " + path)
		return null
	return ImageTexture.create_from_image(im)

# ---------- 控件 ----------

## 给已有的 NinePatchRect 换零件（节点池复用卡片时用，避免每帧新建节点）
static func apply_nine(np: NinePatchRect, part: String, additive: bool = false) -> void:
	np.texture = texture(part)
	var m := meta(part)
	if m.has("s9"):
		var g: Array = m["s9"]
		var iw := int(m.get("w", 0))
		var ih := int(m.get("h", 0))
		np.patch_margin_left = int(g[0])
		np.patch_margin_top = int(g[1])
		np.patch_margin_right = maxi(0, iw - (int(g[0]) + int(g[2])))
		np.patch_margin_bottom = maxi(0, ih - (int(g[1]) + int(g[3])))
	if additive or is_additive(part):
		np.material = _add_material()

## 九宫格拉伸（按钮底/面板框/品质底都用它）
static func nine(part: String, rect: Rect2, additive: bool = false) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.texture = texture(part)
	np.position = rect.position
	np.size = rect.size
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := meta(part)
	if m.has("s9"):
		var g: Array = m["s9"]
		var iw := int(m.get("w", 0))
		var ih := int(m.get("h", 0))
		var l := int(g[0])
		var t := int(g[1])
		var r := maxi(0, iw - (int(g[0]) + int(g[2])))
		var b := maxi(0, ih - (int(g[1]) + int(g[3])))
		np.patch_margin_left = l
		np.patch_margin_top = t
		np.patch_margin_right = r
		np.patch_margin_bottom = b
	if additive or is_additive(part):
		np.material = _add_material()
	return np

## 普通图片（不拉伸，保持比例，居中）
static func img(part: String, rect: Rect2, additive: bool = false) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.texture = texture(part)
	# 顺序硬约束：先设 expand_mode 再设 size。
	# TextureRect 换 expand_mode 时会把 size 重置成贴图原始尺寸（banner_q 864×2624 会直接盖满整屏）
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = rect.position
	tex_rect.size = rect.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive or is_additive(part):
		tex_rect.material = _add_material()
	return tex_rect

static func _add_material() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat

static func tint(c: CanvasItem, color: Color) -> void:
	c.modulate = color

static func label(text: String, rect: Rect2, font_size: int, color: Color = Color(0.96, 0.90, 0.78), align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.position = rect.position
	lb.size = rect.size
	lb.add_theme_font_size_override("font_size", font_size)
	lb.add_theme_color_override("font_color", color)
	lb.horizontal_alignment = align as HorizontalAlignment
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lb

## 把整页按设计尺寸等比塞进宿主（750×1334 → 实际窗口）
static func fit_design(host_size: Vector2, design: Vector2 = Vector2(750, 1334)) -> Dictionary:
	var s := minf(host_size.x / design.x, host_size.y / design.y)
	var size := design * s
	var offset := (host_size - size) * 0.5
	return {"scale": s, "size": size, "offset": offset}
