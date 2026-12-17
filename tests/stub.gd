extends Node3D
# Stands in for the world when a test only needs the buildings.
class T: var mat := ShaderMaterial.new()
var terrains := [T.new(), T.new(), T.new(), T.new(), T.new()]
