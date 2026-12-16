# Latest art assets

The root project remains the R9e cathedral movement starter. Its default scene and original C01 wardrobe are unchanged.

## C01 Rimecrest wardrobe

Open `res://skins/rimecrest/RimecrestMovement.tscn` in Godot 4.7.2 and run that scene (F6). Press V to switch between C01's original wardrobe and the Rimecrest costume. The native R9e starter supplies left/right movement, braking and turning; this scene does not add the combat test harness. The new costume maps include two facing directions and use the original UVs, skin weights, rig, movement and equipment.

## B01 salt balance

`textures/b01_salt_balance/` contains an independent prop texture set: albedo, OpenGL +Y normal, mask, roughness, specular and emissive. It is not placed in the entry scene and does not restore the obsolete map experiment.

## Source and provenance

`art-source/` retains the four unmodified Rimecrest ImageGen outputs (head/bodice, full look, clothing parts, and normals) and the salt balance albedo/normal outputs. The original prompts and salt balance processing metadata are retained alongside them. Godot does not import the authoring folder. User reference images, previously rejected layouts, test recordings, and generated caches are not included. Existing project asset notices and rights continue to apply.
