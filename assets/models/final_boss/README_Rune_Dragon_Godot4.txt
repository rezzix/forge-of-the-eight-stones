RUNE DRAGON GUARDIAN — GODOT 4

Import rune_dragon_guardian_godot4.glb into your Godot 4 project (drag into res://).
Create a Node3D scene and instance the imported GLB. The model faces +Z; Y is up.
The model uses separate named mesh parts and PBR materials. Turquoise and amber materials include emissive values; enable Glow in a WorldEnvironment for a bloom effect.

Suggested setup:
1. Add a WorldEnvironment and enable Glow.
2. Add a DirectionalLight3D from the upper front-left.
3. Add a StaticBody3D and collision shapes if the guardian is a solid obstacle.
4. For animation, use Skeleton3D/AnimationPlayer or animate the named wing/arm parts after converting the imported scene to a local scene.

This is a detailed static game-ready prop/blockout, not a rigged character. Geometry is composed of separate mesh pieces for editing.
