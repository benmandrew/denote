#set page(width: auto, height: auto)
$ a compose b $

$ a #html.elem("mrow", attrs: (intent: "compose($a,$b)"))[$a compose b$] $

$ #html.elem("mo", attrs: (intent: "x"))[+] $

#context [target: #target()]
