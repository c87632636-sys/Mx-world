MX WORLD  (Godot 4.7, built from the original Project Stampede Alpha 0.1.5b project)

- Dirt bikes only. All original menus, zones, modes and HUD are kept. Controller supported.
- Name: text is renamed automatically (autoload MXBranding); title/menu/banner art replaced with MX WORLD
  versions in PROJECT_STAMPEDE_FILES/MX_WORLD/logos/.

GARAGE (autoload MXGarage, PROJECT_STAMPEDE_FILES/MX_WORLD/mx_garage.gd)
- Money + levels: events pay cash and XP; levels give cash and free bikes (Enduro at level 5, Legend at level 15).
- Machine Select: cycle bikes with Up/Down. B (pad Y) buys, T (pad Back) opens tuning. Any bike can be
  test-ridden before buying: just press Confirm.
- 7 bikes with different prices, level requirements and specs (edit the BIKES table in mx_garage.gd).
- Tuning: engine, top speed, handling, brakes/grip, weight (levels 0-5, each costs money, saved per bike).
- Save file: user://mx_world_save.json

FREEPLAY
- On the main menu press F (pad Y) to switch FREEPLAY on, then pick any track in Zone Explorer.
  You ride it alone: no opponents, endless laps. Jump and trick (stunt button) to earn money and XP:
  air time, flips, spins and stunts score; landing cleanly banks the points, combos multiply them.

Tested on Linux (Godot 4.7.2, Compatibility renderer): menus, shop, buying, tuning, freeplay start, trick scoring.
Not tested: Windows, controller buttons, the new bike models (pending).

UBER MODE + PARTY (mx_uber.gd, mx_party.gd)
- Main menu: U = Uber mode on/off, P = Party panel. Then pick any track in Zone Explorer: it becomes your city
  (shacks and crates are scattered along the track; no opponents).
- Drive to the glowing yellow pickup (stop inside the ring), then to the green drop-off before the timer runs out.
  Fares pay cash + XP; bumpy rides (wrecks) halve the fare.
- Party (up to 4): P on the main menu, H = host, J = join by address (type it and press Enter), S = start.
  Everyone gets the same city and the same fares; the first to finish each fare gets a 50% bonus.
  No router setup needed: use a playit.gg UDP tunnel to port 24565 (host only), Tailscale/ZeroTier, or the same Wi-Fi.
  Hosting also tries UPnP to open the router port automatically.
- Steam friends invites are NOT included (needs the GodotSteam add-on, a Steam app ID and the Steam client).
- Tested: single machine only (host + client connect, roster, start). Internet play untested.


---- UPDATE: menu entries ----
Main menu now has real entries: THE FESTIVAL, FREEPLAY, UBER MODE, CITY AND PUMP TRACK, PARTY, AFTER-PARTY, OPTIONS, QUIT.
FREEPLAY and UBER MODE open the zone explorer: pick a track and ride it (Uber runs on the original tracks).
CITY AND PUMP TRACK is the separate city scene. PARTY opens the host/join panel.
Vehicle select: Up/Down (or Left/Right) = CHANGE VEHICLE through all bikes (each a different colour); BUY BIKE and TUNE BIKE are buttons on the right (B / T still work).
Start scene is now MX_WORLD/mx_main.tscn (fixes the editor "GarageScene_BACKUP.tscn does not exist" error).

---- UPDATE: FREEPLAY is now an open world ----
FREEPLAY on the main menu -> pick a bike -> Confirm loads a big hilly open world (trails, jumps, rollers, shacks, trees). Tricks pay money/XP. Esc = menu, Tab = respawn.

---- UPDATE: FREEPLAY = downtown city + wheelies ----
FREEPLAY loads a downtown city built from the Quaternius Downtown City MegaKit (CC0, MX_WORLD/city_kit): streets, sidewalks, buildings, ramps.
WHEELIE: hold Q (keyboard) or LB (controller) while moving. Long wheelies pay money/XP.
Drop your own models (.glb/.gltf/.fbx/.obj) into MX_WORLD/drop_in/ - they appear next to the start.
To make the city bigger/smaller change LOTS in MX_WORLD/mx_downtown.gd.

City update: bigger irregular layout (LOTS=9 in mx_downtown.gd), parks, street lights/benches/bins/trees (MX_WORLD/props), random street ramps removed. Note: your Steel_Trash_Can.fbx file is damaged (cut off) so bins are simple built-in cylinders.

---- UPDATE: OPEN WORLD ----
Main menu: THE FESTIVAL (original game), PLAY - OPEN WORLD, PARTY, OPTIONS, QUIT.
PLAY drops you straight into a huge streamed downtown city (about 3.4 km across; it builds around you as you ride).
Events are marked with coloured beams and on the minimap: SPRINT and CIRCUIT races against a rival, SPEED TRAP, WHEELIE challenge. Ride into a marker to start. Each pays money/XP.
Keys in the world: Q/LB wheelie, H/X stunt, TAB respawn, E cancel event, V garage (pick/buy/tune a bike), ESC menu.
