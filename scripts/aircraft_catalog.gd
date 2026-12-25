extends RefCounted
class_name AircraftCatalog
## Curated from GLBs already tracked in the repository. Roles describe model use,
## not real-world certification or a claim that moving-part rigs are present.

const AIRCRAFT := {
    "light_trainer": {
        "display_name": "Two-seat Flight Trainer",
        "class": "light",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-two-seat-trainer-33542d2f.glb",
        "mass": 1150.0, "max_thrust": 4200.0, "wing_area": 16.2,
        "lift_coefficient": 1.05, "drag_coefficient": 0.035,
        "max_speed": 78.0, "stall_speed": 25.0, "turn_rate": 0.72,
        "gear": true, "flaps": true, "helicopter": false, "scale": 1.0
    },
    "regional_turboprop": {
        "display_name": "Regional Turboprop",
        "class": "regional",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-regional-turboprop-357cfb0a.glb",
        "mass": 6000.0, "max_thrust": 38000.0, "wing_area": 48.0,
        "lift_coefficient": 1.15, "drag_coefficient": 0.042,
        "max_speed": 145.0, "stall_speed": 34.0, "turn_rate": 0.34,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.72
    },
    "airliner": {
        "display_name": "Narrowbody Passenger Jet",
        "class": "airliner",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-narrowbody-twinjet-bfa4cd93.glb",
        "mass": 15000.0, "max_thrust": 250000.0, "wing_area": 135.0,
        "lift_coefficient": 1.25, "drag_coefficient": 0.038,
        "max_speed": 175.0, "stall_speed": 38.0, "turn_rate": 0.20,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.88
    },
    "business_jet": {
        "display_name": "Business Jet",
        "class": "business",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-midsize-business-jet-eb74e396.glb",
        "mass": 9800.0, "max_thrust": 31000.0, "wing_area": 32.0,
        "lift_coefficient": 1.08, "drag_coefficient": 0.032,
        "max_speed": 190.0, "stall_speed": 43.0, "turn_rate": 0.38,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.82
    },
    "cargo": {
        "display_name": "Freighter Conversion",
        "class": "cargo",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-freighter-conversion-6c986288.glb",
        "mass": 16000.0, "max_thrust": 220000.0, "wing_area": 112.0,
        "lift_coefficient": 1.18, "drag_coefficient": 0.045,
        "max_speed": 165.0, "stall_speed": 42.0, "turn_rate": 0.22,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.82
    },
    "utility_twin": {
        "display_name": "Twin-engine Utility Aircraft",
        "class": "utility",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-twin-piston-be652abb.glb",
        "mass": 2350.0, "max_thrust": 9200.0, "wing_area": 28.0,
        "lift_coefficient": 1.12, "drag_coefficient": 0.039,
        "max_speed": 112.0, "stall_speed": 32.0, "turn_rate": 0.52,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.9
    },
    "jet_trainer": {
        "display_name": "Jet Training Aircraft",
        "class": "trainer_jet",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-jet-trainer-e5ce1a6e.glb",
        "mass": 6100.0, "max_thrust": 24500.0, "wing_area": 22.0,
        "lift_coefficient": 1.0, "drag_coefficient": 0.031,
        "max_speed": 230.0, "stall_speed": 48.0, "turn_rate": 0.56,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.9
    },
    "light_helicopter": {
        "display_name": "Light Utility Helicopter",
        "class": "helicopter",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-light-piston-helicopter-829e9bcf.glb",
        "mass": 1250.0, "max_thrust": 18500.0, "wing_area": 0.0,
        "lift_coefficient": 0.0, "drag_coefficient": 0.075,
        "max_speed": 68.0, "stall_speed": 0.0, "turn_rate": 0.72,
        "gear": false, "flaps": false, "helicopter": true, "scale": 0.92
    },
    "rescue_helicopter": {
        "display_name": "Heavy Rescue Helicopter",
        "class": "helicopter_heavy",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-heavy-lift-helicopter-b2f9f0bb.glb",
        "mass": 5200.0, "max_thrust": 69000.0, "wing_area": 0.0,
        "lift_coefficient": 0.0, "drag_coefficient": 0.095,
        "max_speed": 82.0, "stall_speed": 0.0, "turn_rate": 0.42,
        "gear": false, "flaps": false, "helicopter": true, "scale": 0.82
    },
    "patrol_twin": {
        "display_name": "Twin-engine Patrol Candidate",
        "class": "patrol_candidate",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-twin-turboprop-survey-32d32e92.glb",
        "mass": 7600.0, "max_thrust": 25000.0, "wing_area": 42.0,
        "lift_coefficient": 1.12, "drag_coefficient": 0.044,
        "max_speed": 150.0, "stall_speed": 40.0, "turn_rate": 0.32,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.78
    }
}

static func get_profile(profile_id: String) -> Dictionary:
    return AIRCRAFT.get(profile_id, {}).duplicate(true)

static func get_profile_ids() -> Array[String]:
    var result: Array[String] = []
    for key in AIRCRAFT:
        result.append(str(key))
    return result
