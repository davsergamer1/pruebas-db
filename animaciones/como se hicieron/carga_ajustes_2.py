import bpy, math
from mathutils import Vector, Quaternion
sc=bpy.data.scenes["Carga de ki"]; bpy.context.window_manager.windows[0].scene=sc
ob=lambda n:[o for o in sc.objects if o.name.split(".")[0]==n][0]
A=ob("Armature"); B=A.pose.bones; mw=A.matrix_world.to_3x3()
def curvas(o):
    a=o.animation_data
    for l in a.action.layers:
        for st in l.strips:
            cb=st.channelbag(a.action_slot)
            if cb: yield from cb.fcurves
def pon(o,ruta,cambios):  # {cuadro:(x,y,z)} None = igual
    for c in curvas(o):
        if c.data_path!=ruta: continue
        for k in c.keyframe_points:
            v=cambios.get(round(k.co.x))
            if v and v[c.array_index] is not None:
                k.co.y=v[c.array_index]
        c.update()
pon(ob("Mano derecha"),"location",{110:(0.95,None,None)}); pon(ob("Mano izquierda"),"location",{110:(-0.95,None,None)}); print("ok")