extends RefCounted
## M14 (plan §4, agent W -> agent C): every player-facing string the slice's world builders write into the scenes,
## in one place, so the writing can change without touching the layout code. Read by build_slice.gd,
## build_slice_docks.gd, build_slice_warehouse.gd and build_demo.gd (the slice's location names); not run on its own.
## After editing, rebuild the locations: `--headless --path . -s res://tools/world/build_demo.gd`.
##
## Rules for the text (docs/quests/slice_world_hooks.md, CLAUDE.md "Vertical slice"):
## - `*_LINES`: one inspect-notice page per entry, about three short lines each at most (longer is cut off).
## - Keys appear only as `{action_name}` tokens (an InputMap action in braces), never as literal keys.
## - `*_VERB`: the prompt's verb, one or two words.
## - Everything here is `[PROPOSED]` draft writing for the owner's M14 review; rewritten by hand by agent C in M14
##   (plan E6). The notebook names Blood Veil on the dash key and never Shadow Step (plan E1).
## - M14 §4G (F2): a voice pass. Adrian's inspect lines read as a reporter's notes (what he sees, then what it means),
##   and no two places share a line. The notebook is unchanged: its item body must match it word for word.
## - M14 addendum 3 (G2, G3; agent N): the notebook teaches only Adrian's three powers (Blood Veil, Enhanced Senses,
##   feeding) and no Blood meter or cost; feeding closes his wounds (Health). Blood stays in the words.
## Constants are typed `Array[String]` (the builders turn them into PackedStringArrays): in Godot 4.7.2 a const
## collection of packed arrays built from literals is corrupt.

# --- Location names (save slots, the map) -------------------------------------------------------------------
const DOCKS_NAME := "Lowtown quay"
const WAREHOUSE_NAME := "Sable warehouse"

# --- Shared verbs -------------------------------------------------------------------------------------------
## A door's verb is the Door component's default ("Open") unless set here.
const HATCH_DOWN_VERB := "Climb down"
const HATCH_UP_VERB := "Climb out"

# --- The HQ (Adrian's rooms above the chandler's) ------------------------------------------------------------
## The contact's packet on Adrian's desk (an NpcHook into slice_hq.dialogue `contact_packet`).
const PACKET_VERB := "Read"
## Adrian's notebook on the desk.
const NOTEBOOK_VERB := "Read"
const NOTEBOOK_LINES: Array[String] = [
	"My notes on what this body can do now. Some of it I've only tried once. {interact} to look closer, open a door or talk.",
	"{attack} to strike. Three in a row and the third lands heavy. They wait for a wild swing. Don't give them one.",
	"{dash} for Blood Veil. I go to mist for a breath and pass through them. Walls still stop me, and it needs a moment to come back.",
	"{senses} for the other sight. Everything dims and what matters burns red: trails, hidden ways, people. It stays until I let it go.",
	"Press {feed} beside someone staggered, or unaware with their back to me. One bite, and their blood closes my wounds.",
	"{journal} opens the journal: what I'm after, what I've read, what's in my pockets. {pause} to stop a moment.",
]
## The end note, where the packet lay, after the slice's dawn.
const END_NOTE_VERB := "Read"
const END_NOTE_LINES: Array[String] = [
	"That's the end of this slice of Gravenholm. Thank you for playing.",
	"Lowtown is still yours to walk. The next night has no new story yet.",
]

# --- The Lowtown quay ----------------------------------------------------------------------------------------
## The Anchor tavern's door.
const TAVERN_VERB := "Inspect"
const TAVERN_LINES: Array[String] = [
	"The Anchor. Warm voices behind the door, and someone murdering a sea song.",
	"Not tonight. Maybe when this is done.",
]
## The seamen's mission's notice board, beside the bench (the quay's save point).
const NOTICES_VERB := "Read"
const NOTICES_LINES: Array[String] = [
	"The seamen's mission. Notices for berths, a lost dog found, a hymn practice.",
	"Locked for the night. The bench is anyone's, though.",
]
## Draven's watch box (an NpcHook into slice_docks.dialogue `watch_box`).
const WATCH_BOX_VERB := "Search"
## The tally slip by the Sable gate (picking it up gives item_slice_tally_slip).
const TALLY_SLIP_VERB := "Pick up"
const TALLY_SLIP_LINES: Array[String] = [
	"A scrap of paper trodden into the cobbles by the Sable gate. A tally slip.",
	"\"Cargo, six. Kept dry.\"",
]
## The drag marks (Senses only; looking sets flag_slice_found_hatch).
const DRAG_MARKS_VERB := "Look"
const DRAG_MARKS_LINES: Array[String] = [
	"Drag marks. Someone scrubbed at them, but not hard enough. They run from the gate yard to the water.",
	"There's a hatch down at the waterline. That's the way in nobody watches.",
]

# --- The Sable warehouse -------------------------------------------------------------------------------------
## The grate of the hold (an NpcHook into slice_warehouse.dialogue `hold`).
const GRATE_VERB := "Open"
## The fair-copy ledgers on the counting-room shelves.
const LEDGERS_VERB := "Read"
const LEDGERS_LINES: Array[String] = [
	"Fair copies, shelf after shelf. Not one figure crossed out anywhere. Nobody keeps books that clean.",
	"Too neat to be the real thing. If he hides it, it's close. {senses} would show me where.",
]
## The pay desk's drawer (two NpcHooks into slice_warehouse.dialogue `pay_desk`: Senses, and Ida's tip).
const DRAWER_VERB := "Search"
## The Factor's office after he is eliminated.
const AFTERMATH_VERB := "Look"
const AFTERMATH_LINES: Array[String] = [
	"The chair is on its side. Ink has run across a closed book.",
	"His pen rolled to the edge of the desk and stopped there.",
]

# --- M14 additions by agent W (new world pieces; first drafts for agent C to rewrite) -------------------------
## The canal hatch on the quay before it is found (R16): looking at it finds it (csq_slice_found_hatch), then it is the
## door down (HATCH_DOWN_VERB).
const HATCH_LOOK_VERB := "Look"
const HATCH_LINES: Array[String] = [
	"An iron grate in the flagstones. Oiled hinges, the bolt drawn back. A ladder goes down into the dark.",
	"It runs under the quay toward the warehouse. The guards are all posted on the gate side.",
]
## Verbs shown once a document has been read and is in the journal (E7): "Read again".
const READ_AGAIN_VERB := "Read again"

# --- Senses notes (M14 plan 4A/E12; agent C's words, agent W places them as SensesNote children) ------------------
## One entry per SensesNote: `location` and `target` (the node in that location the note is a child of), `text` (at
## most SensesNote.MAX_CHARACTERS, no digits) and `conditions`, each `[type, subject, negate]` or
## `[type, subject, negate, values]` with `type` a ConditionData.Type name. Several notes on one target are listed
## most specific first (SensesNote shows the first whose conditions hold). Each says only what Adrian perceives there
## and then; anything that depends on a discovery is gated.
const SENSES_NOTES: Array[Dictionary] = [
	{"location": "loc_slice_docks", "target": "Hanne", "text": "Her heart is quiet now. Someone came home.",
		"conditions": [["FLAG_SET", "flag_slice_captives_freed", false]]},
	{"location": "loc_slice_docks", "target": "Hanne", "text": "Her pulse jumps each time she looks east.",
		"conditions": []},
	{"location": "loc_slice_docks", "target": "QuayGuard", "text": "Bored and cold. He never looks at the water.",
		"conditions": []},
	{"location": "loc_slice_docks", "target": "QuayGuard2", "text": "Stamping for warmth. His back is to the canal.",
		"conditions": []},
	{"location": "loc_slice_docks", "target": "WatchBox", "text": "Cold for hours. Nobody has sat in here tonight.",
		"conditions": []},
	{"location": "loc_slice_docks", "target": "CanalHatch", "text": "Wet rungs, scuffed bright. Someone uses this.",
		"conditions": []},
	{"location": "loc_slice_warehouse", "target": "Pen", "text": "Seven heartbeats. One keeps apart from the rest.",
		"conditions": [["FLAG_SET", "flag_slice_captives_freed", true]]},
	{"location": "loc_slice_warehouse", "target": "Bram", "text": "The steadiest heart in here. They watch him.",
		"conditions": [["FLAG_SET", "flag_slice_captives_freed", true]]},
	{"location": "loc_slice_warehouse", "target": "Ida", "text": "Ink worn deep into her fingers. A clerk's hands.",
		"conditions": []},
	{"location": "loc_slice_warehouse", "target": "Tallyman", "text": "Sable's tallyman. He counts them like cargo.",
		"conditions": []},
	{"location": "loc_slice_warehouse", "target": "Loader", "text": "Sable's loader. He carried the captives in.",
		"conditions": []},
	{"location": "loc_slice_warehouse", "target": "InspectLedgers", "text": "Not a thumbprint on them. Nobody reads these.",
		"conditions": []},
	{"location": "loc_slice_warehouse", "target": "PayDesk", "text": "One drawer is shallower than it should be.",
		"conditions": [["ITEM_HELD", "item_slice_casebook_page", true]]},
	{"location": "loc_slice_warehouse", "target": "Factor", "text": "Still no heartbeat. His pen hasn't moved.",
		"conditions": [["QUEST_OUTCOME_IN", "quest_slice_factors_books", false, ["blackmail"]]]},
	{"location": "loc_slice_warehouse", "target": "Factor", "text": "No heartbeat. Only the scratch of his pen.",
		"conditions": []},
]
