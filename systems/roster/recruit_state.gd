class_name RecruitState
extends RefCounted
## A recruit's state (GDD §10.3; M10 plan E2), saved as strings, and the loyalty bands (GDD §10.4).
##
## unknown → met → candidate → recruited ──(turned)──► transitioning → active
##                     │             │                                    │
##                     └─► refused   └─► lost (left / betrayed) ◄─────────┘
## A human who is recruited and not turned stays `recruited` (a human ally); so does a defector. Dialogue may
## set only met, candidate and refused (Q-53); the recruitment flow sets recruited; turning sets
## transitioning; dawn sets active and betrayed. No code path sets a recruit dead (Q-16).

const UNKNOWN := &"unknown"
const MET := &"met"
const CANDIDATE := &"candidate"
const REFUSED := &"refused"
const RECRUITED := &"recruited"
const TRANSITIONING := &"transitioning"
const ACTIVE := &"active"
const LOST := &"lost"

const ALL: Array[StringName] = [UNKNOWN, MET, CANDIDATE, REFUSED, RECRUITED, TRANSITIONING, ACTIVE, LOST]
## The states a dialogue effect may set (Q-53: met, candidate, refused).
const DIALOGUE_SETTABLE: Array[StringName] = [MET, CANDIDATE, REFUSED]
## The states that can take an assignment at dusk.
const ASSIGNABLE: Array[StringName] = [RECRUITED, ACTIVE]

## Why a recruit is lost. "dead" is not here: a recruit dies only in a story-flagged mission or the finale
## (Q-16), which no M10 system does.
const LOST_LEFT := &"left"
const LOST_BETRAYED := &"betrayed"
const LOST_REASONS: Array[StringName] = [LOST_LEFT, LOST_BETRAYED]

## Loyalty bands (GDD §10.4), never shown as numbers (Q-17).
const WAVERING := &"wavering"
const STEADY := &"steady"
const DEVOTED := &"devoted"
const BANDS: Array[StringName] = [WAVERING, STEADY, DEVOTED]
const MAX_LOYALTY := 100
## Below this: wavering. At or above DEVOTED_FROM: devoted. Proposed numbers, tuned at the full-game review.
const STEADY_FROM := 34
const DEVOTED_FROM := 67


static func is_valid(value: StringName) -> bool:
	return value in ALL


static func band_of(loyalty: int) -> StringName:
	if loyalty >= DEVOTED_FROM:
		return DEVOTED
	if loyalty >= STEADY_FROM:
		return STEADY
	return WAVERING
