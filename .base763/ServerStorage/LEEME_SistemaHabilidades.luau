--[[
SISTEMA DE HABILIDADES, CONTROLES, COMBOS Y PROGRESIÓN  —  guía rápida
(este módulo no se ejecuta: es solo documentación)

MÓDULOS NUEVOS
  ReplicatedStorage.SkillsConfig        Fuente única: ranuras, catálogo (categoría y nivel), equipo por defecto,
                                        acciones y controles por defecto, perfiles, teclas permitidas, combos
                                        (variantes), niveles, maestría. La usan cliente y servidor.
  ServerScriptService.PlayerData        Datos guardados por jugador (DataStore "DBSkills_v1", esquema v1):
                                        xp, desbloqueos, equipo, maestría, controles, preferencias del HUD.
  StarterPlayerScripts.Kamehameha.Controls   Entrada única teclado / mando / táctil -> acciones lógicas.
  StarterPlayerScripts.Kamehameha.Combos     Reconoce doble pulsación, modificador y secuencias.
  StarterPlayerScripts.Kamehameha.MenuPages  Páginas CONTROLES y PROGRESO del menú.
  StarterPlayerScripts.Kamehameha.Poses      Poses del cuerpo de las habilidades.
  StarterPlayerScripts.Kamehameha.GenericSkills  Técnicas genéricas (rayo, esfera, embestida, dash, barrera), golpe y guardia.

EVENTOS REMOTOS NUEVOS (ReplicatedStorage.KamehamehaRemotes)
  SetLoadout        cliente -> servidor   equipo deseado {[ranura] = id}; el servidor lo limpia y lo guarda
  RequestSkillData  cliente -> servidor   pide sus datos al entrar
  SkillData         servidor -> cliente   {unlocked, equipped, level, xp, xpCur, xpNext, mastery, controls, prefs}
  UpdateControls    cliente -> servidor   (controles, preferencias) para guardar; se vuelven a validar
  UseVariant        cliente -> servidor   (idVariante, mirada) combo reconocido; el servidor decide
  UseSkill          cliente -> servidor   (id, mirada) técnica genérica; el servidor lee sus números de SkillsConfig
  SkillFx           servidor -> todos     (personaje, id, origen, destino, extra) efectos de técnicas genéricas y golpes
  Melee / Guard     cliente -> servidor   golpe básico (cadena de 3) / guardia (reduce el daño recibido al 35 %)
  Notice            servidor -> cliente   ahora también "levelup", "mastery", "variantfail", "notequipped"

REGLAS QUE VALIDA EL SERVIDOR EN CADA USO
  la técnica existe, está desbloqueada y equipada · ki suficiente · cooldown terminado · personaje vivo y
  sin estar cargando otra cosa · frecuencia de solicitudes · dirección de disparo razonable ·
  para combos: maestría requerida y, en secuencias, que la primera técnica se usó de verdad hace poco.
  El cliente nunca envía daño, coste ni cooldown.

CÓMO AÑADIR UNA TÉCNICA GENÉRICA (sin tocar código)
  1. SkillsConfig.skills: id = {category, level, kind = "beam"|"blast"|"rush"|"dash"|"barrier"|"strike"|"counter"|"regen"|"slowfall"|"nova", ki, cooldown, damage, range...}
     (strike admite hits, launch, throw, stun, interrupt, airOnly; nova admite healthCost)
  2. Abilities.lua: add(id, nombre, categoría, color, descripción, cómo usarla)
  Ya aparece en el catálogo, se puede equipar, el servidor la valida y tiene efectos y pose.
CÓMO AÑADIR UNA TRANSFORMACIÓN (sin tocar código)
  1. SkillsConfig.skills: id = {category = "transformaciones", level = N}
  2. SkillsConfig.forms: id = {minKi, kiPerSec, damage, speed, color, hair}
  3. Abilities.lua: add(...) y, si quieres, su texto corto en Abilities.shortName

CÓMO AÑADIR UNA TÉCNICA CON LÓGICA PROPIA (como el Kamehameha)
  1. SkillsConfig.skills: id, categoría y nivel que la desbloquea.
  2. Abilities.lua: su ficha (nombre, descripción, cómo usarla, color).
  3. KamehamehaConfig: sus números de balance.
  4. KamehamehaServer: su remote con PlayerData.isEquipped + ki + cooldown, y useSkill() para la maestría.
  5. Combat.lua / Techniques.lua: qué hace el cliente al pulsarla y sus efectos.
CÓMO AÑADIR UN COMBO
  SkillsConfig.variants + variantOrder (trigger "double" | "modifier" | "sequence") y su rama en el
  manejador de UseVariant del servidor.

PRUEBAS EN STUDIO (barra de comandos, con el juego en Play)
  Servidor:  game.Players.TU_NOMBRE:SetAttribute("Dev", "xp 500")
             game.Players.TU_NOMBRE:SetAttribute("Dev", "mastery kiblast 6")
             game.Players.TU_NOMBRE:SetAttribute("Dev", "dump")   -- luego lee el atributo "DevOut"
             game.Players.TU_NOMBRE:SetAttribute("Dev", "hit 20")      -- 20 de daño a ti (prueba guardia / barrera)
             game.Players.TU_NOMBRE:SetAttribute("Dev", "hitfrom 20")  -- 20 de daño desde el NPC más cercano (prueba el contraataque)
             game.Players.TU_NOMBRE:SetAttribute("Dev", "roundtrip")   -- guarda y recarga en memoria y compara
  Cliente:   game.Players.LocalPlayer:SetAttribute("DevDevice", "gamepad")  -- o "touch", "keyboard", ""
             game.Players.LocalPlayer.Character:SetAttribute("PoseDebug", "sword@0.25")
  SkillsConfig.UNLOCK_ALL_IN_STUDIO = true hace que en Studio todo venga desbloqueado (en el juego
  publicado siempre manda el nivel). Ponlo en false para probar la progresión real.
  Para probar el guardado: Game Settings > Security > Enable Studio Access to API Services.

LISTA DE PRUEBA
  [ ] M abre/cierra; pestañas Técnicas / Controles / Progreso
  [ ] equipar en una ranura actualiza la barra; lo bloqueado no se puede equipar
  [ ] Controles: cambiar una tecla -> la barra y la tecla real cambian; tecla repetida -> pide decidir
  [ ] perfiles y "Restaurar predeterminados"
  [ ] combos: doble toque a Ráfaga, [Alt]+Kamehameha, [Alt]+Teletransporte, Imagen Residual -> Espada
  [ ] desactivar combos: las ranuras vuelven a comportarse como siempre
  [ ] subir de nivel desbloquea y equipa; la maestría sube con el uso
  [ ] buscador y filtro del catálogo; perfiles propios con nombre; "Mover barra y botones"
  [ ] clic izquierdo golpea (cadena de 3), clic derecho mantiene la guardia
  [ ] técnicas genéricas y transformaciones nuevas (Masenko, Galick Gun, Big Bang, SSJ2... Ultra Instinto)
  [ ] salir y volver a entrar conserva equipo, controles y progreso (juego publicado o API de Studio activada)
]]
return nil
