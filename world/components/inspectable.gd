class_name Inspectable
extends Interactable
## Something the player can look at (M4 plan D12). Using it sends `lines` to the UI through
## `EventBus.inspect_requested`; the inspect notice shows one entry per page, and the player's Interactor
## blocks control until the notice sends `inspect_closed`. Demo text, not canon and not dialogue.
##
## It may also apply a consequence when used (M5 plan D14): the M5 stand-in for discovered information
## (GDD §8A.2; until Q-20 a story flag records a discovery). It applies on every use, through
## `GameState.apply_consequence` like everything else that changes story state (M5 plan D6); setting a flag
## again changes nothing. The source passed with it is `consequence_source()`.
##
## **The document path** (M14 addendum 3, G5): when it is a document (`document_item()`: `document`, else the first
## ItemData.Kind.DOCUMENT its consequence gives), using it opens that document's actual text on the document page
## (DocumentReader, found through its group), the same page the journal's Notes reopen it on; `lines` are then
## not shown. Without a reader in the tree (tests, scenes without Main) or a document, `lines` go to the inspect
## notice as before.

## One entry per page. Keep each to about three short lines; longer text is cut off by the notice. Not shown on the
## document path (the document's own text is).
@export var lines: PackedStringArray = []
## A `csq_…` id in the consequence registry, applied each time this is used. Empty: none.
@export var consequence: StringName
## An `item_…` id of a DOCUMENT this object is (G5). Empty: the first DOCUMENT `consequence` gives, if any.
@export var document: StringName


func _on_interacted(_actor: Node2D) -> void:
	if not _open_document():
		if lines.is_empty():
			push_warning("Inspectable '%s' has no lines." % name)
		else:
			EventBus.inspect_requested.emit(lines)
	if consequence != &"":
		GameState.apply_consequence(consequence, consequence_source())


## Where the consequence came from, for the debug log and the choice record: the enclosing location's id
## and this node's path inside it ("loc_demo_study/Sorted/InspectLetter"), which stay the same between
## runs. Outside a location, just the node's name.
func consequence_source() -> StringName:
	var node := get_parent()
	while node != null and not node is Location:
		node = node.get_parent()
	if node == null:
		return StringName(name)
	var location := node as Location
	return StringName("%s/%s" % [location.location_id, location.get_path_to(self)])


## The document this object is (see the class notes), or empty.
func document_item() -> StringName:
	if not document.is_empty():
		return document
	if consequence.is_empty():
		return &""
	var found: ConsequenceData = GameState.find_consequence(consequence)
	var items: ItemRegistry = load(ItemRegistry.PATH) as ItemRegistry if ResourceLoader.exists(ItemRegistry.PATH) \
			else null
	if found == null or items == null:
		return &""
	for effect: StoryEffectData in found.story_effects:
		if effect != null and effect.type == StoryEffectData.Type.GIVE_ITEM:
			var item: ItemData = items.find(effect.subject)
			if item != null and item.kind == ItemData.Kind.DOCUMENT:
				return item.id
	return &""


## Opens document_item() on the reader (DocumentReader.GROUP). False when there is no document or no reader.
func _open_document() -> bool:
	var reader: Node = get_tree().get_first_node_in_group(&"document_reader") if is_inside_tree() else null
	var item_id: StringName = document_item() if reader != null else &""
	return not item_id.is_empty() and bool(reader.call(&"open_item", item_id))
