' Pilot Nav - avvia il ponte AIS senza finestra (mettere un collegamento in Esecuzione automatica)
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
cartella = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = cartella
sh.Run "pythonw """ & cartella & "\ponte_ais.py""", 0, False
