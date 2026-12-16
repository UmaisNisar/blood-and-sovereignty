class_name CharacterData
extends Resource
## A named character (TDD §5.1). Authored, read-only at runtime (TDD §5.4).

## The expression names a dialogue line's `[#face=<name>]` tag may use (M14 plan §4D; the dialogue lint enforces it).
const EXPRESSIONS: Array[StringName] = [&"neutral", &"warm", &"angry", &"afraid", &"sly", &"grim", &"startled"]

## `char_…`, stable once saves exist (TDD §5.2).
@export var id: StringName
@export var display_name: String = ""
## 64×64 (Art Bible §5.3), or null when the character has none.
@export var portrait: Texture2D
## Expression portraits (64×64) by a name from EXPRESSIONS. A line tagged `[#face=<name>]` shows one; a name with no
## entry shows `portrait` (portrait_for).
@export var expressions: Dictionary[StringName, Texture2D] = {}
## The family id, or empty.
@export var family: StringName
@export_multiline var description: String = ""


## The portrait for a line's `[#face=<name>]` tag: that expression when drawn, else the base portrait (also for an
## empty or unknown name; the dialogue lint rejects unknown names in content).
func portrait_for(face: StringName) -> Texture2D:
	var found: Texture2D = expressions.get(face) if not face.is_empty() else null
	return found if found != null else portrait
