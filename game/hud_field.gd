extends Control
# Marks over the island follow the camera and are redrawn every frame. They
# have a canvas of their own under the panels, so the rail, the map, the
# banner and the notes keep their finished drawing until something changes.
var h
func _draw():
	if h:h.paint_field(self)
