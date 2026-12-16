<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-11-the-current-gravenholm-map-is-visually-unsatisfactory-i-want. Received: 2026-11-11T19:44:28.754Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

The current Gravenholm map is visually unsatisfactory. I want a fundamental redesign of its visual presentation and, where necessary, its underlying map composition.

Look carefully at the current implementation and the owner-provided screenshot.

**The problem**

The current map resembles a city-planning or zoning diagram:
- Excessive diagonal hatching and repetitive rectangular blocks.
- Buildings are represented as generic shapes without recognizable identities.
- Streets and districts lack organic composition.
- Waterways and geography feel disconnected from the town.
- Labels, territory patterns, icons and borders compete visually.
- The map doesn't communicate the atmosphere or personality of Gravenholm.
- It doesn't inspire exploration.

Do not attempt to solve this by simply changing colours, adding decoration, or increasing detail density.

**The intended direction**

Create a beautiful, illustrated, hand-crafted map of Gravenholm, a fictional 1890s northern European gothic port city.

Visual inspiration:
- Stardew Valley: approachable town-map composition, readable locations, a sense of community and recognizable landmarks.
- Eastward: environmental detail, distinctive architecture, atmospheric world-building and cohesive pixel-art presentation.
- Antique Victorian cartography: restrained typography, carefully illustrated geography, elegant cartographic details and a believable historical artifact.

These are references for visual principles, not assets or designs to copy.

**Map composition**

Design the geography as a believable interconnected city:
- Organic streets and alleyways, not a repetitive rectangular grid.
- Distinct neighbourhoods with recognizable architectural character.
- Harbour, canals, bridges, waterfronts and meaningful street connections.
- Clearly identifiable landmarks and buildings.
- A central square that can eventually serve as the lively social heart of Gravenholm, with shops, markets, civic buildings and gathering places.
- Lowtown Docks must remain only one district of a much larger town.
- Preserve the existing established geography and canon unless a proposed change requires my approval.

**Visual hierarchy**

The map must prioritize:
1. Geography and streets.
2. Recognizable buildings and landmarks.
3. District names and boundaries.
4. Discovered locations and mission destinations.
5. Political territory information.
6. Adrian's current position and selected location.

Avoid excessive textures, repetitive patterns, visual noise and unnecessary decoration. Use restrained, readable district colours and typography.

**Functional requirements**

Do not sacrifice existing map functionality:
- Adrian's position updates correctly as he moves.
- Current position is visually distinct from selection and other markers.
- Selected locations have clear contextual information.
- Confirmed, rumoured and unknown locations remain distinguishable.
- Mission destinations remain identifiable.
- Four-family territorial information remains available without exposing hidden faction statistics or undiscovered intelligence.
- Navigation and keyboard/gamepad controls continue working.
- Map remains readable at supported resolutions.
- The map must not reveal information the player has not discovered.

**Implementation approach**

1. Inspect the existing map renderer, map data model, location metadata, interaction logic and relevant tests.
2. Establish a visual design proposal before implementation.
3. Determine whether the current map data and rendering approach can support the desired result or whether the composition needs restructuring.
4. Implement the redesign fully, not as a temporary mockup.
5. Use original project assets or permitted free assets only. Do not introduce paid assets, subscriptions, AI-generated third-party assets or unverified licences.
6. Preserve established game mechanics and story canon.
7. Add or update automated tests for map interaction, location discovery, territory visibility and player-position updates.
8. Update the Knowledge Base, Art Bible, relevant system sheets, requirements traceability, issue register and governance records as appropriate.

Use parallel agents only for genuinely independent work, with explicit ownership boundaries. Keep one coordinator responsible for visual integration, shared files, QA and final validation.

**Important**

Do not redesign only the Lowtown map as though it were the entire city. Establish a visual system capable of representing the larger Gravenholm envisioned in the project.

Do not start Act I. This remains M14 redesign work and requires my hands-on review before acceptance.

Finish the implementation, test it in an isolated environment, produce a fresh isolated owner-review build and report what changed. Do not access my real saves or settings. Do not commit.
