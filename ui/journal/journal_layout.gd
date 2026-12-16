class_name JournalLayout
extends RefCounted
## Adrian's notebook, laid out (M14 addendum 3, G5; §4B F7): an open notebook in a leather cover, a left and a right
## page either side of the binding, five paper index tabs along the top edge, and the key line on the cover under
## the pages. Box coordinates (the box is 600×320, centred on the 640×360 canvas). Every section has its own spread,
## fixed while it shows, so nothing moves while a tab is open and long text scrolls inside its page (F10):
## - **Objectives, a case sheet:** the chosen mission written out on the left page; the ledger of every case on the
##   right.
## - **Notes, an index and a pinned document:** the index of what Adrian has read on the left page; the chosen
##   document itself pinned over the right page, on the document page (DocumentPage), with nothing to open first.
## - **Pocket, a register and an exhibit label:** the register of what he carries on the left; the chosen thing's
##   label on the right.
## - **Abilities:** his observations of what his body can do, an entry each, across the spread (AbilityPage).
## - **Map:** the folded town plan laid across the spread (GravenholmMap, on paper).
## The current tab is the page's own paper and joins the page; the others sit back, a darker paper.

const BOX := Rect2(0, 0, 600, 320)
const COVER := Rect2(0, 10, 600, 310)
const LEFT_PAGE := Rect2(8, 20, 292, 278)
const RIGHT_PAGE := Rect2(300, 20, 292, 278)
## Writing room inside each page (a 12 px margin, 8 at the top).
const LEFT_TEXT := Rect2(20, 28, 268, 262)
const RIGHT_TEXT := Rect2(312, 28, 268, 262)
## A hosted page (Abilities, Map) gets the whole spread.
const SPREAD := Rect2(8, 20, 584, 278)
## The document pinned over the right page (Notes).
const DOCUMENT := Rect2(306, 24, 282, 272)
## The key line and the title on the cover under the pages.
const HINT := Rect2(96, 300, 496, 17)
const TITLE := Rect2(10, 300, 84, 17)
## The list pane (index, ledger, register) and the reading pane per tab.
const LIST_RECTS: Dictionary[StringName, Rect2] = {
	&"objectives": RIGHT_TEXT,
	&"notes": LEFT_TEXT,
	&"pocket": LEFT_TEXT,
}
const DETAIL_RECTS: Dictionary[StringName, Rect2] = {
	&"objectives": LEFT_TEXT,
	&"notes": RIGHT_TEXT,
	&"pocket": RIGHT_TEXT,
}
## The index tabs along the top edge: each TAB_WIDTH wide from TAB_LEFT, the label inside.
const TAB_LEFT := 30
const TAB_WIDTH := 108
const TAB_HEIGHT := 20
const TAB_GAP := 4
const UNDERLINE_TOP := 17
const UNDERLINE_INSET := 22
const ACCENT := PaperInk.RED_INK


## The rect of tab `index` (Box coordinates).
static func tab_rect(index: int) -> Rect2:
	return Rect2(TAB_LEFT + index * TAB_WIDTH, 0, TAB_WIDTH - TAB_GAP, TAB_HEIGHT)


## Places the panes for `tab` (hosted tabs get the Objectives rects; the panes are hidden there).
static func place(tab: StringName, list_pane: Control, detail_pane: Control) -> void:
	var list_rect: Rect2 = LIST_RECTS.get(tab, LIST_RECTS[&"objectives"])
	var detail_rect: Rect2 = DETAIL_RECTS.get(tab, DETAIL_RECTS[&"objectives"])
	list_pane.position = list_rect.position
	list_pane.size = list_rect.size
	detail_pane.position = detail_rect.position
	detail_pane.size = detail_rect.size


## Builds the tab labels in `box` once; returns them by tab.
static func make_tabs(box: Control, tabs: Array[StringName]) -> Dictionary[StringName, Label]:
	var made: Dictionary[StringName, Label] = {}
	for i: int in tabs.size():
		var rect: Rect2 = tab_rect(i)
		var label := MenuStyle.label(box, "Tab_" + String(tabs[i]),
				Rect2(rect.position + Vector2(0, 1), Vector2(rect.size.x, MenuStyle.LABEL_HEIGHT)), PaperInk.INK,
				HORIZONTAL_ALIGNMENT_CENTER)
		label.clip_text = false
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		made[tabs[i]] = label
	return made


## Marks `current` among `labels`: PRIMARY ink, underlined in red; the others OPTIONAL ink.
static func mark_tabs(labels: Dictionary[StringName, Label], words: Dictionary[StringName, String],
		tabs: Array[StringName], current: StringName, underline: ColorRect) -> void:
	for tab: StringName in labels:
		var label: Label = labels[tab]
		label.text = TranslationServer.translate(words[tab])
		PaperInk.style_role(label, PixelUi.Role.PRIMARY if tab == current else PixelUi.Role.OPTIONAL,
				PixelUi.FONT_HEADING)
	var rect: Rect2 = tab_rect(tabs.find(current))
	underline.color = ACCENT
	underline.position = Vector2(rect.position.x + UNDERLINE_INSET, UNDERLINE_TOP)
	underline.size = Vector2(rect.size.x - 2 * UNDERLINE_INSET, 1)
