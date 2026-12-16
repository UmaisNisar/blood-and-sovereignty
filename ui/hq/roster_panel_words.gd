class_name RosterWords
extends RefCounted
## The words the roster screens use for a recruit (M10 plan E2, E3; GDD §10.3, §10.4): kind, role, state and
## loyalty band. Loyalty is only ever a band word, never a number (Q-17, GDD §1A.5). Untranslated keys: the
## screens pass them through `tr`.

const KIND_WORDS: Dictionary[RecruitData.Kind, String] = {
	RecruitData.Kind.HUMAN: "Human",
	RecruitData.Kind.DEFECTOR: "Defector",
}
const STATE_WORDS: Dictionary[StringName, String] = {
	RecruitState.MET: "Met",
	RecruitState.CANDIDATE: "A candidate",
	RecruitState.REFUSED: "Refused to join",
	RecruitState.RECRUITED: "Recruited",
	RecruitState.TRANSITIONING: "Recovering from the turning",
	RecruitState.ACTIVE: "Active",
	RecruitState.LOST: "Gone",
}
const LOST_WORDS: Dictionary[StringName, String] = {
	RecruitState.LOST_LEFT: "Left you",
	RecruitState.LOST_BETRAYED: "Betrayed you",
}
const BAND_WORDS: Dictionary[StringName, String] = {
	RecruitState.WAVERING: "wavering",
	RecruitState.STEADY: "steady",
	RecruitState.DEVOTED: "devoted",
}


## "Human" or "Defector"; "Turned" for a human who was turned (transitioning or active).
static func kind_word(recruit: RecruitData, state: StringName = &"") -> String:
	if recruit.kind == RecruitData.Kind.HUMAN and state in [RecruitState.TRANSITIONING, RecruitState.ACTIVE]:
		return "Turned"
	return KIND_WORDS.get(recruit.kind, "Human")


## "Human, fighter": the kind and the role in words.
static func kind_and_role(recruit: RecruitData, state: StringName = &"") -> String:
	var kind: String = TranslationServer.translate(kind_word(recruit, state))
	if recruit.role.is_empty():
		return kind
	return "%s, %s" % [kind, TranslationServer.translate(String(recruit.role).replace("_", " "))]


static func state_word(state: StringName, lost_reason: StringName = &"") -> String:
	if state == RecruitState.LOST and LOST_WORDS.has(lost_reason):
		return LOST_WORDS[lost_reason]
	return STATE_WORDS.get(state, "Unknown")


static func band_word(band: StringName) -> String:
	return BAND_WORDS.get(band, BAND_WORDS[RecruitState.STEADY])


# --- The dossier (M14 §4G, F3) ------------------------------------------------------------------------------------
# Who a person is, what they are doing, where they stand with Adrian and what has changed, in sentences. Never a
# number (Q-17): nights are "a few more nights", loyalty is its band. `[PROPOSED]` wording, from the characters' own
# descriptions (content/characters) and the quest notes; nothing here is new canon.

## Who they are, by character id. A character without a line gets their role's (ROLE_LINES).
const IDENTITIES: Dictionary[StringName, String] = {
	&"char_slice_ida": "Ida Kessel kept House Sable's tallies on the quay for two winters. Then Sable locked her in with the people she had written down.",
	&"char_slice_hanne": "Hanne Toller mends nets for the lighters on the Lowtown quay. Bram's sister. She brought you the letter.",
	&"char_slice_bram": "Bram Toller works the lighters on the Lowtown canals. Hanne's brother. Sable held him in its warehouse until you drew the bolt.",
	&"char_slice_contact": "No one you have met. They write from the quay and sign with a drawn fish.",
}
## GDD §10.2's roles in a sentence.
const ROLE_LINES: Dictionary[StringName, String] = {
	&"fighter": "Good in a fight.",
	&"infiltrator": "Goes where others can't.",
	&"scholar": "Reads what others miss.",
	&"broker": "Knows who owes whom, and what it's worth.",
	&"medic": "Can keep people alive.",
}
## What a value means to them (RecruitData.values), for CARES.
const VALUE_WORDS: Dictionary[StringName, String] = {
	&"honesty": "being told the truth",
	&"protects_humans": "people kept from harm",
}
const CARES := "What matters to {them}: %s."
## How the dossier refers to a person besides their name (QA S4: never "they" for someone with a known pronoun):
## [object, possessive] by character id, from the Narrative Bible (Ida, Hanne: she; Bram: he). Anyone else: "them",
## "their". Sentences put the name in subject position, so the verbs agree whatever the pronoun.
const PRONOUNS: Dictionary[StringName, PackedStringArray] = {
	&"char_slice_ida": ["her", "her"],
	&"char_slice_hanne": ["her", "her"],
	&"char_slice_bram": ["him", "his"],
}
const DEFAULT_PRONOUNS: PackedStringArray = ["them", "their"]
## Where they stand with Adrian, by band; a defector's wavering is a warning (Q-60: only defectors betray). `{name}`,
## `{them}`, `{their}` are filled by `say`.
const STANDING: Dictionary[StringName, String] = {
	RecruitState.WAVERING: "Wavering. Your choices sit badly with {them}.",
	RecruitState.STEADY: "Steady. {name} trusts you, within reason.",
	RecruitState.DEVOTED: "Devoted. {name} would follow you a long way.",
}
const DEFECTOR_WAVERING := "Wavering. A defector who doubts you may turn on you."
## What they are doing now, by state.
const NOW: Dictionary[StringName, String] = {
	RecruitState.MET: "You have met. Nothing more yet.",
	RecruitState.CANDIDATE: "{name} is not one of yours yet, and is waiting on your word.",
	RecruitState.REFUSED: "{name} said no.",
	RecruitState.RECRUITED: "At the HQ, free for work.",
	RecruitState.TRANSITIONING: "Resting at the HQ while the turning takes hold.",
	RecruitState.ACTIVE: "At the HQ, free for work.",
	RecruitState.LOST: "Gone from the HQ.",
}
const LISTENING := "Listening for you in %s."
const ON_ASSIGNMENT := "Out on tonight's assignment."
const FAILED := "The turning failed. {name} is still human, and always will be."
const LAST_NIGHT := "Nearly through the turning."
const MORE_NIGHTS := "Still weak from the turning. A few more nights yet."
const CONSENTED := "{name} has agreed to be turned, knowing the risks."
## What has happened to them, by character id: [story flag, line], the last one whose flag is set wins (QA S4: a
## fitting line rather than "Nothing new" the night after). Facts from the slice only.
const HISTORY: Dictionary[StringName, Array] = {
	&"char_slice_ida": [[&"flag_slice_captives_freed", "You got {them} out of Sable's warehouse with the others."]],
	&"char_slice_bram": [[&"flag_slice_captives_freed", "You got {them} out of Sable's warehouse with the others."]],
}
## Else, by state, when nothing else is new.
const SETTLED: Dictionary[StringName, String] = {
	RecruitState.MET: "Nothing more since you met.",
	RecruitState.CANDIDATE: "{name} is weighing your offer.",
	RecruitState.RECRUITED: "{name} has joined you and is settling in at the HQ.",
	RecruitState.ACTIVE: "{name} has found {their} feet among your people.",
}
const NOTHING_NEW := "Nothing new."


## Who `recruit` is in a sentence or two: their character's line, else their role's, else empty. Untranslated.
static func identity(recruit: RecruitData) -> String:
	if IDENTITIES.has(recruit.character):
		return IDENTITIES[recruit.character]
	return ROLE_LINES.get(recruit.role, "")


## "What matters to {them}: being told the truth and people kept from harm.", or empty. Translated, unfilled.
static func cares(recruit: RecruitData) -> String:
	var words := PackedStringArray()
	for value: StringName in recruit.values:
		words.append(TranslationServer.translate(VALUE_WORDS.get(value, String(value).replace("_", " "))))
	if words.is_empty():
		return ""
	var joined: String = words[0] if words.size() == 1 \
			else ", ".join(words.slice(0, words.size() - 1)) + " " + TranslationServer.translate("and") + " " + words[-1]
	return TranslationServer.translate(CARES) % joined


## `text` (already translated) with `{name}`, `{them}` and `{their}` filled for `recruit` called `name`.
static func say(text: String, recruit: RecruitData, name: String) -> String:
	var pronouns: PackedStringArray = PRONOUNS.get(recruit.character, DEFAULT_PRONOUNS) if recruit != null \
			else DEFAULT_PRONOUNS
	return text.replace("{name}", name).replace("{them}", pronouns[0]).replace("{their}", pronouns[1])


## Where they stand with Adrian: the band in a sentence, then what they care about. Empty once gone or refused.
## Translated.
static func standing(recruit: RecruitData, state: StringName, band: StringName, name: String) -> String:
	if state in [RecruitState.LOST, RecruitState.REFUSED, RecruitState.UNKNOWN]:
		return ""
	var line: String = DEFECTOR_WAVERING if recruit.kind == RecruitData.Kind.DEFECTOR \
			and band == RecruitState.WAVERING else STANDING.get(band, STANDING[RecruitState.STEADY])
	var care: String = cares(recruit)
	var text: String = say(TranslationServer.translate(line), recruit, name)
	return text + " " + say(care, recruit, name) if not care.is_empty() else text


## The development lines: the turning (failed, nights left in words, consent), then `status` (the Roster's words on
## their work as an informant), then what has happened to them (HISTORY, through `has_flag`: `func(flag) -> bool`),
## else a line for their state (SETTLED). Translated.
static func lately(recruit: RecruitData, name: String, state: StringName, failed: bool, nights_left: int, consent: bool,
		status: String, has_flag: Callable) -> PackedStringArray:
	var lines := PackedStringArray()
	if failed:
		lines.append(say(TranslationServer.translate(FAILED), recruit, name))
	if state == RecruitState.TRANSITIONING:
		lines.append(TranslationServer.translate(LAST_NIGHT if nights_left <= 1 else MORE_NIGHTS))
	elif consent and state == RecruitState.RECRUITED:
		lines.append(say(TranslationServer.translate(CONSENTED), recruit, name))
	if not status.is_empty():
		lines.append(status)
	var happened: String = ""
	for entry: Array in HISTORY.get(recruit.character, []):
		if has_flag.is_valid() and bool(has_flag.call(entry[0])):
			happened = say(TranslationServer.translate(entry[1]), recruit, name)
	if not happened.is_empty():
		lines.append(happened)
	if lines.is_empty():
		lines.append(say(TranslationServer.translate(SETTLED.get(state, NOTHING_NEW)), recruit, name))
	return lines
