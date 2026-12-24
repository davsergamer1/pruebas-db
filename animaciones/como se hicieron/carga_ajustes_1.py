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
# 1. puños juntos delante del pecho: los hombros se cierran
def loc(b,o): return tuple(A.data.bones[b].matrix_local.to_3x3().inverted() @ (mw.inverted() @ Vector((o[0],-o[2],o[1]))))
R,L='pose.bones["RightUpperArm"].location','pose.bones["LeftUpperArm"].location'
pon(A,R,{6:loc("RightUpperArm",(-.12,-.02,-.1)),12:loc("RightUpperArm",(-.38,-.08,-.25)),17:loc("RightUpperArm",(-.42,-.02,-.2))})
pon(A,L,{6:loc("LeftUpperArm",(.12,-.02,-.1)),12:loc("LeftUpperArm",(.38,-.08,-.25)),17:loc("LeftUpperArm",(.42,-.02,-.2))})
# 2. en la cintura los puños entran y los codos quedan afuera
for n,sg in (("Mano derecha",1),("Mano izquierda",-1)):
    o=ob(n)
    ch={}
    for c in curvas(o):
        if c.data_path=="location" and c.array_index==0:
            for k in c.keyframe_points:
                f=round(k.co.x)
                if 24<=f<=110 or f==144: ch[f]=(sg*(abs(k.co.y)-0.35 if abs(k.co.y)>1.3 else abs(k.co.y)),None,None)
                elif 111<=f<=140: ch[f]=(sg*(abs(k.co.y)-0.3),None,None)
    pon(o,"location",ch)
# 3. golpe: aguanta un instante y cae de una, con rebote
for o in (A,ob("Mano derecha"),ob("Mano izquierda")):
    for c in curvas(o):
        for k in c.keyframe_points:
            if round(k.co.x) in (17,110): k.interpolation="CUBIC"; k.easing="EASE_IN_OUT"
        c.update()
print("ajustado")