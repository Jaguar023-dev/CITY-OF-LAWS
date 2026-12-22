# Republic of KENIYAA — national flag asset

## Master artwork
- `keniyaa-national-flag.svg` is the scalable master flag artwork (1800 × 1200; 3:2).
- The artwork is a clean vector reconstruction based on the user-provided national flag reference, not a photograph.
- Deep teal blue represents sky, lakes and freedom.
- Green represents land, savanna and hope.
- The orange diagonal band represents the highway and journey; narrow warm-white separators frame it.
- The circular emblem combines a rising sun, acacia tree, Mount KENIYAA, birds and a forward road.
- The hoist-side geometric border is part of the national design.
- The wording is “REPUBLIC of KENIYAA”.

## Godot / Android use
- Import the SVG as a texture and use it on a two-sided flag mesh.
- Keep the master SVG as the source of truth; derive raster mipmapped textures at suitable mobile resolutions in the Godot import pipeline.
- A flag mesh should use a lightweight vertex-displacement/wind shader or a small number of bones for gentle cloth motion. Do not use a high-cost cloth simulation on Android.
- Place raised national flags at the State House / presidential complex, Parliament, Supreme Court, ministries, government headquarters, police headquarters, military headquarters and other designated national buildings.
- Use the same flag texture and proportions for official vehicles and national installations where a flag is appropriate.
- The flagpole model already retained in the external armoured-column collection is available at:
  `assets/external/packs/armoured-column-and-field-camp/armoured-column-and-field-camp-flag-pole-2e8e6a45.glb`

## Identity and provenance
This is the fictional sovereign Republic of KENIYAA flag supplied and approved by the project owner. Do not replace it with the real-world Kenyan flag, recolour it, remove its emblem or border, or invent alternate national variants. The SVG is a project-created vector reconstruction of the supplied visual reference; the supplied reference image remains the visual authority for future refinements.
