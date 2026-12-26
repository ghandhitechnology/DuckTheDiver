# Last Migration: design

Status: first version, 23 December 2026. Sections marked **Open** are not decided yet.

## In one paragraph

A nuclear plant failed and its valley was abandoned. The people left, then the birds left, and one
egg was forgotten by accident. It did not hatch for a long time, and then it did. You are alone.
Nobody teaches you anything, so you learn by watching the animals that are left and then beating them. You grow from a duckling into a duck that can fly, and then you choose
whether to follow the flock or heal the valley so it can come back.

## What we agreed

- PC, made in Godot. 2D pixel art with rich lighting and depth.
- A metroidvania with one connected world and steady progress.
- Survival about as harsh as Rain World, with much more satisfying combat.
- One deep weapon: a child's broken umbrella that behaves like a real one. It belonged to the owner of
  the golden retriever in Empty Windows.
- The duck visibly grows up, in three stages.
- **The theme:** the factory is a nuclear plant that failed, like Chernobyl. That is why the people
  and the birds left. Mutated animals and human bones return in every part of the world.
- Signs of people everywhere: notes, belongings and remains.
- Some underwater areas. Nothing else is taken from Dave the Diver except the general look.

## Story

**The duck never understands what happened. The player does.** Notes are written by people,
for people. The duck only sees paper.

1. **Hatching.** An abandoned greenhouse, a nest, a heat lamp still switched on. You break out of the egg
   yourself, and the umbrella falls over your head.
2. **Surviving.** Notes from plant workers, families and children show how the valley was
   lost in small steps, each of which sounded reasonable at the time.
3. **The reveal.** An egg can't hatch without warmth. One worker saw the flock leave without
   it, and left a lamp running on the plant's emergency power. The place that ruined the
   valley also kept you alive.
4. **The ending.** At the top of the plant's chimney you can fly after your flock. Or you can
   go back down and shut the plant off. The siren stops, the smog clears and your lamp goes
   dark. The next spring, birds land.

Notes stay short, sound like real people and never explain the plot outright.

### The accident

**Agreed:** the factory was a nuclear plant. It failed, the people left, and the birds left. The
animals that stayed are mutated, and some of the people never got out. The duck is one of the changed
animals too: it is white, and the rest of its flock was brown.

**Also agreed:** leaving the egg behind was a pure accident. The flock fled when the plant failed. The
egg slept for about thirty years, because of strange circumstances, and then it finally hatched. So the
bones are old, trees grow through the houses, and the animals have changed over many generations.

**Also agreed: one family kept you alive.** M., the night-shift worker who left your lamp on, was the
father of the girl who owned the umbrella. The greenhouse roof was broken, so he opened her umbrella over
your egg to keep the rain off. Then he went back into the city to find her dog, and never came home. The
player can work this out. The duck never knows.

The rest of this section is suggested. The clicks, the black rain and what woke the egg are already in the
game, so you can try them before you decide.

- **Why it slept.** The lamp was too weak to hatch it and just warm enough to keep it alive. The
  radiation did the rest: the egg stopped growing, and slowly changed.
- **What woke it.** The plant is failing at last. A final surge of power ran through the lamp, and for
  the first time in all those years it was properly warm.
- **When the notes were written.** In the days around the accident. J. and M. were there when it
  happened, so every note is as old as the bones.
- **Who is left to follow.** Nobody who left you is still alive. The ducks across the ocean are their
  great-grandchildren, and they still sing the same song.
- **One thing wrong.** Every changed animal has one clear thing wrong with it, such as extra eyes, too
  many legs or a body grown through a tin can. The closer to the plant, the worse it gets.
- **The clicks.** Radiation can't be seen, only heard. A small counter hangs from the umbrella's handle
  and clicks faster when a place is dangerous. White specks crawl over the picture, like old film. You find it
  beside a guard who was told to wait one hour.
- **Black rain.** Out in the open the siren means rain that burns. The umbrella does what it was made
  for: under it you are safe.
- **Remains are quiet.** Clean bones in work clothes, never gore. Every person you find tells one small
  story. Only adults. The children got out on the buses, and their things show it.
- **The duck glows a little.** That is why it can see in The Long Throat. Nobody explains it.
- **The player works it out slowly.** A brown feather beside the first nest. The glow in the pipe. A
  child's drawing of the flock, every duck brown. Then The First Tree: brown feathers in every nest,
  and pale eggshell in one.
- **The last picture.** Spring, brown ducks landing, and one of their chicks is white.
- **The ending.** Workers built a giant lid to seal the plant and never finished closing it. Shutting
  the plant off means closing the lid.

## Survival

| System | How it works |
|---|---|
| **Siren** | The plant still runs by itself. Eight seconds after the siren sounds, black rain burns everything in the open and smog fills the low ground. Get under a roof, or climb and hold the umbrella up. It lasts twenty seconds, and afterwards there is food everywhere. |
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
| **Glide** | Hold Umbrella in the air | Tilt to steer. Speed gives it lift, so you go twice as far as you fall. Rising air carries you up. |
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
| **Cap rat** | Has no fur, so it hides under a bottle cap. Taps it on the ground twice, then bashes you with it. | The cap stops everything from the front. Blow it off, parry it, or get behind. Coming down on it throws you high. |
| **Marsh wasp** | Hovers out of reach, pulls back, then dives sting first. | It weighs nothing. Any bloom knocks it out of the air. |
| **Spitfish** | Lives in ponds and puddles, with legs that are no use on land. Its eyes fix on you, its cheeks swell, and it shoots. | Block the jet, or parry it: it goes straight back and knocks the fish onto land. |

One full combo beats a mob. The food it drops flies to you, and all mobs return when you sleep.

**They live without you.** In the swamp wasps hunt crabs, crabs hunt spitfish, and spitfish shoot down wasps.

- Each animal has a mood: hungry, hunting, eating, resting, fleeing. One that has just eaten is slow.
- Two that fight are distracted. Walk past, wait for the leftovers, or lead one to the other.
- Only one of them goes for you at a time, and a room is never empty before you come.
- Behind tall reeds you are hard to see. When the siren sounds they hide, and the rain makes them weak.

**Bosses bring the weather.** Every boss should have:

- A stage of its own (`scripts/stage_boss.gd`): the light goes, its shadow stands up in front of the sun, and its name opens across the screen.
- Shockwaves that bend the picture, water thrown up by heavy landings, and afterimages on fast moves.
- A calm first half and a storm in the second: dark sky, rain, and eyes that leave a line of light.
- Pale blue effects while calm and amber ones when furious. The duck's own are always cream and gold, and a true red belongs to the umbrella.
- One impact frame for the biggest hits only, never more than about one a second.
- An ending where the storm breaks and the light comes back.

## Growing up

Each stage changes how you look, how heavy you feel and where you can go. The first growth is in the game.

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
| Dog (in the game) | **Tug:** hook the handle on something and pull | Pull the shield away from an enemy |

## World

The world has two roads. The flock's way runs over the top, from the swamp to the mountains. The
poison's way runs underneath, from the factory to the ocean.

```
                                                    The First Tree    The Green
                                                           |              |
The Hum --- The Quiet Mud --- Empty Windows --- The Tall Lights --- The Thin Air
   |           (start)              |                  |                  |
Under the Hum     |             The Belly -------------+            The Old Dark
   |              |                 |                                (sea caves)
   |           a drain          The Knots                                 |
   |              |                 |                                     |
The Long Throat ==+=================+=====================================+==> The Far Blue
```

**Every place has two names.** The screen shows the duck's own simple name, because it can't read.
Rusty signs show what people called it: "The Hum" to the duck is "Harrow Works" on its gate.

| On the map | Name on screen | Feels like | Sounds like |
|---|---|---|---|
| The start | The Warm Place | A lamp in the dark, the only safe corner | The lamp's soft buzz |
| Ruined swamp | The Quiet Mud | Lonely, soft, golden | Wind, reeds, one slow piano |
| City | Empty Windows | Homes left mid-meal | Dripping, a radio still on |
| City 2 | The Tall Lights | Bright, high, dangerous | Buzzing lamps, nervous strings |
| Wasteplant | The Belly | Hot, green, sickly | Slow pumps, like a heartbeat |
| Pipe maze | The Knots | Lost and squeezed | Your own footsteps echoing |
| Caves | The Old Dark | Ancient, untouched by people | Water drops that form a tune |
| Mountains | The Thin Air | Cold, huge, brave | Wind, and almost no music |
| Big tree and nest | The First Tree | Coming home too late | The flock's song, nearly whole |
| Forest | The Green | What the valley used to be | Real birdsong, for the first time |
| Wastepipe | The Long Throat | Empty, eerie, something is wrong here | One deep note, drips, scratching |
| Factory | The Hum | Machines working for nobody | Hard, steady rhythm |
| Hidden basement | Under the Hum | A secret someone meant to keep | The hum, close enough to feel |
| Ocean | The Far Blue | Endless, bright, a little frightening | Waves, and the song from far away |

### The Quiet Mud

**Built:** all of it. Details that nobody has agreed to yet are still open to change.

```
                      The watchtower
                            |
The Warm Place -- The reeds -- The fish ponds -- The drowned village -- The heron's water -- Empty Windows
                      |            |
              The Long Throat   The pump house
```

| Room | What it is about |
|---|---|
| **The Warm Place** | The greenhouse where you hatch. Sunflowers that face the lamp instead of the sun, M.'s note, and one brown feather that nobody explains. |
| **The reeds** | The first walk. It teaches every basic move by doing it, and ends with the first siren, in sight of a boat to hide under. |
| **The fish ponds** | Old concrete basins where the animals live together. Rope bridges, a feeding cart you push by opening the umbrella, water gates. |
| **The pump house** | Climb over moving pistons and a flywheel to the valve that lowers the ponds and uncovers a hidden room. You can watch the black rain through its window. |
| **The watchtower** | A climb through wind and mist. At its foot a guard's counter still clicks. At the top J. counted the ducks, and the whole valley lies below you. |
| **The drowned village** | Fishermen's houses up to their windows in golden water. The umbrella is a sail for the boats. One woman never left. |
| **The heron's water** | A last nest, and the heron. |

- **You walk from room to room.** Only the pipe, the tower, the pump house and the city have doors.
- **The heron** has a second, withered pair of legs. From the village you can already see it, and it never
  moves while you look.
- **People here:** M. on the night shift, J. who counted the ducks, Ada at the ponds, the guard at post 9, and
  the woman at number 4.

### The Long Throat

The waste pipe under the whole world. Nearly black, almost empty, and it connects everything. You
fall in once as a duckling, then come back much later to explore it.

**Built:** the first full version is in `scenes/long_throat.tscn`. A drain in the reeds of The Quiet
Mud leads into it.

**Agreed:** dark and gloomy, empty and eerie, with poisonous stretches and dark, mutated things
that crawl. No giant monster.

The details below are suggestions. All of them are in the game now except the locked ways out.

- **Shortcuts.** Every way in opens from the inside, and stays open.
- **Light.** Grates let in the colour of the area above: gold, sick green, cold blue. You also
  faintly hear its music, so you always know where you are. Standing in the light clears the poison
  and is where you wake up if you die. Each grate gives you one note of the flock's song.
- **Poison.** It glows, so the brightest thing down here is the most dangerous. It eats your food
  one seed at a time, and then your eggs. A bloom blows the gas away for a moment.
- **The current** runs to the ocean. A duck floats, but it floats in the poison. Hold Down + Umbrella
  on the water to turn the umbrella over and ride it like a boat, safely over the poison. Going back to the factory means fighting the water.
- **The siren** means the factory is flushing its waste. Every eye in the dark opens, then closes,
  and a wall of water comes from the left. In the boat you ride its crest. Swimming costs an egg.
- **Sound gives you away.** Running, landing and fighting are loud. Walking behind an open umbrella
  is silent.
- **Eyes.** They open in the dark, follow you, and go out when you come close. Nobody ever finds out
  what they belong to.
- **It gets worse towards the factory.** More poison and stranger animals. Towards the ocean the
  water clears.

The crawlers are animals you already know, changed by the waste. They stay out of the light, so
every grate is a safe place to breathe. They are rare. Mostly you only hear them.

| Crawler | What it was | What it does | The trick |
|---|---|---|---|
| **Grown-in crab** | A tin crab that never left its can | Walks on the ceiling with too many legs, and drops as you pass | Hold the umbrella overhead and it lands on its back |
| **Wingless wasps** | Marsh wasps | Blind. Skitter along the floor in threes, straight at any noise, and take turns to leap | Walk quietly past, or bloom to throw the whole group at once |
| **Black leech** | A leech the length of a duck | Hangs like a cable, grabs the umbrella, holds it shut and hoists you up to drink your food | Dash to tear free. It can't grip an open umbrella |

### Empty Windows

**Agreed:** the boss is a golden retriever, still waiting for his owner and in pain after all those years.
The umbrella you carry belonged to that owner. One family lived here, and the father kept your egg warm.

**Built:** all of it. The rest of this section says how it is in the game. Names and details that nobody has
agreed to yet are still open to change.

```
                      The radio flat
                             |
                       The stairwell -- The washing lines
                             |                |
Swamp ------------- Long Street ------ The playground -- The last stop
                             |                |            (the boss)
                      The supermarket     The school
```

| Room | What it is about |
|---|---|
| **Long Street** | A guard's hut with a nest, then houses that open up when you fly in. Warm air rises from cellar grates, and a tree is the staircase of the middle house. |
| **The playground** | A merry-go-round that your umbrella turns like a sail. Spin it fast enough and the air above it carries you up to a balcony. Swings, a slide and a seesaw that throws whatever sits on the other end. |
| **The washing lines** | Ropes that throw you up. Hold Jump while the line pushes back to go higher, or come down on it with a stab to go highest. Perfect bounces play the waltz. |
| **The stairwell** | You come in half way up. The music leads up, the street is down. A lift hangs crooked in its shaft, where warm air breathes. The street door is bolted from the inside and becomes the short cut. |
| **The radio flat** | Where the music comes from. No enemies. |
| **The supermarket** | Dark, with shelves like cliffs. The storeroom needs the tug, so you come back for it. |
| **The school** | No enemies and no music. The lower floor is under water. You can cross it in the umbrella, but not dive yet. |
| **The last stop** | The road out, rows of suitcases, and somebody who was told to stay. |

- **You are tiny here.** Tables are roofs, bookcases are cliffs, and a house is as tall as a mountain.
- **One lit window** in the whole city. You see it from the first roof, and from the end of Long Street you
  can stand on its sill and look in.
- **One song in two halves.** The radio plays a waltz with gaps in it. The howl from the bus stop fits them
  exactly. You can find both places by ear.
- **M.'s trail.** A pass at the barrier, a promise to pay for dog food in the supermarket, a message to a
  neighbour in the stairwell, and his last note in the radio flat.

**Animals**

| Mob | One thing wrong | What it does | The trick |
|---|---|---|---|
| **Cap rat** | No fur | Guards with a bottle cap and bashes you with it | Blow the cap off, parry it, or tug it away |
| **Curtain bat** | Wings as big as curtains, too heavy to fly with | Hangs like a curtain, drops and wraps itself around you | Real curtains blow in the wind and this one doesn't. An open umbrella stops it, a dash tears you free. |
| **Pigeon gang** | Three wings, so they fly in crooked loops | Steal your food and flee with it, one at a time | Beat the thief, or bloom at it, and the food comes back |

**The Good Boy** (suggested name). Entrance line: "He was told to stay."

- **You never fight him, you fight the collar.** He kept growing and it didn't. Hitting him only shakes his
  balance. When he goes down, the buckle is in reach. It breaks in three stages.
- **He knows your umbrella.** When you open it he stops and listens, for less time each time.
- **In the second half** the last power in the city makes an old bus flicker its lights on, and he thinks she
  has come back. He runs to it. Then another one lights up. Stay away from the bus that is lit.
- **The end.** No final blow. You pull the collar off, hold the umbrella over him in the rain, and he walks
  home for the first time in thirty years.
- **He teaches you the tug:** hook the umbrella's handle on something and pull.

**The first growth.** After he has gone home he sleeps in the radio flat with his head on the old boots. Sleep
against his side and you wake up half grown: longer neck and legs, a higher jump, longer glides, a longer
reach and one more egg. This ends the first chapter.

The heron rules The Quiet Mud and the golden retriever rules Empty Windows. The animals of the other places
still need a yes.

## The bigger game

**Agreed:** about 25 regions, more bosses, about five endings, and missions from friendly characters. Falling
from The Tall Lights into The Belly is agreed too. Everything else in this section is suggested unless it says
**Agreed**.

![The map of all 25 places](pictures/the-big-map.png)

| New place | What it is | Boss |
|---|---|---|
| The Glass Garden | Greenhouses where people studied plants. The plants won. | The Mantis, grown together with the sprinklers |
| The Still Wheel | A fairground that never opened | The Dancer, a bear |
| The White Rooms | A hospital with a flooded cellar | The Mother, the first leech |
| The Iron Road | Railway tunnels, and a train you repair to travel fast | The Boar |
| The Big Wall | The dam and what is left of its lake | The Old Mouth, a catfish |
| The High Road | The way of the birds, above the clouds | The White One, a swan |
| The Long Shore | A harbour and a dark lighthouse | The Shipwreck, a crab |
| The Red Wood | A forest that died in one day | The Stag |
| The Singing Wall | A giant antenna that knocks | The Knocker, a woodpecker |
| The Sleeping Giants | A field of trucks and helicopters | The Queen of the wasps |
| The Warm Ground | Earth that has burned for thirty years | The Digger, a badger |

### The Mantis

![A first sketch](pictures/sprinkler-mantis.png)

**Agreed:** the boss of The Glass Garden is a mantis that has merged with the sprinkler system. Half its head is
metal, and it shoots water from everywhere.

Suggested: the sprinklers never stopped, and it stood under one for so long that they grew into each other. A gauge
in its chest shows the pressure, so you can see the big burst coming. An open umbrella stops the water, but every jet
pushes you back, and the jets from the floor carry you up. Closing the valves on the walls takes its pressure away
and leaves it open. In the second half its pipe tears off, water comes from everywhere, and the garden grows while
you fight. To spare it, you turn off the last valve.

### The Old Mouth

**Agreed:** a full battle on land and in the water. Beating it unlocks a shockwave: hold Attack under water.

Suggested: two gates in the dam make the lake rise and fall while you fight.

1. **High water.** You stand on floating wrecks. It jumps over the dam and lands on them.
2. **Under water.** It can't see you, but its whiskers feel you move. Stay still, then cut them.
3. **Low water.** You tug a gate open and it thrashes around in the mud, until it breaks the other gate.
4. **Inside.** It swallows you. There you hold Attack for the first time, and the shockwave throws you out.

If you spare it, it swims down the river, and its shadow passes under you in The Far Blue.

### Nine more fights

All suggested. Each of these bosses has grown together with something people left behind.

| Boss | Grown together with | The fight | Second half | If you spare it |
|---|---|---|---|---|
| The Dancer | A music box with a key in its back | On the turning wheel. Its steps follow the tune, and it bows at the end. Tug the key and it dances backwards. | The music breaks and the wheel spins too fast | You pull the key out and it sits down at last |
| The Mother | A hospital bed and glowing bottles | A dark cellar. Break the bottles that heal her, tug the lamps on. She slides off an open umbrella. | Under water, while the lamps go out | She slides down the drain to her children |
| The Boar | The front of an old engine | Three tracks in the dark. The rails sing before it comes. Tug the points and it gets stuck. | Its light breaks | It sometimes runs beside your train |
| The White One | A small plane | All in the air. It never looks up. Its metal wing leaves sharp trails. | You both fall through the clouds | It lets you pass from then on |
| The Shipwreck | A fishing boat | On the beach with the tide. Tug the planks off. | The boat floats, and you attack from below | It moves into the lighthouse, and the light goes on |
| The Stag | The fence around the forest | It looks like a tree until its signs clatter. Its antlers get stuck. | The trees are gone and the wire whips around | Something green grows in its footprints |
| The Knocker | The giant antenna | It knocks a rhythm, then attacks in it. The umbrella catches sound and sends it back. | No sound at all, only shaking wires | You pull the plug and the valley is quiet |
| The Queen | A rescue helicopter | Stay out of her searchlight. The wind of the rotor carries you up. | The rotor breaks off | She builds a new nest far away |
| The Digger | An excavator | It hunts from below, where the ground glows. Ride the hot air and dive on it. | You fall into burning caves | Water rises behind it and the fire goes out |

### What each boss gives you

The heron's thrust and the dog's tug are in the game, the shockwave is agreed, and the rest is suggested.

| Boss | Skill |
|---|---|
| The Mantis | **The hook:** hang from pipes and ledges by the umbrella's handle, and swing |
| The Dancer | **The twirl:** a second bloom jump |
| The Many | A second dash in the air |
| The Toad | Diving |
| The Mother | **The sip:** a whole combo without being hit gives back a little food |
| The Boar | **The ram:** dash with the umbrella open and break weak walls |
| The Long One | Swimming against currents |
| The Turtle | A longer parry |
| The Old Mouth | **The shockwave** |
| The Black Duck | Its robot arm, or its help |
| The Hawk | Real flight |
| The White One | **The gust:** hold Attack in the air |
| The Fox | The charged leap |
| The Shipwreck | **The whirlpool** |
| The Stag | **The throw:** hook a parried animal and hurl it |
| The Knocker | **The echo:** a hit on the beat strikes twice, and hollow walls answer |
| The Queen | **The sting:** the first hit after a perfect dodge keeps hurting |
| The Digger | **The dig:** travel under soft ground |

Holding Attack does something else everywhere: a lunge on land, a shockwave under water, a gust in the air.

### Moves in the water

**Agreed:** the duck gets its own moves for water, unlocked like skills. The shockwave is agreed, the rest is
suggested. The buttons are the same as on land.

| Move | How | What happens | From |
|---|---|---|---|
| Dive and swim | Down on the water | Swim in every direction, fastest with the umbrella closed | The Toad |
| Umbrella stroke | Dash | It opens and snaps shut, and you shoot forward | The Toad |
| Water thrust | Attack | One long thrust that pulls you along | The Toad |
| Air bubble | Go under with the umbrella up | You take air with you | The Toad |
| Jump out | Swim up fast | Out of the water, into a swing or a glide | The Toad |
| Against the current | Umbrella stroke in a current | Up pipes and waterfalls | The Long One |
| **Shockwave (agreed)** | Hold Attack, let go | A ring of pressure. Breaks cracked walls. Costs food. | The Old Mouth |
| Water column | Shockwave, aimed down | Shoots you high out of the water | The Old Mouth |
| Whirlpool | Attack with the umbrella open | Pulls small animals in and throws them away | The Shipwreck |

**Agreed:** you run out of air under water, but slowly.

Suggested: about 30 seconds, and 15 more from a bubble under the umbrella. There is no bar. The duck lets out fewer
bubbles and its glow gets weaker. Without air you lose one egg every few seconds. Coming up or finding a pocket of
air fills it at once, and in boss fights there is always air close by.

### The train

**Agreed:** beat the Boar, then gather and forge some materials to start the train. Every station is broken when you
find it. Repair it once, and you can travel between all the stations you have repaired.

Suggested: the train needs its lever, which is stuck in the Boar's back (killing or sparing it both work), a wheel
of iron, and copper wires. In the train hall the umbrella is the bellows of an old smith's fire: open and close it in
rhythm, then hit the glowing iron three times. Iron, copper and glass lie in fixed places, so nobody has to hunt
animals for them. Each station needs one forged part and one small job. Then its lamps go on, its clock starts, and
it has a nest to sleep in.

Suggested stations: The Iron Road, The Quiet Mud, Empty Windows, The White Rooms, The Big Wall, The Red Wood, The
Long Shore and Under the Hum.

### The Black Duck

![A first sketch](pictures/black-duck.png)

**Agreed:** a mutated black duck with three legs and a bone showing. It fights like you and holds up a robot arm.
It is a fun boss for the middle of the game, once you are more grown, and not part of the ending. You can kill it,
or cure it if you made the right choices before and learned something.

Suggested: it hatched under the factory without a lamp. You meet it in the heron's water. Its claw takes your
umbrella, and for a while you fight with swapped weapons. You can cure it if you watered the last sunflower at
home, learned in The Glass Garden that sunflowers drink the poison, and let at least three beaten animals go.

### Friends

Friends are simple and glow. They don't talk. A small picture over their head shows what they need, and whoever you
help moves into your greenhouse: the snail (map), the small crab without a can (helps once in a fight), the hedgehog
(stronger umbrella, and the train's smith), the moth (light), the stork (carries you to the high places, where no train goes), the hare (races), the frogs (the flock's song), and
The Good Boy with seven things that belonged to his girl.

### Five endings

1. **The Far Blue.** You fly after your flock.
2. **The Lid.** You close the plant and your lamp goes out. In spring the birds come back.
3. **Home (agreed).** You stay with your friends, and the sickness takes all of you together.
4. **The Lamp (agreed).** You are dying, and give the last of your strength to keep the lamp burning.
5. **The Cure.** Only if you cured the black duck. You plant sunflowers all over the valley and close the lid
   together. Nobody dies, and forty-three birds cross the sun instead of forty-one.

## Look and sound

- **The duck is as simple as possible:** one soft white shape, a dot for an eye, a small beak and
  two thin legs. No markings. Its personality comes from how it bends, leans and flops.
- **No animal ever breaks into geometric shapes.** In every move its parts melt into each other, without corners,
  gaps or loose legs. It turns round past you, head first, and never flips over like paper. Tests check this for the
  dog and the heron.
- **Friendly characters follow the duck** and glow softly: a few flat shapes, one shade underneath, a dot for an
  eye, and a warm light around them. Feelings show in how they hold themselves. The light grows when they are glad
  and sinks when they are in pain. So far these are the duck, the hatchling and The Good Boy, from the start.
- **Wild animals stay wild.** They may have more detail, like the heron, and they never glow like that. An animal
  you beat or help later on doesn't turn simple and doesn't start to glow.
- It is the only white thing and the umbrella is the only strong red, both plain, so you can
  always find them against the layered, hazy backgrounds.
- Animals and the umbrella move by physics, so nothing looks canned.
- Grass, water, dust and feathers react to every bloom, wingbeat and gust.
- **The factory's hum is faintly under every area** and fades with distance. If you shut the factory
  off, the game goes truly silent for the first time.
- **The flock's song** is a short tune. Each area gives you one more note of it.
- **The orchestra.** Every place has a piece that starts almost empty and opens up once. They all grow out of
  the flock's song, the waltz on the radio and the duckling's own small melody. The scores are in `tools/music/`.
- **Boss music** follows the fight: an entrance, a piece for each half, the change between them, and an ending.
  Changes happen on the beat, and drums and voices join when the fight gets hot.

## Build order

1. **Done:** the whole first chapter. The Quiet Mud, The Long Throat, all of Empty Windows and the first growth.
2. **Play it.** Somebody who isn't us plays it to the end, and we fix what they trip over.
3. **Diving** and the first underwater area.
4. The rest of the world.

## Open questions

- **What made the egg sleep, and what woke it?** Suggested above: a lamp too weak to hatch it, and a last
  surge of power. The opening scene shows it this way.
- **Was the 42nd duck your parent?** Suggested: yes. It turned back for you and never made it.
- **Kill or spare.** Can you choose this with every wild boss? Suggested: yes, but never with The Good Boy.
- **The First Tree.** Suggested: it is the nest your egg came from, and somebody carried you down
  to the swamp to keep you warm.
- **A button to call out.** Suggested: nothing answers for the whole game, until the end.
- The scrapyard and the reservoir from the first plan are not on the map. Suggested: drop them.
- Is there a gentler difficulty for players who want the story?
