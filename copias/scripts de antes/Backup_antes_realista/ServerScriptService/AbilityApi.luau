--[[
AbilityApi (ModuleScript, solo servidor)
Tabla compartida entre scripts del servidor. KamehamehaServer la rellena con:
  Api.kiBlast(char, dir)                 -> un NPC dispara una ráfaga de ki
  Api.kame(char, segundosDeCarga, getDir)-> un NPC carga y lanza un Kamehameha (espera a que termine)
  Api.damageNumber(pos, cantidad)        -> número de daño flotante para todos
  Api.ready                              -> true cuando KamehamehaServer terminó de cargar
]]
return {}
