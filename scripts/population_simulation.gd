extends Node
class_name PopulationSimulation

# The country population is represented as deterministic resident data plus
# district aggregates. Only residents close to the player become 3D nodes.
const DISTRICTS := {
    "Mwangaza Central": {"population": 42000, "density": 0.92, "employment": 0.71, "crime": 0.18},
    "North Mwangaza": {"population": 28500, "density": 0.64, "employment": 0.63, "crime": 0.12},
    "South Mwangaza": {"population": 31400, "density": 0.73, "employment": 0.59, "crime": 0.24},
    "Industrial Ward": {"population": 16800, "density": 0.48, "employment": 0.82, "crime": 0.21},
    "Airport Corridor": {"population": 9400, "density": 0.22, "employment": 0.68, "crime": 0.09}
}
const COUNTRY_SCALE_TARGET: int = 5000000
var district_state: Dictionary = {}
var simulation_day: int = 1
var simulation_clock: float = 0.0

func _ready() -> void:
    for district_name in DISTRICTS:
        district_state[district_name] = DISTRICTS[district_name].duplicate(true)

func _process(delta: float) -> void:
    simulation_clock += delta
    if simulation_clock >= 60.0:
        simulation_clock = 0.0
        simulation_day += 1
        _advance_district_economy()

func get_total_population() -> int:
    var total := 0
    for district in district_state.values():
        total += int(district.population)
    return total

func get_district_population(district_name: String) -> int:
    if not district_state.has(district_name):
        return 0
    return int(district_state[district_name].population)

func get_country_scale_target() -> int:
    return COUNTRY_SCALE_TARGET

func get_resident_record(resident_id: int) -> Dictionary:
    # Stable procedural identities: the same ID always produces the same citizen.
    var generator := RandomNumberGenerator.new()
    generator.seed = hash("KENIYAA_RESIDENT_" + str(resident_id))
    var first_names := ["Amina","Peter","Grace","Samuel","Lydia","Joseph","Miriam","David","Esther","Michael","Nia","Daniel"]
    var surnames := ["Okello","Mwangi","Kamau","Achieng","Kiptoo","Wanjiru","Otieno","Njeri","Barasa","Mutua"]
    var occupations := ["Teacher","Driver","Trader","Nurse","Mechanic","Student","Engineer","Farmer","Police Officer","Cook","Builder","Clerk"]
    var district_names: Array = DISTRICTS.keys()
    return {
        "id": resident_id,
        "name": first_names[generator.randi_range(0, first_names.size() - 1)] + " " + surnames[generator.randi_range(0, surnames.size() - 1)],
        "occupation": occupations[generator.randi_range(0, occupations.size() - 1)],
        "district": district_names[generator.randi_range(0, district_names.size() - 1)],
        "age": generator.randi_range(18, 78),
        "household_id": int(resident_id / 4),
        "seed": int(generator.seed)
    }

func _advance_district_economy() -> void:
    for district_name in district_state:
        var state: Dictionary = district_state[district_name]
        # Small deterministic drift keeps distant district summaries alive without
        # running individual AI agents or thousands of physics bodies.
        var pressure := (float(state.employment) - 0.5) * 0.0005
        state.crime = clampf(float(state.crime) - pressure, 0.01, 0.65)
        state.employment = clampf(float(state.employment) + sin(float(simulation_day) * 0.07) * 0.0002, 0.25, 0.95)
        district_state[district_name] = state
