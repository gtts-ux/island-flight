class_name Specs
# All plane numbers live here. Axes: x right, y up, z back. Control power is per full deflection.
# Inertia order: pitch (x), yaw (y), roll (z).
const ALL := {
	"b737": {
		title = "Boeing 737", kind = "Airliner", blurb = "65 tonnes, two engines. Heavy and steady: plan ahead and use flaps.",
		mass = 65000.0, I = Vector3(3.8e6, 4.9e6, 1.25e6), S = 124.6, b = 34.3, c = 3.96,
		CL0 = 0.25, CLa = 5.2, stall = 14.0, CD0 = 0.022, K = 0.042, flap_CL = 1.0, flap_CD = 0.055, gear_CD = 0.020,
		brake_CD = 0.05, brake_CL = -0.35, mcrit = 0.78, wave = 12.0, CYb = 0.9,
		Cm0 = 0.052, Cma = -1.0, Cmq = -22.0, Cmde = 0.55, Clb = -0.10, Clp = -0.45, Clda = 0.042, Cnb = 0.13, Cnr = -0.22, Cndr = 0.065, Cnda = -0.007,
		engines = [-4.85, 4.85], start_time = 14.0, thrust = 242000.0, ab = 0.0, reverse = 0.35, spool = 0.32, thrust_y = -1.2,
		flaps = [0.0, 0.35, 0.65, 1.0], flap_names = ["UP", "5", "15", "30"], vfe = 105.0, vle = 139.0, vne = 190.0, gear_time = 6.0,
		wheels = [Vector3(0, -3.75, -14.2), Vector3(-2.86, -3.75, 1.15), Vector3(2.86, -3.75, 1.15)], k = [5.0e5, 1.3e6, 1.3e6], steer = 0.9,
		body = [Vector3(0, -0.4, -18.5), Vector3(0, -0.9, 13.5), Vector3(0, 1.2, 19.5), Vector3(-17.1, 0.2, 4.6), Vector3(17.1, 0.2, 4.6), Vector3(-4.9, -2.75, -3.2), Vector3(4.9, -2.75, -3.2), Vector3(0, -2.05, 0), Vector3(0, 9.4, 18.5)],
		nmax = 2.3, nmin = 0.2, dn = 0.55, gam = 22.0, bank = 35.0, pmax = 22.0, amax = 11.5, tail = 9.0, sink_ok = 4.2, fbw = false,
		vr = 74.0, vref = 72.0, cruise = 135.0, chase = 46.0, eye = Vector3(-0.42, 1.15, -16.2), start_flap = 1,
	},
	"f16": {
		title = "F-16 style fighter", kind = "Jet fighter", blurb = "12 tonnes with afterburner. Fast, sharp and happy upside down.",
		mass = 12000.0, I = Vector3(75700.0, 85500.0, 12900.0), S = 27.87, b = 9.14, c = 3.45,
		CL0 = 0.05, CLa = 3.7, stall = 25.0, CD0 = 0.019, K = 0.125, flap_CL = 0.25, flap_CD = 0.03, gear_CD = 0.028,
		brake_CD = 0.085, brake_CL = 0.0, mcrit = 0.9, wave = 1.6, CYb = 1.1,
		Cm0 = 0.0, Cma = -0.25, Cmq = -5.5, Cmde = 0.36, Clb = -0.08, Clp = -0.36, Clda = 0.06, Cnb = 0.24, Cnr = -0.38, Cndr = 0.07, Cnda = 0.0,
		engines = [0.0], start_time = 9.0, thrust = 79000.0, ab = 50000.0, reverse = 0.0, spool = 0.6, thrust_y = 0.0,
		flaps = [0.0, 1.0], flap_names = ["UP", "DOWN"], vfe = 154.0, vle = 154.0, vne = 410.0, gear_time = 3.0,
		wheels = [Vector3(0, -2.02, -3.3), Vector3(-1.2, -2.02, 0.62), Vector3(1.2, -2.02, 0.62)], k = [9.0e4, 2.6e5, 2.6e5], steer = 0.6,
		body = [Vector3(0, -0.1, -8.6), Vector3(0, -0.35, 5.9), Vector3(-4.7, 0.05, 1.8), Vector3(4.7, 0.05, 1.8), Vector3(0, -1.05, -1.5), Vector3(0, 3.1, 5.2)],
		nmax = 9.0, nmin = -3.0, dn = 3.2, gam = 65.0, bank = 68.0, pmax = 150.0, amax = 19.0, tail = 11.0, sink_ok = 4.8, fbw = true,
		vr = 74.0, vref = 80.0, cruise = 210.0, chase = 19.0, eye = Vector3(0, 0.95, -4.3), start_flap = 1,
	},
}
