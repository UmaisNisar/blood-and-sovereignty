class_name JournalHint
extends RefCounted
## The journal's key line on the cover (M14 addendum 3, G5; split out of journal.gd). It names only what a key does
## now: "Tabs" and "Close" always; "Use the map" on the Map (focused: its moves, the legend's "Hide"/"Show" while a
## legend row has focus, and "Back"); "Next page" / "First page" only for a note with more
## than one page; "Scroll" only when a reading pane is longer than its page; never a "Read" that would only show
## the same text again. Keys or buttons of the device in use.


## The line for the journal's state. `map`: the Map tab's host (null on other tabs); `document`: the Notes' page on
## show (else null); `scrolls`: the reading pane is longer than its page.
static func text(keys: MenuInput, tab: StringName, map: JournalPageHost, map_focused: bool, in_details: bool,
		document: DocumentPage, scrolls: bool) -> String:
	var device: InputGlyphs.Device = keys.device
	var tabs: String = "%s/%s %s" % [InputGlyphs.binding_text(Journal.LEFT, device),
			InputGlyphs.binding_text(Journal.RIGHT, device), _t("Tabs")]
	if map_focused and map != null:
		# M14 §4G (QA): the legend's own word ("Hide" / "Show") while a legend row has focus, as the chart table shows it.
		var page: Control = map.get_page()
		var accept: String = String(page.call(&"accept_word")) if page != null and page.has_method(&"accept_word") else ""
		var keys_line: String = ("%s  " % map.move_hint(device)).lstrip(" ")
		if not accept.is_empty():
			keys_line += InputGlyphs.prompt_text(MenuInput.ACCEPT, device, accept) + "  "
		return keys_line + InputGlyphs.prompt_text(MenuInput.CANCEL, device, _t("Back"))
	if map != null and map.is_interactive():
		return "%s  %s" % [tabs, keys.hint(_t("Use the map"), _t("Close"))]
	if in_details:
		return "%s  %s" % [tabs, keys.hint(_t("List"), _t("Back"))]
	if document != null and document.page_count() > 1:
		return "%s  %s" % [tabs, keys.hint(_t("First page" if document.is_last_page() else "Next page"), _t("Close"))]
	if scrolls:
		return "%s  %s" % [tabs, keys.hint(_t("Scroll"), _t("Close"))]
	return "%s  %s" % [tabs, InputGlyphs.prompt_text(MenuInput.CANCEL, device, _t("Close"))]


static func _t(words: String) -> String:
	return String(TranslationServer.translate(words))
