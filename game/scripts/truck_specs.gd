class_name TruckSpecs
## Physical data of the trucks, read from the original game.
## Grip (and the Rocket's torque, 1.0 in the original) was fitted to the original recordings:
## put at hundreds of recorded moments, each truck gains speed as the original did.
## Godot axes: the truck points to +X. Boxes and wheels are relative to the chassis.

const WHEEL_RADIUS := 1.1
## The original engine's springs were stiffer than their stored values.
## Measured from the ride height in the original recordings.
const SPRING_SCALE := 6.4
const DAMPER_SCALE := 3.0

const PICKUP := {
	name = "Pickup",
	model = "res://assets/trucks/pickup.glb",
	sounds = "EngineTruck1", nitro_sound = "NitroUseTruck1Mario",
	mass = 0.2, angular_damp = 5.0,
	boxes = [ # position, size
		[Vector3(-0.39181, 0.47287, 0), Vector3(5.39066, 0.80531, 2.3)],
		[Vector3(-0.1313, 1.13212, 0), Vector3(1.83106, 0.59817, 2.3)],
	],
	wheels = { # position, mass, angular damping, spring, damper
		Front = [Vector2(1.40502, -1.21002), 0.05, 0.0, 1.2, 0.06],
		Back = [Vector2(-1.97917, -1.2478), 0.07, 0.0, 1.2, 0.06],
	},
	torque = 1.2, forward = 1.0, backward = 1.0, rpm_raise = 0.2,
	nitro_bias = 1.0, nitro_rpm = 4.0, grip = 1.2, pitch = -0.25,
	exhaust = Vector3(-2.8574, 0, 0.62), dirt = Vector3(-2.7836, -1.8091, 0.34),
	flame = Vector3(-3.312, 0.035, 0),
}


const ATV := {
	name = "ATV",
	model = "res://assets/trucks/atv.glb",
	sounds = "EngineTruck2", nitro_sound = "NitroUseTruck2Mario",
	mass = 0.4, angular_damp = 3.0,
	boxes = [
		[Vector3(-0.60013, 0.65605, 0), Vector3(7.04577, 1.23498, 3.19419)],
		[Vector3(-1.31255, 1.65316, 0), Vector3(4.59697, 1.00263, 3.19419)],
		[Vector3(3.02375, 0.86971, 0), Vector3(2.0, 0.35, 4.0)],
	],
	wheels = {
		Front = [Vector2(2.38586, -1.25031), 0.07, 0.2, 1.1, 0.06],
		Back = [Vector2(-3.52557, -1.22784), 0.07, 0.2, 1.1, 0.06],
		Middle = [Vector2(-1.39156, -1.25031), 0.07, 0.2, 1.1, 0.06],
	},
	torque = 2.0, forward = 0.5, backward = 0.5, rpm_raise = 0.4,
	nitro_bias = 1.0, nitro_rpm = 4.0, grip = 1.5, pitch = -0.5,
	exhaust = Vector3(-4.587, 0.1469, 0.284), dirt = Vector3(-3.9369, -1.9662, 0.284),
	flame = Vector3(-4.73, -0.26, 0),
}

const ROCKET := {
	name = "Rocket",
	model = "res://assets/trucks/rocket.glb",
	sounds = "EngineTruck3", nitro_sound = "NitroUseTruck3Mario",
	mass = 0.2, angular_damp = 3.0,
	boxes = [ # position, size, tilt in degrees
		[Vector3(-0.42084, 0.56262, 0), Vector3(6.99077, 1.00633, 1.05943), 2.683],
	],
	wheels = {
		Front = [Vector2(2.1436, -1.01163), 0.04, 0.0, 2.0, 0.2],
		Back = [Vector2(-2.92636, -0.92203), 0.04, 0.0, 2.0, 0.1],
	},
	torque = 1.2, forward = 3.0, backward = 2.0, rpm_raise = 0.2,
	nitro_bias = 1.0, nitro_rpm = 0.4, grip = 4.0, pitch = -0.25,
	exhaust = Vector3(-4.044, 0.692, 0.095), dirt = Vector3(-3.8991, -1.5535, 0.013),
	flame = Vector3(-4.863, -0.008, 0),
}

const MAC := {
	name = "MAC",
	model = "res://assets/trucks/mac.glb",
	sounds = "EngineTruck4", nitro_sound = "NitroUseTruck4Mario",
	mass = 0.3, angular_damp = 5.0,
	boxes = [
		[Vector3(0.42931, 0.62616, 0), Vector3(5.57289, 1.4782, 2.85195)],
		[Vector3(-0.76515, 1.91518, 0), Vector3(2.81281, 1.03428, 2.85195)],
	],
	wheels = {
		Front = [Vector2(2.64929, -1.24002), 0.07, 0.0, 1.0, 0.04],
		Back = [Vector2(-1.89972, -1.24793), 0.07, 0.0, 1.0, 0.04],
	},
	torque = 2.0, forward = 0.85, backward = 0.7, rpm_raise = 0.4,
	nitro_bias = 1.5, nitro_rpm = 4.0, grip = 1.6, pitch = -0.3,
	exhaust = Vector3(-0.4094, 3.8819, 0.22), dirt = Vector3(-2.2312, -1.8091, 0.344),
	flame = Vector3(-3.19, -0.2725, 0),
}

const FORMULA := {
	name = "Formula",
	model = "res://assets/trucks/formula_truck.glb",
	sounds = "EngineTruck1", nitro_sound = "NitroUseTruck1Mario",
	mass = 0.15, angular_damp = 4.0,
	boxes = [ # position, size
		[Vector3(0, -0.45, 0), Vector3(6.0, 0.9, 2.8)],
		[Vector3(0, 0.0, 0), Vector3(2.6, 0.6, 1.8)],
	],
	wheels = { # position, mass, angular damping, spring, damper
		Front = [Vector2(2.0, -0.6), 0.04, 0.0, 1.5, 0.08],
		Back = [Vector2(-2.0, -0.6), 0.04, 0.0, 1.5, 0.08],
	},
	torque = 1.5, forward = 1.5, backward = 1.0, rpm_raise = 0.3,
	nitro_bias = 1.0, nitro_rpm = 4.0, grip = 2.0, pitch = -0.2,
	exhaust = Vector3(-3.0, -0.2, 0.4), dirt = Vector3(-3.0, -1.5, 0.4),
	flame = Vector3(-3.3, -0.4, 0),
}

## Track number modulo four gives the truck.
const ALL := [PICKUP, ATV, ROCKET, MAC, FORMULA]


## How far the chassis settles on its springs at rest.
static func sag(spec: Dictionary, axle: String) -> float:
	return spec.mass * 12.0 / spec.wheels.size() / (spec.wheels[axle][3] * SPRING_SCALE)
