class_name SaveSections
extends RefCounted
## The managers' sections of a loaded save (TDD §6.3; M7 plan D5): checked by every manager before any of
## them is applied, then applied in manager order. SaveManager resolves its MANAGERS to nodes and passes
## them in; this class calls only the methods below on them.
##
## A manager may have `validate_save_data(data: Dictionary) -> String`: "" when its section is valid, or
## why it isn't. It must not change anything. A manager without it is never refused here; its
## load_save_data() skips what it can't read (GameState, M5). Anything other than a String back (a script
## error gives null) counts as a refusal, so a broken check can't let a bad section through.

const VALIDATE := &"validate_save_data"
const LOAD := &"load_save_data"


## "" when every manager accepts its section of `data` (an envelope that passed SaveEnvelope.check, so each
## section is a Dictionary), or the first refusal in words. `managers` maps each section key to its
## manager, in load order; a null manager is skipped (SaveManager refuses the load for it on its own).
static func problem(managers: Dictionary[String, Node], data: Dictionary) -> String:
	for key: String in managers:
		var manager := managers[key]
		if manager == null or not manager.has_method(VALIDATE):
			continue
		var answer: Variant = manager.call(VALIDATE, data[key])
		if not answer is String:
			return "the %s section's check didn't answer" % key
		if not (answer as String).is_empty():
			return "the %s section: %s" % [key, answer]
	return ""


## Feeds each manager its section, in order (load_save_data resets the manager first). Only for data that
## problem() accepted.
static func apply(managers: Dictionary[String, Node], data: Dictionary) -> void:
	for key: String in managers:
		managers[key].call(LOAD, data[key])
