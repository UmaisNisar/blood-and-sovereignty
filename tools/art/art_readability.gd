class_name ArtReadability
extends RefCounted
## Measures how well a sprite reads against what is behind it, in a real capture (a screenshot of the game).
## The sprite's opaque pixels (alpha > 0), placed at `offset` in capture coordinates, form the mask; mask
## pixels outside the capture are ignored. Luma is ITU-R 601 on a 0-255 scale.
##
## - Edge: for every mask pixel and each of its 4 neighbours that is outside the mask but inside the
##   capture, the capture luma inside and outside are compared. edge_fraction is the share of those pairs
##   that differ by at least EDGE_DELTA. The sprite reads when edge_fraction >= EDGE_MIN_FRACTION.
## - Body: the median capture luma over the mask pixels whose sprite colour is not the outline colour,
##   against the median over the ring (capture pixels outside the mask within Chebyshev distance RING of
##   a mask pixel). Reported, not judged. A median over no pixels is 0.0.
##
## The constants are project standards, fixed in M3 Phase 4 after E1a's informative numbers had been seen
## but before any production asset was judged (Art Bible §4.3). Do not tune them to results.

const EDGE_DELTA := 16.0
const EDGE_MIN_FRACTION := 0.80
const RING := 4
const _NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const _OUTSIDE := 0
const _MASK_OUTLINE := 1
const _MASK_BODY := 2


## `outline` is a Color (its RGB is compared; alpha ignored) or null, meaning every mask pixel is body.
## Returns {"edge_fraction": float, "edge_pairs": int, "body_figure": float, "body_ring": float,
## "body_contrast": float, "pass": bool}.
static func measure(capture: Image, sprite: Image, offset: Vector2i, outline: Variant = null) -> Dictionary:
	var cap := ArtConvert.to_rgba(capture)
	var spr := ArtConvert.to_rgba(sprite)
	var cw := cap.get_width()
	var ch := cap.get_height()
	var cdata := cap.get_data()
	var sdata := spr.get_data()
	var sw := spr.get_width()
	var outline_key := ArtPalette.rgb_key(outline) if outline is Color else -1
	var mask := PackedByteArray()
	mask.resize(cw * ch)
	for sy: int in spr.get_height():
		for sx: int in sw:
			var si := (sy * sw + sx) * 4
			var c := Vector2i(sx, sy) + offset
			if sdata[si + 3] == 0 or c.x < 0 or c.y < 0 or c.x >= cw or c.y >= ch:
				continue
			var is_outline := ArtPalette.key_from_bytes(sdata[si], sdata[si + 1], sdata[si + 2]) == outline_key
			mask[c.y * cw + c.x] = _MASK_OUTLINE if is_outline else _MASK_BODY

	var pairs := 0
	var edges := 0
	var body := PackedFloat64Array()
	var ring := PackedByteArray()
	ring.resize(cw * ch)
	for y: int in ch:
		for x: int in cw:
			var m := mask[y * cw + x]
			if m == _OUTSIDE:
				continue
			var inside := _luma_at(cdata, y * cw + x)
			if m == _MASK_BODY:
				body.append(inside)
			for step: Vector2i in _NEIGHBOURS:
				var n := Vector2i(x, y) + step
				if n.x >= 0 and n.y >= 0 and n.x < cw and n.y < ch and mask[n.y * cw + n.x] == _OUTSIDE:
					pairs += 1
					if absf(inside - _luma_at(cdata, n.y * cw + n.x)) >= EDGE_DELTA:
						edges += 1
			for ry: int in range(maxi(y - RING, 0), mini(y + RING + 1, ch)):
				for rx: int in range(maxi(x - RING, 0), mini(x + RING + 1, cw)):
					ring[ry * cw + rx] = 1
	var around := PackedFloat64Array()
	for p: int in cw * ch:
		if ring[p] == 1 and mask[p] == _OUTSIDE:
			around.append(_luma_at(cdata, p))

	var edge_fraction := edges / float(pairs) if pairs > 0 else 0.0
	var figure := _median(body)
	var behind := _median(around)
	return {"edge_fraction": edge_fraction, "edge_pairs": pairs, "body_figure": figure, "body_ring": behind,
		"body_contrast": absf(figure - behind), "pass": pairs > 0 and edge_fraction >= EDGE_MIN_FRACTION}


## ITU-R 601 luma of the colour's 8-bit channels, 0-255.
static func luma8(c: Color) -> float:
	return _luma(c.r8, c.g8, c.b8)


static func _luma(r: int, g: int, b: int) -> float:
	return 0.299 * r + 0.587 * g + 0.114 * b


static func _luma_at(data: PackedByteArray, pixel: int) -> float:
	return _luma(data[pixel * 4], data[pixel * 4 + 1], data[pixel * 4 + 2])


static func _median(values: PackedFloat64Array) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	var mid := floori(values.size() / 2.0)
	return values[mid] if values.size() % 2 == 1 else (values[mid - 1] + values[mid]) / 2.0
