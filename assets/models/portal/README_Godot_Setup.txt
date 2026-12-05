# Rune Portal Arch — Godot 4

## Files
- `rune_portal_arch_godot.glb` — the 3D portal arch model.
- `portal_swirl_godot4.gdshader` — optional animated Godot 4 shader for the portal core.

## Import
1. Copy the GLB and shader into your Godot project's `res://` folder.
2. Drag `rune_portal_arch_godot.glb` into a 3D scene, or instantiate it as a PackedScene.
3. The model is built facing **-Z**, with **Y up**. Its base rests near Y = -2.
4. For gameplay, add a StaticBody3D + CollisionShape3D around the stone arch if the player should collide with it. The GLB is a visual mesh and does not include gameplay collision.

## Animate the portal (optional)
1. Open the imported GLB scene and select the central portal energy disc (named `Portal energy core` in the source scene).
2. Create a new ShaderMaterial and load `portal_swirl_godot4.gdshader` as its shader.
3. Assign that ShaderMaterial to the portal disc's material override.
4. If the imported disc UVs do not align as desired in your project, use a UV-mapped PlaneMesh slightly in front of the disc and apply the ShaderMaterial to that plane.

## Notes
- Stone blocks, foot supports, turquoise inner rim, pixel fragments, and raised runes are separate mesh pieces.
- The model is a static prop; the included shader adds a live swirling/pulsing look to the portal surface.
- Recommended scale: keep at 1.0 initially; tune in your Godot level as needed.
