# Prepara el Shenlong que YA está abierto en Blender (5.x). No borra ni importa nada.
# Crea una copia de trabajo completa (mallas + esqueleto + animación) y oculta el original.
import bpy
from mathutils import Vector

ORIGINAL, TRABAJO, ESTUDIO = '00 - ORIGINAL (no tocar)', '01 - TRABAJO', '02 - CAMARA Y LUCES'
escena = bpy.context.scene

# --- comprobaciones: todo lo que puede fallar va antes de cambiar nada
if bpy.context.mode != 'OBJECT':
    raise RuntimeError('Pasa a Modo Objeto (Tab) y vuelve a ejecutar.')
if any(n in bpy.data.collections for n in (ORIGINAL, TRABAJO, ESTUDIO)):
    raise RuntimeError('Este archivo ya está preparado; no hago una segunda copia.')
rigs = [o for o in escena.objects if o.type == 'ARMATURE']
if len(rigs) != 1:
    raise RuntimeError(f'Esperaba 1 esqueleto en la escena y hay {len(rigs)}.')
raiz = rigs[0]
while raiz.parent:
    raiz = raiz.parent
originales = [raiz, *raiz.children_recursive]
if not any(o.type == 'MESH' for o in originales):
    raise RuntimeError('No encuentro las mallas del dragón junto al esqueleto.')

def coleccion(nombre):
    c = bpy.data.collections.new(nombre)
    escena.collection.children.link(c)
    return c
col_orig, col_trab, col_est = map(coleccion, (ORIGINAL, TRABAJO, ESTUDIO))

# --- copia completa, con datos y animación propios
copia = {}
for o in originales:
    n = o.copy()
    if o.data:
        n.data = o.data.copy()
    if n.animation_data and n.animation_data.action:
        ranura = n.animation_data.action_slot
        ident = ranura.identifier if ranura else None
        n.animation_data.action = n.animation_data.action.copy()
        if ident:
            n.animation_data.action_slot = n.animation_data.action.slots[ident]
    n.name = 'TRABAJO ' + o.name
    col_trab.objects.link(n)
    copia[o] = n
for o, n in copia.items():
    if o.parent in copia:
        n.parent = copia[o.parent]
        n.matrix_parent_inverse = o.matrix_parent_inverse.copy()
    for m in n.modifiers:
        if m.type == 'ARMATURE' and m.object in copia:
            m.object = copia[m.object]

# --- el original queda guardado y oculto
for o in originales:
    for c in list(o.users_collection):
        c.objects.unlink(o)
    col_orig.objects.link(o)
col_orig.hide_viewport = col_orig.hide_render = True
bpy.context.view_layer.update()

# --- medidas (con la pose aplicada)
dg = bpy.context.evaluated_depsgraph_get()
mallas = [n for n in copia.values() if n.type == 'MESH']
pts = [n.matrix_world @ Vector(p) for n in mallas for p in n.evaluated_get(dg).bound_box]
mn = Vector(min(p[i] for p in pts) for i in range(3))
mx = Vector(max(p[i] for p in pts) for i in range(3))
centro, largo = (mn + mx) / 2, (mx - mn).length

# --- cámara y luces proporcionales al modelo
def mirar(o, desde):
    o.location = centro + Vector(desde).normalized() * largo * 1.5
    o.rotation_euler = (centro - o.location).to_track_quat('-Z', 'Y').to_euler()
    col_est.objects.link(o)
cam = bpy.data.objects.new('Camara Shenlong', bpy.data.cameras.new('Camara Shenlong'))
cam.data.type, cam.data.ortho_scale = 'ORTHO', largo * 1.05
mirar(cam, (1, -0.6, 0.35))
escena.camera = cam
for nombre, desde, fuerza in (('Principal', (1, -1, 1), 22), ('Relleno', (1, 1, .3), 9), ('Contraluz', (-1, .3, 1), 18)):
    luz = bpy.data.lights.new(nombre, 'AREA')
    luz.energy, luz.size = fuerza * largo ** 2, largo * .5
    mirar(bpy.data.objects.new('Luz ' + nombre, luz), desde)
motores = [e.identifier for e in escena.render.bl_rna.properties['engine'].enum_items]
escena.render.engine = next((e for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT') if e in motores), escena.render.engine)
escena.render.resolution_x, escena.render.resolution_y = 1400, 1000

bpy.ops.object.select_all(action='DESELECT')
rig = copia[rigs[0]]
rig.select_set(True)
bpy.context.view_layer.objects.active = rig

print('\n--- SHENLONG LISTO ---')
for n in mallas:
    n.data.calc_loop_triangles()
    t = len(n.data.loop_triangles)
    print(f'{n.name}: {t:,} triángulos' + ('  <- pasa de 20.000 (límite de Roblox)' if t > 20000 else ''))
print('Edita solo la colección:', TRABAJO, '| Guarda con otro nombre: Archivo > Guardar como')
