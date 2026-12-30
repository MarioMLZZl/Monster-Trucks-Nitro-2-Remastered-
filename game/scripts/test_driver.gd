class_name TestDriver
## Drives a track by copying the attitude of the original recording.
## Used only by the automatic test:  godot --headless --path . -- --test

## look ahead (recording samples), recording to copy (1-3), mind the speed, how late to turn in the air
const STYLES := [[6, 1, true, 1.0], [6, 1, false, 1.0], [6, 2, true, 1.0], [10, 3, false, 1.0], [6, 1, true, 0.3], [6, 1, false, 0.3],
	[10, 3, true, 0.3], [10, 1, true, 0.3], [6, 3, true, 0.3], [14, 3, false, 0.3], [10, 2, true, 0.5], [3, 2, false, 1.0],
	[12, 3, false, 0.5], [10, 1, true, 1.0], [8, 2, false, 0.3], [4, 3, true, 1.0]]

static func steer(truck: Truck, line: Rival, ahead: int, careful: bool, late := 1.0) -> Vector2:
	var s := line.sample(truck.chassis.global_position, ahead)
	var wanted := s.x # nose up is positive
	var err := wrapf(wanted - truck.angle(), -PI, PI)
	var air := truck.wheels_on_ground == 0
	var tilt: float
	if air and (absf(err) > 1.0 or (absf(err) > late and absf(wrapf(wanted, -PI, PI)) > 0.9)):
		tilt = -signf(err)
	else:
		var k := tan(clampf(wrapf(wanted, -PI, PI), -1.344, 1.344))
		tilt = -k / (1.0 + absf(k))
		if air:
			tilt = clampf(tilt, -0.68, 0.68)
	var gas := 1.0
	if careful:
		gas = -0.6 if truck.speed > s.y * 1.5 + 3.0 else 0.15 if truck.speed > s.y * 1.12 + 1.0 else 1.0
	return Vector2(gas, tilt)
