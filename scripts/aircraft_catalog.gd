extends RefCounted
class_name AircraftCatalog
## Curated from GLBs already tracked in the repository. Roles describe model use,
## not real-world certification or a claim that moving-part rigs are present.

const AIRCRAFT := {
    "light_trainer": {
        "display_name": "Two-seat Flight Trainer",
        "class": "light",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-two-seat-trainer-33542d2f.glb",
        "hull_length": 10.0, "hull_radius": 1.2, "wing_span": 11.0, "wing_chord": 2.0, 
        "mass": 1150.0, "max_thrust": 7200.0, "wing_area": 16.2,
        "lift_coefficient": 1.05, "max_lift_coefficient": 2.0, "drag_coefficient": 0.035,
        "max_speed": 78.0, "stall_speed": 22.0, "turn_rate": 0.72,
        "gear": true, "flaps": true, "helicopter": false, "scale": 1.0,
        "propeller_count": 1,
    },
    "regional_turboprop": {
        "display_name": "Regional Turboprop",
        "class": "regional",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-regional-turboprop-357cfb0a.glb",
        "hull_length": 18.0, "hull_radius": 1.7, "wing_span": 20.0, "wing_chord": 4.0, 
        "mass": 6000.0, "max_thrust": 46000.0, "wing_area": 48.0,
        "lift_coefficient": 1.15, "flap_lift_increment": 1.0, "max_lift_coefficient": 2.4, "drag_coefficient": 0.042,
        "max_speed": 145.0, "stall_speed": 29.0, "turn_rate": 0.34,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.72,
        "propeller_count": 2,
    },
    "airliner": {
        "display_name": "Narrowbody Passenger Jet",
        "class": "airliner",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-narrowbody-twinjet-bfa4cd93.glb",
        "hull_length": 36.0, "hull_radius": 3.0, "wing_span": 34.0, "wing_chord": 6.5, 
        "mass": 15000.0, "max_thrust": 250000.0, "wing_area": 135.0,
        "lift_coefficient": 1.25, "drag_coefficient": 0.038,
        "max_speed": 175.0, "stall_speed": 38.0, "turn_rate": 0.20,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.88
    },
    "business_jet": {
        "display_name": "Business Jet",
        "class": "business",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-midsize-business-jet-eb74e396.glb",
        "hull_length": 21.0, "hull_radius": 1.8, "wing_span": 19.0, "wing_chord": 3.4, 
        "mass": 9800.0, "max_thrust": 31000.0, "wing_area": 32.0,
        "lift_coefficient": 1.08, "drag_coefficient": 0.032,
        "max_speed": 190.0, "stall_speed": 43.0, "turn_rate": 0.38,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.82
    },
    "cargo": {
        "display_name": "Freighter Conversion",
        "class": "cargo",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-freighter-conversion-6c986288.glb",
        "hull_length": 32.0, "hull_radius": 2.8, "wing_span": 32.0, "wing_chord": 6.0, 
        "mass": 16000.0, "max_thrust": 220000.0, "wing_area": 112.0,
        "lift_coefficient": 1.18, "drag_coefficient": 0.045,
        "max_speed": 165.0, "stall_speed": 42.0, "turn_rate": 0.22,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.82
    },
    "utility_twin": {
        "display_name": "Twin-engine Utility Aircraft",
        "class": "utility",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-twin-piston-be652abb.glb",
        "hull_length": 14.0, "hull_radius": 1.4, "wing_span": 14.0, "wing_chord": 3.0, 
        "mass": 2350.0, "max_thrust": 9200.0, "wing_area": 28.0,
        "lift_coefficient": 1.12, "drag_coefficient": 0.039,
        "max_speed": 112.0, "stall_speed": 32.0, "turn_rate": 0.52,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.9,
        "propeller_count": 2,
    },
    "jet_trainer": {
        "display_name": "Jet Training Aircraft",
        "class": "trainer_jet",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-jet-trainer-e5ce1a6e.glb",
        "hull_length": 14.0, "hull_radius": 1.4, "wing_span": 11.0, "wing_chord": 2.6, 
        "mass": 6100.0, "max_thrust": 24500.0, "wing_area": 22.0,
        "lift_coefficient": 1.0, "drag_coefficient": 0.031,
        "max_speed": 230.0, "stall_speed": 48.0, "turn_rate": 0.56,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.9
    },
    "light_helicopter": {
        "display_name": "Light Utility Helicopter",
        "class": "helicopter",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-light-piston-helicopter-829e9bcf.glb",
        "hull_length": 11.0, "hull_radius": 1.7, 
        "mass": 1250.0, "max_thrust": 18500.0, "wing_area": 0.0,
        "lift_coefficient": 0.0, "drag_coefficient": 0.075,
        "max_speed": 68.0, "stall_speed": 0.0, "turn_rate": 0.72,
        "gear": true, "flaps": false, "helicopter": true, "scale": 0.92
    },
    "rescue_helicopter": {
        "display_name": "Heavy Rescue Helicopter",
        "class": "helicopter_heavy",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-heavy-lift-helicopter-b2f9f0bb.glb",
        "hull_length": 19.0, "hull_radius": 2.5, 
        "mass": 5200.0, "max_thrust": 69000.0, "wing_area": 0.0,
        "lift_coefficient": 0.0, "drag_coefficient": 0.095,
        "max_speed": 82.0, "stall_speed": 0.0, "turn_rate": 0.42,
        "gear": true, "flaps": false, "helicopter": true, "scale": 0.82
    },
    "patrol_twin": {
        "display_name": "Twin-engine Patrol Candidate",
        "class": "patrol_candidate",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-twin-turboprop-survey-32d32e92.glb",
        "hull_length": 21.0, "hull_radius": 1.8, "wing_span": 20.0, "wing_chord": 4.0, 
        "mass": 7600.0, "max_thrust": 25000.0, "wing_area": 42.0,
        "lift_coefficient": 1.12, "drag_coefficient": 0.044,
        "max_speed": 150.0, "stall_speed": 40.0, "turn_rate": 0.32,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.78,
        "propeller_count": 2,
    },
    "modern_fighter": {
        "display_name": "Modern Stealth Fighter",
        "class": "fighter",
        "asset": "res://assets/external/aviation/stealth-fighter-lod0.glb",
        "lod_asset": "res://assets/external/aviation/stealth-fighter-lod2.glb",
        "hull_length": 17.8, "hull_radius": 1.8, "wing_span": 11.7, "wing_chord": 4.0,
        "mass": 11200.0, "max_thrust": 185000.0, "wing_area": 48.0,
        "lift_coefficient": 1.22, "drag_coefficient": 0.031,
        "max_speed": 480.0, "stall_speed": 46.0, "turn_rate": 0.92,
        "gear": true, "flaps": true, "helicopter": false, "scale": 1.0
    },
    "maritime_patrol": {
        "display_name": "Dedicated Maritime Patrol Aircraft",
        "class": "patrol_candidate",
        "asset": "res://assets/external/aviation/maritime-patrol-plane.glb",
        "hull_length": 36.0, "hull_radius": 3.0, "wing_span": 34.0, "wing_chord": 6.5,
        "mass": 12000.0, "max_thrust": 190000.0, "wing_area": 118.0,
        "lift_coefficient": 1.16, "drag_coefficient": 0.042,
        "max_speed": 175.0, "stall_speed": 42.0, "turn_rate": 0.34,
        "gear": true, "flaps": true, "helicopter": false, "propeller_count": 4, "scale": 18.0
    },
    "military_cargo": {
        "display_name": "Military Transport Cargo Aircraft",
        "class": "military_transport",
        "asset": "res://assets/external/aviation/military-cargo-plane.glb",
        "hull_length": 36.0, "hull_radius": 3.0, "wing_span": 34.0, "wing_chord": 6.5,
        "mass": 16000.0, "max_thrust": 220000.0, "wing_area": 122.0,
        "lift_coefficient": 1.18, "drag_coefficient": 0.044,
        "max_speed": 165.0, "stall_speed": 44.0, "turn_rate": 0.28,
        "gear": true, "flaps": true, "helicopter": false, "propeller_count": 4, "scale": 18.0
    },
    "military_transport_helicopter": {
        "display_name": "Military Transport Helicopter",
        "class": "military_helicopter",
        "asset": "res://assets/external/aviation/military-transport-helicopter.glb",
        "hull_length": 18.0, "hull_radius": 2.2,
        "mass": 5500.0, "max_thrust": 85000.0, "wing_area": 0.0,
        "lift_coefficient": 0.0, "drag_coefficient": 0.08,
        "max_speed": 100.0, "stall_speed": 0.0, "turn_rate": 0.72,
        "gear": true, "flaps": false, "helicopter": true,
        "rotor_blade_count": 5, "rotor_diameter": 16.0, "rotor_height": 2.8, "tail_rotor_z": 4.5,
        "scale": 10.0
    },
    "medical_evac": {
        "display_name": "Twin-engine Medical Evacuation Aircraft",
        "class": "medical",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-medium-twin-air-ambulance-52d4f7fc.glb",
        "hull_length": 18.0, "hull_radius": 1.7, "wing_span": 19.0, "wing_chord": 3.8,
        "mass": 6200.0, "max_thrust": 34000.0, "wing_area": 42.0,
        "lift_coefficient": 1.15, "drag_coefficient": 0.041,
        "max_speed": 138.0, "stall_speed": 36.0, "turn_rate": 0.34,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.82,
        "propeller_count": 2,
    },
    "government_transport": {
        "display_name": "Government Utility Transport",
        "class": "government_transport",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-utility-transport-92771a0b.glb",
        "hull_length": 24.0, "hull_radius": 2.0, "wing_span": 25.0, "wing_chord": 4.8,
        "mass": 14500.0, "max_thrust": 92000.0, "wing_area": 78.0,
        "lift_coefficient": 1.18, "drag_coefficient": 0.047,
        "max_speed": 180.0, "stall_speed": 45.0, "turn_rate": 0.28,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.78,
        "propeller_count": 2,
    },
    "tiltrotor_transport": {
        "display_name": "Tiltrotor Utility Transport",
        "class": "tiltrotor_candidate",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-tiltrotor-f1b40717.glb",
        "hull_length": 19.0, "hull_radius": 2.0, "wing_span": 18.0, "wing_chord": 4.0,
        "mass": 11500.0, "max_thrust": 150000.0, "wing_area": 58.0,
        "lift_coefficient": 1.08, "drag_coefficient": 0.052,
        "max_speed": 190.0, "stall_speed": 48.0, "turn_rate": 0.30,
        "gear": true, "flaps": true, "helicopter": false, "propeller_count": 2, "scale": 0.82
    },
    "single_turboprop": {
        "display_name": "Single-engine Turboprop",
        "class": "utility",
        "asset": "res://assets/external/packs/aircraft-fleet-and-airfield/aircraft-fleet-and-airfield-single-turboprop-0024e97e.glb",
        "hull_length": 12.0, "hull_radius": 1.35, "wing_span": 14.0, "wing_chord": 2.8,
        "mass": 3100.0, "max_thrust": 15000.0, "wing_area": 31.0,
        "lift_coefficient": 1.12, "drag_coefficient": 0.04,
        "max_speed": 130.0, "stall_speed": 31.0, "turn_rate": 0.48,
        "gear": true, "flaps": true, "helicopter": false, "scale": 0.9,
        "propeller_count": 1,
    },
}

static func get_profile(profile_id: String) -> Dictionary:
    return AIRCRAFT.get(profile_id, {}).duplicate(true)

static func get_profile_ids() -> Array[String]:
    var result: Array[String] = []
    for key in AIRCRAFT:
        result.append(str(key))
    return result
