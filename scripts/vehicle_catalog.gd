extends RefCounted
class_name MwangazaVehicleCatalog
## Vehicle-specific handling and source model registry. One metre is one Godot unit.

const VEHICLES := {
    "compact": {"display_name":"Compact Hatchback","category":"compact","model_path":"res://assets/external/vehicles/hatchback-01.glb","length":4.0,"width":1.78,"height":1.48,"mass":1180.0,"wheelbase":2.48,"track":1.48,"wheel_radius":0.31,"engine_force":2100.0,"brake_force":48.0,"steer":0.48,"friction":2.0,"suspension":24.0,"max_speed":42.0,"drive":"front"},
    "sedan": {"display_name":"Family Sedan","category":"sedan","model_path":"res://assets/external/vehicles/realistic-modern-car.glb","length":4.45,"width":1.82,"height":1.48,"mass":1480.0,"wheelbase":2.68,"track":1.54,"wheel_radius":0.34,"engine_force":2550.0,"brake_force":55.0,"steer":0.46,"friction":2.15,"suspension":28.0,"max_speed":52.0,"drive":"rear"},
    "luxury": {"display_name":"Executive Fastback","category":"luxury","model_path":"res://assets/external/vehicles/realistic-fastback-sedan.glb","length":4.85,"width":1.9,"height":1.48,"mass":1860.0,"wheelbase":2.88,"track":1.6,"wheel_radius":0.35,"engine_force":3100.0,"brake_force":62.0,"steer":0.43,"friction":2.25,"suspension":30.0,"max_speed":58.0,"drive":"rear"},
    "taxi": {"display_name":"Mwangaza Taxi","category":"taxi","model_path":"res://assets/external/vehicles/taxi-01.glb","length":4.25,"width":1.8,"height":1.5,"mass":1420.0,"wheelbase":2.62,"track":1.52,"wheel_radius":0.33,"engine_force":2400.0,"brake_force":52.0,"steer":0.48,"friction":2.05,"suspension":27.0,"max_speed":48.0,"drive":"front"},
    "suv": {"display_name":"City SUV","category":"suv","model_path":"res://assets/external/vehicles/suv-01.glb","length":4.8,"width":1.95,"height":1.82,"mass":2180.0,"wheelbase":2.82,"track":1.66,"wheel_radius":0.39,"engine_force":3400.0,"brake_force":68.0,"steer":0.4,"friction":2.1,"suspension":34.0,"max_speed":48.0,"drive":"all"},
    "pickup": {"display_name":"Utility Pickup","category":"pickup","model_path":"res://assets/external/vehicles/pickup-truck-01.glb","length":5.25,"width":1.92,"height":1.82,"mass":2380.0,"wheelbase":3.15,"track":1.62,"wheel_radius":0.4,"engine_force":3900.0,"brake_force":72.0,"steer":0.39,"friction":2.05,"suspension":36.0,"max_speed":44.0,"drive":"all"},
    "sports": {"display_name":"Sports Coupe","category":"sports","model_path":"res://assets/external/vehicles/sports-car-01.glb","length":4.35,"width":1.88,"height":1.25,"mass":1320.0,"wheelbase":2.58,"track":1.62,"wheel_radius":0.33,"engine_force":5200.0,"brake_force":82.0,"steer":0.52,"friction":2.6,"suspension":38.0,"max_speed":72.0,"drive":"rear"},
    "van": {"display_name":"Delivery Van","category":"commercial","model_path":"res://assets/external/vehicles/delivery-van-01.glb","length":5.4,"width":2.0,"height":2.35,"mass":2850.0,"wheelbase":3.35,"track":1.68,"wheel_radius":0.39,"engine_force":4200.0,"brake_force":78.0,"steer":0.36,"friction":1.95,"suspension":32.0,"max_speed":40.0,"drive":"rear"},
    "truck": {"display_name":"Box Cargo Truck","category":"heavy_commercial","model_path":"res://assets/external/vehicles/box-truck-01.glb","length":7.2,"width":2.45,"height":3.25,"mass":8200.0,"wheelbase":4.25,"track":2.02,"wheel_radius":0.52,"engine_force":8200.0,"brake_force":145.0,"steer":0.29,"friction":1.75,"suspension":42.0,"max_speed":32.0,"drive":"rear"},
    "bus": {"display_name":"City Passenger Bus","category":"public_transport","model_path":"res://assets/external/vehicles/city-bus-01.glb","length":10.4,"width":2.5,"height":3.25,"mass":11800.0,"wheelbase":5.5,"track":2.08,"wheel_radius":0.5,"engine_force":10800.0,"brake_force":190.0,"steer":0.28,"friction":1.85,"suspension":46.0,"max_speed":30.0,"drive":"rear"},
    "police": {"display_name":"KENIYAA Police Patrol","category":"emergency","model_path":"res://assets/external/vehicles/police-car-01.glb","length":4.55,"width":1.86,"height":1.55,"mass":1720.0,"wheelbase":2.72,"track":1.58,"wheel_radius":0.35,"engine_force":3500.0,"brake_force":72.0,"steer":0.46,"friction":2.25,"suspension":30.0,"max_speed":58.0,"drive":"all"},
    "motorcycle": {"display_name":"Road Motorcycle","category":"motorcycle","model_path":"res://assets/external/security/police/police-motorcycle.glb","length":2.2,"width":0.86,"height":1.35,"mass":245.0,"wheelbase":1.48,"track":0.42,"wheel_radius":0.31,"engine_force":1050.0,"brake_force":24.0,"steer":0.38,"friction":2.0,"suspension":20.0,"max_speed":48.0,"drive":"rear"},
    "scooter": {"display_name":"Motor Scooter","category":"scooter","model_path":"res://assets/external/vehicles/motor-scooter-lod1.glb","length":1.95,"width":0.76,"height":1.2,"mass":155.0,"wheelbase":1.32,"track":0.38,"wheel_radius":0.25,"engine_force":620.0,"brake_force":18.0,"steer":0.42,"friction":1.9,"suspension":18.0,"max_speed":32.0,"drive":"rear"}
}

static func get_profile(vehicle_id: String) -> Dictionary:
    var profile: Dictionary = VEHICLES.get(vehicle_id, VEHICLES["sedan"])
    return profile.duplicate(true)

static func get_vehicle_ids() -> Array[String]:
    var result: Array[String] = []
    for key in VEHICLES.keys():
        result.append(str(key))
    result.sort()
    return result
