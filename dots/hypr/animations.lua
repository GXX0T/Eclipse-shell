hl.curve("eclipseExpressiveFast",   { type = "bezier", points = { {0.38, 1.48}, {0.22, 0.96} } })
hl.curve("eclipseExpressiveSlow",   { type = "bezier", points = { {0.36, 1.22}, {0.30, 0.99} } })
hl.curve("eclipseEmphasizedDecel",  { type = "bezier", points = { {0.05, 0.70}, {0.10, 1.00} } })
hl.curve("eclipseEmphasizedAccel",  { type = "bezier", points = { {0.30, 0.00}, {0.80, 0.15} } })
hl.curve("eclipseStandardDecel",    { type = "bezier", points = { {0.00, 0.00}, {0.00, 1.00} } })

hl.animation({ leaf = "global",           enabled = true, speed = 10,  bezier = "eclipseStandardDecel" })
hl.animation({ leaf = "border",           enabled = true, speed = 8,   bezier = "eclipseEmphasizedDecel" })

hl.animation({ leaf = "windows",          enabled = true, speed = 4.2, bezier = "eclipseExpressiveSlow",  style = "popin 86%" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 3.8, bezier = "eclipseExpressiveFast",  style = "popin 86%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 2.8, bezier = "eclipseEmphasizedAccel", style = "popin 90%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 4.0, bezier = "eclipseExpressiveSlow" })

hl.animation({ leaf = "fadeIn",           enabled = true, speed = 3.0, bezier = "eclipseEmphasizedDecel" })
hl.animation({ leaf = "fadeOut",          enabled = true, speed = 2.6, bezier = "eclipseEmphasizedAccel" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3.0, bezier = "eclipseStandardDecel" })

hl.animation({ leaf = "layers",           enabled = true, speed = 3.8, bezier = "eclipseExpressiveFast",  style = "popin 92%" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 3.6, bezier = "eclipseExpressiveFast",  style = "popin 92%" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 2.8, bezier = "eclipseEmphasizedAccel", style = "popin 94%" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 2.5, bezier = "eclipseEmphasizedDecel" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 2.0, bezier = "eclipseEmphasizedAccel" })

hl.animation({ leaf = "workspaces",       enabled = true, speed = 4.6, bezier = "eclipseExpressiveSlow",  style = "slidefade 18%" })
hl.animation({ leaf = "workspacesIn",     enabled = true, speed = 4.6, bezier = "eclipseExpressiveSlow",  style = "slidefade 18%" })
hl.animation({ leaf = "workspacesOut",    enabled = true, speed = 4.6, bezier = "eclipseExpressiveSlow",  style = "slidefade 18%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4.6, bezier = "eclipseExpressiveSlow",  style = "slidefadevert 14%" })
hl.animation({ leaf = "zoomFactor",       enabled = true, speed = 5.5, bezier = "eclipseExpressiveFast" })
