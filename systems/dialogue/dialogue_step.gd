class_name DialogueStep
extends RefCounted
## What the dialogue box shows next. Independent of the runner, so the UI never touches it.

## The speaking character's id (`char_…`), or empty for narration.
var speaker_id: StringName = &""
## Translated display name, or empty.
var speaker_name: String = ""
## The speaker's portrait, or null.
var portrait: Texture2D = null
var text: String = ""
## The responses to choose from; empty means "advance" continues.
var responses: Array[DialogueResponseView] = []
## True when the conversation is over; the box closes.
var is_end: bool = false
