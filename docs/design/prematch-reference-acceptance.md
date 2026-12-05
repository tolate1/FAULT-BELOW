# Prematch bunker and expedition interface

Use this list when changing the bunker or expedition HUD. It describes the direction of the supplied reference frames, not a requirement to copy their assets.

| Area | Acceptance |
| --- | --- |
| Main menu | No separate title screen was supplied. Use the bunker reference for the static camera toward the airlock and the pause reference for a dark rectangular terminal with a restrained green primary action. Place the terminal low and left so it does not cover the main airlock or the workshop sign. All routes must remain functional; opening replacement briefing or cancelling discard must retain the checkpoint. |
| Spawn sightline | An unobstructed, almost axial view leads along a solid painted arrow to a recessed expedition airlock. The dark, wide outer frame stands forward from a deep lined vestibule; the inner chamfer, quiet matte paint, slatted vents and horizontal warning band remain visible under the recessed cool fixture. The outer jambs and side returns are solid, with the original aisle kept clear. Interacting opens the real briefing. |
| Side rooms | The warm workshop is left of the central route. The agent and rewards are on the right: a tall recessed screen that follows the class selector and a lit case counter that itself opens the challenge list. Both remain functional stations. The first active Cards and Blueprints cabinets sit side by side, with both fronts visible from the corridor. Later gates retain their progression rules. |
| Materials | Restrained concrete with worn skirting, steel grilles, left-side cylindrical pipes, right-side ladder tray, localized cool and warm light pools. Concrete, painted steel and floor markings use separate procedural finishes with surface relief. The Balanced preset enables shadows for the local spotlights; Safe keeps them off. Do not rely on color alone for navigation. |
| In-run HUD | Sector and objective at top left; health/armor at bottom left and magazine/reserve at bottom right. Health and reload warnings combine text, position and color. |
| Interaction and rewards | A compact prompt describes the focused station. Positive credit changes appear below the objective; starting credits are not displayed as a reward. |
| Map | The minimap stays in the corner. The bound map action opens the centered plan without exposing undiscovered rooms; Escape closes the plan first. No ammunition or station purchases should be consumed behind it. |
| Lessons, pause and results | Guided lessons put the current instruction below the center of the view; free practice retains its metrics. Pause and results keep the world behind the dialog. Successful return uses amber and abandoned return uses the muted green action. |

## Workshop models

The five unchanged V9 GLBs in `assets/core/workshop/` come from `codex/core-asset-integration` at `8b679e2dcacb337fc010ad3649285b233691b0fd`. The two foreground bodies are the actual first card and blueprint research stations. Their original models stay unchanged. Local glassless preview inserts show the two types of offer, their labels follow real research, and completed cabinets stop showing an offer. The workshop uses a recessed warm fixture, conduits, and a distinct round sign badge. Buying still uses the original XP/progression logic.

## Checks

Run `tests/workshop_assets_test.gd` in OpenGL after importing the project. It checks both original model instances, raycast interaction, XP debit, persisted unlocks, live preview completion, and unaffected later gates.

Run `tests/title_terminal_test.gd` in OpenGL for the RU/EN title terminal, 800×480, 1280×720 and 2560×1080, the bunker light shadows under the Balanced preset when capturing, mouse and keyboard routing, and checkpoint preservation, resume and discard. The reference files themselves are not bundled.

Run `tests/prematch_test.gd` with Godot 4.3 / OpenGL for the bilingual route, credit notice, map layout and input, pause, outcome and beginner lesson. The coverage fixtures for fuller map discovery and victory exercise the UI, not a complete human-played expedition. `tests/smoke_test.gd` checks resize/HUD accessibility and broader regressions. Use `FAULT_BELOW_CAPTURE=1` for screenshots; it is not required for normal runs.

This pass does not replace expedition meshes, storage/save mechanics, gameplay rewards, or enemy behavior. Bunker materials and props are procedural.

## Architectural fit (v11)

For visual comparisons use the clean Russian title camera at 1280×720, with the
original reference resized to the same aspect. Frame coordinates are a visual
guide, not world measurements. On the reference, the outer expedition fascia
spans about 42% of the image width and its top sits near 26% of frame height.
The door leaves take about 22% of the width and end near 65% of frame height.
The floor arrow is centered on the aisle, near 82% of frame height.

The outer surround now slopes at its top corners and extends to concrete
shoulders without moving the actual door or the collision inside the vestibule.
Right-hand wall openings have thick lintels and an inset vent; cast concrete
shows subtle vertical shutter marks, tie spots and worn green lower paint. The
right ceiling ladder uses open crossbars, rails, hangers and separate dark cable
runs. Keep the two original cabinets and the garage facade as they were.

## Local lighting and service details (v12)

Use the original title sightline when comparing the cool ceiling streak and
the broader floor spill. Both are world-space material accents limited to the
central slabs; the neighboring workshop keeps its materials and lighting.
The vestibule return panels and ceiling have inset construction seams. The
outer service panel is separate from the recessed service box, and the right
lintel has twin surface conduits. Agent lighting picks out the real console,
not a replacement prop. None of these details change station or aisle collision.

## Portal and agent fitted to the sightline (v13)

On the fixed title camera at 1280×720, the outer fascia takes about 42% of
the image width, up from 39% in v12. The surround is a closed chamfered mesh
with visible returns; the larger extension is above the agent, not a new
pillar in the corridor. The paired leaves and the inner trim were widened
together. The agent-side concrete header sits farther back, and the terminal
now has a higher screen and a recessed warm strip. The real station still
handles class browsing. The aisle returns and workshop are left in place.

## Close-up and motion pass (v14)

Visual review uses the same fixed title camera for v13 and v14, then an
in-game route to the agent, rewards hatch and airlock. Review both Safe and
Balanced rather than turning up the global exposure. Keep floor polish within
the white route and leave the left garage unchanged.

- The paired doors use layered, solid chamfered panels, separate brackets and
  grips, recessed-looking grilles, and a ridged threshold. Weather is subdued
  at wide distance rather than a repeating high-contrast stripe.
- The rewards window has a recessed lamp, rear shelf, edge trim, and three
  distinct cases with lid seams, numbered stencils, latches, and handles.
- Concrete has softer joints, fine exposed grit and repairs only on the aisle;
  avoid coarse noise or harsh painted seams in close-ups.
- The agent's screen has a dark glass profile without flicker. Its name, HP,
  armor and gauges are updated from the actual browsed class; the same station
  handles class selection. The regression checks the real armor transition.

## The other camera views (v15)

The supplied multi-angle sheet includes the view out of the workshop, the
view beside the agent terminal, the reverse view from the expedition toward
entry, and a plan. The separate gameplay/UI sheets are not angles of this
room. Use `tests/bunker_reference_views.gd` with Godot OpenGL and set the
`FAULT_BELOW_FRAMES` environment variable to an output folder. The tool
captures those three points and the fixed title shot; the last image looks
straight down after hiding the roof and hanging meshes in the capture only.
The render retains the game's extra research spaces; do not compare the
reference illustration as if it were the actual level boundary.

The reverse composition now terminates in an arrival bay with closed
windowed doors, a recessed cool light and wall service fittings. It sits
behind the normal spawn against the existing rear wall, not at a new station.
In the oblique views verify the backs/edges of the expedition sill trims
and vented console case. Keep class browsing, rewards, the front airlock and
workshop progression unchanged. The full route regression now also checks
the playable approach to the arrival wall and return to spawn.

## Architectural and material pass (v16)

Review the same cameras before and after the pass; the garage cabinets, their
facade and later research gates are unchanged. The main vestibule uses stepped
pressure leaves with beveled edges, inset vents, separated fittings and an
outer lip. At the opposite end, two cast returns flank a full-depth overhead
beam; the windowed doors remain scenery, with unobstructed access from spawn.
Central strips now use diffusers with real housings. Their light and the
directional wear on the poured aisle stay distinct from the warm workshop.
Look for glare from the last overhead light on the approach: keep the light
in front of the header, not on its face. The terminal and reward fixtures
also have beveled close-view parts and still use the real interaction bodies.

Use `bunker_reference_views.gd` for like-for-like OpenGL captures, including
the reverse view on Balanced and Safe. Use `bunker_walkthrough_capture.gd`
to record the actual first-person route: it walks the existing controller,
opens the rewards panel, cycles class on the agent's live terminal, and
opens the expedition briefing. It stops with an error on a failed action.
Both scripts take an output directory from `FAULT_BELOW_FRAMES`.

## Playable plan and station continuity (v17)

The east side is partitioned into the agent alcove, rewards counter and a
marked, open service passage. The archive and training range remain accessible
through that passage, without reading as extra terminals inside the rewards
counter or as props floating behind the agent. The workshop facade, both
cabinet meshes and research gates are unchanged. Compare the reverse view
and a roof cutaway as well as the normal entry camera.

Entering rewards, the archive or expedition preparation in the hub now pauses
movement and shows a terminal panel over the current bunker view. Back and
Escape close only that panel. The player retains world, pose, view, flashlight
and browsed class. In rewards, successfully claiming XP refreshes the panel
in place and cannot claim the same reward twice. From the title menu, the
existing standalone pages and checkpoint handling are kept. Accepting a
briefing still starts and saves the real expedition.

The bilingual prematch test checks the actual walking route, including going
through the marked passage to the archive and back, the reward refresh,
movement blocked while a panel is open, Escape/Back without a respawn, and the
real expedition start after reopening the briefing. The test reward is a
fixture in its own profile, never a user's saved progress.

## Close views and materials (v18)

The three new seamless, 768-pixel material maps are data maps, not AI images
or lighting baked into photographs. Their red channel stores height, green
stores neutral tonal variation, and blue is a wear mask. Godot generates mips
on import and uses anisotropic sampling so the floor and wall detail holds
up at a shallow viewing angle. The source maps may be re-baked with
`python tools/art/bake_bunker_textures.py` (NumPy, SciPy, Pillow). Normal
project use needs no Python dependencies.

- Cast concrete: pinholes and aggregate, muted board seams, paint scuffs at
  the skirting and faint moisture gathered around form ties.
- Trowelled floor: smoother boot traffic, rougher patches away from the
  path, and local breaks in the paint that let the actual slab show through.
- Powder-coated hardware: subtle brush texture, grip polish and exposed
  metal on beveled edges, with separate finishes for the reward counter and
  the transport cases. The caution bands retain their readable silhouettes.

These changes use the same scene positions, geometry and interactive objects
as v17. The original workshop models are unchanged. Generated look-development
boards are separate from implementation; use `bunker_material_views.gd`
to compare the real render from nine fixed camera positions.

## Hardware pass (v19)

The reference sheets were reviewed in cycles: (1) the front door and sill,
(2) the rewards props and live operator desk, (3) the overhead tray and
practical lights, then (4) surface and exposure cleanup on the game renders.
The grated threshold is visible geometry with gaps and a shallow trough over
the existing floor collision. Vents have angled individual louvers and
fastened rims. The reward cases have separate latch plates, loops and hinges;
dual tube fixtures have sleeves, a metal reflector and their original light
positions. Camera, player route, saved state and workshop assets are unchanged.

`bunker_detail_hardware_test.gd` checks the threshold envelope and station
count, doors, six case clasps and four fixtures. `bunker_material_views.gd`
provides consistent camera positions for before/after review.

## Arrival and service routing (v20)

The arrival door remains an inactive part of the hub shell. The solid door
leaves keep their original collision; their inspection windows use an opaque
wired-glass finish with fitted frames, accessible looking handles and wear
plates. Its bilingual nameplate does not introduce an interaction prompt.

The three service terminals retain their IDs and collision dimensions.
The location terminal moved slightly away from the training console to
remove the overlapping corner. The new nameplates and floor arrows give the archive and training
range a legible route from the central hall. The old shelf props were in the
walkway and could be walked through; now their bench stands out of the route
and has a real body collision. `bunker_service_route_test.gd` walks from the
normal spawn to the archive and on to training, opens both existing
interactions, and checks that the bench is physically solid but not a station.

## Practice range (v21)

The range now shares the bunker material language: a roof, steel beams,
a suspended cable tray, practical fixtures, and painted concrete. Warm
light and edge paint identify the obstacle course; cooler guidance identifies
the vertical and target lanes. The existing capsules, interactive stations,
collision shapes, traversal timings and lesson gates remain in place. The
new target rings are visual marks conformed to each existing target body.
Nothing in the expedition's combat or progression was changed.

`bunker_range_views.gd` captures the six fixed viewpoints used for comparison
with v20. `bunker_range_run.gd` traverses the actual course from spawn,
checks the jump, crouch gate, ramp and finish, and confirms that the
permanent profile remains untouched. It can optionally capture the verified
route from the player camera using `FAULT_BELOW_FRAMES`.

## Practice legibility and round trip (v22)

Practice shows a small statistics panel and a separate, contextual obstacle
card. The latter uses the actual game bindings and existing course state
for its next action, timer, progress and current-session record. Guided
lessons retain their existing instruction at the bottom of the screen.

Training launched at the service-wing stand returns to that stand, from
either the physical exit or the pause menu. Player position, view,
flashlight and browsed class are restored. Training opened from the title
still returns to the title. No XP or expedition checkpoint is written by
the round trip. `bunker_practice_roundtrip_test.gd` verifies both exits with
a pre-existing checkpoint, and `bunker_practice_hud_views.gd` checks
representative states including 800×480.

## First expedition intake (v23)

The first two rooms in sector 1 and their connecting hall carry the bunker
material language into the Research Complex: a marked intake route, framed
doorways, service panels, beams and ceiling fixtures, and material/detail
work on the original cover and optional steps. Signs at unknown exits stay
generic. The remaining sector content and other biomes retain their existing
look. The clipping fix shortens the *rendered* corridor junction pieces,
not their colliders.

`research_entry_geometry_test.gd` compares deterministic room/link and
static-collision fingerprints on three seeds and then traverses the actual
entry route. `research_entry_walk.gd` launches from the original briefing,
checks the checkpoint and walks into the hall with game inputs. The visuals
do not modify AI, placement, inventory, saves or doorway dimensions.
