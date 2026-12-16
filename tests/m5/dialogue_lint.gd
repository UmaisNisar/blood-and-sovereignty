extends RefCounted
## The dialogue lint (TDD §8.4.4 criterion 2, §8.4.5; M5 plan D1). Compiles a dialogue file with Dialogue
## Manager's own compiler and checks what the runner would execute, so text the compiler accepts can't
## slip past. Every check appends a problem naming the file and line; an empty list means the file passes.
##
## The rules:
## - Dialogue reaches state only through `story`, the StoryBridge: conditions call has_flag, attitude_is,
##   has_choice, has_item, quest_status_is, quest_approach_is, quest_outcome_is, recruit_state_is,
##   loyalty_band_is, (M11) intel_tier_is or (M14 addendum 4, H3) talks_with and talked_recently; a mutation is
##   exactly `do story.apply("csq_…")`. Nothing else is callable. The one comparison allowed is a talk count against a
##   whole number: `story.talks_with("char_…") > 0` (`>`, `>=`, `<`, `<=`, `==`, `!=`).
## - Every id resolves: flags, choice tags, consequences, attitude values, speaker character ids, items,
##   quests, quest statuses, and approach and outcome ids declared by that quest (M7); recruits, recruit
##   states and loyalty bands (M10); families and intelligence tiers (M11). The same goes for the ids in every consequence's effects, quest
##   objectives included, and a recruit-state effect sets only met, candidate or refused (Q-53).
## - A registry file that doesn't exist yet counts as empty, so anything that names it is reported.
## - No randomness: no `%` random lines, no `[[a|b]]` alternatives, no roll_dice.
## - No other runner features that run code: `using`, `import`, `set`, inline mutations, `{{…}}`, inline
##   `[if]` text, `while`, `match`.
## - A response fits one row of the box (MAX_RESPONSE_LENGTH characters).
## - Every response carries exactly one valid approach tag, and every choice has at least one response
##   with no condition (so the player is never left with nothing to say).
## - No consent recording: no id that mentions consent, and no applied consequence whose effects do
##   (informed consent is recorded only by the recruitment flow, Q-10, Q-53). No bridge method or effect type
##   can reach it either (tests/m10/vocab_consent_guard_test.gd).
##
## The registry lookups live in dialogue_lint_ids.gd (split out in M7, when items and quests arrived).

const BRIDGE := "story"
const DialogueLintIds := preload("res://tests/m5/dialogue_lint_ids.gd")
const QUERIES: Array[String] = ["has_flag", "attitude_is", "has_choice", "has_item", "quest_status_is",
		"quest_approach_is", "quest_outcome_is", "recruit_state_is", "loyalty_band_is", "intel_tier_is",
		"talks_with", "talked_recently"]
## M14 (H3): the bridge query whose result is a number, and so the only one a comparison may follow.
const COUNT_QUERY := "talks_with"
## How many string literals each bridge method takes.
const ARITY: Dictionary[String, int] = {"has_flag": 1, "attitude_is": 2, "has_choice": 1, "has_item": 1,
		"quest_status_is": 2, "quest_approach_is": 2, "quest_outcome_is": 2, "recruit_state_is": 2,
		"loyalty_band_is": 2, "intel_tier_is": 2, "talks_with": 1, "talked_recently": 1, "apply": 1}
const APPLY := "apply"
const CONSENT := DialogueLintIds.CONSENT
## A response is one row of the dialogue box: about 85 characters fit (M5 QA), so 80 leaves a margin.
## Spoken lines may run to 140 (Narrative Bible §8); the dialogue tests check those.
const MAX_RESPONSE_LENGTH := 80

## Raw-text constructs the runner would execute or randomise. Checked per source line, outside comments.
const BANNED_LINE_STARTS: Dictionary[String, String] = {
	"using ": "`using` exposes an autoload to the file",
	"import ": "imports are not allowed; keep each conversation in one file",
	"%": "random lines are not allowed",
	"set ": "`set` assigns state; use do story.apply(\"csq_…\")",
	"do! ": "only blocking `do story.apply(…)` mutations are allowed",
	"$>": "only `do story.apply(…)` mutations are allowed",
	"while ": "`while` loops are not allowed",
	"match ": "`match` is not allowed; use if/elif with bridge queries",
	"when ": "`match` is not allowed; use if/elif with bridge queries",
}
const BANNED_FRAGMENTS: Dictionary[String, String] = {
	"[[": "random alternatives ([[a|b]]) are not allowed",
	"{{": "expressions in text ({{…}}) are not allowed",
	"[/if]": "inline conditional text is not allowed",
}
## Inline code in text: [do …], [do! …], [set …], [$> …], [$>> …], with any whitespace (a tab too) around
## the keyword.
const INLINE_MUTATION := r"\[\s*(do!?|set|\$>>?)\s"
## [wait=N] pauses N seconds. The runner turns it into `do wait(…)`, so anything but a number literal after
## the `=` is an expression it would evaluate.
const INLINE_WAIT := r"\[\s*wait\s*=\s*([^\]]*)\]"
const NUMBER_LITERAL := r"^\d+(\.\d+)?$"

## Every registry lookup: the ids a call or a consequence names.
var ids: DialogueLintIds
var _inline_mutation := RegEx.create_from_string(INLINE_MUTATION)
var _inline_wait := RegEx.create_from_string(INLINE_WAIT)
var _number_literal := RegEx.create_from_string(NUMBER_LITERAL)


## `item_registry`, `quest_registry` and `recruit_registry` null: empty (M5 callers pass none, M7 callers
## no recruits).
func _init(flag_registry: IdRegistry, tag_registry: IdRegistry, consequence_registry: ConsequenceRegistry,
		character_registry: CharacterRegistry, item_registry: ItemRegistry = null,
		quest_registry: QuestRegistry = null, recruit_registry: RecruitRegistry = null) -> void:
	ids = DialogueLintIds.new(flag_registry, tag_registry, consequence_registry, character_registry,
			item_registry, quest_registry, recruit_registry)


## The item registry at ItemRegistry.PATH, or an empty one while it doesn't exist.
static func load_items() -> ItemRegistry:
	return DialogueLintIds.load_items()


## The quest registry at QuestRegistry.PATH, or an empty one while it doesn't exist.
static func load_quests() -> QuestRegistry:
	return DialogueLintIds.load_quests()


## The recruit registry at RecruitRegistry.PATH, or an empty one while it doesn't exist (M10).
static func load_recruits() -> RecruitRegistry:
	return DialogueLintIds.load_recruits()


func check_file(path: String) -> PackedStringArray:
	if not FileAccess.file_exists(path):
		return PackedStringArray(["%s: file not found" % path])
	return check_text(FileAccess.get_file_as_string(path), path)


func check_text(text: String, path: String) -> PackedStringArray:
	var problems := PackedStringArray()
	_check_source(text, path, problems)
	var result := DMCompiler.compile_string(text, path)
	for error: DMError in result.errors:
		problems.append("%s:%d: does not compile (Dialogue Manager error %d)" % [path, error.line_number + 1, error.error])
	for key: Variant in result.lines:
		_check_line(result.lines[key], result.lines, "%s:%d" % [path, int(str(key)) + 1], problems)
	return problems


## Every consequence's effects name registered ids, and none records consent (DialogueLintIds).
func check_consequences() -> PackedStringArray:
	return ids.check_consequences()


## No registry lists an id twice (DialogueLintIds).
func check_duplicates() -> PackedStringArray:
	return ids.check_duplicates()


func _check_source(text: String, path: String, problems: PackedStringArray) -> void:
	var number := 0
	for raw: String in text.split("\n"):
		number += 1
		var line := raw.strip_edges()
		if line.begins_with("#"):
			continue
		for start: String in BANNED_LINE_STARTS:
			if line.begins_with(start):
				problems.append("%s:%d: %s" % [path, number, BANNED_LINE_STARTS[start]])
		for fragment: String in BANNED_FRAGMENTS:
			if fragment in line:
				problems.append("%s:%d: %s" % [path, number, BANNED_FRAGMENTS[fragment]])
		if _inline_mutation.search(line) != null:
			problems.append("%s:%d: inline mutations are not allowed" % [path, number])
		for found: RegExMatch in _inline_wait.search_all(line):
			if _number_literal.search(found.get_string(1).strip_edges()) == null:
				problems.append("%s:%d: [wait=…] takes only a number of seconds, not '%s'"
						% [path, number, found.get_string(1)])


func _check_line(line: Dictionary, lines: Dictionary, where: String, problems: PackedStringArray) -> void:
	var type: String = line.get("type", "")
	var speaker: String = line.get("character", "")
	if type == DMConstants.TYPE_DIALOGUE and not speaker.is_empty() and not ids.characters.has(StringName(speaker)):
		problems.append("%s: unknown speaker '%s' (not in the character registry)" % [where, speaker])
	if not (line.get("character_replacements", []) as Array).is_empty() \
			or not (line.get("text_replacements", []) as Array).is_empty():
		problems.append("%s: expressions in text or names are not allowed" % where)
	_check_face(line, type, speaker, where, problems)
	if line.has("next_id_expression"):
		problems.append("%s: computed jumps are not allowed" % where)
	if line.has("siblings"):
		problems.append("%s: random lines are not allowed" % where)
	if type == DMConstants.TYPE_RESPONSE:
		_check_response(line, lines, where, problems)
	if line.has("mutation"):
		_check_mutation(line["mutation"], where, problems)
	if line.has("condition"):
		_check_condition(line["condition"], where, problems)
	for case: Variant in line.get("cases", []):
		if case is Dictionary and (case as Dictionary).has("condition"):
			_check_condition(case["condition"], where, problems)


## M14 (plan §4D): `[#face=<name>]` picks the speaker's expression portrait. One per line, a name from
## CharacterData.EXPRESSIONS, and only on a line someone speaks (a response is Adrian's and shows no portrait).
func _check_face(line: Dictionary, type: String, speaker: String, where: String, problems: PackedStringArray) -> void:
	var faces := PackedStringArray()
	for tag: String in line.get("tags", []):
		if tag.begins_with(DialogueSession.FACE_TAG + "="):
			faces.append(tag.trim_prefix(DialogueSession.FACE_TAG + "="))
	if faces.is_empty():
		return
	if type != DMConstants.TYPE_DIALOGUE or speaker.is_empty():
		problems.append("%s: a [#face=…] tag belongs on a spoken line" % where)
	if faces.size() > 1:
		problems.append("%s: a line takes one [#face=…] tag (found %d)" % [where, faces.size()])
	for face: String in faces:
		if not StringName(face) in CharacterData.EXPRESSIONS:
			problems.append("%s: '%s' is not an expression (%s)" % [where, face, ", ".join(CharacterData.EXPRESSIONS)])


func _check_response(line: Dictionary, lines: Dictionary, where: String, problems: PackedStringArray) -> void:
	if not String(line.get("character", "")).is_empty():
		problems.append("%s: a response is Adrian's; it has no speaker" % where)
	var text := String(line.get("text", ""))
	if text.length() > MAX_RESPONSE_LENGTH:
		problems.append("%s: a response is %d characters; one row holds %d"
				% [where, text.length(), MAX_RESPONSE_LENGTH])
	var approaches := PackedStringArray()
	for tag: String in line.get("tags", []):
		if tag.begins_with(DialogueSession.APPROACH_TAG + "="):
			approaches.append(tag.trim_prefix(DialogueSession.APPROACH_TAG + "="))
	if approaches.size() != 1:
		problems.append("%s: a response needs exactly one [#approach=…] tag (found %d)" % [where, approaches.size()])
	elif not StringName(approaches[0]) in DialogueResponseView.APPROACHES:
		problems.append("%s: '%s' is not an approach" % [where, approaches[0]])
	# The first response of a choice lists the whole choice.
	var ids: Array = line.get("responses", [])
	if ids.is_empty():
		return
	for id: Variant in ids:
		var response: Dictionary = lines.get(id, {})
		if (response.get("condition", {}) as Dictionary).is_empty():
			return
	problems.append("%s: every response in this choice has a condition; one must always be available" % where)


## A mutation is exactly story.apply("csq_…").
func _check_mutation(mutation: Dictionary, where: String, problems: PackedStringArray) -> void:
	var tokens: Array = mutation.get("expression", [])
	var call := _bridge_call(tokens, 0)
	if call.is_empty() or tokens.size() != 3 or call["method"] != APPLY:
		problems.append("%s: a mutation may only be do story.apply(\"csq_…\")" % where)
		_check_tokens(tokens, where, problems, false)
		return
	_check_ids(call, where, problems)


func _check_condition(condition: Dictionary, where: String, problems: PackedStringArray) -> void:
	_check_tokens(condition.get("expression", []), where, problems, true)


## Conditions combine bridge queries with not, and, or and parentheses. Anything else is a problem.
func _check_tokens(tokens: Array, where: String, problems: PackedStringArray, in_condition: bool) -> void:
	var i := 0
	while i < tokens.size():
		var token: Dictionary = tokens[i]
		var type: String = token.get("type", "")
		if type == DMConstants.TOKEN_VARIABLE:
			var call := _bridge_call(tokens, i)
			if call.is_empty():
				problems.append("%s: '%s' is not the bridge; dialogue may only call story.%s" \
						% [where, _describe(tokens, i), "/".join(QUERIES + [APPLY])])
				i += 1
				continue
			if call["method"] == APPLY and in_condition:
				problems.append("%s: story.apply() belongs in a `do` line, not a condition" % where)
			_check_ids(call, where, problems)
			i += 3
			# M14 (H3): a talk count may be compared with a whole number, and nothing else may be compared.
			if call["method"] == COUNT_QUERY and i + 1 < tokens.size() \
					and (tokens[i] as Dictionary).get("type", "") == DMConstants.TOKEN_COMPARISON:
				var number: Dictionary = tokens[i + 1]
				if number.get("type", "") != DMConstants.TOKEN_NUMBER or not str(number.get("value", "")).is_valid_int():
					problems.append("%s: story.talks_with() compares only with a whole number" % where)
				i += 2
			continue
		if type == DMConstants.TOKEN_GROUP:
			_check_tokens(token.get("value", []), where, problems, in_condition)
		elif type == DMConstants.TOKEN_COMPARISON:
			problems.append("%s: only story.talks_with() may be compared" % where)
		elif type == DMConstants.TOKEN_FUNCTION:
			problems.append("%s: '%s()' is not a bridge call" % [where, token.get("function", "")])
		elif not type in [DMConstants.TOKEN_NOT, DMConstants.TOKEN_AND_OR, DMConstants.TOKEN_BOOL,
				DMConstants.TOKEN_PARENS_OPEN, DMConstants.TOKEN_PARENS_CLOSE]:
			problems.append("%s: '%s' is not allowed in dialogue expressions" % [where, type])
		i += 1


## {method, args} when tokens[i..i+2] is story.<bridge method>(string literals), else empty.
func _bridge_call(tokens: Array, i: int) -> Dictionary:
	if i + 2 >= tokens.size():
		return {}
	var variable: Dictionary = tokens[i]
	var dot: Dictionary = tokens[i + 1]
	var function: Dictionary = tokens[i + 2]
	if variable.get("type") != DMConstants.TOKEN_VARIABLE or variable.get("value") != BRIDGE \
			or dot.get("type") != DMConstants.TOKEN_DOT or function.get("type") != DMConstants.TOKEN_FUNCTION:
		return {}
	var method: String = function.get("function", "")
	if not method in QUERIES and method != APPLY:
		return {}
	var args: Array[String] = []
	for arg: Variant in function.get("value", []):
		var literal := ""
		var count := 0
		for part: Dictionary in arg:
			if part.get("type") == DMConstants.TOKEN_PARENS_CLOSE:
				continue  # The compiler keeps the closing parenthesis in the last argument.
			count += 1
			if part.get("type") == DMConstants.TOKEN_STRING:
				literal = str(part.get("value"))
		if count != 1 or literal.is_empty():
			return {"method": method, "args": [] as Array[String], "bad_args": true}
		args.append(literal)
	return {"method": method, "args": args}


func _check_ids(call: Dictionary, where: String, problems: PackedStringArray) -> void:
	var method: String = call["method"]
	var args: Array[String] = call["args"]
	var expected: int = ARITY[method]
	if call.has("bad_args") or args.size() != expected:
		problems.append("%s: story.%s() takes %d string literal(s)" % [where, method, expected])
		return
	for arg: String in args:
		if CONSENT in arg.to_lower():
			problems.append("%s: '%s': dialogue never records consent" % [where, arg])
	ids.check_call(method, args, where, problems)


func _describe(tokens: Array, i: int) -> String:
	var parts := PackedStringArray()
	for j: int in range(i, mini(i + 3, tokens.size())):
		var token: Dictionary = tokens[j]
		parts.append(str(token.get("function", token.get("value", "."))) if token.get("type") != DMConstants.TOKEN_DOT else ".")
	return "".join(parts)
