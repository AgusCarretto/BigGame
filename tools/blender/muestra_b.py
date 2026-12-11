# R3.4b: muestra del camino B (docs/capturas-muestra-grafica/README.md). Modela por código una casa de la aldea y un
# tramo de pared de mazmorra con columna, y los renderiza a la escala y la perspectiva del juego (1 tile = 32 px,
# frente entero y techo visto desde arriba, como LPC), con su mapa de normales. El paso a paleta y el contorno los
# hace después tools/blender/pixelar.js. No toca el juego.
#
# Uso (Blender 5.3, sin ventana):
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup -P tools/blender/muestra_b.py -- <carpeta> [casa|pared|todo]
# Deja <carpeta>/<pieza>_crudo.png (color con la luz del estilo: arriba a la izquierda) y <pieza>_normal_crudo.png.
#
# Cómo se logra la perspectiva del juego: la escena cuelga de un vacío escalado (1, raíz de 2, raíz de 2) y la cámara
# ortográfica mira a 45 grados. Así un tile de piso y un tile de pared miden los dos 32 px, y los costados no se ven.

import bpy
import bmesh
import math
import os
import random
import sys
from mathutils import Vector

T = 32
S2 = math.sqrt(2.0)
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(ARGS[0] if ARGS else "docs/capturas-muestra-grafica/camino_b")
WHAT = ARGS[1] if len(ARGS) > 1 else "todo"


# --- Escena ---

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 512  # sin granos: el ruido del render se volvería puntitos al pasar a paleta
    sc.cycles.use_denoising = False
    sc.cycles.filter_width = 0.01  # sin suavizado: cada píxel, un color
    sc.cycles.max_bounces = 3
    sc.render.film_transparent = True
    sc.render.resolution_percentage = 100
    sc.render.dither_intensity = 0.0
    st = sc.render.image_settings
    st.file_format = "PNG"
    st.color_mode = "RGBA"
    st.color_depth = "8"
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("Cielo")
    sc.world = world
    try:
        world.use_nodes = True
    except Exception:
        pass
    bg = world.node_tree.nodes.get("Background")
    if bg is None:
        bg = world.node_tree.nodes.new("ShaderNodeBackground")
        out = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
        world.node_tree.links.new(bg.outputs[0], out.inputs[0])
    bg.inputs[0].default_value = (0.62, 0.66, 0.78, 1.0)
    bg.inputs[1].default_value = 0.55
    root = bpy.data.objects.new("Raiz", None)
    root.scale = (1.0, S2, S2)
    sc.collection.objects.link(root)
    return sc, root


def lin(hexstr):
    h = hexstr.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple((v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c) + (1.0,)


_mats = {}


def mat(name, hexstr, var=0.18, scale=6.0, rough=0.9, kind="noise"):
    """Material mate con variación (tres tonos después de la paleta): ruido o ladrillo."""
    key = (name, hexstr, var, scale, kind)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF") or nt.nodes.new("ShaderNodeBsdfPrincipled")
    out = nt.nodes.get("Material Output") or nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    bsdf.inputs["Roughness"].default_value = rough
    base = lin(hexstr)
    dark = tuple(v * (1.0 - var) for v in base[:3]) + (1.0,)
    light = tuple(min(1.0, v * (1.0 + var * 0.8)) for v in base[:3]) + (1.0,)
    coord = nt.nodes.new("ShaderNodeTexCoord")
    if kind == "brick":
        tex = nt.nodes.new("ShaderNodeTexBrick")
        tex.inputs["Color1"].default_value = light
        tex.inputs["Color2"].default_value = base
        tex.inputs["Mortar"].default_value = tuple(v * 0.45 for v in base[:3]) + (1.0,)
        tex.inputs["Scale"].default_value = scale
        tex.inputs["Mortar Size"].default_value = 0.03
        nt.links.new(coord.outputs["Object"], tex.inputs["Vector"])
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        tex = nt.nodes.new("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = scale
        tex.inputs["Detail"].default_value = 2.0
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.interpolation = "CONSTANT"
        ramp.color_ramp.elements[0].position = 0.0
        ramp.color_ramp.elements[0].color = dark
        ramp.color_ramp.elements[1].position = 0.62
        ramp.color_ramp.elements[1].color = light
        mid = ramp.color_ramp.elements.new(0.38)
        mid.color = base
        nt.links.new(coord.outputs["Object"], tex.inputs["Vector"])
        nt.links.new(tex.outputs["Fac"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    _mats[key] = m
    return m


def normal_override():
    """Emisión con la normal en el espacio de la cámara, girada 22,5 grados: el frente de un muro queda casi de cara
    (apenas hacia abajo) y el techo, apenas hacia arriba. Formato de Godot: rojo a la derecha, verde arriba."""
    m = bpy.data.materials.new("Normales")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vt = nt.nodes.new("ShaderNodeVectorTransform")
    vt.vector_type = "NORMAL"
    vt.convert_from = "WORLD"
    vt.convert_to = "CAMERA"
    rot = nt.nodes.new("ShaderNodeVectorRotate")
    rot.rotation_type = "X_AXIS"
    rot.inputs["Angle"].default_value = math.radians(NORMAL_TILT)
    # La cámara de Blender mira hacia -Z: la normal que mira a la cámara tiene z positivo... salvo que Cycles use
    # +Z hacia adelante; se corrige abajo según NORMAL_FLIP.
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    mx = nt.nodes.new("ShaderNodeMath")
    mx.operation = "MULTIPLY"
    mx.inputs[1].default_value = NORMAL_FLIP[0]
    my = nt.nodes.new("ShaderNodeMath")
    my.operation = "MULTIPLY"
    my.inputs[1].default_value = NORMAL_FLIP[1]
    mz = nt.nodes.new("ShaderNodeMath")
    mz.operation = "MULTIPLY"
    mz.inputs[1].default_value = NORMAL_FLIP[2]
    half = nt.nodes.new("ShaderNodeVectorMath")
    half.operation = "MULTIPLY_ADD"
    half.inputs[1].default_value = (0.5, 0.5, 0.5)
    half.inputs[2].default_value = (0.5, 0.5, 0.5)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    L = nt.links.new
    L(geo.outputs["Normal"], vt.inputs["Vector"])
    L(vt.outputs["Vector"], sep.inputs[0])
    L(sep.outputs[0], mx.inputs[0])
    L(sep.outputs[1], my.inputs[0])
    L(sep.outputs[2], mz.inputs[0])
    L(mx.outputs[0], comb.inputs[0])
    L(my.outputs[0], comb.inputs[1])
    L(mz.outputs[0], comb.inputs[2])
    L(comb.outputs[0], rot.inputs["Vector"])
    L(rot.outputs["Vector"], half.inputs[0])
    L(half.outputs[0], em.inputs["Color"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


NORMAL_TILT = -22.5
NORMAL_FLIP = (1.0, 1.0, -1.0)  # Cycles da la normal en cámara con +Z hacia adelante (lejos de la cámara)


def box(root, name, x0, y0, z0, x1, y1, z1, material, bevel=0.0, front_drop=0.0):
    """Caja entre dos esquinas (en tiles). front_drop: el borde de abajo del frente sale hacia adelante (tablas)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    v = [bm.verts.new(p) for p in [
        (x0, y0 - front_drop, z0), (x1, y0 - front_drop, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]]
    for f in [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (3, 2, 1, 0), (4, 5, 6, 7)]:
        bm.faces.new([v[i] for i in f])
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(material)
    ob.parent = root
    bpy.context.scene.collection.objects.link(ob)
    if bevel > 0:
        md = ob.modifiers.new("bisel", "BEVEL")
        md.width = bevel
        md.segments = 1
    return ob


def prism(root, name, cx, cy, z0, z1, radius, sides, material, bevel=0.0):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bot, top = [], []
    for i in range(sides):
        a = math.tau * (i + 0.5) / sides
        bot.append(bm.verts.new((cx + math.cos(a) * radius, cy + math.sin(a) * radius, z0)))
        top.append(bm.verts.new((cx + math.cos(a) * radius, cy + math.sin(a) * radius, z1)))
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new([bot[i], bot[j], top[j], top[i]])
    bm.faces.new(list(reversed(bot)))
    bm.faces.new(top)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(material)
    ob.parent = root
    bpy.context.scene.collection.objects.link(ob)
    if bevel > 0:
        md = ob.modifiers.new("bisel", "BEVEL")
        md.width = bevel
        md.segments = 1
    return ob


def slab(root, name, x0, x1, y0, z0, y1, z1, thick, material, kick=0.0):
    """Placa inclinada (una hilera de tejas): de (y0, z0) abajo a (y1, z1) arriba, con espesor. kick: el borde de
    abajo se levanta hacia afuera (como una teja de verdad), así cada hilera tiene su canto y su sombra."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    d = Vector((0, y1 - y0, z1 - z0)).normalized()
    n = Vector((0, -d.z, d.y)) * thick  # hacia afuera del techo
    pts = []
    nn = n.normalized()
    for k, (y, z) in enumerate([(y0, z0), (y1, z1)]):
        lift = nn * kick if k == 0 else Vector((0, 0, 0))
        for off in (Vector((0, 0, 0)), n):
            pts.append((y + off.y + lift.y, z + off.z + lift.z))
    # 0: abajo-adentro, 1: abajo-afuera, 2: arriba-adentro, 3: arriba-afuera
    v = []
    for x in (x0, x1):
        for (y, z) in pts:
            v.append(bm.verts.new((x, y, z)))
    # v[0..3] en x0, v[4..7] en x1
    for f in [(1, 5, 7, 3), (0, 2, 6, 4), (0, 4, 5, 1), (2, 3, 7, 6), (0, 1, 3, 2), (4, 6, 7, 5)]:
        bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.data.materials.append(material)
    ob.parent = root
    bpy.context.scene.collection.objects.link(ob)
    return ob


def camera_and_sun(sc, root, w_px, h_px, cx, v_center):
    sc.render.resolution_x = w_px
    sc.render.resolution_y = h_px
    cam_data = bpy.data.cameras.new("Camara")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(w_px, h_px) / T
    cam = bpy.data.objects.new("Camara", cam_data)
    sc.collection.objects.link(cam)
    cam.rotation_euler = (math.radians(45.0), 0.0, 0.0)
    view = Vector((0.0, math.sqrt(0.5), -math.sqrt(0.5)))
    # Punto del modelo con altura de pantalla v_center (y + z = v): (cx, 0, v) escalado por la raíz.
    target = Vector((cx, 0.0, v_center * S2))
    cam.location = target - view * 60.0
    sc.camera = cam
    # Sol del estilo LPC: arriba a la izquierda y un poco de frente.
    sun_data = bpy.data.lights.new("Sol", "SUN")
    sun_data.energy = 3.2
    sun_data.angle = math.radians(2.0)
    sun_data.color = (1.0, 0.96, 0.9)
    sun = bpy.data.objects.new("Sol", sun_data)
    sc.collection.objects.link(sun)
    travel = Vector((0.55, 0.75, -0.9)).normalized()
    sun.rotation_euler = (-travel).to_track_quat("Z", "Y").to_euler()


def render(sc, path_color, path_normal):
    sc.view_settings.view_transform = "Standard"
    sc.view_layers[0].material_override = None
    sc.render.filepath = path_color
    bpy.ops.render.render(write_still=True)
    # Normales: sin transformación de color (el valor tal cual en el PNG).
    try:
        sc.view_settings.view_transform = "Raw"
    except TypeError:
        sc.display_settings.display_device = "None"
    sc.view_layers[0].material_override = normal_override()
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.0
    sc.render.filepath = path_normal
    bpy.ops.render.render(write_still=True)


# --- Casa de la aldea (5 tiles de ancho, un piso, madera, techo de tejas, chimenea y maceteros) ---

def casa(colors):
    sc, root = reset()
    rnd = random.Random(7)
    W, D, HW = 5.0, 1.6, 2.0  # ancho, fondo y alto del muro, en tiles
    hx = W / 2.0
    wood = mat("madera", colors["pared"], var=0.05, scale=2.0)
    groove = mat("veta", colors["veta"], var=0.0)
    wood_dark = mat("madera_osc", colors["esquinas"], var=0.15, scale=5.0)
    stone = mat("piedra", colors["piedra"], var=0.2, scale=9.0, kind="brick")
    door_m = mat("puerta", colors["puerta"], var=0.15, scale=7.0)
    frame_m = mat("marco", colors["marco"], var=0.1, scale=4.0)
    door_frame = mat("marco_puerta", colors["marco_puerta"], var=0.12, scale=5.0)
    glass = mat("vidrio", colors["vidrio"], var=0.1, scale=2.0, rough=0.3)
    roof_ms = [mat("teja%d" % i, c, var=0.05, scale=20.0) for i, c in enumerate(colors["tejas"])]
    brick = mat("ladrillo", colors["ladrillo"], var=0.2, scale=14.0, kind="brick")
    planter = mat("macetero", colors["macetero"], var=0.12, scale=5.0)
    leaf = mat("hojas", colors["hojas"], var=0.25, scale=12.0)
    flower = mat("flores", colors["flores"], var=0.15, scale=10.0)
    # Cimiento de piedra y cuerpo.
    box(root, "cimiento", -hx - 0.05, -0.06, 0.0, hx + 0.05, D, 0.22, stone, bevel=0.02)
    box(root, "cuerpo", -hx, 0.0, 0.22, hx, D, HW, wood)
    # Tablas horizontales (cada una sale un poco abajo: una línea de sombra por tabla).
    z = 0.22
    i = 0
    while z < HW - 0.01:
        h = 0.25
        box(root, "tabla%d" % i, -hx, -0.03, z, hx, 0.0, min(HW, z + h), wood, front_drop=0.09)
        box(root, "veta%d" % i, -hx, -0.125, z, hx, -0.03, z + 0.03, groove)
        z += h
        i += 1
    # Esquineros.
    for sx in (-1, 1):
        box(root, "esquina%d" % sx, sx * hx - 0.07, -0.09, 0.22, sx * hx + 0.07, 0.05, HW, wood_dark, bevel=0.01)
    # Puerta con marco, tablas verticales y escalón.
    box(root, "marco_puerta", -0.56, -0.200, 0.22, 0.56, -0.100, 1.86, door_frame, bevel=0.02)
    box(root, "puerta", -0.46, -0.210, 0.22, 0.46, -0.160, 1.76, door_m)
    for k in range(3):
        x = -0.46 + 0.92 * (k + 0.5) / 3.0
        box(root, "listón%d" % k, x - 0.012, -0.225, 0.25, x + 0.012, -0.210, 1.72, door_frame)
    box(root, "travesaño", -0.44, -0.230, 0.95, 0.44, -0.210, 1.02, door_frame)
    box(root, "picaporte", 0.26, -0.250, 0.95, 0.32, -0.220, 1.01, mat("hierro", "#3a3230", var=0.1))
    box(root, "escalón", -0.62, -0.32, 0.0, 0.62, 0.0, 0.12, stone, bevel=0.02)
    # Ventanas con marco, cruz, alféizar y macetero con flores.
    for sx in (-1, 1):
        cx = sx * 1.95
        box(root, "marco_v%d" % sx, cx - 0.42, -0.200, 0.78, cx + 0.42, -0.100, 1.58, frame_m, bevel=0.02)
        box(root, "vidrio%d" % sx, cx - 0.32, -0.210, 0.88, cx + 0.32, -0.160, 1.48, glass)
        box(root, "cruz_h%d" % sx, cx - 0.32, -0.230, 1.16, cx + 0.32, -0.200, 1.2, frame_m)
        box(root, "cruz_v%d" % sx, cx - 0.02, -0.230, 0.88, cx + 0.02, -0.200, 1.48, frame_m)
        box(root, "alféizar%d" % sx, cx - 0.48, -0.280, 0.74, cx + 0.48, -0.100, 0.8, frame_m, bevel=0.01)
        box(root, "macetero%d" % sx, cx - 0.44, -0.400, 0.58, cx + 0.44, -0.160, 0.76, planter, bevel=0.02)
        for k in range(7):
            fx = cx - 0.36 + 0.72 * k / 6.0 + rnd.uniform(-0.03, 0.03)
            prism(root, "hoja%d_%d" % (sx, k), fx, -0.3, 0.74, 0.84 + rnd.uniform(0.0, 0.06), 0.07, 6, leaf)
            if k % 2 == 0:
                prism(root, "flor%d_%d" % (sx, k), fx + 0.03, -0.340, 0.8, 0.9 + rnd.uniform(0.0, 0.05), 0.05, 6, flower)
    # Techo a dos aguas: hileras de tejas que se encaballan, cada teja con su tono.
    OV = 0.19
    slope = math.radians(46.0)  # a 45 grados o más el faldón de atrás no se ve (como en LPC)
    rise = (D / 2.0) * math.tan(slope)
    ridge_y, ridge_z = D / 2.0, HW + rise
    def roof_side(front):
        y_e = -OV if front else D + OV
        z_e = HW - OV * math.tan(slope)
        rows = 6 if front else 2
        for r in range(rows):
            t0 = r / rows
            t1 = min(1.0, (r + 1.25) / rows)
            ya = y_e + (ridge_y - y_e) * t0
            za = z_e + (ridge_z - z_e) * t0
            yb = y_e + (ridge_y - y_e) * t1
            zb = z_e + (ridge_z - z_e) * t1
            x = -hx - OV + (0.0 if r % 2 == 0 else -0.125)
            col = 0
            while x < hx + OV - 0.01:
                x1 = min(hx + OV, x + 0.25)
                x0 = max(-hx - OV, x)
                m = roof_ms[rnd.randrange(len(roof_ms))]
                thick = 0.05 + 0.015 * (r % 2)
                if front:
                    slab(root, "teja_%d_%d" % (r, col), x0 + 0.018, x1 - 0.018, ya, za, yb, zb, thick, m, kick=0.09)
                else:
                    slab(root, "teja_b%d_%d" % (r, col), x0 + 0.008, x1 - 0.008, yb, zb, ya, za, thick, m)
                x = x1
                col += 1
    roof_side(True)
    roof_side(False)
    # Bajo techo oscuro (que no se vea a través) y cumbrera.
    slab(root, "bajo_frente", -hx - OV, hx + OV, -OV + 0.02, HW - OV * math.tan(slope), ridge_y, ridge_z - 0.03, 0.02, wood_dark)
    slab(root, "bajo_fondo", -hx - OV, hx + OV, ridge_y, ridge_z - 0.03, D + OV - 0.02, HW - OV * math.tan(slope), 0.02, wood_dark)
    box(root, "cumbrera", -hx - OV, ridge_y - 0.08, ridge_z - 0.02, hx + OV, ridge_y + 0.08, ridge_z + 0.09, roof_ms[0], bevel=0.02)
    # Chimenea.
    box(root, "chimenea", -1.25, 0.3, HW, -0.8, 0.62, ridge_z - 0.05, brick, bevel=0.01)
    box(root, "chimenea_tapa", -1.3, 0.25, ridge_z - 0.05, -0.75, 0.67, ridge_z + 0.05, stone, bevel=0.01)
    # Farol a la derecha de la puerta.
    box(root, "farol_brazo", 0.66, -0.3, 1.62, 0.86, 0.0, 1.66, mat("hierro2", "#3a3230", var=0.1))
    box(root, "farol", 0.7, -0.32, 1.38, 0.84, -0.2, 1.62, mat("farol", colors["farol"], var=0.1, rough=0.4), bevel=0.01)
    # 5 tiles + aleros = 5,38 tiles: 176 px de ancho. Abajo, el escalón (v = -0.32); arriba, la chimenea.
    v_bottom = -0.375
    h_px = 136
    camera_and_sun(sc, root, 176, h_px, 0.0, v_bottom + h_px / 2.0 / T)
    render(sc, os.path.join(OUT, "casa_crudo.png"), os.path.join(OUT, "casa_normal_crudo.png"))


# --- Tramo de pared de mazmorra con columna ---

def pared(colors):
    sc, root = reset()
    rnd = random.Random(11)
    W, H, DEPTH = 4.0, 3.0, 0.5
    hx = W / 2.0
    stones = [mat("piedra%d" % i, c, var=0.03, scale=2.0) for i, c in enumerate(colors["piedras"])]
    mortar = mat("junta", colors["junta"], var=0.1, scale=4.0)
    cap = mat("remate", colors["remate"], var=0.0)
    col_m = mat("columna", colors["columna"], var=0.1, scale=5.0)
    col_dark = mat("columna_osc", colors["columna_osc"], var=0.1, scale=5.0)
    box(root, "junta", -hx, 0.0, 0.0, hx, DEPTH, H, mortar)
    # Ladrillos en hiladas trabadas (8 x 4 px, como los de las galerías), cada uno un poco distinto: sale más o
    # menos y cambia de tono.
    bh, bw = 0.125, 0.25
    row = 0
    z = 0.0
    while z < H - 0.01:
        x = -hx - (0.125 if row % 2 else 0.0)
        while x < hx - 0.01:
            x0, x1 = max(-hx, x), min(hx, x + bw)
            if x1 - x0 > 0.04:
                out = rnd.uniform(0.01, 0.025)
                box(root, "sillar_%d_%.3f" % (row, x), x0 + 0.014, -out, z + 0.012, x1 - 0.014, 0.0, z + bh - 0.012,
                    stones[rnd.randrange(len(stones))], bevel=0.012)
            x += bw
        z += bh
        row += 1
    # Remate arriba (se ve desde arriba).
    box(root, "remate", -hx, -0.08, H, hx, DEPTH + 0.05, H + 0.12, cap, bevel=0.02)
    # Columna adosada: basa, fuste de ocho caras, collarín, capitel y ábaco.
    cy = -0.42
    box(root, "plinto", -0.5, cy - 0.5, 0.0, 0.5, cy + 0.45, 0.16, col_dark, bevel=0.03)
    box(root, "basa", -0.42, cy - 0.42, 0.16, 0.42, cy + 0.4, 0.32, col_m, bevel=0.04)
    prism(root, "fuste", 0.0, cy, 0.32, 2.45, 0.32, 8, col_m, bevel=0.015)
    for k, zz in enumerate((0.7, 1.4, 2.1)):
        prism(root, "anillo%d" % k, 0.0, cy, zz, zz + 0.05, 0.335, 8, col_dark)
    box(root, "collarín", -0.38, cy - 0.38, 2.45, 0.38, cy + 0.36, 2.55, col_dark, bevel=0.02)
    box(root, "capitel", -0.46, cy - 0.46, 2.55, 0.46, cy + 0.4, 2.78, col_m, bevel=0.05)
    box(root, "ábaco", -0.52, cy - 0.52, 2.78, 0.52, cy + 0.42, 2.9, col_dark, bevel=0.02)
    # Pantalla: de v = -1 (el frente del plinto) a v = 3.62 (el remate).
    w_px, h_px = 136, 152
    v_bottom = -0.95
    camera_and_sun(sc, root, w_px, h_px, 0.0, v_bottom + h_px / 2.0 / T)
    render(sc, os.path.join(OUT, "pared_crudo.png"), os.path.join(OUT, "pared_normal_crudo.png"))


# Colores de partida, sacados de la casa H del juego (beige, techo marrón, chimenea de piedra) y de la pared y la
# columna de las galerías (gris azulado: la luz cálida del piso las vuelve beige). Después, pixelar.js los lleva a la
# paleta exacta del original.
CASA = {
    "pared": "#c0b29c", "esquinas": "#5b4636", "piedra": "#9e998e", "puerta": "#7f4c31", "marco": "#e0f2f3",
    "vidrio": "#484152", "tejas": ["#926943", "#7c5634", "#8a6440"], "ladrillo": "#8c847f", "macetero": "#5b4636",
    "hojas": "#5a8a3a", "flores": "#e0f2f3", "farol": "#f0c060", "marco_puerta": "#603429", "veta": "#726b7e",
}
PARED = {
    "piedras": ["#4b4b60", "#4b4b60", "#565870"], "junta": "#343043", "remate": "#343043",
    "columna": "#a8b3b8", "columna_osc": "#818e97",
}

os.makedirs(OUT, exist_ok=True)
if WHAT in ("casa", "todo"):
    casa(CASA)
if WHAT in ("pared", "todo"):
    pared(PARED)
print("MUESTRA_B listo en", OUT)
