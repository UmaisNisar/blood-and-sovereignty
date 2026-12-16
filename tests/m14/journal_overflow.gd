extends RefCounted
## A minimal text-overflow check for the journal (M14 §4B F10; agent J). Local stand-in: the UI agent's shared
## `tests/m14/fixtures/ui_overflow.gd` did not exist when this was written. Not a suite.
##
## For every visible, non-empty Label under `root`:
## - a one-line label: each of its lines fits its width at its own font and size;
## - a wrapping label: every wrapped line is visible (none hidden by its height or `max_lines_visible`);
## - its rect lies inside `bounds` (the 640×360 canvas or the box), unless it is inside a ScrollContainer, which
##   scrolls it into view; inside one, it must still lie inside `bounds` from side to side (there is no horizontal
##   scrolling).
## And every visible ScrollContainer lies inside `bounds`: a scroll grows to fit an unwrapped line, so a line that
## doesn't wrap shows up as a scroll that has outgrown its place.


static func problems(root: Node, bounds: Rect2) -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree() or label.text.strip_edges().is_empty():
			continue
		var where: String = "'%s' (%s)" % [label.text.left(40), label.name]
		var font: Font = label.get_theme_font(&"font")
		var font_size: int = label.get_theme_font_size(&"font_size")
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			for line: String in label.text.split("\n"):
				var width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				if width > label.size.x + 0.5:
					found.append("%s is %d px wide in %d" % [where, ceili(width), floori(label.size.x)])
		elif label.get_visible_line_count() < label.get_line_count():
			found.append("%s shows %d of %d lines" % [where, label.get_visible_line_count(), label.get_line_count()])
		var rect: Rect2 = label.get_global_rect()
		var scroll: ScrollContainer = _scroll_of(label)
		if scroll == null:
			if not bounds.grow(0.5).encloses(rect):
				found.append("%s at %s is outside %s" % [where, rect, bounds])
		elif rect.position.x < bounds.position.x - 0.5 or rect.end.x > bounds.end.x + 0.5:
			found.append("%s at %s runs past the sides of %s" % [where, rect, bounds])
	for node: Node in root.find_children("*", "ScrollContainer", true, false):
		var scroll := node as ScrollContainer
		if scroll.is_visible_in_tree() and not bounds.grow(0.5).encloses(scroll.get_global_rect()):
			found.append("scroll %s at %s is outside %s" % [scroll.name, scroll.get_global_rect(), bounds])
	return found


static func _scroll_of(node: Node) -> ScrollContainer:
	var parent: Node = node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return parent as ScrollContainer
		parent = parent.get_parent()
	return null
