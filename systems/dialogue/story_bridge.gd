class_name StoryBridge
extends RefCounted
## The only object dialogue files may call (TDD §8.4.4, criterion 1). One method per closed condition type
## built so far (M5 plan D2; M7 adds items and quests; M10 recruits; M11 intelligence tiers; M14 conversation memory),
## plus `apply()`
## for consequence bundles. The dialogue lint rejects any other call. Arguments are Strings because dialogue
## files pass string literals.
##
## Reads go to GameState, Quests, (M10) Roster and (M11) Factions; the one write, `apply()`, goes through
## GameState (M5 plan D6, M7 plan D1): nothing here holds state, so one bridge per conversation is enough and
## it can be dropped when the conversation ends. Nothing here recruits, records consent or turns anyone: only
## the recruitment flow does (Q-10, Q-53; tests/m10/vocab_consent_guard_test.gd).

## The methods dialogue may call. The lint and DialogueSession's runtime filter both read this.
const METHODS: Array[StringName] = [&"has_flag", &"attitude_is", &"has_choice", &"apply", &"has_item",
		&"quest_status_is", &"quest_approach_is", &"quest_outcome_is", &"recruit_state_is", &"loyalty_band_is",
		&"intel_tier_is", &"talks_with", &"talked_recently"]

## Recorded as the source of every consequence applied through this bridge.
var source: StringName = &""


func _init(conversation_source: StringName = &"") -> void:
	source = conversation_source


func has_flag(id: String) -> bool:
	return GameState.has_flag(StringName(id))


## True when `character`'s attitude is `attitude` (Attitude.ALL). An NPC with none recorded is neutral.
func attitude_is(character: String, attitude: String) -> bool:
	return GameState.get_attitude(StringName(character)) == StringName(attitude)


func has_choice(tag: String) -> bool:
	return GameState.has_choice(StringName(tag))


## Applies the consequence bundle `consequence_id` with this bridge's source. An unknown id is reported by
## GameState and changes nothing.
func apply(consequence_id: String) -> void:
	GameState.apply_consequence(StringName(consequence_id), source)


## True when Adrian holds item `id` (M7, Q-20): the ITEM_HELD condition.
func has_item(id: String) -> bool:
	return GameState.has_item(StringName(id))


## True when `quest`'s status is `status` (QuestStatus.ALL; a quest never started is inactive): the
## QUEST_STATUS_IN condition with one value (M7).
func quest_status_is(quest: String, status: String) -> bool:
	return Quests.status(StringName(quest)) == StringName(status)


## True when `quest`'s recorded approach is `approach` (M7). With none recorded it is never true.
func quest_approach_is(quest: String, approach: String) -> bool:
	return not approach.is_empty() and Quests.approach(StringName(quest)) == StringName(approach)


## True when `quest`'s recorded outcome is `outcome` (M7). With none recorded it is never true.
func quest_outcome_is(quest: String, outcome: String) -> bool:
	return not outcome.is_empty() and Quests.outcome(StringName(quest)) == StringName(outcome)


## True when `recruit`'s state is `state` (RecruitState.ALL; a recruit never met is unknown): the
## RECRUIT_STATE_IN condition with one value (M10).
func recruit_state_is(recruit: String, state: String) -> bool:
	return Roster.get_state(StringName(recruit)) == StringName(state)


## True when `recruit`'s loyalty band is `band` (RecruitState.BANDS): the LOYALTY_BAND_IN condition with one
## value (M10). As there, a recruit never met has no band, so it is never true for them. Bands only: dialogue
## never reads loyalty as a number (Q-17).
func loyalty_band_is(recruit: String, band: String) -> bool:
	var id := StringName(recruit)
	return not band.is_empty() and Roster.get_state(id) != RecruitState.UNKNOWN \
			and Roster.loyalty_band(id) == StringName(band)


## True when Adrian's intelligence on `family` (Politics.FAMILIES) is `tier` (Politics.TIERS): the INTEL_TIER_IN
## condition with one value (M11). The tier is the only political state dialogue can read (Q-51, M11 plan F3).
func intel_tier_is(family: String, tier: String) -> bool:
	return not tier.is_empty() and Factions.intel_tier(StringName(family)) == StringName(tier)


## Conversations with `character` finished before this one (M14 addendum 4, H3): the saved counter
## `talks_<character>`, which goes up when a conversation with them ends (NpcTalkMemory). Reads no recruit.
func talks_with(character: String) -> int:
	return NpcTalkMemory.talks(StringName(character))


## True when the last conversation with `character` ended under NpcTalkMemory.RECENT_SECONDS ago (H3: an
## interrupted or pestered character can say so). Not saved: false again after a load or a New Game.
func talked_recently(character: String) -> bool:
	return NpcTalkMemory.talked_recently(StringName(character))
