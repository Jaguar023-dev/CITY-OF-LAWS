import bpy
import math
import os
import sys
from mathutils import Vector

# CITY OF LAWS - Jaguar character asset generator.
# Run with: blender --background --python tools/blender/build_jaguar.py -- --output assets/characters/jaguar.glb

output_path = "assets/characters/jaguar.glb"
if "--" in sys.argv:
    arguments = sys.argv[sys.argv.index("--") + 1:]
    if "--output" in arguments:
        output_index = arguments.index("--output")
        if output_index + 1 < len(arguments):
            output_path = arguments[output_index + 1]
output_directory = os.path.dirname(os.path.abspath(output_path))
os.makedirs(output_directory, exist_ok=True)

def clear_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.materials, bpy.data.curves):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)

clear_scene()

def material(name, color, roughness=0.7, metallic=0.0, subsurface=0.0):
    mat = bpy.data.materials.new(name)
    # Keep generated materials alive until meshes are assigned; Blender 5 can otherwise purge orphan IDs during scripted builds.
    mat.use_fake_user = True
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Subsurface Weight" in bsdf.inputs:
        bsdf.inputs["Subsurface Weight"].default_value = subsurface
    return mat

skin = material("Skin - deep warm umber", (0.19, 0.082, 0.043), 0.48, 0.0, 0.075)
skin_light = material("Skin highlights", (0.235, 0.112, 0.065), 0.5, 0.0, 0.06)
skin_shadow = material("Deep facial details", (0.075, 0.027, 0.018), 0.72)
hair = material("Natural tightly curled black hair", (0.012, 0.009, 0.008), 0.86)
shirt = material("Petrol green cotton shirt", (0.025, 0.105, 0.095), 0.88)
shirt_dark = material("Shirt seams and trim", (0.012, 0.047, 0.043), 0.9)
trousers = material("Charcoal cotton trousers", (0.055, 0.064, 0.066), 0.92)
shoe = material("Dark leather sneakers", (0.018, 0.021, 0.023), 0.48)
sole = material("Rubber shoe soles", (0.008, 0.009, 0.01), 0.82)
canvas = material("Worn olive canvas backpack", (0.16, 0.105, 0.052), 0.95)
white = material("Warm eye whites", (0.72, 0.66, 0.55), 0.34)
iris = material("Dark brown irises", (0.065, 0.028, 0.012), 0.28)
pupil = material("Pupils", (0.004, 0.003, 0.002), 0.18)
metal = material("Brushed metal", (0.27, 0.29, 0.27), 0.32, 0.72)
lip = material("Natural lips", (0.12, 0.045, 0.037), 0.62)

# Procedural surface detail: subtle skin tone variation, fine pores and woven fabric.
# These node graphs are generated locally in Blender; no external textures or paid assets.
def add_skin_surface_detail(mat):
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    broad = nodes.new("ShaderNodeTexNoise")
    broad.name = "Natural skin tone variation"
    broad.inputs["Scale"].default_value = 34.0
    broad.inputs["Detail"].default_value = 4.0
    broad.inputs["Roughness"].default_value = 0.72
    ramp = nodes.new("ShaderNodeValToRGB")
    base = mat.diffuse_color[:3]
    dark = tuple(max(0.0, v * 0.88) for v in base) + (1.0,)
    light = tuple(min(1.0, v * 1.10) for v in base) + (1.0,)
    ramp.color_ramp.elements[0].position = 0.20
    ramp.color_ramp.elements[0].color = dark
    ramp.color_ramp.elements[1].position = 0.82
    ramp.color_ramp.elements[1].color = light
    links.new(broad.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], shader.inputs["Base Color"])

    pores = nodes.new("ShaderNodeTexNoise")
    pores.name = "Fine skin pores"
    pores.inputs["Scale"].default_value = 185.0
    pores.inputs["Detail"].default_value = 2.0
    pores.inputs["Roughness"].default_value = 0.68
    bump = nodes.new("ShaderNodeBump")
    bump.name = "Soft pore normal"
    bump.inputs["Strength"].default_value = 0.10
    bump.inputs["Distance"].default_value = 0.006
    links.new(pores.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    shader.inputs["Roughness"].default_value = 0.52

def add_fabric_surface_detail(mat, scale=175.0, strength=0.16):
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    texcoord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeVectorMath")
    mapping.operation = "SCALE"
    mapping.inputs[3].default_value = 1.0
    links.new(texcoord.outputs["Generated"], mapping.inputs[0])
    noise = nodes.new("ShaderNodeTexNoise")
    noise.name = "Woven textile microstructure"
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 2.0
    noise.inputs["Roughness"].default_value = 0.8
    links.new(mapping.outputs["Vector"], noise.inputs["Vector"])
    bump = nodes.new("ShaderNodeBump")
    bump.name = "Fine fabric weave"
    bump.inputs["Strength"].default_value = strength
    bump.inputs["Distance"].default_value = 0.008
    links.new(noise.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    shader.inputs["Roughness"].default_value = 0.84

add_skin_surface_detail(skin)
add_skin_surface_detail(skin_light)
add_fabric_surface_detail(shirt, 210.0, 0.13)
add_fabric_surface_detail(trousers, 165.0, 0.11)
add_fabric_surface_detail(canvas, 125.0, 0.19)

def smooth(obj, mat, name):
    obj.name = name
    if mat:
        obj.data.materials.append(mat)
    if obj.type == 'MESH':
        for poly in obj.data.polygons:
            poly.use_smooth = True
    return obj

def uv(name, loc, scale, mat, segments=32, rings=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=loc)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return smooth(obj, mat, name)

def cube(name, loc, scale, mat, bevel=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Soft tailored edges", 'BEVEL')
        mod.width = bevel
        mod.segments = 3
        obj.modifiers.new("Weighted corner normals", 'WEIGHTED_NORMAL')
    return smooth(obj, mat, name)

def between(name, a, b, radius, mat, vertices=20):
    a, b = Vector(a), Vector(b)
    direction = b - a
    midpoint = (a + b) * 0.5
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius*0.88,
                                    depth=direction.length, location=midpoint)
    obj = bpy.context.object
    obj.rotation_mode = 'QUATERNION'
    obj.rotation_quaternion = direction.to_track_quat('Z', 'Y')
    return smooth(obj, mat, name)

def curve_line(name, points, bevel, mat):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = bevel
    curve.bevel_resolution = 3
    spline = curve.splines.new('POLY')
    spline.points.add(len(points)-1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

# Feet and shoes
for side, x in (("L", -0.115), ("R", 0.115)):
    cube(f"{side} shoe sole", (x, -0.035, 0.055), (0.19, 0.34, 0.055), sole, 0.025)
    uv(f"{side} sneaker upper", (x, -0.055, 0.105), (0.095, 0.17, 0.075), shoe)
    curve_line(f"{side} shoe lace", [(x-0.045,-0.17,0.16),(x,-0.18,0.17),(x+0.045,-0.17,0.16)], 0.006, white)

# Continuous, tapered trouser shells with smooth knee weighting.
# Unlike stacked primitives, each leg is one rounded surface that can bend at the knee.
def create_weighted_leg(side, center_x):
    ring_count = 24
    segments = 24
    profile = [
        (0.91, 0.085, 0.105), (0.84, 0.098, 0.116),
        (0.72, 0.105, 0.119), (0.60, 0.096, 0.108),
        (0.52, 0.088, 0.101), (0.47, 0.086, 0.098),
        (0.40, 0.082, 0.094), (0.30, 0.076, 0.088),
        (0.20, 0.069, 0.080), (0.14, 0.066, 0.076)
    ]
    verts, faces = [], []
    for z, rx, ry in profile:
        for i in range(segments):
            angle = 2.0 * math.pi * i / segments
            verts.append((center_x + math.cos(angle)*rx,
                          math.sin(angle)*ry,
                          z))
    for ring in range(len(profile)-1):
        for i in range(segments):
            a = ring*segments+i
            b = ring*segments+(i+1)%segments
            faces.append((a,b,b+segments,a+segments))
    faces.append(tuple(range(segments-1,-1,-1)))
    last = (len(profile)-1)*segments
    faces.append(tuple(last+i for i in range(segments)))
    mesh = bpy.data.meshes.new(f"{side} continuous trouser mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(trousers)
    obj = bpy.data.objects.new(f"{side} continuous trouser leg", mesh)
    bpy.context.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth = True
    thigh = obj.vertex_groups.new(name=f"thigh.{side}")
    shin = obj.vertex_groups.new(name=f"shin.{side}")
    for ring, (z, _rx, _ry) in enumerate(profile):
        # Blend over a broad knee region to avoid a hard hinge crease.
        t = max(0.0, min(1.0, (0.56-z)/0.16))
        shin_weight = t*t*(3.0-2.0*t)
        ids = list(range(ring*segments, (ring+1)*segments))
        if shin_weight < 1.0:
            thigh.add(ids, 1.0-shin_weight, 'REPLACE')
        if shin_weight > 0.0:
            shin.add(ids, shin_weight, 'REPLACE')
    bevel = obj.modifiers.new("Soft trouser silhouette", 'SUBSURF')
    bevel.levels = 1
    bevel.render_levels = 1
    return obj

for side, x in (("L", -0.115), ("R", 0.115)):
    create_weighted_leg(side, x)
    curve_line(f"{side} trouser seam", [(x+0.083,0.0,0.82),(x+0.083,-0.002,0.58),(x+0.072,0.0,0.25)], 0.003, shirt_dark)

# Shirt and anatomically rounded upper body.
uv("Pelvis under shirt", (0, 0.005, 0.91), (0.205, 0.13, 0.16), trousers)
uv("Shirt torso", (0, 0.0, 1.19), (0.255, 0.145, 0.31), shirt, 40, 28)
uv("Upper chest", (0, -0.015, 1.34), (0.265, 0.14, 0.16), shirt)
uv("Neck", (0, 0.0, 1.51), (0.085, 0.082, 0.13), skin)
# Shirt collar, placket, buttons and pockets
uv("Collar left", (-0.065,-0.11,1.46), (0.07,0.025,0.045), shirt_dark)
uv("Collar right", (0.065,-0.11,1.46), (0.07,0.025,0.045), shirt_dark)
cube("Shirt placket", (0,-0.145,1.2), (0.026,0.012,0.31), shirt_dark, 0.006)
for z in (1.34,1.25,1.16,1.07):
    uv("Small shirt button", (0,-0.155,z), (0.009,0.006,0.009), metal, 16, 10)
for x in (-0.16,0.16):
    cube("Chest pocket", (x,-0.147,1.27), (0.085,0.018,0.095), shirt_dark, 0.008)
    cube("Pocket flap", (x,-0.16,1.32), (0.09,0.012,0.022), shirt, 0.006)

# Continuous, tapered upper-arm and forearm surfaces with blended elbow weights.
# These are single meshes per segment rather than disconnected cylinder primitives.
def create_weighted_arm_segment(side, label, start, end, radii, mat, proximal_bone, distal_bone):
    start_v, end_v = Vector(start), Vector(end)
    axis = (end_v - start_v).normalized()
    reference = Vector((0, 1, 0))
    if abs(axis.dot(reference)) > 0.92:
        reference = Vector((1, 0, 0))
    tangent = axis.cross(reference).normalized()
    bitangent = axis.cross(tangent).normalized()
    ring_steps, segments = 12, 24
    verts, faces = [], []
    for ring in range(ring_steps):
        t = ring / float(ring_steps - 1)
        radius = radii[0] * (1.0 - t) + radii[1] * t
        center = start_v.lerp(end_v, t)
        for i in range(segments):
            angle = 2.0 * math.pi * i / segments
            offset = tangent * (math.cos(angle) * radius) + bitangent * (math.sin(angle) * radius * 0.88)
            verts.append(tuple(center + offset))
    for ring in range(ring_steps - 1):
        for i in range(segments):
            a = ring * segments + i
            c = ring * segments + (i + 1) % segments
            faces.append((a, c, c + segments, a + segments))
    faces.append(tuple(range(segments - 1, -1, -1)))
    last = (ring_steps - 1) * segments
    faces.append(tuple(last + i for i in range(segments)))
    mesh = bpy.data.meshes.new(f"{side} {label} surface")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(f"{side} {label} surface", mesh)
    bpy.context.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth = True
    proximal = obj.vertex_groups.new(name=proximal_bone)
    distal = obj.vertex_groups.new(name=distal_bone)
    for ring in range(ring_steps):
        t = ring / float(ring_steps - 1)
        blend = max(0.0, min(1.0, (t - 0.68) / 0.32))
        blend = blend * blend * (3.0 - 2.0 * blend)
        ids = list(range(ring * segments, (ring + 1) * segments))
        if blend < 1.0:
            proximal.add(ids, 1.0 - blend, 'REPLACE')
        if blend > 0.0:
            distal.add(ids, blend, 'REPLACE')
    obj.modifiers.new("Smooth anatomical surface", 'SUBSURF').levels = 1
    return obj

for side, x in (("L", -0.285), ("R", 0.285)):
    shoulder = (x, 0.0, 1.38)
    elbow = (x * 1.13, -0.005, 1.08)
    wrist = (x * 1.18, -0.035, 0.83)
    uv(f"{side} shoulder", shoulder, (0.125, 0.13, 0.14), shirt)
    create_weighted_arm_segment(side, "upper sleeve", shoulder, elbow, (0.105, 0.082), shirt,
                                f"upper_arm.{side}", f"forearm.{side}")
    create_weighted_arm_segment(side, "forearm", elbow, wrist, (0.078, 0.052), skin,
                                f"forearm.{side}", f"hand.{side}")
    uv(f"{side} palm", (x * 1.19, -0.06, 0.765), (0.065, 0.035, 0.075), skin)
    for i in range(4):
        fx = x * 1.19 + (i - 1.5) * 0.029
        between(f"{side} finger {i}", (fx, -0.065, 0.75), (fx, -0.075, 0.685), 0.012, skin, 12)
    between(f"{side} thumb", (x * 1.19 - 0.06, -0.06, 0.78),
            (x * 1.19 - 0.095, -0.08, 0.72), 0.016, skin, 12)

# Head with cheek/jaw planes and facial features; front faces negative Y.
uv("Head cranium", (0,-0.005,1.69), (0.155,0.135,0.205), skin, 48, 32)
uv("Jaw", (0,-0.035,1.585), (0.12,0.112,0.105), skin)
uv("Chin", (0,-0.112,1.56), (0.065,0.035,0.035), skin_light)
for side, x in (("L",-0.145),("R",0.145)):
    uv(f"{side} ear", (x,-0.002,1.68), (0.035,0.035,0.065), skin)
    uv(f"{side} ear inner", (x,-0.032,1.68), (0.018,0.012,0.036), skin_shadow)
    uv(f"{side} cheek", (x*0.56,-0.105,1.64), (0.065,0.04,0.065), skin_light)
    # eye socket, sclera, iris, pupil and eyelid rims
    uv(f"{side} eye socket", (x*0.48,-0.124,1.705), (0.052,0.025,0.031), skin_shadow)
    uv(f"{side} eyeball", (x*0.48,-0.143,1.705), (0.039,0.018,0.021), white)
    uv(f"{side} iris", (x*0.48,-0.16,1.704), (0.014,0.008,0.015), iris, 24, 16)
    uv(f"{side} pupil", (x*0.48,-0.167,1.704), (0.006,0.004,0.008), pupil, 16, 12)
    uv(f"{side} eye glint", (x*0.48-0.004,-0.171,1.711), (0.003,0.002,0.003), white, 12, 8)
    curve_line(f"{side} upper eyelid", [(x*0.48-0.045,-0.15,1.707),(x*0.48,-0.158,1.728),(x*0.48+0.045,-0.15,1.707)], 0.006, skin)
    curve_line(f"{side} eyebrow", [(x*0.48-0.047,-0.145,1.75),(x*0.48,-0.153,1.762),(x*0.48+0.047,-0.145,1.75)], 0.009, hair)

# Nose bridge, tip, nostrils and lips.
uv("Nose bridge", (0,-0.135,1.675), (0.026,0.035,0.075), skin_light)
uv("Nose tip", (0,-0.17,1.635), (0.038,0.035,0.027), skin)
for x in (-0.025,0.025):
    uv("Nostril", (x,-0.185,1.625), (0.009,0.006,0.007), skin_shadow, 16, 10)
uv("Upper lip", (0,-0.143,1.585), (0.045,0.012,0.012), lip)
uv("Lower lip", (0,-0.142,1.57), (0.038,0.012,0.01), skin_light)

# Short, close-cropped natural hair with a defined hairline and individual curl texture.
uv("Hair cap", (0,0.005,1.83), (0.158,0.14,0.095), hair, 40, 24)
for x in (-0.12,-0.08,-0.04,0,0.04,0.08,0.12):
    for y in (-0.07,-0.025,0.02,0.065):
        z = 1.83 + 0.095*math.sqrt(max(0.05,1-(x/0.16)**2-(y/0.14)**2))
        uv("Short hair curl", (x,y,z), (0.018,0.016,0.014), hair, 12, 8)
# Subtle moustache and close beard line
for x in (-0.022,0.022):
    uv("Moustache", (x,-0.151,1.598), (0.025,0.009,0.009), hair, 16, 10)
curve_line("Short jaw beard", [(-0.095,-0.095,1.59),(-0.06,-0.125,1.555),(0,-0.13,1.548),(0.06,-0.125,1.555),(0.095,-0.095,1.59)], 0.008, hair)

# Simple everyday backpack, shoulder straps and buckles.
cube("Backpack body", (0,0.16,1.18), (0.29,0.13,0.37), canvas, 0.07)
cube("Backpack front pocket", (0,0.235,1.12), (0.21,0.035,0.13), canvas, 0.035)
for x in (-0.115,0.115):
    curve_line("Backpack shoulder strap", [(x,-0.12,1.39),(x*0.85,-0.13,1.25),(x*0.8,-0.12,1.02)], 0.018, canvas)
    cube("Backpack strap buckle", (x*0.8,-0.14,1.08), (0.035,0.012,0.045), metal, 0.006)

# Tiny wearable detail
cube("Wristwatch strap", (0.34,-0.04,0.84), (0.09,0.035,0.025), shirt_dark, 0.01)
uv("Wristwatch face", (0.34,-0.061,0.84), (0.025,0.008,0.025), metal, 20, 12)


# Build a humanoid armature and bind the authored mesh components to anatomical bones.
# Continuous limb meshes carry blended vertex weights; remaining accessory/face parts
# are bone-attached components until the unified deforming body pass.
bpy.ops.object.select_all(action='DESELECT')
arm_data = bpy.data.armatures.new("Jaguar_Humanoid_Skeleton")
armature = bpy.data.objects.new("Jaguar_Rig", arm_data)
bpy.context.collection.objects.link(armature)
bpy.context.view_layer.objects.active = armature
armature.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')

def make_bone(name, head, tail, parent=None, connected=False):
    bone = arm_data.edit_bones.new(name)
    bone.head = head
    bone.tail = tail
    if parent:
        bone.parent = arm_data.edit_bones[parent]
        bone.use_connect = connected
    return bone

make_bone("root", (0,0,0.05), (0,0,0.35))
make_bone("pelvis", (0,0,0.82), (0,0,1.02), "root")
make_bone("spine", (0,0,1.02), (0,0,1.28), "pelvis")
make_bone("chest", (0,0,1.28), (0,0,1.43), "spine")
make_bone("neck", (0,0,1.43), (0,0,1.57), "chest")
make_bone("head", (0,0,1.57), (0,0,1.84), "neck")
make_bone("jaw", (0,-0.025,1.60), (0,-0.09,1.56), "head")
for side, sx in (("L",-1),("R",1)):
    make_bone("thigh."+side, (sx*0.115,0,0.91), (sx*0.115,0,0.48), "pelvis")
    make_bone("shin."+side, (sx*0.115,0,0.48), (sx*0.115,0,0.15), "thigh."+side)
    make_bone("foot."+side, (sx*0.115,0,0.15), (sx*0.115,-0.20,0.08), "shin."+side)
    make_bone("upper_arm."+side, (sx*0.27,0,1.39), (sx*0.34,0,1.08), "chest")
    make_bone("forearm."+side, (sx*0.34,0,1.08), (sx*0.35,-0.02,0.83), "upper_arm."+side)
    make_bone("hand."+side, (sx*0.35,-0.02,0.83), (sx*0.36,-0.07,0.70), "forearm."+side)
    make_bone("eye."+side, (sx*0.07,-0.12,1.70), (sx*0.07,-0.18,1.70), "head")
    make_bone("eyelid."+side, (sx*0.07,-0.13,1.72), (sx*0.07,-0.17,1.70), "head")
    make_bone("brow."+side, (sx*0.07,-0.13,1.75), (sx*0.07,-0.16,1.77), "head")
bpy.ops.object.mode_set(mode='OBJECT')
armature.show_in_front = True
armature.data.display_type = 'OCTAHEDRAL'

def target_bone(obj_name):
    low = obj_name.lower()
    if "backpack" in low:
        return "chest"
    if "shoe" in low or "sole" in low:
        return "foot.L" if obj_name.startswith("L ") else "foot.R"
    if "thigh" in low or "knee" in low or "lower leg" in low or "trouser" in low:
        side = "L" if obj_name.startswith("L ") else "R" if obj_name.startswith("R ") else None
        return ("thigh." if "thigh" in low or "trouser" in low else "shin.") + side if side else "pelvis"
    if "upper sleeve" in low or "shoulder" in low:
        return "upper_arm.L" if obj_name.startswith("L ") else "upper_arm.R"
    if "elbow" in low or "forearm" in low:
        return "forearm.L" if obj_name.startswith("L ") else "forearm.R"
    if any(k in low for k in ("palm","finger","thumb","wrist","watch")):
        return "hand.L" if obj_name.startswith("L ") or "left" in low else "hand.R"
    if "eyebrow" in low:
        return "brow.L" if obj_name.startswith("L ") else "brow.R"
    if "upper eyelid" in low:
        return "eyelid.L" if obj_name.startswith("L ") else "eyelid.R"
    if any(k in low for k in ("eye socket","eyeball","iris","pupil","eye glint")):
        return "eye.L" if obj_name.startswith("L ") else "eye.R"
    if any(k in low for k in ("jaw","chin","upper lip","lower lip","moustache","beard")):
        return "jaw"
    if any(k in low for k in ("head","hair","ear","cheek","nose","nostril")):
        return "head"
    if "neck" in low or "collar" in low:
        return "neck"
    if "shirt" in low or "chest" in low or "torso" in low or "pocket" in low:
        return "chest"
    if "arm" in low or "sleeve" in low:
        return "upper_arm.L" if obj_name.startswith("L ") else "upper_arm.R"
    return "pelvis"

for obj in list(bpy.context.scene.objects):
    if obj == armature or obj.type not in {'MESH','CURVE'}:
        continue
    if obj.type == 'CURVE':
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.convert(target='MESH')
    bone_name = target_bone(obj.name)
    # Preserve authored multi-bone weights on continuous limb meshes.
    group = obj.vertex_groups.get(bone_name)
    if group is None:
        group = obj.vertex_groups.new(name=bone_name)
        if obj.data.vertices:
            group.add([v.index for v in obj.data.vertices], 1.0, 'REPLACE')
    modifier = obj.modifiers.new("Jaguar Armature Deform", 'ARMATURE')
    modifier.object = armature
    obj.parent = armature
    obj.matrix_parent_inverse = armature.matrix_world.inverted()

def add_clip(name, frame_values, pose_values):
    action = bpy.data.actions.new(name)
    armature.animation_data_create()
    armature.animation_data.action = action
    for frame, values in zip(frame_values, pose_values):
        for bone_name, rotation in values.items():
            pose_bone = armature.pose.bones.get(bone_name)
            if pose_bone:
                pose_bone.rotation_mode = 'XYZ'
                pose_bone.rotation_euler = rotation
                pose_bone.keyframe_insert(data_path="rotation_euler", frame=frame, group=bone_name)
    bpy.context.scene.frame_start = frame_values[0]
    bpy.context.scene.frame_end = frame_values[-1]
    # Build the NLA strip through the data API. The action_pushdown
    # operator depends on an active editor context and fails in headless CI.
    track = armature.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, frame_values[0], action)
    strip.action_frame_start = frame_values[0]
    strip.action_frame_end = frame_values[-1]
    strip.blend_type = 'REPLACE'
    strip.extrapolation = 'NOTHING'
    armature.animation_data.action = None

add_clip("Idle_Breathing", [1,16,32], [
    {"chest":(0,0,0),"head":(0,0,0)},
    {"chest":(0.018,0,0),"head":(0,0.008,0)},
    {"chest":(0,0,0),"head":(0,0,0)}
])
add_clip("Walk_Cycle", [1,9,17,25,33], [
    {"thigh.L":(0.42,0,0),"thigh.R":(-0.42,0,0),"upper_arm.L":(-0.28,0,0),"upper_arm.R":(0.28,0,0)},
    {"thigh.L":(0,0,0),"thigh.R":(0,0,0),"upper_arm.L":(0,0,0),"upper_arm.R":(0,0,0)},
    {"thigh.L":(-0.42,0,0),"thigh.R":(0.42,0,0),"upper_arm.L":(0.28,0,0),"upper_arm.R":(-0.28,0,0)},
    {"thigh.L":(0,0,0),"thigh.R":(0,0,0),"upper_arm.L":(0,0,0),"upper_arm.R":(0,0,0)},
    {"thigh.L":(0.42,0,0),"thigh.R":(-0.42,0,0),"upper_arm.L":(-0.28,0,0),"upper_arm.R":(0.28,0,0)}
])
add_clip("Run_Cycle", [1,7,13,19,25], [
    {"thigh.L":(0.72,0,0),"thigh.R":(-0.72,0,0),"upper_arm.L":(-0.58,0,0),"upper_arm.R":(0.58,0,0)},
    {"thigh.L":(0,0,0),"thigh.R":(0,0,0),"upper_arm.L":(0,0,0),"upper_arm.R":(0,0,0)},
    {"thigh.L":(-0.72,0,0),"thigh.R":(0.72,0,0),"upper_arm.L":(0.58,0,0),"upper_arm.R":(-0.58,0,0)},
    {"thigh.L":(0,0,0),"thigh.R":(0,0,0),"upper_arm.L":(0,0,0),"upper_arm.R":(0,0,0)},
    {"thigh.L":(0.72,0,0),"thigh.R":(-0.72,0,0),"upper_arm.L":(-0.58,0,0),"upper_arm.R":(0.58,0,0)}
])
add_clip("Blink_Expression", [1,3,5], [
    {"eyelid.L":(0,0,0),"eyelid.R":(0,0,0),"brow.L":(0,0,0),"brow.R":(0,0,0)},
    {"eyelid.L":(0.9,0,0),"eyelid.R":(0.9,0,0),"brow.L":(-0.08,0,0),"brow.R":(-0.08,0,0)},
    {"eyelid.L":(0,0,0),"eyelid.R":(0,0,0),"brow.L":(0,0,0),"brow.R":(0,0,0)}
])

# Keep the model rooted at the soles and facing Godot's forward direction (-Z after GLB conversion).
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.context.scene.objects:
    if obj.type in {'MESH','CURVE','ARMATURE'}:
        obj.select_set(True)
bpy.context.view_layer.objects.active = armature
bpy.ops.export_scene.gltf(filepath=output_path,
                          export_format='GLB', use_selection=True, export_apply=True, export_animations=True, export_nla_strips=True)
