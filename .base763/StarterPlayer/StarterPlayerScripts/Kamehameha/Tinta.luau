-- Las piezas viven en ReplicatedFirst.Tinta: así la pantalla de carga puede usarlas antes de que llegue el resto
return require(game:GetService("ReplicatedFirst"):WaitForChild("Tinta"))
