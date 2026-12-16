<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-11-i-am-rejecting-the-latest-map-redesign-it-is-an-improvem. Received: 2026-11-11T20:37:54.895Z (UTC). Provenance: owner instructed. Do not edit the text below.
     Note: the two screenshots the brief mentions did not reach the session (no image in the message). -->

I am rejecting the latest map redesign. It is an improvement in rendering quality, but it still misses the visual direction.

Compare the two screenshots I supplied:
- The first is the current Gravenholm map.
- The second is the Stardew Valley map, which is the visual reference.

Study the difference carefully.

The fundamental problem is that you keep producing an illustrated city-planning map. I want an illustrated game-world map.

**This is a change in visual design philosophy, not another cosmetic revision.**

### 1. Understand the reference

The Stardew Valley map works because:
- Locations are recognizable at a glance.
- Buildings are individually illustrated and have distinct silhouettes.
- Natural geography is prominent.
- Paths connect recognizable destinations.
- Trees, gardens, water, fields and open spaces create visual rhythm.
- The composition feels organic and lived in.
- The map communicates the personality of the world rather than merely its layout.

Apply these principles to Gravenholm.

Do not copy Stardew Valley's buildings, colours, characters, assets or setting.

### 2. What must change in Gravenholm

**Stop doing these things:**
- Repeating hundreds of tiny rectangular buildings.
- Filling every district with identical-looking rooftops.
- Using density as a substitute for environmental detail.
- Making waterways and district borders the dominant visual elements.
- Treating the map like a real-estate or zoning plan.
- Trying to show every single building.

**Start doing these things:**
- Draw larger, recognizable landmark buildings.
- Give important buildings distinct architectural silhouettes.
- Use recognizable streets, courtyards, squares and pathways.
- Add parks, gardens, trees, fountains, walls, bridges and waterfront details.
- Introduce intentional open spaces.
- Make each district visually memorable.
- Use a composition that directs the eye towards interesting locations.

### 3. Gravenholm's districts

Each district must communicate its identity through its actual environment.

- **Old Town:** The visual centrepiece. A beautiful historic square with a church or cathedral, fountain, market, shops, surrounding streets and recognizable historic buildings.
- **The Heights:** Grand Victorian mansions, enclosed gardens, tree-lined roads, aristocratic estates and beautiful landscaping.
- **Scholars' Hill:** University buildings, library, hospital, asylum, institutional architecture, gardens and courtyards.
- **Lowtown Docks:** Warehouses, piers, cranes, ships, taverns, narrow streets, industrial structures and harbour activity.
- **Garrison Quarter:** Barracks, parade ground, military buildings, defensive architecture and organized grounds.

The districts should feel like different parts of one coherent city.

### 4. Overall aesthetic

The target is a beautiful, approachable, richly illustrated pixel-art world map with a gothic 1890s identity.

Think:
- Stardew Valley's map readability and composition.
- Eastward's environmental detail and atmospheric pixel art.
- Victorian northern European architecture.
- Restrained gothic atmosphere rather than relentless darkness.

The city should feel beautiful, inhabited, interesting and inviting to explore.

### 5. Composition and scale

Give important landmarks enough space to be recognizable.

Do not compress the entire city into tiny buildings. Use larger illustrated structures and selective background architecture.

The map should have visual breathing room. Natural features, streets, parks and buildings should work together.

The central square must be visually prominent. It should feel like the heart of the city, not another district label surrounded by repetitive rooftops.

### 6. Functional requirements

Preserve all existing functionality:
- Current player position.
- Location selection and contextual information.
- Discovered, rumoured and unknown locations.
- Mission destinations.
- Family territory visibility and discovery rules.
- Keyboard and gamepad navigation.
- Map interaction and supported resolutions.

The map must represent the larger interconnected Gravenholm, not just Lowtown Docks.

### 7. Before implementation

Do not immediately start generating another map.

First:
1. Study the reference screenshot and current screenshot.
2. Explain the visual differences you identify.
3. Propose a new composition and visual hierarchy.
4. Determine whether the existing map-rendering approach is preventing the desired result.
5. Present a small visual prototype of the proposed direction for internal evaluation before committing to the full implementation.

Then implement the complete redesign. Do not return to the same grid-based city-plan approach.

Use parallel agents only where their work is independent. Keep one coordinator responsible for visual integration, QA and final review.

Update the Art Bible, map system sheet, requirements traceability, issues and Knowledge Base continuously.

No paid assets, no unverified licences, no commits, no real-save access, and no Act I production.

M14 remains unaccepted until I review the result myself.
