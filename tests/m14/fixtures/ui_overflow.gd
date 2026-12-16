extends RefCounted
## The reusable text-overflow check (M14 addendum 2, F10): walks a Control tree and reports every visible Label or
## RichTextLabel whose text doesn't fit. Shared by the UI, journal (J) and map (M) agents and QA:
##
##     const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
##     assert_array(Array(UiOverflow.problems(root))).is_empty()
##
## A label is reported when (each problem is one line naming the label's path from `root`):
## - **clipped:** a single line wider than the label (clip or ellipsis would cut it), or fewer lines visible than
##   it has (`max_lines_visible`, or its height), or a RichTextLabel whose content is taller than it and doesn't
##   scroll or fit its content;
## - **outside its parent:** its rect isn't inside its parent Control's rect;
## - **outside the view:** its rect isn't inside `view` (the 640×360 logical canvas by default).
## A label inside a ScrollContainer is checked only for clipping: its container scrolls it into view. Hidden
## labels (not visible in the tree) and empty ones are skipped. `tolerance` pixels of slack apply to every rect test.
## The rects are canvas rects (get_global_rect), so check UI on a CanvasLayer with no transform, as Main's `UI`.

const VIEW := Rect2(0, 0, 640, 360)


## Every overflow problem under `root` (root included), as readable lines; empty when everything fits.
static func problems(root: Control, view: Rect2 = VIEW, tolerance: float = 0.5) -> PackedStringArray:
	var found := PackedStringArray()
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "", true, false))
	for node: Node in nodes:
		var control := node as Control
		if control == null or not (control is Label or control is RichTextLabel) or not control.is_visible_in_tree():
			continue
		var name := String(root.get_path_to(control)) if control != root else String(root.name)
		var issue := clip_problem(control, tolerance)
		if not issue.is_empty():
			found.append("%s: %s" % [name, issue])
		if in_scroll(control):
			continue
		var rect := control.get_global_rect()
		var parent := control.get_parent() as Control
		if parent != null and not _encloses(parent.get_global_rect(), rect, tolerance):
			found.append("%s: outside its parent %s (%s in %s)" % [name, parent.name, rect, parent.get_global_rect()])
		if not _encloses(view, rect, tolerance):
			found.append("%s: outside the view (%s)" % [name, rect])
	return found


## Why `control`'s text is cut, or "" when it isn't.
static func clip_problem(control: Control, tolerance: float = 0.5) -> String:
	if control is Label:
		var label := control as Label
		if label.text.is_empty():
			return ""
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var font := label.get_theme_font(&"font")
			var size := label.get_theme_font_size(&"font_size")
			for line: String in label.text.split("\n"):
				var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				if width > label.size.x + tolerance:
					return "clipped: \"%s\" is %d px wide in %d" % [line, ceili(width), floori(label.size.x)]
		var lines := label.get_line_count()
		var shown := label.get_visible_line_count()
		if shown < lines:
			return "clipped: %d of %d lines visible (\"%s\")" % [shown, lines, label.text.left(40)]
		return ""
	var rich := control as RichTextLabel
	if rich == null or rich.get_parsed_text().is_empty() or rich.fit_content or rich.scroll_active:
		return ""
	var height := rich.get_content_height()
	if height > rich.size.y + tolerance:
		return "clipped: content %d px tall in %d, and it doesn't scroll" % [height, floori(rich.size.y)]
	return ""


## True when a ScrollContainer holds `control`.
static func in_scroll(control: Node) -> bool:
	var node := control.get_parent()
	while node != null:
		if node is ScrollContainer:
			return true
		node = node.get_parent()
	return false


static func _encloses(outer: Rect2, inner: Rect2, tolerance: float) -> bool:
	return outer.grow(tolerance).encloses(inner)
