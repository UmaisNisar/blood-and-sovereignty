class_name CombatLayers
extends RefCounted
## The physics layer bits combat uses (TDD §4.4; M8 plan D3), so code never writes bare numbers. Layer n is
## bit 1 << (n - 1).
##
## - Bodies: the player (2) collides with `world`, `npc` and `enemy`; an enemy (4) with `world` and `enemy`
##   only. One-way on purpose (M8 QA): an enemy body that also collided with the player was shoved along by a
##   dash meant to pass through it. Walking, Adrian is still stopped by enemies; enemies stop at attack range.
## - Hits: a `Hitbox` sits on its team's hit layer and monitors nothing; a `Hurtbox` sits on no layer and
##   monitors the other team's hit layer. Player hitboxes and projectiles are `player_hit` (5), so only enemy
##   hurtboxes see them; enemy hitboxes are `enemy_hit` (6), so only the player's hurtbox sees them. No
##   friendly fire.
## - Sight: a guard's sight cone is on `sight` (9) and monitors `player` bodies; its line of sight is a ray
##   against `world` only.

const WORLD := 1 << 0
const PLAYER := 1 << 1
const NPC := 1 << 2
const ENEMY := 1 << 3
const PLAYER_HIT := 1 << 4
const ENEMY_HIT := 1 << 5
const INTERACT := 1 << 6
const TRIGGER := 1 << 7
const SIGHT := 1 << 8

## The player body's mask: walls, NPCs and enemies.
const PLAYER_BODY_MASK := WORLD | NPC | ENEMY
## An enemy body's mask: walls and other enemies (not the player: see above).
const ENEMY_BODY_MASK := WORLD | ENEMY
