# Last Migration: design

Status: first version, 23 December 2026. Sections marked **Open** are not decided yet.

## In one paragraph

People poisoned the valley, so the flock left early and one egg stayed behind. You hatch
alone. Nobody teaches you anything, so you learn by watching the animals that are left and
then beating them. You grow from a duckling into a duck that can fly, and then you choose
whether to follow the flock or heal the valley so it can come back.

## What we agreed

- PC, made in Godot. 2D pixel art with rich lighting and depth.
- A metroidvania with one connected world and steady progress.
- Survival about as harsh as Rain World, with much more satisfying combat.
- One deep weapon: a child's broken umbrella that behaves like a real one.
- The duck visibly grows up, in three stages.
- Signs of people everywhere, mostly notes.
- Some underwater areas. Nothing else is taken from Dave the Diver except the general look.

## Story

**The duck never understands what happened. The player does.** Notes are written by people,
for people. The duck only sees paper.

1. **Hatching.** An abandoned greenhouse, a nest, a heat lamp still switched on.
2. **Surviving.** Notes from plant workers, families and children show how the valley was
   lost in small steps, each of which sounded reasonable at the time.
3. **The reveal.** An egg can't hatch without warmth. One worker saw the flock leave without
   it, and left a lamp running on the plant's emergency power. The place that ruined the
   valley also kept you alive.
4. **The ending.** At the top of the plant's chimney you can fly after your flock. Or you can
   go back down and shut the plant off. The siren stops, the smog clears and your lamp goes
   dark. The next spring, birds land.

Notes stay short, sound like real people and never explain the plot outright.

## Survival

| System | How it works |
|---|---|
| **Siren** | The plant still runs by itself. When the siren sounds, smog fills the low ground. Reach a nest or climb. |
| **Food** | The only meter you manage. Sleeping, healing and the strongest moves all cost food. |
| **Nests** | Sleeping in one saves the game, heals you and passes the smog. It costs food. |
| **Death** | You wake at your last nest without that day's food and finds. You keep your map and your moves. |
| **Living world** | Animals have their own needs. They hunt, flee, and fight each other as well as you. |

## The umbrella

The umbrella is a spring, not a set of animations. One number says how open it is, and a real
spring drives that number. The moves below come out of the same physics, so they combine.

**The rules**

- **Expansion.** Opening pushes the canopy out fast, past its limit, and it wobbles back.
  While it is still expanding it hits, shoves air and parries.
- **Air.** An open canopy catches air. Which way it faces decides whether it slows, lifts,
  steers or shoves you.
- **Tension.** Blocked hits bend the ribs and store energy. Letting go releases it.
- **Inside out.** Too much force flips it. It then won't shield or glide until you whip it back.

**It should flow.** These rules matter more than any single move:

- Each swing starts exactly where the last one ended, so a combo is one unbroken line. The ribbon
  behind the umbrella shows it.
- Hits never push you backwards. Swings carry you forwards, and speed from a dash is kept.
- You can defend at any moment, even in the middle of a swing. Landing a hit gives your dash back.
- Attacking in the air holds you up for a while, so fights can leave the ground.
- **Flow** builds while you hit, parry and dodge, and makes you a little faster. Being hit or
  standing around loses it.
- The harder you press an animal, the sooner it answers. Swinging alone barely upsets its balance.
  Parries, head bounces and snapbacks do.

**The moves**

| Move | Input | What the umbrella does |
|---|---|---|
| **Combo** | Attack x4 | Overhead, uppercut, somersault, then a long thrust that pops open on contact. |
| **Dash cut** | Attack during a dash | A low sweep that keeps all your speed and carries you through. |
| **Leap cut** | Up + Attack | A rising swing that takes you with it, straight into an air combo. |
| **Head bounce** | Down + Attack in the air | Bounces you off whatever it hits, into a somersault. |
| **Perfect dodge** | Dash through a strike | Time stretches, and your next hit counts for much more. |
| **Bloom** | Tap Umbrella | Snaps open. Shoves enemies, water, grass and projectiles. |
| **Shield** | Hold Umbrella | Blocks what it faces. Each block stores tension. |
| **Perfect parry** | Get hit *while it is still opening* | No damage, full tension, enemy thrown off balance. |
| **Snapback** | Let go with tension stored | Slams shut with everything you blocked. |
| **Pinwheel** | Attack while open | Spins the canopy. Hits many times and hovers in the air. |
| **Coil shot** | Hold Attack, let go | Lunges, then opens inside the enemy. Costs food. |
| **Glide** | Hold Umbrella in the air | Tilt to steer. Rising air carries you up. |
| **Bloom jump** | Down + Umbrella in the air | Opens downwards and kicks you up. Once per jump. |
| **Dive** | Down + Dash in the air | Drops point first. |
| **Dive bloom** | Umbrella during a dive | The rushing air makes a much bigger bloom. Too fast and it flips. |
| **Flipback** | Attack while inside out | Whips it back into shape. Risky to reach, hits very hard. |

Fights are mostly duels against one or two smart animals. Breaking an enemy's balance opens it
up for a finisher.

## Animals that fight

**Touching any of them costs an egg.** One rule covers every mob and boss, so it is always clear:

- **Safe:** dashing through, bouncing off with Down + Attack, a perfect dodge, a snapback and a pinwheel.
- **Safe:** any animal that has lost its balance, been thrown back or is stuck in the mud.
- **An open umbrella** pushes you away instead of letting you be hurt.
- **Your own attacks never carry you into them.** They brake at arm's length.
- **The heron's** head and neck are there to be hit. Only its body and legs hurt.

| Mob | What it does | The trick |
|---|---|---|
| **Tin crab** | Lives in a food can, because there are no shells left. Lifts its claws, then charges. | Parry the charge or blow air at it, and it lands on its back. |
| **Marsh wasp** | Hovers out of reach, pulls back, then dives sting first. | It weighs nothing. Any bloom knocks it out of the air. |

One full combo beats a mob. The food it drops flies to you, and all mobs return when you sleep.

**Bosses bring the weather.** Every boss should have:

- An entrance with its name across the screen.
- Shockwaves that bend the picture, water thrown up by heavy landings, and afterimages on fast moves.
- A calm first half and a storm in the second: dark sky, rain, and eyes that leave a line of light.
- Pale blue effects while calm and red ones when furious. The duck's own are always cream and gold.
- One impact frame for the biggest hits only, never more than about one a second.
- An ending where the storm breaks and the light comes back.

## Growing up

Each stage changes how you look, how heavy you feel and where you can go.

| Stage | Body | Umbrella |
|---|---|---|
| **Duckling** | Tiny and round, mostly head. Fits in small gaps. Weak and light, so wind throws you around. | Bigger than you. Opening it kicks you back. |
| **Juvenile** | Longer neck and legs, a scruffy outline. Can dive underwater. Steadier on its feet. | The right size. More tension, longer glides. |
| **Grown duck** | Long and sleek, with real wings. Short flight, then real flight. | Used one-handed. You can flap while gliding. |

**Moves are learned from animals.** Watch one use a move, then beat it.

| Animal | Exploring | Fighting |
|---|---|---|
| Heron | Hook distant ledges with the handle | Long, precise thrust |
| Frog | Charged leap | Rising strike |
| Turtle | Shelter from falling debris | Longer parry, sturdier shield |
| Otter | Dive underwater | Underwater spin |
| Hawk | Better glide, then flight | Stronger dive |

## World

| Area | Idea | Animal |
|---|---|---|
| The nest | A greenhouse, the lamp and a safe start | |
| Dry marsh | Dead reeds, wind and shallow water | Heron |
| Flooded town (underwater) | Rooftops, a school, drowned streets | Otter |
| Storm drains | Dark and tight, where the smog collects | Frog |
| Scrapyard | Falling metal, magnets and fires | Turtle |
| Reservoir (underwater) | Deep, open and quiet | **Open** |
| The plant | Machines still working for nobody | Hawk, at the chimney |

## Look and sound

- **The duck is as simple as possible:** one soft white shape, a dot for an eye, a small beak and
  two thin legs. No markings. Its personality comes from how it bends, leans and flops.
- It is the only white thing and the umbrella is the only strong red, both plain, so you can
  always find them against the layered, hazy backgrounds.
- Animals and the umbrella move by physics, so nothing looks canned.
- Grass, water, dust and feathers react to every bloom, wingbeat and gust.

## Build order

1. **Test room:** the duckling, the umbrella and one heron. Get the feel right first.
2. **Dry marsh:** siren, smog, food, sleeping, and three animals that hunt each other.
3. **Second stage of growth** and the first underwater area.
4. The rest of the world.

## Open questions

- Does the duck ever meet another bird before the ending?
- Which animal rules the reservoir?
- Is there a gentler difficulty for players who want the story?
