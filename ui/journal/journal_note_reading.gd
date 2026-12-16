class_name JournalNoteReading
extends RefCounted
## The Notes section's reading (M14 addendum 3, G5; split out of journal.gd): which note is on the document page,
## and whether the player has read it. Choosing a note shows it at once (no "Read" step); it counts as read after
## the journal's `read_after_seconds` on show (passing through Notes doesn't clear a "new" mark, M14 review) or
## once one of its pages is turned. A redraw of the same note keeps its page.

var page: DocumentPage = null
## The note on the page, when it went on show (ms), and whether a page of it was turned.
var shown: StringName = &""
var since_msec: int = 0
var paged: bool = false


func _init(document_page: DocumentPage) -> void:
	page = document_page


## Puts `item` on the page (unless it is already there) and shows the page.
func show(item: ItemData, device: InputGlyphs.Device) -> void:
	page.visible = true
	if item.id == shown:
		return
	shown = item.id
	since_msec = Time.get_ticks_msec()
	paged = false
	page.show_item(item, device)


## Turns to the next page, or back to the first after the last. False (nothing happens) on a one-page note.
func turn() -> bool:
	if shown.is_empty() or not page.visible or page.page_count() < 2:
		return false
	if not page.next_page():
		page.set_page(0)
	paged = true
	return true


## Whether the note on show has been read: a page turned, or `seconds` on show.
func looked(seconds: float) -> bool:
	return not shown.is_empty() and (paged or Time.get_ticks_msec() - since_msec >= int(seconds * 1000.0))


## Nothing on the page any more (another section, the journal closed).
func clear() -> void:
	shown = &""
	paged = false
	page.visible = false
