# SILICONE DREAMS — Game Design Document

> *Silicon thinks. Silicone feels.*

First-person immersive sim / shooter. Godot 4.8, Blender 4.5 LTS. Look: a 2003-era
Source-style game built *inside* early-90s raytraced art.

---

## 1. The idea everything hangs from

The reference images are single-frame renders. Each world was computed once, from one
camera, for one frame, and nobody has been inside since. **Silicone Dreams asks what
happens on frame two.**

* **You are the camera.** Not a person holding one. You have no reflection and cast no
  shadow, and in a world made of mirror floors that is the first thing that feels wrong.
* **Your reflection is loose.** It got away. You keep finding it in floors and mirrors,
  standing where you should be.
* **You are assembling someone.** The hub is a hotel built around an empty plinth. Every
  level brings back one organ. Level One brings back the **Brain**.

### Art direction in one rule

| Place | Rendered with | Feels |
|---|---|---|
| **Hub — Hotel Radiosity** | *Radiosity*: baked soft light, colour bleeding between walls | warm, safe, a bit too kind |
| **Level One** | *Raytracing*: one hard light, perfect mirrors, black shadows | cold, exact, watching |

This is a rendering decision, a lighting pipeline and a story beat at once. Beauty comes
from geometry, materials and light. Post-processing is limited to tonemapping, ambient
occlusion and a faint glow on things that are actually bright.

### World rules (every system obeys these)

1. **A floor exists wherever a shadow falls.** Shadows need something to fall on.
2. **Light destroys shadow-floor.** Including your own torch.
3. **Nothing can happen to a thing that is between ticks.** Damage is owed, then paid.
4. **Some objects are switched off for cameras only** ("Visible to Camera: OFF"). You can
   see them in mirrors, and only a *bounced* ray can touch them.
5. **Matter arrives by being rendered:** wireframe → flat → textured. It dies the other way.

---

## 2. Level One — *Room 1: "Untitled"* (all six sections)

One continuous space. Each reference image is a full section, entered from a **postcard
point**: the exact camera of the original picture, recovered by solving its perspective.
A hotel door stands at the end of every section, so the hub is always one door away.

```
 HOTEL ─ Room 1 ─ bed ─ monitor
                          │
  ┌───────────────────────▼─────────────────────┐
  │ 1  THE COLONNADE OF HOURS   (image 1)  TIME  │◄─ door to hotel
  └───────────────────────┬─────────────────────┘
        infinite arcade   │  (stops being infinite)
  ┌───────────────────────▼─────────────────────┐
  │ 2  THE CROSSING             (image 3)  FATE  │◄─ door to hotel
  └───────────────────────┬─────────────────────┘
        stairs into Earth │
  ┌───────────────────────▼─────────────────────┐
  │ 3  TEMPLE OF THE PERSONAL COMPUTER (4) MEMORY│◄─ door to hotel
  └───────────────────────┬─────────────────────┘
        through the screen│
  ┌───────────────────────▼─────────────────────┐
  │ 4  THE HALL OF FACES        (image 5)  SELF  │◄─ door to hotel
  └───────────────────────┬─────────────────────┘
        up a throat       │
  ┌───────────────────────▼─────────────────────┐
  │ 5  THE ACCESS MACHINE       (image 2)  LABOUR│◄─ door to hotel
  └───────────────────────┬─────────────────────┘
        behind the eye    │
  ┌───────────────────────▼─────────────────────┐
  │ 6  THE BRAIN                (image 6)  MIND  │──► returned to hotel
  └─────────────────────────────────────────────┘
```

### Per-image breakdown

**Image 1 → Section 1, The Colonnade of Hours — TIME** *(this milestone, §4)*
Checker slabs of solid marble cubes, rose-granite hoops, longcase clock, hourglass, gold
sundial, infinite arcade, Earth below. *Read closely:* the sundial says five, the clock
says twelve, and the hourglass has run out. Three timepieces, three answers.

**Image 3 → Section 2, The Crossing — FATE**
Stone sun-face, leaning rune-clock with a bite out of it, marble stairs climbing to a
globe, broken column, loose gold keys, nebula one side and crescent moon the other.
*Expansion:* Sun and Clock are rival oracles who each lie in one fixed way. The keys are a
pair of living things that must be caught. The globe can be spun with the Gizmo and where
it stops is where the stairs lead. The moon's phase sets gravity. *Enemies:* **Coronas**
(the sun's tongues of flame, detached and hunting), **Runes** (glyphs that rewrite what an
object is).

**Image 4 → Section 3, Temple of the Personal Computer — MEMORY**
Corinthian canopy, ivy, beige PC with Venus on the CRT, potted palms, checked carpet
curling at the step, lavender sky, pink mesa, polished white plain.
*Expansion:* a working computer you must actually use. Venus is awake and only exists at
640×480. The carpet is alive and its curl is its head; it unrolls paths if you are kind to
it. *Enemies:* **Potted** (palms on casters that only move when off-screen), **Ivy** (grows
along columns toward sound).

**Image 5 → Section 4, The Hall of Faces — SELF**
Red cathedral, ceilings that pour into columns, star skylights, stacked primary-colour
rings, four green faces per column, striped glass blocks in shallow metallic water.
*Expansion:* stealth by identity. You have no face, so you can borrow one, and it has
opinions. Columns rotate like totems to aim their gaze. Striped glass splits the Raytracer
into colours. *Enemies:* **Masks** (detached faces wearing the last voice they heard),
**Totems** (columns that unstack and roll as rings).

**Image 2 → Section 5, The Access Machine — LABOUR**
Chrome wasp-waisted body, eye monitor with a pixel heart, two brain monitors on colour
bars, lattice mast with a star on it, bronze arms sliding on green rails, crystal bulbs,
teal cubes topped with spreadsheets, a Gantt chart, bar graph, telephone, tiny silhouette
businessmen, one dangling from a claw, pocket watch, cream-gold vortex.
*Expansion:* it schedules everything in the dream. Its spreadsheets are live: change a
cell and gravity changes. Gantt bars are platforms, bar graphs are lifts, the phone calls
other sections. *Enemies:* **Silhouettes** (flat men who vanish edge-on), **the Arms**.

**Image 6 → Section 6, The Brain — MIND**
Stitched patchwork cortex, Tesla coils and arc, ACCESS plate, resistors, coloured knobs,
`0123 SET RECON` clock, analogue gauge, rainbow ribbon cable, loudspeaker, red camera eye,
coiled leads, valves, and a green convex mirror **with a figure in it**.
*Expansion:* you arrive the size of a solder joint and cross it as terrain, restoring it
component by component. As it wakes it shrinks to something you can hold. The last thing
to switch on is the mirror, and there is finally somebody in it. Taking the Brain ends the
level and returns you to the hotel.

---

## 3. The Hub — Hotel Radiosity

*A residential hotel for the unfinished.* Built from scratch; nothing here comes from the
reference images. Guests are artists who fell asleep in front of a render and did not
check out. **Each room is a level.** Lie on the bed, look at the guest's monitor, and you
are in what they made.

* **Atrium and The Collection.** Three-storey rotunda, skylight, and one shaft of light on
  an empty plinth marked BRAIN. Around it, six pedestals for Level One (one per section).
  The gallery above has further alcoves under dust sheets for later levels. Placing an
  acquisition adds a new instrument to the hotel's music, so the collection is audible.
* **Reception.** Mr. Lathe, turned on a lathe in one revolution, so he has no front, no
  back and no face. In the mirror behind the desk, he has one.
* **The Specular Lounge.** Bar, playable synthesiser, jukebox, television, and Ior
  (index of refraction 1.52), who is made of glass and drinks so that people can see how
  he feels.
* **Washroom.** Working taps, working toilet, and a mirror that shows everything but you.
* **Guest corridor.** Rooms 1–6. Room 1 is Level One. The rest are future levels: locked,
  with something going on behind each door.
* **Room 1** is a Cornell box: one red wall, one green wall, a square light, two blocks.
* **Render Farm (basement).** The beige machines that are rendering the hotel. Its breaker
  panel is live: TEXTURES, RADIOSITY, SMOOTHING, GRAVITY, GUESTS. Switch off GUESTS and Mr.
  Lathe stops existing. Switch it back on and he would rather you didn't do that.
* **Nurbs**, the hotel cat. Twelve polygons. Every time you stroke her she gains detail.

**Expansion room:** five numbered guest rooms, a lift with unlit floors, sheeted alcoves
in the gallery, and organ plinths that only appear once the Brain is home.

---

## 4. Section 1 in detail — The Colonnade of Hours

### Layout (metres; 1 m = 1 tile; measured from the reference)

```
             N (−Z)     collapsed arcade ──► Pendulum ledge
                 │
   IX isle   ┌───┴───┐   III isle          Columns every 9 m, 0.5 m in from the edge.
             │  ⌛   │                      Platforms 10 m wide, 0.5 m thick.
  ┌──────────┼───────┼──────────────────►  Shafts 4 m, hoops to 8.75 m.
  │ west arm │  🕰   │  infinite arcade    Sun elevation 11.5°, so a 4 m column
  └──────────┼───────┼──────────────────►  throws a 20 m shadow.
   IV isle   │  ☀   │   VIII isle
             └───────┘
```

### Flow

| Stage | Time | What the player does | What the world does |
|---|---|---|---|
| **0 Still** | stopped | Steps out of the picture. Explores a frozen instant. Finds the Raytracer. | Nothing moves. Things you let go of stay in the air. Tocks stand like sculpture. |
| **1 Light** | 1 tick / 2 s | Takes the **Gizmo**, turns the sundial, swings every shadow in the world, crosses a shadow to an island for the **Winding Key**. | Everything owed is paid on the first tick. Islands render in beyond the edge of the original frame. |
| **2 Matter** | 1 tick / 1 s | Turns the hourglass; the fallen arcade un-falls while the sand runs. Crosses for the **Pendulum**. | Gravity resumes. Fugits take wing. Something is walking in the floor. |
| **3 Mechanism** | 1 tick / 0.5 s | Repairs the Grandfather and decides what to do with him. | He strikes twelve; the sun sweeps like a second hand; an army marches in from infinity on the beat. Or none of that. |
| **Exit** | running | Reaches the end of the infinite arcade. | It has one now. |

**Stages 1 and 2 can be done in either order.** Because any shadow is a floor, and because
released objects hang in the air while time is stopped, improvised solutions are expected
and supported. State is tracked by what you hold, never by the route you took.

### The choice

The Grandfather does not want to be started. *"Stopped, I am right twice a day. Running, I
shall be wrong forever."*
* **Wind him.** The twelve strokes, the battle, and he begins to age. Acquisition: *An Hour*.
* **Give him the Missing Second** (hidden). One second passes, quietly, and you slip through
  it. No battle; the picture stays still. Acquisition: *The Missing Second*.
The hotel remembers which.

### Enemies — each one is a rule of the place, given legs

* **Tock.** A blank clock dial that walks on its own hands, so it has none left to tell the
  time with. Moves one marble tile, only on the tick. Between ticks it is untouchable and
  damage *accumulates*, then lands all at once. Attack is a two-beat bar: on the tick it
  raises a hand, on the tock it strikes. Shoot the "statues" before time starts and they all
  come apart on the first tick.
* **Fugit.** Time flies: a winged hourglass. Not bound to the tick; it is the only smooth
  mover here. Its sand slows whatever it covers. Shatter it above a Tock and the Tock misses
  beats.
* **Understudy.** *Visible to Camera: OFF. Visible in Reflections: ON. Cast Shadows: ON.* A
  faceless silicone mannequin that exists only in the floor. A direct shot passes through
  where it isn't. Aim at the reflection: the ray bounces, and hits. It does not want to hurt
  you. It wants to stand where its owner stands.
* **The Grandfather.** Not an enemy unless you make him one of your problems.

### Interactions worth finding

Turn the sundial while Tocks are crossing a shadow. Hold a crate at the edge and walk its
shadow. Shine the torch on a bridge someone else is using. Smash an egg-timer to slow a
fight. Walk the infinite arcade twelve times. Look down.

---

## 5. Tools

* **Raytracer.** Fires a real ray that *reflects off anything shiny*. Ray depth 2 to begin
  with, upgradable. Each bounce adds damage. Colour shows depth.
* **Gizmo.** The transform tool from every 3D package, as an object: grab and throw, rotate,
  and scale. Drives the sundial and hourglass.
* **Tessellator.** Close-range burst of triangles. Takes something smooth and makes it many.
* **Torch.** The camera's own light. Helpful, and a very bad idea on a shadow.
* **Found objects.** Egg-timers (slow field), alarm clocks (noise, then blast), brass
  numerals, marble cubes, hotel crockery.

| Name | Is |
|---|---|
| Fidelity | health |
| Rays / Triangles | ammunition |
| Samples | currency, spent at the hotel's Render Settings bench |
| Anti-Alias | healing; takes the edges off |

---

## 6. Audio

Everything is synthesised for the game. Music is stem-based and phase-locked at 120 BPM so
the **soundtrack is the clock**: the tick that moves enemies is read from the music's
playback position. Each stage of Section 1 adds layers; combat adds more. The hotel theme
gains one instrument per acquisition. Footsteps, bounces and impacts depend on material.

---

## 7. Milestones

1. Foundation, tools, art and audio pipeline.
2. **Hub.** Push.
3. **Level One, Section 1**, playable from hotel to hotel. Push, then **stop for playtest**.
4. Sections 2–6, informed by playtest notes, ending with the Brain.
