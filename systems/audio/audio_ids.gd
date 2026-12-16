class_name AudioIds
extends RefCounted
## The closed audio vocabulary (M12 plan G1–G4): buses, moods, surfaces, and every music, ambience and sound
## id the game plays. Content (`AudioContent`) fills each id with streams; the director and the screens play
## them by id only. A new id is added here, then given content; the audio lint checks every id resolves.

## Buses (default_bus_layout.tres). Four player-facing volumes (owner, M12): Master, Music, Ambience, SFX.
## UI sounds use SFX.
const MASTER := &"Master"
const MUSIC := &"Music"
const AMBIENCE := &"Ambience"
const SFX := &"SFX"
const BUSES: Array[StringName] = [MASTER, MUSIC, AMBIENCE, SFX]

## A location's mood (owner's cozy direction, 2026-11-03): home (the HQ, warm and safe), town (inviting
## streets), interior (warm, intimate rooms), uncanny (supernatural places only: unsettling textures).
const MOOD_HOME := &"home"
const MOOD_TOWN := &"town"
const MOOD_INTERIOR := &"interior"
const MOOD_UNCANNY := &"uncanny"
const MOODS: Array[StringName] = [MOOD_HOME, MOOD_TOWN, MOOD_INTERIOR, MOOD_UNCANNY]

## Footstep surfaces.
const SURFACE_STONE := &"stone"
const SURFACE_WOOD := &"wood"
const SURFACES: Array[StringName] = [SURFACE_STONE, SURFACE_WOOD]

## Music (restrained gothic chamber music: strings, piano, organ, subtle low drones).
const MUS_HQ := &"mus_hq"  ## Warm, gentle: home.
const MUS_TOWN := &"mus_town"  ## Gentle piano and strings: inviting streets.
const MUS_INTERIOR := &"mus_interior"  ## Quiet, intimate rooms.
const MUS_UNCANNY := &"mus_uncanny"  ## Supernatural places: lower, unsettling, restrained.
const MUS_COMBAT := &"mus_combat"  ## Tense and energetic, while enemies are engaged.
const MUS_DAWN := &"mus_dawn"  ## The dawn report: short, resolving.
const MUSIC_IDS: Array[StringName] = [MUS_HQ, MUS_TOWN, MUS_INTERIOR, MUS_UNCANNY, MUS_COMBAT, MUS_DAWN]

## Ambience loops (a location plays one or more).
const AMB_HARBOUR := &"amb_harbour"  ## Water, gulls far off, wind, distant bells.
const AMB_RAIN := &"amb_rain"  ## Rain on stone.
const AMB_GASLAMP := &"amb_gaslamp"  ## A soft gas-lamp hiss: warmth in the street.
## A fireplace. Plays only while a fire is visible in the location (M14 E9, owner: a sound corresponds to
## something that exists): the AudioDirector keeps it in a profile's layers only while a visible node in
## FIRE_SOURCE_GROUP is in the current location.
const AMB_FIRE := &"amb_fire"
## Room tone for interiors: a quiet bed of rain heard through the walls. No clock (M14 E9: the owner removed the
## ticking clock everywhere).
const AMB_ROOM := &"amb_room"
const AMB_UNCANNY := &"amb_uncanny"  ## Subtle unsettling drone: supernatural places only.
const AMBIENCE_IDS: Array[StringName] = [AMB_HARBOUR, AMB_RAIN, AMB_GASLAMP, AMB_FIRE, AMB_ROOM, AMB_UNCANNY]
## The group of a location's visible fire (the HQ's fireplace; M14 E9). A node in it (a CanvasItem, saved in the
## location scene with the group) lets AMB_FIRE play while it is in the tree, visible and not being freed.
const FIRE_SOURCE_GROUP := &"audio_fire_source"

## Sound effects.
const UI_MOVE := &"sfx_ui_move"
const UI_CONFIRM := &"sfx_ui_confirm"
const UI_BACK := &"sfx_ui_back"
const UI_OPEN := &"sfx_ui_open"
const STEP_STONE := &"sfx_step_stone"
const STEP_WOOD := &"sfx_step_wood"
const DOOR := &"sfx_door"
const INTERACT := &"sfx_interact"
const INSPECT := &"sfx_inspect"
const PICKUP := &"sfx_pickup"
const SAVE := &"sfx_save"
const BUILD := &"sfx_build"
const SWING_LIGHT := &"sfx_swing_light"
const SWING_HEAVY := &"sfx_swing_heavy"
const HIT := &"sfx_hit"
const PLAYER_HURT := &"sfx_player_hurt"
const PLAYER_DEATH := &"sfx_player_death"
const ENEMY_HURT := &"sfx_enemy_hurt"
const ENEMY_DEATH := &"sfx_enemy_death"
## An enemy begins a strike: distinct from every other sound, readable (owner, M12). The wind-up is also
## visible (M8), so the cue never carries information alone.
const ENEMY_WINDUP := &"sfx_enemy_windup"
const GUARD_SUSPICIOUS := &"sfx_guard_suspicious"
const GUARD_ALARMED := &"sfx_guard_alarmed"
## M14 G8 (agent E): a guard sets off to investigate a noise, a missing partner or a call (also shown by "??" and its
## Candle 3 cone), and a guard's whistle calling its comrades to a body it found (also shown by its "??" and walk).
const GUARD_INVESTIGATE := &"sfx_guard_investigate"
const GUARD_CALL := &"sfx_guard_call"
## M14 §4D H6 (agent E): an enemy knocked off balance into a stagger (a thump and a stumble; the body shows it too).
const ENEMY_STAGGER := &"sfx_enemy_stagger"
## Blood Veil (M14 E1): one cue as Adrian dissolves, from BloodVeil.veiled. It replaces the M8 dash's and Shadow
## Step's cues (both abilities are gone), so a veil never plays two sounds.
const BLOOD_VEIL := &"sfx_blood_veil"
const SENSES_ON := &"sfx_senses_on"
const SENSES_OFF := &"sfx_senses_off"
## Feeding (M14 §4D H5, agent A2): FEED is the seize (Feedable.feeding_started); then the bite and each gulp
## (FeedingEmbrace `bitten`, `gulped`) and the restoration as the drink ends (FeedingAbility `finished`). Each has a
## visual counterpart: the grab pose, the crimson flash, the gulp frame and jolt, the restore pulse and the HUD's.
const FEED := &"sfx_feed"
const FEED_BITE := &"sfx_feed_bite"
const FEED_GULP := &"sfx_feed_gulp"
const FEED_RESTORE := &"sfx_feed_restore"
## Non-verbal vocalisations (Q-25 allows them; no dialogue voice).
const VOX_EFFORT := &"sfx_vox_effort"
const VOX_HURT := &"sfx_vox_hurt"
const NIGHT_BEGIN := &"sfx_night_begin"  ## Leaving the HQ at dusk.
const FIRST_LIGHT := &"sfx_first_light"  ## The first-light warning (the HUD shows it too).
const FORCED_RETREAT := &"sfx_forced_retreat"
## A soft tick while a dialogue line types (M14 E9): rate-limited by TypingTicks, never every character, and
## silent while the player's "Text sounds" setting is off (the Audio autoload skips it).
const TEXT_TICK := &"sfx_text_tick"
## Adrian's ability set (M14 plan §4A, E12; §4C G2: Bolt, Frenzy and Grasp and their cues are gone).
## A refused ability press (AbilityStatus `use_refused`): soft, short, never positional, at most one every
## ABILITY_REFUSED's min interval.
const ABILITY_REFUSED := &"sfx_ability_refused"
## M14 §4G F1 (each with a visual counterpart): a heavy, staggering or killing hit landing on an enemy (its ImpactBurst
## or heavy rake); a killed body landing (the dust, EnemyFallLook; a drained body is silent); an enemy's strike leaving
## the wind-up (the telegraph's slash); a feed torn off (the snapped stream); a blow passing through Blood Veil's mist
## (the mist parting).
const HIT_HEAVY := &"sfx_hit_heavy"
const ENEMY_FALL := &"sfx_enemy_fall"
const ENEMY_STRIKE := &"sfx_enemy_strike"
const FEED_BREAK := &"sfx_feed_break"
const VEIL_EVADE := &"sfx_veil_evade"
const SFX_IDS: Array[StringName] = [UI_MOVE, UI_CONFIRM, UI_BACK, UI_OPEN, STEP_STONE, STEP_WOOD, DOOR,
		INTERACT, INSPECT, PICKUP, SAVE, BUILD, SWING_LIGHT, SWING_HEAVY, HIT, PLAYER_HURT, PLAYER_DEATH,
		ENEMY_HURT, ENEMY_DEATH, ENEMY_WINDUP, GUARD_SUSPICIOUS, GUARD_ALARMED,
		BLOOD_VEIL, SENSES_ON, SENSES_OFF, FEED, VOX_EFFORT, VOX_HURT, NIGHT_BEGIN, FIRST_LIGHT, FORCED_RETREAT,
		TEXT_TICK, ABILITY_REFUSED, GUARD_INVESTIGATE, GUARD_CALL, FEED_BITE, FEED_GULP,
		FEED_RESTORE, ENEMY_STAGGER, HIT_HEAVY, ENEMY_FALL, ENEMY_STRIKE, FEED_BREAK, VEIL_EVADE]
