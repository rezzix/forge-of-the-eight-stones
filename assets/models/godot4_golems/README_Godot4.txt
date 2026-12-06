# Godot 4 Elemental Golems

Eight separate GLB models plus one combined scene:
- fire.glb, ice.glb, poison.glb, rock.glb
- forest.glb, water.glb, thunder.glb, acid.glb
- all_8_golems.glb (all arranged in a 4-by-2 lineup)

## Import into Godot 4
1. Copy the `.glb` files into your Godot project's `res://models/` folder.
2. Godot imports GLB automatically. Open a model and drag it into a 3D scene, or instantiate it with `load("res://models/fire.glb").instantiate()`.
3. The models are static, separate mesh parts with PBR materials; add a `StaticBody3D`/collisions or rigging/animations as needed for gameplay.

## Reference fidelity note
These are stylized, low-poly 3D interpretations of the supplied front-view concept sheet. The image does not show the backs or sides, so those surfaces are constructed consistently with the visible designs rather than copied from unseen reference details.
