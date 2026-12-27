# Silicone Dreams

*Silicon thinks. Silicone feels.*

A first-person immersive sim set inside unfinished computer renders from 1993. You are the camera. You have no shadow, no reflection, and as of this evening one hand.

![Title](docs/screens/title.jpg)

**Playtest 1** contains the hub, **Hotel Radiosity**, and Level One, Section 1 of 6: **The Colonnade of Hours**. It plays from the title screen, into the picture, and back to the hotel.

| | |
|---|---|
| ![Hotel Radiosity](docs/screens/hotel.jpg) | ![The Colonnade of Hours](docs/screens/colonnade.jpg) |
| ![Tocks](docs/screens/tocks.jpg) | ![Something in the floor](docs/screens/under.jpg) |

## Play it

**From source.** Install [Godot 4.8](https://godotengine.org/download) (standard build, not .NET), open `project.godot`, let it import, then press F5. The first import compresses the light maps and textures and takes several minutes. It only happens once.

**As a build.** With Godot's export templates installed:

```bash
mkdir -p builds/windows builds/linux
godot --headless --path . --export-release "Windows" builds/windows/SiliconeDreams.exe
```

It needs a graphics card with Vulkan (or Direct3D 12). There are mirror, shadow and render-scale settings under Preferences.

## Controls

| | |
|---|---|
| W A S D, Shift, Space | walk, run, jump (hold at a ledge to climb) |
| Ctrl or C, Q / T | crouch, lean |
| E | use, pick up, put down |
| Left button | throw, fire |
| Right button | see where a ray will go; take hold of a dial with the Gizmo |
| Wheel or 1 2 3 | change tools; with the Gizmo holding something, change its size |
| R | reload; hold and move the mouse to turn what you are holding |
| F, Z | torch, zoom |
| Tab, Esc | journal, pause |
| F5, F9 | quick save, quick load |

A gamepad works for most things.

## How the world works

- **A shadow needs something to fall on.** So where there is a shadow, there is a floor. Move the sun and the floor moves with it. Shine a torch on it and it is gone.
- **Time stops and starts.** While it is stopped, damage is owed, and dropped things hang where you left them. When it starts, everything is paid at once. After that, time ticks in step with the music.
- **Some things are switched off for cameras.** They can be seen in polished marble and nowhere else, and only a ray that has already bounced can touch them.
- **The hotel has breakers.** Textures, radiosity, smoothing, gravity, guests.

There are two ways to finish the Colonnade, two ways into the back office, and more than one thing worth finding that nobody will mention.

## For whoever is testing

The things most worth knowing:

1. Did you understand the sundial and the shadow-floor without help? Where did you get stuck?
2. Were the clocks fair? Could you read them before they hit you?
3. Did you notice the thing in the floor before anybody told you about it?
4. The last stand is twelve strokes, about fifty seconds. Too long, too short, too easy?
5. Which ending did you get, and did you know there was another?
6. Frame rate, and which graphics card.

`docs/GDD.md` has the design for the whole of Level One. **It gives away everything.**

## How it is made

Nothing here was downloaded as a finished asset, apart from the typefaces and NASA's photographs of the Earth. The voices come from a speech synthesiser trained on real readers, who are credited. The scripts that make everything are in the repository:

| | |
|---|---|
| `art_src/textures` | stone, wood, terrazzo, carpet and interface textures (numpy) |
| `art_src/blender` | every model, plus the radiosity bake (Blender 4.5 LTS) |
| `art_src/audio` | effects, music, ambience and voices |
| `tools/scenes` | assembles the levels from those parts |
| `tools/build.sh` | `settings`, `materials`, `models`, `import`, `scenes` or `all` |
| `tools/tests` | see below |

```bash
tools/test.sh res://tools/tests/play_area1.gd
```

plays Section 1 from start to finish with the real controls. Add `quiet` for the other ending. `play_hub.gd` does the same for the hotel, and `audit_collision.gd` checks that what stops you is what you can see.

Credits and licences are in [CREDITS.md](CREDITS.md).
