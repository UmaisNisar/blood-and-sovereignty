class_name ItemData
extends Resource
## An evidence or key item, or a document (TDD §5.1; GDD Q-20, decided for M7: evidence and key items only, each
## held or not, with no quantities, loot, crafting, equipment or consumables). Gained and lost only through
## authored story effects (GIVE_ITEM, TAKE_ITEM). Authored, read-only at runtime (TDD §5.4).
##
## M14 (plan E3): `purpose` says why it matters, `body` is a document's full text, and `DOCUMENT` is a third kind:
## something Adrian has read, kept so it can be read again (the journal's Notes). Still binary possession.

## Stored as numbers in .tres files: append only, never reorder.
enum Kind {
	EVIDENCE,  ## Proof Adrian has found: a letter, a ledger page. Read by dialogue conditions.
	KEY,  ## Opens a way: a key, a pass, a password written down.
	DOCUMENT,  ## M14: a text Adrian has read (a report, a note, a page), re-readable in full in the journal's Notes.
}

## `item_…`, stable once saves exist (TDD §5.2).
@export var id: StringName
@export var display_name: String = ""
@export var kind: Kind = Kind.EVIDENCE
## What the journal shows. Short: two or three lines.
@export_multiline var description: String = ""
## M14: why it matters, or what it is for, in one line (the pick-up toast and the journal's Pocket).
@export var purpose: String = ""
## M14: a document's full text, as Adrian read it (the journal's Notes; scrolls, any length). Empty for evidence
## and keys.
@export_multiline var body: String = ""
## M14: where Adrian found it, in a few words ("On the quay, under the crane"). Empty when it doesn't matter; the
## journal then leaves the line out.
@export var found_at: String = ""
