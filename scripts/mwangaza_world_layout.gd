extends RefCounted
class_name MwangazaWorldLayout
## Authoritative X/Z coordinate and district registry for Mwangaza City.
## One Godot world unit represents one metre. +X is east, +Z is south.

const CHUNK_SIZE: float = 320.0
const WORLD_MIN: Vector2 = Vector2(-800.0, -800.0)
const WORLD_MAX: Vector2 = Vector2(800.0, 800.0)
const STREAM_RADIUS: int = 1
const WORLD_BOUNDS: Rect2 = Rect2(-800.0, -800.0, 1600.0, 1600.0)

const DISTRICTS := [
    {"id":"central_business_district","name":"Central Business District","grid":Vector2i(0,0),"kind":"core","ground":Color(0.25,0.28,0.29),"landmark":"Mwangaza Central","buildings":[],"props":[]},
    {"id":"government_administrative","name":"Government & Administrative District","grid":Vector2i(0,-1),"kind":"government","ground":Color(0.35,0.37,0.34),"landmark":"Republic Government Centre","buildings":[
        {"path":"res://assets/external/buildings/modern-office-building.glb","name":"Republic Government Secretariat","position":Vector3(-68,0,-68),"height":25.0},
        {"path":"res://assets/external/buildings/realistic-city-building.glb","name":"National Public Administration Offices","position":Vector3(68,0,68),"height":18.0},
        {"path":"res://assets/external/buildings/modern-commercial-building.glb","name":"Republic Presidential State House","position":Vector3(-68,0,68),"height":17.0},
        {"path":"res://assets/external/buildings/modern-office-building.glb","name":"Republic National Parliament","position":Vector3(68,0,-68),"height":26.0},
        {"path":"res://assets/external/buildings/realistic-city-building.glb","name":"Republic National High Court","position":Vector3(-135,0,-135),"height":22.0}
    ],"props":[]},
    {"id":"financial_commercial","name":"Financial & Commercial District","grid":Vector2i(1,-1),"kind":"finance","ground":Color(0.29,0.32,0.34),"landmark":"Mwangaza Financial Quarter","buildings":[
        {"path":"res://assets/external/buildings/modern-office-skyscraper.glb","name":"Keniyaa National Bank Tower","position":Vector3(-68,0,-68),"height":48.0},
        {"path":"res://assets/external/buildings/modern-office-building.glb","name":"Mwangaza Exchange House","position":Vector3(68,0,68),"height":25.0}
    ],"props":[]},
    {"id":"high_income_residential","name":"High-Income Residential Neighbourhoods","grid":Vector2i(-1,-2),"kind":"high_residential","ground":Color(0.32,0.37,0.31),"landmark":"Greenview Heights","buildings":[
        {"path":"res://assets/external/buildings/1-kanal-house.glb","name":"Greenview Residence West","position":Vector3(-68,0,-68),"height":11.0},
        {"path":"res://assets/external/buildings/1-kanal-house.glb","name":"Greenview Residence East","position":Vector3(68,0,68),"height":11.0},
        {"path":"res://assets/external/buildings/small-apartment-building.glb","name":"Greenview Apartments","position":Vector3(-68,0,68),"height":13.0}
    ],"props":[
        {"path":"res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-palm-mature-beca4440.glb","name":"ResidentialPalm","position":Vector3(75,0,-72),"scale":1.3}
    ]},
    {"id":"middle_income_estates","name":"Middle-Income Residential Estates","grid":Vector2i(-1,-1),"kind":"middle_residential","ground":Color(0.38,0.38,0.34),"landmark":"Mwangaza East Estate","buildings":[
        {"path":"res://assets/external/buildings/small-apartment-building.glb","name":"East Estate Apartments A","position":Vector3(-68,0,-68),"height":15.0},
        {"path":"res://assets/external/buildings/small-apartment-building.glb","name":"East Estate Apartments B","position":Vector3(68,0,68),"height":13.0},
        {"path":"res://assets/external/buildings/corner-grocery-store.glb","name":"Estate Convenience Market","position":Vector3(-68,0,68),"height":9.0}
    ],"props":[]},
    {"id":"informal_settlements","name":"Informal Settlements & Upgrading Area","grid":Vector2i(-2,0),"kind":"informal","ground":Color(0.40,0.34,0.27),"landmark":"Mwangaza Riverside Settlement","buildings":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-courtyard-rowhouse-e4903721.glb","name":"Courtyard Row Housing","position":Vector3(-68,0,-68),"height":11.0},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-corner-tenement-ef3c746e.glb","name":"Settlement Tenement Block","position":Vector3(68,0,-68),"height":13.0},
        {"path":"res://assets/external/buildings/african-village-house.glb","name":"Community Homestead","position":Vector3(-68,0,68),"height":8.0}
    ],"props":[]},
    {"id":"industrial_manufacturing","name":"Industrial & Manufacturing District","grid":Vector2i(1,1),"kind":"industrial","ground":Color(0.34,0.35,0.33),"landmark":"Mwangaza Industrial Works","buildings":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-loading-warehouse-a2777253.glb","name":"Industrial Loading Warehouse","position":Vector3(-68,0,-68),"height":16.0},
        {"path":"res://assets/external/buildings/modern-commercial-building.glb","name":"Industrial Administration Block","position":Vector3(68,0,68),"height":14.0}
    ],"props":[
        {"path":"res://assets/external/security/engineering/excavator-lod1.glb","name":"Industrial Excavator","position":Vector3(65,0,-65),"scale":1.1}
    ]},
    {"id":"warehouses_logistics","name":"Warehousing & Logistics Zone","grid":Vector2i(2,1),"kind":"logistics","ground":Color(0.36,0.36,0.33),"landmark":"Mwangaza Freight and Logistics Park","buildings":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-loading-warehouse-a2777253.glb","name":"Freight Warehouse North","position":Vector3(-68,0,-68),"height":18.0},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-loading-warehouse-a2777253.glb","name":"Freight Warehouse South","position":Vector3(68,0,68),"height":16.0}
    ],"props":[
        {"path":"res://assets/external/security/military/armored-personnel-carrier.glb","name":"Logistics Yard Vehicle","position":Vector3(68,0,-68),"scale":0.8}
    ]},
    {"id":"educational_district","name":"Educational District","grid":Vector2i(0,1),"kind":"education","ground":Color(0.34,0.39,0.34),"landmark":"Mwangaza Education Campus","buildings":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-primary-school-04d29a6e.glb","name":"Mwangaza Primary School","position":Vector3(-68,0,-68),"height":13.0},
        {"path":"res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-gymnasium-shell-5e112e46.glb","name":"Mwangaza School Gymnasium","position":Vector3(68,0,68),"height":15.0},
        {"path":"res://assets/external/buildings/modern-office-building.glb","name":"Mwangaza Technical College","position":Vector3(-68,0,68),"height":16.0},
        {"path":"res://assets/external/buildings/modern-commercial-building.glb","name":"Republic University Faculty Building","position":Vector3(68,0,-68),"height":18.0}
    ],"props":[]},
    {"id":"healthcare_district","name":"Healthcare District","grid":Vector2i(-1,0),"kind":"health","ground":Color(0.38,0.41,0.39),"landmark":"Mwangaza General Hospital Campus","buildings":[
        {"path":"res://assets/external/buildings/hospital-building.glb","name":"Mwangaza General Hospital Campus","position":Vector3(-68,0,-68),"height":20.0},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-clinic-cross-ea2616a4.glb","name":"Community Health Clinic","position":Vector3(68,0,68),"height":9.0}
    ],"props":[]},
    {"id":"police_emergency_services","name":"Police & Emergency Services District","grid":Vector2i(-1,1),"kind":"emergency","ground":Color(0.32,0.36,0.38),"landmark":"Mwangaza Emergency Services Campus","buildings":[
        {"path":"res://assets/external/security/facilities/police-station-lod1.glb","name":"Mwangaza Police Headquarters","position":Vector3(-68,0,-68),"height":15.0},
        {"path":"res://assets/external/security/facilities/fire-station-lod1.glb","name":"Mwangaza Fire and Rescue Station","position":Vector3(68,0,68),"height":14.0},
        {"path":"res://assets/external/security/facilities/police-station-lod1.glb","name":"Mwangaza District Police Post","position":Vector3(-132,0,0),"height":12.0},
        {"path":"res://assets/external/buildings/modern-office-building.glb","name":"Mwangaza Traffic Police Division","position":Vector3(0,0,-132),"height":13.0},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-clinic-cross-ea2616a4.glb","name":"Mwangaza Ambulance and Emergency Medical Response Station","position":Vector3(132,0,0),"height":9.0}
    ],"props":[]},
    {"id":"military_defence","name":"Military & Defence District","grid":Vector2i(1,2),"kind":"military","ground":Color(0.34,0.36,0.31),"landmark":"Republic of KENIYAA Defence Forces Campus","buildings":[
        {"path":"res://assets/external/security/military/army-base.glb","name":"KENIYAA Defence Forces Headquarters","position":Vector3(-55,0,-55),"height":16.0},
        {"path":"res://assets/external/security/military/military-barracks-building.glb","name":"Defence Forces Barracks","position":Vector3(55,0,55),"height":13.0}
    ],"props":[
        {"path":"res://assets/external/security/facilities/military-guard-tower-lod1.glb","name":"Defence Campus Guard Tower","position":Vector3(85,0,-82),"scale":1.0},
        {"path":"res://assets/external/security/military/armored-personnel-carrier.glb","name":"Defence Campus Armoured Carrier","position":Vector3(0,0,70),"scale":0.85},
        {"path":"res://assets/external/security/military/mrap-4x4.glb","name":"Defence Campus Protected Patrol Vehicle","position":Vector3(-52,0,70),"scale":0.82},
        {"path":"res://assets/external/security/military/army-cargo-truck.glb","name":"Defence Campus Logistics Truck","position":Vector3(52,0,70),"scale":0.9},
        {"path":"res://assets/external/security/military/battle-tank.glb","name":"Defence Campus Armoured Training Vehicle","position":Vector3(66,0,-18),"scale":0.72}
    ]},
    {"id":"airport_aviation","name":"Airport & Aviation District","grid":Vector2i(2,-1),"kind":"airport","ground":Color(0.38,0.40,0.35),"landmark":"Mwangaza International Airport","buildings":[
        {"path":"res://assets/external/packs/airport-terminal-and-ground-operations/starter-scene.glb","name":"Mwangaza International Airport Terminal","position":Vector3(-68,0,68),"height":17.0},
        {"path":"res://assets/external/buildings/airport-control-tower.glb","name":"Airport Air Traffic Control Tower","position":Vector3(68,0,68),"height":22.0},
        {"path":"res://assets/external/buildings/aircraft-hangar.glb","name":"Airport Maintenance Hangar","position":Vector3(68,0,-68),"height":15.0},
        {"path":"res://assets/external/security/facilities/fire-station-lod1.glb","name":"Airport Fire and Rescue Station","position":Vector3(-68,0,-68),"height":12.0},
        {"path":"res://assets/external/security/facilities/police-station-lod1.glb","name":"Airport Police and Security Station","position":Vector3(-130,0,120),"height":12.0},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-loading-warehouse-a2777253.glb","name":"Airport Cargo and Logistics Terminal","position":Vector3(0,0,120),"height":14.0},
        {"path":"res://assets/external/packs/airport-terminal-and-ground-operations/airport-terminal-and-ground-operations-crew-building-938fb9c9.glb","name":"Airport Crew and Staff Building","position":Vector3(130,0,120),"height":9.0},
        {"path":"res://assets/external/buildings/modern-office-building.glb","name":"Airport Administration and Airline Offices","position":Vector3(-130,0,-68),"height":18.0},
        {"path":"res://assets/external/packs/airport-terminal-and-ground-operations/airport-terminal-and-ground-operations-gse-store-448b06c6.glb","name":"Airport Ground Support Equipment Store","position":Vector3(130,0,-68),"height":9.0}
    ],"props":[]},
    {"id":"public_transport","name":"Public Transport District","grid":Vector2i(-1,2),"kind":"transport","ground":Color(0.34,0.37,0.38),"landmark":"Mwangaza Public Transport Interchange","buildings":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-bus-depot-40257331.glb","name":"Mwangaza Bus Depot","position":Vector3(-68,0,-68),"height":12.0}
    ],"props":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-articulated-bus-6b349922.glb","name":"Intercity Articulated Bus","position":Vector3(68,0,-68),"scale":1.1},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-bus-shelter-7afe36b9.glb","name":"Public Bus Shelter","position":Vector3(68,0,68),"scale":1.4}
    ]},
    {"id":"shopping_markets","name":"Shopping & Market District","grid":Vector2i(1,0),"kind":"market","ground":Color(0.39,0.35,0.30),"landmark":"Mwangaza Central Market","buildings":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-arcade-market-80e7a9d7.glb","name":"Mwangaza Market Arcade","position":Vector3(-68,0,-68),"height":13.0},
        {"path":"res://assets/external/buildings/supermarket-building.glb","name":"Mwangaza Retail Supermarket","position":Vector3(68,0,68),"height":12.0}
    ],"props":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-market-stall-2214718c.glb","name":"Market Stall A","position":Vector3(-68,0,68),"scale":1.4},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-market-stall-2214718c.glb","name":"Market Stall B","position":Vector3(68,0,-68),"scale":1.4}
    ]},
    {"id":"parks_recreation","name":"Parks & Recreation District","grid":Vector2i(0,-2),"kind":"park","ground":Color(0.25,0.37,0.27),"landmark":"Mwangaza Greenbelt and River Park","buildings":[],"props":[
        {"path":"res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-palm-mature-beca4440.glb","name":"Greenbelt Palm West","position":Vector3(-72,0,-72),"scale":1.5},
        {"path":"res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-palm-mature-beca4440.glb","name":"Greenbelt Palm East","position":Vector3(72,0,72),"scale":1.5},
        {"path":"res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-oak-mature-658d06b2.glb","name":"Park Shade Tree","position":Vector3(-72,0,72),"scale":1.4},
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-backless-bench-ebc8c4f5.glb","name":"Park Bench","position":Vector3(72,0,-72),"scale":1.3}
    ]},
    {"id":"sports_entertainment","name":"Sports & Entertainment District","grid":Vector2i(0,2),"kind":"sports","ground":Color(0.30,0.39,0.31),"landmark":"Mwangaza Sports and Events Park","buildings":[
        {"path":"res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-gymnasium-shell-5e112e46.glb","name":"Mwangaza Indoor Sports Arena","position":Vector3(-68,0,-68),"height":17.0}
    ],"props":[
        {"path":"res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-running-track-edge-2432639a.glb","name":"Athletics Track Section A","position":Vector3(68,0,68),"scale":1.4},
        {"path":"res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-running-track-edge-2432639a.glb","name":"Athletics Track Section B","position":Vector3(88,0,68),"scale":1.4,"yaw":1.5708}
    ]},
    {"id":"hotels_hospitality","name":"Hotels & Hospitality District","grid":Vector2i(2,0),"kind":"hospitality","ground":Color(0.37,0.35,0.32),"landmark":"Mwangaza Hotel Quarter","buildings":[
        {"path":"res://assets/external/buildings/modern-commercial-building.glb","name":"Mwangaza Grand Hotel","position":Vector3(-68,0,-68),"height":21.0},
        {"path":"res://assets/external/buildings/small-apartment-building.glb","name":"Airport View Lodge","position":Vector3(68,0,68),"height":14.0},
        {"path":"res://assets/external/buildings/modern-commercial-building.glb","name":"Mwangaza City Restaurant and Grill","position":Vector3(-68,0,68),"height":12.0}
    ],"props":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-hotel-canopy-f40fc7a4.glb","name":"Hotel Entrance Canopy","position":Vector3(-68,0,-38),"scale":1.2}
    ]},
    {"id":"construction_development","name":"Construction & Development Zone","grid":Vector2i(1,-2),"kind":"construction","ground":Color(0.43,0.37,0.28),"landmark":"Mwangaza Urban Development Works","buildings":[
        {"path":"res://assets/external/buildings/modern-commercial-building.glb","name":"Construction Project Office","position":Vector3(-68,0,-68),"height":13.0}
    ],"props":[
        {"path":"res://assets/external/packs/voxel-city-districts/voxel-city-districts-construction-hoarding-3fd9e550.glb","name":"Development Site Hoarding","position":Vector3(68,0,68),"scale":1.5},
        {"path":"res://assets/external/security/engineering/bulldozer-lod1.glb","name":"Construction Bulldozer","position":Vector3(68,0,-68),"scale":1.0}
    ]},
    {"id":"rural_settlements_agriculture","name":"Rural Settlements & Agricultural Surroundings","grid":Vector2i(-2,1),"kind":"rural","ground":Color(0.38,0.37,0.27),"landmark":"Kijiji Cha Mwangaza Rural Belt","buildings":[
        {"path":"res://assets/external/buildings/african-village-house.glb","name":"Rural Homestead One","position":Vector3(-68,0,-68),"height":9.0},
        {"path":"res://assets/external/buildings/african-village-house.glb","name":"Rural Homestead Two","position":Vector3(68,0,68),"height":9.0},
        {"path":"res://assets/external/packs/rural-scavenging-settlements/rural-scavenging-settlements-barn-mansard-roof-34cb3c49.glb","name":"Village Farm Barn","position":Vector3(68,0,-68),"height":10.0},
        {"path":"res://assets/external/buildings/corner-grocery-store.glb","name":"Kijiji Community Co-operative Shop","position":Vector3(-68,0,68),"height":9.0}
    ],"props":[
        {"path":"res://assets/external/packs/rural-scavenging-settlements/rural-scavenging-settlements-hand-pump-well-head-3d244b64.glb","name":"Village Water Well","position":Vector3(-68,0,68),"scale":1.3}
    ]},
    {"id":"city_outskirts_future_expansion","name":"City Outskirts & Future Expansion Zone","grid":Vector2i(2,2),"kind":"outskirts","ground":Color(0.34,0.39,0.30),"landmark":"Mwangaza Eastern Growth Boundary","buildings":[
        {"path":"res://assets/external/buildings/african-village-house.glb","name":"Outskirts Homestead North","position":Vector3(-68,0,-68),"height":9.0},
        {"path":"res://assets/external/buildings/african-village-house.glb","name":"Outskirts Homestead South","position":Vector3(68,0,68),"height":9.0}
    ],"props":[
        {"path":"res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-palm-mature-beca4440.glb","name":"Outskirts Palm Tree","position":Vector3(-72,0,72),"scale":1.6},
        {"path":"res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-oak-mature-658d06b2.glb","name":"Outskirts Shade Tree","position":Vector3(72,0,-72),"scale":1.5}
    ]}
]

const CORE_LANDMARKS := [
    {"id":"mwangaza_central","name":"Mwangaza Central","position":Vector3(9.0,0.0,-9.0),"category":"office","building_id":"core_mwangaza_central","building_size":Vector3(13.0,30.0,13.0),"accessible":true},
    {"id":"city_police_station","name":"City Police Station","position":Vector3(27.0,0.0,27.0),"category":"police"},
    {"id":"bus_terminal","name":"Bus Terminal","position":Vector3(-27.0,0.0,27.0),"category":"transport","building_id":"core_bus_terminal","building_size":Vector3(16.0,7.0,12.0),"accessible":true},
    {"id":"defence_command","name":"Republic of KENIYAA Defence Command","position":Vector3(78.0,0.0,43.0),"category":"military"},
    {"id":"engineering_yard","name":"Defence Engineering and Recovery Yard","position":Vector3(78.0,0.0,66.0),"category":"industrial"},
    {"id":"kijiji_settlement","name":"Kijiji Cha Mwangaza","position":Vector3(118.0,0.0,8.0),"category":"rural"},
    {"id":"civic_transport_market","name":"Mwangaza Public Transport and Market District","position":Vector3(-82.0,0.0,82.0),"category":"market"},
    {"id":"mwangaza_market","name":"Mwangaza Market","position":Vector3(-27.0,0.0,9.0),"category":"retail","building_id":"core_mwangaza_market","building_size":Vector3(13.0,7.0,12.0),"accessible":true},
    {"id":"mwangaza_clinic","name":"Mwangaza Clinic","position":Vector3(-9.0,0.0,45.0),"category":"hospital","building_id":"core_mwangaza_clinic","building_size":Vector3(12.0,9.0,12.0),"accessible":true},
    {"id":"mwangaza_primary_school","name":"Mwangaza Primary School","position":Vector3(9.0,0.0,-27.0),"category":"school","building_id":"core_mwangaza_primary_school","building_size":Vector3(15.0,8.0,12.0),"accessible":true},
    {"id":"city_motor_works","name":"City Motor Works","position":Vector3(45.0,0.0,9.0),"category":"industrial","building_id":"core_city_motor_works","building_size":Vector3(12.0,6.0,10.0),"accessible":true},
    {"id":"sunrise_guest_house","name":"Sunrise Guest House","position":Vector3(45.0,0.0,45.0),"category":"hospitality","building_id":"core_sunrise_guest_house","building_size":Vector3(14.0,6.0,12.0),"accessible":true,"entrance_position":Vector3(45.0,0.0,38.9),"interior_entry_position":Vector3(240.0,1.0,-1.0),"exterior_exit_position":Vector3(45.0,1.0,42.0),"interior_scene_ref":"runtime://core/sunrise_guest_house","interaction_points":["GuestServices"]},
    {"id":"mwangaza_fire_station_core","name":"Mwangaza Fire and Rescue Station","position":Vector3(-120.0,0.0,120.0),"category":"emergency"},
    {"id":"defence_force_compound_core","name":"Republic Defence Force Compound","position":Vector3(62.0,0.0,62.0),"category":"military"},
    {"id":"defence_force_barracks_core","name":"Republic Defence Force Barracks","position":Vector3(55.0,0.0,42.0),"category":"military"},
    {"id":"defence_guard_tower_core","name":"Defence Perimeter Guard Tower","position":Vector3(66.0,0.0,-66.0),"category":"military"}
]

const ROAD_CORRIDORS := [
    {"id":"central_north_south","name":"Central North-South Arterial","class":"primary","from":Vector3(0,0,-800),"to":Vector3(0,0,800),"width":16.0},
    {"id":"central_east_west","name":"Central East-West Arterial","class":"primary","from":Vector3(-800,0,0),"to":Vector3(800,0,0),"width":16.0},
    {"id":"eastern_bypass","name":"Eastern District Distributor","class":"primary","from":Vector3(480,0,-800),"to":Vector3(480,0,800),"width":14.0},
    {"id":"southern_distributor","name":"Southern District Distributor","class":"secondary","from":Vector3(-800,0,480),"to":Vector3(800,0,480),"width":12.0},
    {"id":"airport_access","name":"International Airport Access Corridor","class":"primary","from":Vector3(480,0,-320),"to":Vector3(800,0,-320),"width":16.0},
    {"id":"rural_access","name":"Rural and Agricultural Connector","class":"secondary","from":Vector3(-800,0,320),"to":Vector3(-480,0,320),"width":10.0}
]

const PRIMARY_ROAD_WIDTH: float = 16.0
const LOCAL_ROAD_WIDTH: float = 8.0
const LOCAL_STREET_OFFSETS: Array[float] = [-105.0, 105.0]
const CORE_CONNECTORS := [
    {"id":"core_east_connector","from":Vector3(80,0,0),"to":Vector3(160,0,0),"width":14.0},
    {"id":"core_west_connector","from":Vector3(-80,0,0),"to":Vector3(-160,0,0),"width":14.0},
    {"id":"core_north_connector","from":Vector3(0,0,-80),"to":Vector3(0,0,-160),"width":14.0},
    {"id":"core_south_connector","from":Vector3(0,0,80),"to":Vector3(0,0,160),"width":14.0}
]
const RESERVED_EXPANSION_CELLS := [Vector2i(-2,-2), Vector2i(2,-2), Vector2i(-2,-1), Vector2i(-2,2)]

static func get_districts() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for district in DISTRICTS:
        result.append(district.duplicate(true))
    return result

static func get_landmarks() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for item in CORE_LANDMARKS:
        result.append(item.duplicate(true))
    for district in DISTRICTS:
        var grid: Vector2i = district["grid"]
        result.append({
            "id": district["id"],
            "name": district["landmark"],
            "position": Vector3(float(grid.x) * CHUNK_SIZE, 0.0, float(grid.y) * CHUNK_SIZE),
            "category": district["kind"]
        })
    return result

static func get_road_corridors() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for corridor in ROAD_CORRIDORS:
        result.append(corridor.duplicate(true))
    return result

static func get_core_connectors() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for connector in CORE_CONNECTORS:
        result.append(connector.duplicate(true))
    return result

static func get_world_bounds() -> Rect2:
    return WORLD_BOUNDS

static func get_district_count() -> int:
    return DISTRICTS.size()

static func get_district_at(world_position: Vector3) -> Dictionary:
    var grid := Vector2i(
        floori((world_position.x + CHUNK_SIZE * 0.5) / CHUNK_SIZE),
        floori((world_position.z + CHUNK_SIZE * 0.5) / CHUNK_SIZE)
    )
    for district in DISTRICTS:
        if district["grid"] == grid:
            return district.duplicate(true)
    return {}

static func get_reserved_expansion_cells() -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    for cell in RESERVED_EXPANSION_CELLS:
        result.append(cell)
    return result
