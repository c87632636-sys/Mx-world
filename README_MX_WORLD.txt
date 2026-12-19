MX WORLD  (Godot 4.4+/4.7, built from the original Project Stampede Alpha 0.1.5b project)

- Dirt bikes only (Kabuto MX500); all other vehicles are filtered out of menus and spawns.
- All original menus, zones, modes, HUD and progression are kept. Controller supported (original input map).
- Name changes: text is renamed automatically (autoload MXBranding); title/menu logo images are replaced
  with MX WORLD versions in PROJECT_STAMPEDE_FILES/MX_WORLD/logos/ (swap the PNGs to restyle).
- Riders and pedestrians get a black cartoon outline (width: OUTLINE_WIDTH in MX_WORLD/mx_branding.gd).
- The generated free-roam world has been removed; play the original maps via Zone Explorer.
- Add-ons: Windows DLLs for Terrain3D/GodotIK are in addons/. DebugDraw3D is a stub on Linux.
Tested on Linux (Godot 4.7.2, Compatibility renderer): title, menu, machine select, event + HUD. Windows/Vulkan not tested.
