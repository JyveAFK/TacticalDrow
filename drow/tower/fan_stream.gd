class_name FanStream
extends WebPusher
## The air in front of a big fan (TowerFan), as the gas knows it: a long hole that nothing stays in, from the fan out along +z. Otherwise a WebPusher (addons/web_shared).

## How long it is, metres, and how wide its far end is, as a share of the near one.
var fltLong: float = 6.0
var fltFarShare: float = 0.7


func get_tail() -> Vector4:
	var vc3End: Vector3 = global_position + global_basis.z * fltLong
	return Vector4(vc3End.x, vc3End.y, vc3End.z, fltRadius * fltStrength * fltFarShare)
