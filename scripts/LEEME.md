# Scripts

- **juego principal**: código del juego.
  - ServerScriptService: lo que manda el servidor (daño, guardado, comandos de admin).
  - ReplicatedStorage: datos compartidos (habilidades, razas, personaje).
  - StarterPlayer: lo que ve cada jugador. En Kamehameha están los poderes, auras, poses e interfaz.
  - ServerStorage: talleres que construyen modelos.
- **creador de personaje**: código del creador.

Terminación: .server.luau (servidor), .client.luau (jugador), .luau (módulo).

Se sacan del .rbxl con herramientas/sacar_scripts.js; editar aquí no cambia el juego.
