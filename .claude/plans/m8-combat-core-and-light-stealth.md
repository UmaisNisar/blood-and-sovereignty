# M8: Combat core and light stealth

Status: ✅ **complete, accepted by the owner on 2026-11-02** (record §5, limitations §6). Not committed. The playtester readability check, visual review, controller testing and feel assessment are deferred to the complete-game review; Q-09 and Q-59 stay open. Owner's brief: "M7 Acceptance and M8 Handoff — Combat System".
Roadmap M8; GDD §8.1, §8.4, §9, §12.7; TDD §4.3, §4.4, §6.2, §7, §9, §11; Art Bible §7, §8.3, §9.

## 1. Scope

**From the Roadmap (M8 "Includes" and "Done when"):** `Health`, `Hitbox`, `Hurtbox`; the 3-hit combo, dash
and Blood meter; Blood Bolt; feeding; one enemy archetype with a readable wind-up; one guard with patrol,
sight cone and the three alert states; the debug combat-time timer (TDD §11). Done when: in a greybox
arena the player defeats two enemies with melee, dash and Blood Bolt, refills Blood by feeding, and dies and
respawns at the checkpoint; in a greybox corridor a guard notices the player only inside the sight cone and
with line of sight, and an alarm starts a fight.

**Added by the owner's M8 brief:** the **Shadow ability**: GDD §9's **Shadow Step** ("short-range teleport
through enemies"), listed in the approved ability set as an Act II unlock. Built now; like Enhanced Senses
it is available from the start until story unlocks exist (M14).

**Not built:** Dominate (GDD §9, Act II–III); the non-combat uses of Blood Bolt (breaking objects,
switches) and Shadow Step (barred gates, gaps), which need sneak and puzzle content (M12 onward); more
enemy archetypes, bosses, equipment, loot, crafting, skill trees, money, morality meters; light/shadow
visibility, noise or body hiding (Q-19). "A playtester other than the developer finds the combat readable"
is deferred to the owner's full-game review, with all visual, feel and physical-controller review.

**Decisions this milestone needed (2026-11-02):**
- **Q-19 decided by the owner:** light stealth, as GDD §8.4 proposed.
- **Q-09 stays open (owner):** M8 depends on no vampire rule (D1).
- **Q-20 confirmed by the owner** (M7's inventory scope); nothing here adds items.

## 2. Decisions (lead)

- **D1. No vampire rules.** One kind of damage (`DamageInfo.kind` is only how a hit was delivered). Demo
  enemies are human greybox figures with no family. No sunlight, no fire, no special deaths. Feeding on
  humans is the established premise and nothing more.
- **D2. Components, no combat manager** (TDD §7). `Health` (Node), `Hitbox` / `Hurtbox` (Area2D),
  `DamageInfo` (data), `CombatLayers` (bits), `Feedable` (feeding target), written by the lead in
  `systems/combat/` before parallel work (§4).
  - A Hurtbox checks its overlaps every physics frame and takes one hit per swing from each active Hitbox.
  - Each accepted hit goes to Health, then `hit_received` and `EventBus.hit_landed`.
  - **As built:** a hurtbox takes nothing while its Health is dead or invulnerable (that swing can still land
    afterwards). The lead added `Feedable.retire()` (a target defeated some other way) and
    `Health.debug_set_current()` (debug menu and tests; never kills) at integration, and the review added
    `Feedable.cancel(noticed)` and `last_cancel_noticed()` (D7).
- **D3. Layers** (TDD §4.4, `CombatLayers`):
  - the player's body masks `world`, `npc` and `enemy`; an enemy's body masks `world` and `enemy` (as built
    after QA: originally also `player`, which let a dash shove an enemy along instead of passing through);
  - `player_hit` and `enemy_hit` separate the teams, so there is no friendly fire;
  - a guard's sight cone is on `sight` and sees `player` bodies; its line of sight is a ray against `world`.
  - **As built:** while dashing, the player's body masks only `world` and `npc`, and keeps doing so after the
    dash until his feet no longer overlap an enemy. Enemies aren't NPCs: the M5 NPC lint's flood ignores the
    `enemy` layer (lead, integration), and enemy bodies never hide a clue's Senses rim.
- **D4. Input actions** (physical keys, dead zone 0.5; none shares a key or button with another action):

  | Action | Keyboard | Gamepad |
  |---|---|---|
  | `attack` | K | X (button 2) |
  | `dash` | L, Shift | RT (axis 5) |
  | `blood_bolt` | I | RB (button 10) |
  | `shadow_step` | O | LB (button 9) |
  | `feed` (hold) | F | LT (axis 4) |

  Named actions rather than TDD §9's `ability_1`–`3`: the set is fixed and small (GDD §9: at most four
  abilities), and named actions give readable hints. Rebinding stays M18.
- **D5. Player combat** (`Player` states from TDD §9: `DASH`, `ATTACK`, `ABILITY`, `FEED`, `HURT`, `DEAD`):

  | Item | Value (exports, tuned at the full-game review) |
  |---|---|
  | Adrian's Health | 100 |
  | Combo | 3 hits on `attack`: 10, 10, 20 damage; the third is heavy (bigger knockback, interrupts a wind-up). A press during a swing is buffered (0.25 s); the chain resets 0.4 s after a swing ends |
  | Hit-stop | Light: about 0.05 s on a landed player hit, 0.08 s on the heavy hit |
  | Dash | About 36 px in 0.18 s, invulnerable for the whole dash, passes through enemies (not walls), 0.5 s cooldown, no stamina |
  | Hurt | Knockback and a short hitstun (about 0.2 s); a hit cancels a feeding |
  | Aim | The held movement direction (8 ways), otherwise the facing |

  **As built:** the timings were chosen within these numbers: startup, active and recovery 0.05 + 0.10 +
  0.13 s for swings 1 and 2 and 0.09 + 0.12 + 0.22 s for the heavy third; knockback 90 px/s light, 180 px/s
  heavy. **Hit-stop is only on hits Adrian lands** (melee or bolt, never on hits he takes), timed in real
  time, never stacking, ended at once by a menu or a pause. The hurt knockback slows at the walk's
  deceleration (1120 px/s²); a hit can't interrupt a dash. A dash may start out of a swing. A pause or a menu
  cancels a running swing or dash (harmless, a known limitation).

- **D6. Abilities.** All three cost Blood and are available from the start:
  - **Blood Bolt:** 20 Blood, 25 damage, heavy, about 180 px/s, 160 px range, 0.4 s cooldown. It stops at
    walls and on its first hit.
  - **Shadow Step:** 25 Blood, about 48 px, an instant teleport that passes through enemies and bodies but
    not walls. It goes as far as the free floor allows along the aim, ends brief invulnerability (0.15 s)
    on arrival, and has a 1.0 s cooldown. It never ends inside a wall or an enemy.
  - **Enhanced Senses** gets its M8 Blood cost: 1 Blood per second while on. It can't be turned on at 0
    Blood and turns itself off when Blood runs out.
  - **Senses in combat** (GDD §9: "shows enemy weak points and attack tells"): with Senses on, an enemy's
    wind-up and a staggered (feedable) enemy get the approved crimson rim through
    `EnhancedSenses.add_highlight` / `remove_highlight`. No new look.
  - Nothing required depends on Senses (Art Bible §4.3): the wind-up has its own tell without it.
  - **As built:** Blood Bolt also has knockback 160 px/s and 0.15 s in `ABILITY`; it is fired from Adrian's
    feet into the location, so a location change frees it. Shadow Step needs a free spot at least 4 px away,
    ends on a whole pixel (`floor(v + 0.5)`), and has 0.1 s in `ABILITY`. The Senses drain stops while the
    tree is paused. **Senses turn off and are blocked from Adrian's death until he respawns** (review). The
    tell rims have no particles and **ignore character occlusion** (review W2:
    `add_highlight(..., occluded_by_characters := true)`, enemies pass false), an explicit exception to the
    M7 rule, which still holds for clues.
- **D7. Feeding** (GDD §9):
  - **Starting:** hold `feed` near a target that is staggered or unaware, the nearest available `Feedable`
    within 20 px of Adrian's feet.
  - **The hold:** 0.8 s. Adrian and the target stay still for it. Releasing, being hit or the target
    becoming unavailable cancels it.
  - **On finishing:** +40 Blood and +25 Health (exports on the `Feedable`), and the target is defeated.
  - **The moral side is authored:** the `Feedable`'s `consequence` goes through
    `GameState.apply_consequence`, so content decides what feeding on whom records (GDD §12.7). The demo
    records a demo flag only: which tag feeding on a hostile human records is a story decision. TDD §10's
    `fed_on_innocent` is for innocents.
  - **As built:** ties in reach go to the smaller y, then the smaller x. A hold cut short by an input block
    (a menu, the pause or the journal, a conversation, a transition) is cancelled **unnoticed** (review W1),
    so pausing during a stealth takedown doesn't alarm the guard; a release, a hit or the target moving off
    is noticed. The demo consequence is `csq_demo_fed_on_enemy` (sets `flag_demo_fed_on_enemy`). The open
    story decision is recorded as GDD Q-59 (documentation pass).
- **D8. `Vitals` autoload** (`systems/combat/vitals_manager.gd`, after `Quests`, before `SaveManager`):
  - **What it holds:** Adrian's Blood (0–100, a new game starts at 100), spent and gained through
    `spend_blood` / `add_blood`.
  - **Not the HQ's Blood reserve** (GDD §11, M9), which is a faction resource.
  - **Why an autoload:** Blood is long-lived player state, so it doesn't belong to the player scene (TDD
    §1), and it is not story state, which is why it isn't in `GameState`.
  - `GameState.reset()` also resets it.
- **D9. What is saved** (TDD §6.2 checkpoint rule):
  - **Blood is saved.** Only feeding refills it, so it is real progress. This means a new `vitals` section
    (`{"blood": int}`), `SAVE_VERSION` 3, and the migration `2 → 3`, which adds `{"blood": 100}` (a new
    game's value) and changes nothing else.
  - **The migration is tested** against four genuine version-2 saves written by the unchanged M7 build
    before any M8 change (`tests/m8/fixtures/m7_genuine_*.json`, captured by the lead with
    `tests/m8/fixtures/capture_m7_saves.gd` and the M7 restart harness).
  - **Health is not saved.** Saves happen only at checkpoints, and Adrian is at full Health at every
    checkpoint: resting at a save point restores it, a load restores it, and so does a respawn (resting
    stands in for the HQ, the one place Health regenerates, GDD §9).
  - **Not saved:** enemies, alert states, cooldowns, projectiles, defeated enemies. An encounter resets
    when its location reloads; defeated enemies stay down only until then.
  - **As built:** as planned. The last checkpoint is kept in memory only (set by a successful save in any
    slot or a successful load); `clear_last_checkpoint()` exists for tests and a future New Game. The
    test-only M6 migration step moved to `3 → 4`.
- **D10. Death and respawn:**
  - **At 0 Health:** Adrian enters `DEAD` with input blocked (`&"dead"`), and the player sends
    `EventBus.player_died`.
  - **The trip back:** after about 1 s, `Main` sends him to the **last checkpoint**, which
    `SaveManager.get_last_checkpoint()` sets on every successful save and load. With none, it is the game's
    start.
  - **Arrival:** `SceneRouter.go_to(…, on_faded)` restores his Health while the screen is black.
    `EventBus.player_respawned` follows.
  - **No progress is lost:** story state, quests and Blood are kept, and nothing is reloaded from a save.
    It is never a game over.
  - **As built:** a `Respawn` node that `main.gd` makes in code. The 1.0 s delay is game time and doesn't
    run while paused; `player_respawned` is sent once the fade-in ends. **Fallbacks:** a busy router is
    waited for (up to 600 frames); a refused checkpoint falls back to the start; a trip abandoned before the
    fade is tried again; after three failed trips Adrian is revived in place with a warning. A load that
    finishes while he is dead revives him at `load_finished`, after the fade-in (about 0.3 s seen in his
    defeated look, a known limitation), and drops the trip. While dead he shows his idle pose tinted
    Night 6 (no death frames).
- **D11. The enemy archetype** (demo, non-canon: the "brawler", a human melee enemy). States: `IDLE`,
  `CHASE`, `WIND_UP`, `ATTACK`, `RECOVER`, `HURT`, `STAGGERED`, `DEFEATED` (plus `RETURN`, going home).

  | Item | Value (exports) |
  |---|---|
  | Health | 50 |
  | Speed | About 40 px/s (Adrian walks at 56) |
  | Aggro | Within 96 px with line of sight; leash 200 px from home, then it returns |
  | Attack | A readable **wind-up** of 0.55 s (its own visible tell, plus the Senses rim), a 0.1 s strike for 15 damage, 0.6 s recovery (the punish window). Range about 18 px |
  | Hit reactions | Light hits push it back but don't stop a wind-up. A heavy hit (the combo's third, Blood Bolt) interrupts it with about 0.25 s of hitstun |
  | Stagger | The first time a hit brings it to 15 Health or less, it is staggered for 2.5 s: it doesn't attack and can be fed on |
  | Defeat | At 0 Health, or when fed on. It falls (a lying greybox pose), its collision and hitboxes go off, and it leaves every group. It stays down until the location reloads |
  | Unaware | Before it first aggros it is unaware and can be fed on from close by |

  **As built:** strike knockback 140 px/s; a 16×16 px strike area 14 px from the chest along one of four
  ways, chosen when the wind-up starts; light-hit knockback slows at 900 px/s²; while not targetable a strike
  is also cut short. No pathfinding: it walks straight and slides on walls. In practice an unaware brawler is
  feedable only in principle: with 96 px aggro it almost always notices Adrian first.

- **D12. The guard** (Q-19 light stealth; TDD §9):
  - **What it is:** an enemy (layer `enemy`), not an NPC. It walks fixed patrol points with a short visible
    sight cone (about 72 px, ±35°, facing its walk direction).
  - **Seeing the player** needs both conditions: Adrian's body inside the cone **and** a clear ray to him
    against `world`.
  - **Alert states:**
    - `UNAWARE` (patrol);
    - `SUSPICIOUS`: seen; suspicion builds over about 1 s, and the guard stops and faces where he was seen.
      Out of sight, suspicion drains and the guard returns to patrol after about 3 s;
    - `ALARMED`: full suspicion, being hit, or Adrian seen within 24 px.
  - **The alarm** starts a fight: the guard fights like the brawler (same states and numbers), and every
    enemy in the location within 160 px becomes engaged.
  - **Showing the state:** "?" or "!" above the head plus a colour (never colour alone, Art Bible §9), and
    the cone's colour.
  - **Feeding:** an `UNAWARE` guard can be fed on from behind, which is the stealth takedown.
  - **Escaping:** leaving the location ends the encounter (Q-19: "a fight or an escape rather than a
    reload").
  - **As built:**
    - **By inheritance:** `Guard` extends `Enemy` (`guard.tscn` instances `brawler.tscn`), one level only;
      the stealth parts are components (`SightCone`, `AlertGlyph`) and pure rules (`GuardAlert`,
      `PatrolRoute`). The brawler's range aggro is off.
    - Patrol at 28 px/s with 0.6 s at each point; the cone check also uses Adrian's current position, so a
      Shadow Step out of it counts at once.
    - **The alarm radius is measured from wherever the guard is** when it sounds; its leash home becomes
      that spot, and back home it calms to `SUSPICIOUS`, then patrols. A "?" (Candle 4) or "!" (Crimson 5)
      glyph, nothing when unaware.
    - **Corridor tuning** (review W3): the corridor guard's `alarm_radius` is 448 and its brawler's
      `leash_range` 480, stored as instance overrides; the defaults stay 160 and 200.
- **D13. Engagement and the combat clock** (TDD §11, debug builds):
  - **Engaged:** an enemy is in the group `&"enemies_engaged"` from the moment it aggros (or is alarmed)
    until it is defeated or has returned home.
  - **The clock:** "in combat" means the group is not empty. A debug-only clock in the debug menu counts
    combat seconds against the session's play time, as "Combat 42 s of 300 s (14%)". It is not saved.
  - **As built:** both are real, unpaused time (so hit-stop doesn't shorten them), counted by
    `CombatClockCounter` in `Main`, which frees itself in release builds.
- **D14. Not targetable while blocked:**
  - **When:** while a transition, a conversation, an inspect notice or a menu holds the player's input, or
    he is dead.
  - **For the player:** he is invulnerable (`&"blocked"`).
  - **For enemies:** they don't aggro, attack or keep a wind-up going. Any running wind-up is abandoned
    with no hit.
  - `Player.is_targetable()` is the one check.
- **D15. Presentation:**
  - **Greybox only:**
    - no new art, image files or assets;
    - enemies are palette rectangles drawn into an `Image` at run time, so the Senses rim can read them;
    - Adrian's attacks, dash, bolt and Shadow Step are code-drawn palette shapes, because no attack frames
      exist (Art Bible §7). Adrian keeps his approved idle and walk frames.
  - **Allowed effects** (Art Bible §8.3): a brief white or crimson hit flash; light hit-stop; a small screen
    shake of **whole pixels only**, which keeps the camera rule; 1×1 particles.
  - **Screen shake can be turned off** in the debug menu until the options menu exists (M18).
  - **No damage numbers.**
  - **The HUD:** a fixed-size Health bar and Blood meter, each labelled with a word, in the menus' panel
    style, hidden while a menu is open. Health and Blood are combat resources, not political or moral state
    (CLAUDE.md "never shown as player-facing numbers" doesn't apply), but the HUD shows bars, not numbers.
  - **Debug builds:** an overlay that draws active hitboxes and hurtboxes (toggled in the debug menu).
  - **As built:**
    - **HUD:** 122×36 at (8, 8); the words "Health" and "Blood", each with a 64×5 bar (Bone 2 and Crimson 4
      fills on a Night 1 track); any value above 0 shows at least 1 px; hidden while any menu is open.
    - **Flash** 0.08 s, Bone 3 on enemies, Crimson 5 on Adrian. **Shake** 2 px for 0.2 s when Adrian is hit,
      1 px for 0.12 s on a heavy hit he lands. **Sparks** 4–6 single pixels, gone within 0.3 s.
    - Adrian's defeated look is his idle pose tinted Night 6. The sight cone's translucent fill blends
      off-palette pixels (for the art review).
    - The debug menu's third page, **Combat**: the clock, Blood (0, 50, full), Health (full, -25, never
      below 1), invulnerability (`&"debug"`), shake and overlay toggles. The overlay is off by default.
- **D16. Content** (demo, non-canon, greybox):
  - **Two new locations:**
    - `loc_demo_arena`: two brawlers, with walls and pillars;
    - `loc_demo_corridor`: one patrolling guard, line-of-sight blockers, and one brawler that joins when
      the alarm sounds.
  - **Reached from the demo yard,** without changing the street or study (the M4 playthrough route).
  - **Generated** by `tools/world/build_demo.gd` like the other demo locations.
  - **One demo consequence** for feeding, which sets a demo flag.
  - **As built:** the layouts live in `tools/world/build_demo_combat.gd`, which `build_demo.gd` calls; the
    yard gets two doors in its back wall, clear of the M4 route. An output whose text is unchanged apart from
    node ids keeps its old bytes, so the street and study stay byte-identical. A renamed enemy export fails
    the build. The M4 playthrough now masks the HUD panel like the prompt (`hud_rect`, lead), after which its
    camera numbers equal M4's and M7's.

## 3. File ownership (parallel work)

| Owner | Files |
|---|---|
| Lead (before the agents) | `systems/combat/combat_layers.gd`, `damage_info.gd`, `health.gd`, `hitbox.gd`, `hurtbox.gd`, `feedable.gd`, `vitals_manager.gd`; `core/autoload/event_bus.gd` (M8 signals); `project.godot` (the `Vitals` autoload, D4's actions); this plan; `tests/m8/fixtures/m7_genuine_*.json`, `capture_m7_saves.*` |
| A1 combat core and state | `core/autoload/save_manager.gd`, `core/save/save_migrations.gd` and the rest of `core/save/`; `core/autoload/game_state.gd` (only `reset()` calling `Vitals.reset()`); `core/main/main.gd` (death and respawn, rest and load restoring Health); fixes in `systems/combat/*` (tell the lead); the M6 and M7 save tests that assume version 2; `tests/m8/combat_*`, `tests/m8/save_*`, `tests/m8/vitals_*`, `tests/m8/respawn_*` |
| A2 player attacks and abilities | `actors/player/*` (the player scene and script, new combat components and pure rules); `systems/abilities/*` (Blood Bolt and its projectile, Shadow Step, feeding, the Senses Blood cost in `enhanced_senses.gd`); the M4 and M7 player and Senses tests that need it; `tests/m8/player_*`, `tests/m8/ability_*`, `tests/m8/feed_*` |
| A3 enemies and AI | `actors/enemies/*` (the brawler, the guard, their pure rules, greybox visuals, sight cone, alert glyph, Senses tells); `tests/m8/enemy_*`, `tests/m8/guard_*` |
| A4 presentation | `ui/hud/*`; `systems/combat/fx/*` (combat feedback: hit flash, hit-stop, shake, particles; the hitbox debug overlay); `core/camera/*` (whole-pixel shake); `core/main/main.tscn` (HUD and feedback nodes); `ui/debug/*` (a Combat page: clock, Blood and Health, invulnerability, shake and overlay toggles); `tests/m8/ui_*`, `tests/m8/fx_*`, `tests/m8/debug_*` |
| A5 content | `tools/world/build_demo.gd` and the generated demo scenes; `content/locations/`, `content/consequences/`, `content/story/` registries; `tests/m8/content_*` |
| A6 QA (after integration) | `tests/m8/qa_*`, `tests/m8/qa_restart/` |
| A7 documentation (last) | `docs/*`, `CLAUDE.md`, this plan's record section |

Shared files have one owner. Anyone who needs a change in a file they don't own reports it instead of
editing. Only the lead runs the whole suite. Agents run their own suites and the existing suites for the
files they own. Only A1 runs save suites, which share `user://test_saves/` folder names. Mutation testing
happens only after integration, in isolated renamed copies of the project.

## 4. Contracts (written by the lead; read the files)

- `CombatLayers`: the layer bits and the body masks.
- `DamageInfo.make(amount, direction, knockback, kind, heavy, source)`, with `position` set by the Hurtbox.
- `Health`: `maximum`, `current`; `take_damage(info) -> int`, `heal(amount) -> int`, `restore_full()`,
  `is_dead()`, `set_invulnerable(reason, on)`, `is_invulnerable()`; signals `changed`, `damaged`, `died`.
- `Hitbox`: `team_layer`, `damage`, `knockback`, `heavy`, `kind`, `single_target`, `source`; `activate(dir)`,
  `deactivate()`, `is_active()`, `get_swing()`; signal `landed(hurtbox, info)`.
- `Hurtbox`: `hit_mask`, `health_path` (default: a sibling named `Health`), `flash_visual`; signal
  `hit_received(info)`; `get_flash_visual()`.
- `Feedable`: `consequence`, `source_id`, `blood_gain`, `health_gain`, `available`; `begin(feeder)`,
  `cancel()`, `finish()`, `can_feed()`, `is_being_fed()`; signals `feeding_started`, `feeding_cancelled`,
  `fed`. Group `&"feedable"`.
- `Vitals` autoload: `get_blood()`, `get_max_blood()`, `has_blood(n)`, `spend_blood(n) -> bool`,
  `add_blood(n) -> int`, `set_blood(n)` (debug and tests), `reset()`; the save methods; signal
  `blood_changed(current, maximum)`.
- `EventBus` (M8): `hit_landed(info, hurtbox)`, `player_health_changed(current, maximum)`,
  `player_died`, `player_respawned`.
- **The player (A2) provides:**
  - membership of the group `&"player"`;
  - `get_health() -> Health`, `is_targetable() -> bool`, `is_dead() -> bool`, `revive()` (full Health,
    `IDLE`, the `&"dead"` block released);
  - `get_aim() -> Vector2` (unit);
  - sending `player_health_changed` and `player_died`;
  - a Hurtbox with `hit_mask = ENEMY_HIT` and its `flash_visual` set to the sprite.
- **Enemies (A3) provide:**
  - scenes at `res://actors/enemies/brawler.tscn` and `res://actors/enemies/guard.tscn`;
  - membership of the group `&"enemies"`, plus `&"enemies_engaged"` while engaged;
  - `get_state()`, `is_defeated()`, signal `defeated`; the guard also `get_alert()` and signal
    `alert_changed(state)`;
  - exports `feed_consequence: StringName` (passed to their `Feedable`) and, on the guard,
    `patrol_points: PackedVector2Array` (in the location's coordinates);
  - a Hurtbox with `hit_mask = PLAYER_HIT` and its `flash_visual` set.
- **`SaveManager` (A1) provides** `get_last_checkpoint() -> Dictionary` (`{location_id, spawn_id}`, or
  empty).

## 5. Record (lead, 2026-11-02)

**Final verification** (lead, nothing else running):
- GdUnit4 **1,034/1,034** in 104 suites, exit 0. Validator **343 checked, 0 failed**. `check_ledgers --release`
  valid.
- Restart tests: M6 PASS, M7 PASS, **M8 PASS** (`tests/m8/qa_restart/`: Blood 80 after a bolt, saved at the
  study, quit through the pause menu; a fresh process loads version 3 with Blood 80 and full Health, then
  fights).
- M4 playthrough with the HUD masked like the prompt: 2,843 frames, camera whole-pixel and on the px rule
  2,843/2,843, 0 frames differing between runs, 0 shimmer frames, figure at its prediction 360/360 in both
  stretches, 0 blips (the pad stretch's 342/360 intact frames are Adrian behind a lamp post, as in M4).
- M3 art scene: 12 READABILITY lines, CAPTURE_DONE, 0 errors.
- Genuine saves: the four M7 saves (`tests/m8/fixtures/m7_genuine_*.json`) and the three M6 saves load intact
  through `1 → 2 → 3` in the real `load_slot`.

**Real-game QA** (A6; `tests/m8/qa_*`, main.tscn, injected keyboard and **simulated** gamepad input; no
physical controller was connected):
- Arena Done-when: bolt (Blood 100 → 80, enemy 50 → 25, wind-up interrupted), dash through a strike unhurt,
  combo kill; second brawler staggered at 15 and fed on (Blood 60 → 100, Health 70 → 95, demo flag set,
  defeated). Melee 10/10/20, once per swing; misses at 40 px; light hits don't stop a wind-up.
- Brawler: every strike after a 31–36-frame wind-up; no aggro behind a pillar; leash and return; nobody
  leaves the arena.
- Corridor Done-when: inside the cone behind a pillar for 71 frames, never noticed; in view "?" then "!"
  after 0.98 s; the alarm engages the brawler; calming back to patrol; close-range instant alarm; a takedown
  from behind (Blood 50 → 90, no alarm, also with a pause menu mid-hold); escaping resets the encounter.
- Abilities: Blood Bolt and Shadow Step costs, refusals, cooldowns, walls; dash ~36 px through a brawler,
  not a pillar; Senses 1 Blood/s (3 Blood lasted 2.98 s), off and refused at 0; tells and staggers rimmed.
- Death: with no checkpoint back to the street start; after resting, to the study's `rest` spawn; full
  Health, Blood and story state kept; arena reset on re-entry. Blood survives the real save and load menus.
- Responsiveness (physics frames, 5 trials each): attack press → hitbox active 4; dash press → moving 2;
  buffered second swing with no idle gap.
- Performance (headless, 300 frames): arena fight process 0.31 ms avg / 0.34 max, physics 1.77 / 2.47;
  corridor fight 0.30 / 0.40 and 1.63 / 1.96.
- Regression: M6 `qa_scenario_test` 12/12, M7 `qa_quest_scenario_test` 9/9, `qa_migration_scenario_test`
  4/4.

**Bugs found by QA, fixed by the lead:**
- (high) a dash shoved a brawler ahead of Adrian instead of passing through: enemy bodies masked `player`.
  `CombatLayers.ENEMY_BODY_MASK` is now `WORLD | ENEMY` (one-way; D3 "as built");
- (medium) the review fix for tell rims assigned an untyped `[]` to an `Array[Rect2]`, a runtime error every
  frame; fixed the same hour.

**Independent review:** 0 critical, 3 warnings, all fixed with tests:
- W1, a feeding interrupted by an input block alarmed the target: `Feedable.cancel(noticed)`;
- W2, tell rims hidden at striking range: `add_highlight(..., occluded_by_characters)`;
- W3, the corridor brawler joined only near the patrol's east end: alarm 448, leash 480.

Info items fixed: Senses blocked while Adrian is dead. Info items accepted (§6 limitations): scripts over
~300 lines, the corridor's pinned guard values, the revive after a load's fade-in, an unaware brawler being
feedable only in principle. Lead integration fixes: the M5 NPC lint's flood leaves out enemies, the M4
analysis masks the HUD, `Feedable.retire()`, `Health.debug_set_current()`, an input-map test for the new
actions (`tests/m8/ui_input_map_test.gd`).

**Mutation testing**, isolated renamed copies only:

| Agent | Caught |
|---|---|
| A1 | about 55, all (after fixing two badly built mutants and one gap) |
| A2 | 44 of 47 (2 gaps closed with new tests; 1 equivalent) |
| A3 | 24/24 |
| A4 | 36/36 |
| A5 | 10 in-memory cases, plus 2 copies of the suite |
| QA | 30/30, including the four review and QA fixes (29 by the QA tests; "a takedown from any side" by `guard_scene_test.gd`) |

**Design observation (QA), for the full-game review:** a combo started as a brawler begins its wind-up can't
finish, because the 0.55 s wind-up strikes before the third hit (about 0.65 s). A full chain lands in the
0.6 s recovery after a strike. That is readable (punish after the strike), but tune it at the review.

## 6. Known limitations and deferred work
- **Deferred to the full-game review** (owner's standing instruction): all visual, feel and
  physical-controller review, and "a playtester other than the developer finds the combat readable". All
  M8 visuals are greybox: code-drawn palette shapes, no art, nothing art-approved.
- **Not built:**
  - Dominate;
  - the non-combat uses of Blood Bolt and Shadow Step;
  - story unlocks (everything is available from the start until M14);
  - more archetypes and bosses;
  - an options menu (screen shake can only be switched off in the debug menu until M18).
- **Open decisions:**
  - Q-09 is still open; M8 is built without it.
  - Q-59 asks which choice tag feeding on a hostile human records; the demo sets a flag only.
- **Behaviour:**
  - A pause or menu cancels a running swing or dash. It's harmless, and a feeding cancelled this way is
    unnoticed.
  - Loading while dead revives Adrian at `load_finished`, after the fade-in, so his defeated look shows for
    about 0.3 s.
  - Enemies have no pathfinding: they walk straight and slide along walls.
  - An unaware brawler aggroes long before feeding reach. Only the guard's takedown is a practical stealth
    feed.
- **Content and code:**
  - The corridor scene stores the guard's tuning as instance overrides, so re-run the builder if the
    defaults change.
  - The translucent cone blends off-palette pixels (an art-review item).
  - Scripts over ~300 lines: `enemy.gd` ~377, `save_manager.gd` ~385, `debug_menu.gd` ~336, `player.gd` ~328.
