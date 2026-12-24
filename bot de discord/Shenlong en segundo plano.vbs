' Enciende el bot sin ventana. Si se cae o aun no hay internet, lo intenta otra vez a los 30 segundos.
Set sh = CreateObject("WScript.Shell")
sh.CurrentDirectory = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
Do
  r = sh.Run("""C:\Program Files\nodejs\node.exe"" index.js", 0, True)
  If r = 0 Then Exit Do
  WScript.Sleep 30000
Loop