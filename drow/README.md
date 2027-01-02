# Tactical Drow

You are a dark elf in a tactical team, dropped from a dropship into trouble spots in the city: do the mission with your bot team mates, and evac.

## Status

- **Stage 1, city without the courier** (2026-12-30): title, the city at midnight, walking in first person. Run in Godot 4.8 in the cloud: walking,
  running, jumping, looking, the menu, flying, back to the start and to the title, with traffic and craft in the air. Not tested: real frame rate (no
  graphics card there), how the mouse feels, a gamepad, how it sounds, swimming, manholes.
- **Stage 2, gun feel** (2026-12-30): a rifle with recoil, aiming, reloading, tracers, sparks and marks, targets that fall over, and a test range.
  Run in Godot 4.8 in the cloud, on the range and on a street: single and held fire, reloading, three shots to the body or one to the head at up to
  100 m, no running while firing, and marks and targets staying put when the floating origin moves. Not tested: how it feels at a real frame rate, how it
  sounds, a gamepad. The rifle, targets and sounds are placeholders.
- Played by Jyve on a GTX 1070: the recoil and the feel are good. The first 3 to 4 seconds in the city lagged; fixed (see `DrowWorld._make_next`).
- **Stage 3, team mates who get around** (2026-12-30): three placeholder dark elves who follow you in a loose wedge, find their way over a walkable
  map made in the background round you, wait for cars, run when you run, and are fetched to behind your back when they are lost. They don't shoot yet.
  Run in Godot 4.8 in the cloud: walks through three parts of the city (585 m in all, some walking, some running), where none got stuck or fell more than
  10 m behind; one walled in on purpose is fetched after 7 seconds; starting over, flying off and back, and the floating origin moving. Drawn once.
  Not tested: long stairs, bridges, subway stations and drains; what it costs on a real machine. Cars don't brake for the team; the team waits for them.
- **Stage 4, a mission** (2026-12-31): the gunship brings you to a skyscraper; clear the roof, go down floor by floor, take the data from the vault on the
  lowest floor, which unlocks the lift, and get out on the gunship from the roof. Corporate security shoots, takes cover, hears shots and calls the
  others; the team shoots back, takes orders and gets you and each other up.
  Run in Godot 4.8 in the cloud with a scripted player: one whole mission won in about 3 minutes, three more from the lowest floor out to the end, others
  part of the way; losing, starting over (in the air too) and the floating origin moving. Looked at in pictures. Not tested: how hard it is for a
  person, the frame rate on a real machine, a gamepad, how it sounds, the orders in a real fight. The people, gunship, floors and sounds are placeholders.
- **The gunship, yours to fly** (2026-12-31): you arrive at the gun in its door while it circles the roof, or take the pilot's seat and fly. It lands by itself
  once the roof is clear, or when told; then it circles out of the guards' sight until you call it, or until you have the data and are back on the roof.
  Getting in before that is another round, not the end. `bolAutopilotOnly` in `mission/mission.tres` keeps you out of the pilot's seat.
  Run in Godot 4.8 in the cloud with a scripted player: clearing the roof from the gun, landing by itself, when told and by hand, calling it and sending it
  off, another round, crashing, flying too far out, starting over from each seat, a whole mission won. Looked at in pictures. Not tested: how it feels to
  fly, a gamepad, the frame rate on a real machine.
- **Milestone 1, safety net** (2026-12-31): one command plays a whole mission and says whether all of it worked (see "Checking a change"). The door gun's heat is
  easier to read: a bar under the crosshair, steam from the barrel, and shots that go wider as it gets hot. Played through by that check in eight different
  towers. Not tested: how the wider shots feel, the steam at a real frame rate.
- **Order keys** (2026-12-31): six orders on three keys, each key's second one by pressing it again; the team panel shows which is on. New: sticking
  close, falling back. Run in Godot 4.8 in the cloud: every order from its key, falling back in fights on most floors, a whole mission by twos and one
  sticking close. The panel looked at in a picture. Not tested: how it feels in a fight, the D-pad.
- **Animated people** (2026-12-31): the team and the guards have a skeleton and move like people: they walk, run, sidestep, go backwards and turn with feet
  that stay where they are put, kneel, aim up and down, reload with a magazine in the hand, flinch, fall, get each other up and sit in the gunship's door.
  One of the team passes each order on with a hand signal. No recorded clips: it is all worked out in code. Your own models take the mannequins' place (see "Your own
  characters"). Run in Godot 4.8 in the cloud: every movement checked for sliding feet, hands off the rifle and jumps, and looked at in pictures; whole missions
  played in two towers. Not tested: the frame rate on a real machine, a bought or downloaded character.
- **Your own arms** (2026-12-31): both hands on your rifle, the same arms as the team's or your own model's. The left one reloads, in time with the sound, and gives
  the hand signal for each order (not while you fire, aim or reload); one of the team passes it on. The rifle now comes up to reload instead of going down; how it
  shoots, kicks and aims is as it was. Also: the mannequins' limbs were drawn inside out, and one signal now flows into the next. Run in Godot 4.8 in the
  cloud: the people check, whole missions in two towers, pictures on the test range. Not tested: a bought or downloaded character, how it feels in play.
- **Smooth turns for the gunship** (2026-12-31): the autopilot eases into a turn, banks through it and eases out, and joins its circle from the side instead of
  flying at the building and turning sharply. `fltTurnEaseDeg` and `fltPushEase` in the controller say how softly. Not tested: how it looks at a real frame rate.
- **Milestone 2, dreamwalking** (2026-12-31): jump into any of the three team mates, see through their eyes and fight as them, with their health and magazine,
  while your own body, masked, fights on as one of the team. Each lets you stay for 20 seconds, then pushes you out, and rests. If your body goes down you
  stay out, handed on from one to the next, until somebody gets it up (you can too); with everybody down it is lost. Also when you are in it as it goes down.
  Run in Godot 4.8 in the cloud: the mission check, which has a part for it, and whole missions in three towers with a jump every five seconds. Looked at in
  pictures. Not tested: whether it is fun, how the jump feels and sounds, a gamepad.
- **Whoever is down lies still** (2026-12-31): running over fallen guards or team mates no longer moves or turns them. They were still making room for you, as the
  living do. Run in Godot 4.8 in the cloud: the mission check, which now runs over the fallen guards on the roof, in two towers.
- **Milestone 3, a quiet way in** (2026-12-31): the title offers it beside storming the roof, which is as it was. Nobody is on the roof, and the guards don't know you are there.
  They walk their rounds and notice you bit by bit: standing or crouched, how near, in the middle or at the edge of their view, running or walking (crouched you make no
  noise). Half noticed, they come to look. You can take one down from behind. A guard who knows raises the alarm after 7 seconds, unless nobody who knows is left; a camera
  does at once, and has a switch on its floor. With the alarm three more come up; lose them, and all calm down. Your team is not noticed before the shooting starts, crouches when you do,
  and holds its fire until you shoot or send it to attack. In and out without an alarm, nobody waits on the roof.
  Run in Godot 4.8 in the cloud: its own part of the mission check, in several towers. A scripted player going straight on is nearly always noticed; one that crouches,
  waits and uses the switch got across a floor unnoticed about half of the time, least often in the stores. Looked at in pictures. Not tested: whether it is fun and
  fair for a person, how it sounds, a gamepad.
- **Smoother start** (2026-12-31): the city was still being made at full speed while you played, and that made frames late. The loading cover now waits for the districts
  within 1400 m, nearest first; the rest is made one at a time as you play (`FLT_AHEAD`, `INT_PLAY_BUILDERS` in `world/drow_streamer.gd`). In the cloud, no graphics
  card, 4 processor cores: frames over 20 ms in the first half minute went from about 21% to 5% (2% with no building at all); loading took about
  2 seconds longer. Not tested: a real machine.
- **Milestone 4, one big building** (2026-12-31): floors of 60 x 40 m, two and a half times the first tower's, put together from 44 rooms drawn by hand (offices, labs, flats where drow live, server halls,
  guards' quarters, stores, a board floor with a shrine, empty floors), with two corridors, doors that slide open for whoever comes near, and a way that crosses over: every floor's
  way down is at the other end from where you came in. One of them is a lift that passes three floors, one a long stairwell that passes two (with a camera on the quiet way in; its switch is in the security room).
  Another building each time. "Building" on the title goes back to the first tower, which is as it was. On all but the roof you may leave guards behind.
  Run in Godot 4.8 in the cloud: its own mission check in five buildings, each won twice, storming it (4 to 5 minutes) and quietly; every room and 30 buildings checked for walkability;
  no wide roof, tried once by force. Looked at in pictures. Draw calls in those pictures: 650 to 950 on the floors and 1300 on the long stairs, against about 600 in the first tower. Not tested: the frame rate on a real machine,
  whether two runs feel different to a person, the doors' and lift's sound, a gamepad.
- **The left arm, and the Characters tab** (2026-12-31): standing, walking, crouching and with the rifle ready, the left elbow is now 5 cm or more outside the shoulder; it used to be
  pressed into the body, because the arm was nearly straight. The people check measures it. And a tab in the editor to get your own models ready (see "Your own characters").
  Tried in the Godot 4.8 editor in the cloud with a `.glb` exported from Godot: put in, fixed, saved, all moves checked with it. Not tested: a character from Blender.
- **A nearer edge to the city** (2026-12-31): the city is built two districts (800 m) less far out than BubbleCity's, and the fog comes in as much to hide it: `intCellsCloser` on
  `world/drow_world.tscn` (0: as BubbleCity's). In one city, counted at the start of the mission: 55 districts instead of 120 (82 with one less); the last was in 9 seconds after the cover cleared instead of 49
  (in the cloud, 4 processor cores). Pictures from over the roof, compared with the same fog and the whole city: no edge to be seen. Not tested: a real machine, the view from high up in the pilot's seat.
- **The raid, a dungeon to explore** (2026-12-31): the first of four steps towards sites of several buildings. A glass top with two small floors stands on a skyscraper; a lift goes from
  there into the skyscraper itself, and no further than four floors down. From then on it is wide floors (60 x 40 m), stairs at one end and then the other, one long stairwell, and the vault. On each
  floor other rooms are sealed off and other corridors blocked. A locked door (red) is often in the way, its key card in some room on your side; barred doors (red too) open from one side and make a
  short way back; off the way lies armour (25 more health for everybody until you are out) or security's plans (this floor and the next on your map).
  Before you go, a briefing shows the building from the side, its floors and the route, as much as `fltIntel` in `mission/raid.tres` says (0: only the building to land on; 0.5 now; 1: all but the
  key cards). It is the building you then get, also when you go again, until you ask for another there. M shows the map, which fills in as you go. The marker points only to what you know.
  Only the floor you are on and the ones over and under it are there; the others are made as you come near, and what you did there (doors, guards, finds) stays.
  It is the title's first choice of building; the wide building and the first tower are still there. The city always has a building for it now: if no skyscraper is right as it is, one is made
  higher or lower. (Before, in cities without a wide roof, you got the first tower without being told.)
  Run in Godot 4.8 in the cloud: whole raids won by the scripted player in five buildings, 5 to 6 minutes each; cards, bars, finds and floors coming back each by themselves; 40 raids checked for
  walkability; a place found in 12 cities out of 12, where 3 had none before. A floor takes 40 to 150 ms on another thread, and under 2 ms of any one frame. Looked at in pictures: 830 to 1250 draw calls.
  Not tested: whether it feels like exploring, how hard it is, the frame rate on a real machine, a gamepad.
- **Lifts wait for the team, and go from a button** (2027-01-01): once you are in a lift your team walks in after you; nobody is put there any more. It goes when you hold E at the button beside
  its doors, and waits, doors open, until all who can walk are in. Hold it again and it goes without them: whoever is left behind turns up behind you a few seconds later, on their feet again if they were down,
  and until then there is no dreamwalking. Held, the button also calls in those who fight or were told to hold. A ring round the crosshair shows how long you have held E, at the computer and the cameras' switch too.
  The button is a part of its own (`use/hold_button.gd`) for blast doors and lifts you have to call and wait for; nothing in the game uses that waiting yet.
  Run in Godot 4.8 in the cloud: the raid and the wide building played through, and a part of its own in the check. Not tested: how it feels to a person, a gamepad, how the button sounds.
- **Orders on a dial, and the action keys' screen** (2027-01-01): all orders are on 2 now. A tap is "follow me"; press and hold is the new "move there"; keep holding and scroll for the others. Let go to
  pick, aim to call it off. Move there: a ring shows where (red: they can't get there), they run to it past a fight and keep it until you come, then go on as before. While you point at a spot time goes at
  about a third (`FLT_SLOW` in `keys/key_dial.gd`; it can be switched off). Tab stops the game and shows what is on the key: which order is the tap, which the press and hold, and the order of the rest; it is
  kept in `user://drow_keys.cfg`. 1 and 3 do nothing yet: they are for weapons and spells, which get the same dial. Run in Godot 4.8 in the cloud: a part of its own in the mission check, and
  looked at in pictures. Not tested: how it feels in a fight, a real gamepad.
- **Milestones 5 and 6, weapons and grenades** (2027-01-01): five guns, and you carry two of them, on a dial on 1: the rifle, as it was, and a silenced pistol to begin with. Tab says which two, at any time for
  now; the others are an SMG, a shotgun (loads shell by shell) and a machine gun, the only heavy one. Guards hear the silenced pistol only from close by, and your team goes on holding its fire. Explosive, smoke,
  flashbang and tear gas on 4, two of each: a tap throws the first, press and hold shows where it will land, in slow motion. Smoke and gas are WebSDFCloud's: they spread round walls and through doors, block
  sight for guards, cameras and your team, and drift off. Tear gas drives guards out coughing. An explosion hurts you too; your team takes nothing from any of yours. Dreamwalking into one mate is on Q's own dial now,
  so 4 5 6 are free; in their body you have their rifle, and no grenades. Run in Godot 4.8 in the cloud: a part of its own in the mission check, and looked at in pictures. Not tested: how any of it feels or sounds,
  what the clouds cost on a real machine, a real gamepad. The guns, grenades and sounds are placeholders. Later: calling in a sniper from another roof.
- **A slower, more careful pace** (2027-01-01): you walk at 2.4 m/s (it was 3.6), 1.4 aiming and 1.6 crouched, with a little time to get going and to stop. Shift runs at 5.0 (it was 6.6) for 6 seconds;
  a bar at the bottom shows what is left. Out of breath you walk and your aim wanders until you have caught it, about 4 seconds; then press Shift anew. Tab, "Movement", has a slider for each of these, kept in
  `user://drow_pace.cfg`. The team keeps to your pace: while you walk and nothing is going on, a quick walk is the most they do. In a team mate's body you are rested. The guards are as they were.
  Run in Godot 4.8 in the cloud: a part of its own in the check, and missions in the first tower, the wide building and the raid. Not tested: how it feels to a person, a gamepad.
- **Music** (2027-01-01): NoiseTunes makes it while you play; there are no sound files. Darkwave on the title and while the city loads, Cyberpunk on the way in and storming the building, Black Ice on the quiet way in,
  Darksynth on the way out. The parts follow what happens: drums and lead come in when the guards know where one of you is and leave again after it; on the quiet way in all but the bass drops out when a guard
  wonders, and the alarm cuts to Cyberpunk. Duller in the lift and while you are down. Another song each time. The volume is "Music" in Options. Run in Godot 4.8 in the cloud: whole missions, and the sound itself in real
  time there: no gap while the city loads, under half a second of silence between two styles. Not tested: how it sounds, how loud it is beside the shots and steps, a real machine.
- **More careful guards** (2027-01-01): each kind of guard has a value for how gung-ho it is, 0 to 1 (`fltGungHo`). Ordinary security has 0.2: it runs at 3.8 m/s (it was 4.6) and walks when you are near, keeps to cover
  about where it stood and further off from you, calls one or two others over, goes on shooting for a moment at where it last saw you, and falls back once when it has lost about half of its health. It looks for you no further than 13 m from there; only those sent after you
  (the late ones on the roof, the chase) come all the way. Veterans (0.5) push from cover to cover by twos, one shooting while the other goes; zealots (0.9) rush you. `fltVeterans` and
  `fltZealots` in `mission/raid.tres` (or `wide.tres`, `mission.tres`) say how many of the guards are, as a share (0 in all three so far). Guards also look for cover less often, which costs time.
  Run in Godot 4.8 in the cloud: a part of its own in the check, and missions in the first tower, the wide building and the raid. Not tested: how hard it is now and how it feels to a person.
- **Nothing of the streets for missions high up** (2027-01-01): `bolStreets` in a mission's settings (off in all three so far) says whether it gets down to street level. Off: no cars, no walkable map of the
  streets until you are within 40 m of the ground, no glow of the signs by the road, and buildings are solid within 500 m instead of 900. What flies, the rain and the sounds are as they were. Road reflections are drawn
  outside only. The mission's own building has no fire escapes any more: they hung in mid-air beside the raid's floors. The walkable map was also why the raid went down to 25 frames a second once you had the data:
  guards looking for cover searched the streets below too. In Godot 4.8 in the cloud, with 14 ms added to each frame in place of drawing: that chase
  went from about 10 frames a second to 30. Whole missions played in all three buildings. Not tested: the frame rate on a real machine.
- **The clans' music** (2027-01-01): flying in and storming the building is now Ilvaren's own, your clan: trip-hop, and when the guards know where you are it breaks into hybrid trap on the next beat. The way out is
  Xyrathil's, until that clan is in the game: an elven choir, and a drop with talking basses. Darkwave on the title and Black Ice for sneaking are as they were. Run in Godot 4.8 in the cloud. Not tested: how it sounds.
- **What Jyve found in the raid** (2027-01-01): the long stairs had no outer wall for the two floors they pass, in every raid; they have windows now, and `check_rooms.gd` looks in towers, wide buildings and raids
  for any way out as wide as a person (there was no other). Whoever gets outside all the same is put back where they last stood. Going again leaves no bullet holes, sparks or explosion smoke of the last go. What you use shows it: the cameras'
  switch and the data vault have a screen (ready, how far you are, done, then dark), with sounds; switched off, the cameras hang their heads; a lift's button is amber while it goes and dark after; the light over a locked door turns green
  once it is open. Run in Godot 4.8 in the cloud: parts of their own in the checks, and looked at in pictures. Not tested: how the two new sounds sound.
- **The way home, and wind** (2027-01-01): once the mission is won the gunship goes on climbing away while the picture fades to black, with "Mission complete" over it, instead of stopping in the air
  (`FLT_FADES` in `mission/tower_mission.gd`). Under its turning blades smoke and tear gas are blown away at once, for as long as it is within about 40 m; once it has flown off they work as before.
  And big fans hang in walls at the ends of floors of the raid and the wide building, none to two on a floor: nothing stays in the air right before one, and gas let out in its wind goes down the wind, not against it,
  and lasts half as long, so throw from the fan's side. While you aim a gas grenade it says what the wind will do. Three rifle rounds break a fan, loudly; the button under it (hold E) stops it without a sound, and starts it again.
  Rooms and guards are where they were. The first tower has no fans. Run in Godot 4.8 in the cloud: parts of their own in the check, and looked at in pictures. Not tested: how it feels or sounds, what the fans
  cost on a real machine. The fans and their sound are placeholders.
- **Milestone 7, team classes and their guns** (2027-01-01): each mate is a heavy, scout, healer or suppressor: their own health and two guns of their own, both yours on 1 while you are in them. And each
  can do one thing that only you can set off, from inside, on 3: the heavy **stands fast** (8 s: a third of each hit, no spin-up, no rounds used), the scout **vanishes** (9 s, until a shot), the healer sends out
  a **healing wave** (60 health within 14 m, and whoever is down gets up), the suppressor a **shockwave** (guards within 12 m stunned for 5 s). Then it takes 30 to 40 s to come back, also while you are elsewhere, and what
  goes on goes on when you leave. Who is what: "Team" on the title, or Tab; to begin with a heavy, a scout and a healer. Seven guns: minigun (its barrels turn first), grenade launcher, silenced burst rifle,
  crossbow, compact SMG (aim at a wounded mate and the free hand heals them), arc gun (stuns, and jumps on), gas launcher. The launchers have a few rounds for the whole mission. Your own body still carries two of the five guns as before; on the test range all twelve
  are on 1. By themselves the mates fight with the first gun of their class and never use the skill; a scout is noticed later, a healer gets people up twice as fast.
  Run in Godot 4.8 in the cloud: a part of its own in the mission check, whole missions in all three buildings, and looked at in pictures. Not tested: how any of it feels or sounds, how strong each class is for
  a person, a real gamepad. The guns and sounds are placeholders. Later: other clans' versions of the guns, to steal.
- **Rooms toned down** (2027-01-02): floors, walls and ceilings are no longer one shiny material everywhere. Each kind of room has its own, two or so that take turns: carpet, rubber, bare concrete, boards, steel. Shiny only where
  it suits: one of the two laboratory floors and one of the executive floor's. Ceilings are lit by their own room's lamps now; they were nearly black. Furniture, doors and lifts are duller too. Both in the plain look and with a texture
  sheet, where how dull a surface is goes by our numbers, not by the sheet. "Indoor shine" in Options, Picture, turns it all up or down as you look. Run in Godot 4.8 in the cloud: looked at in pictures, plain and with the city's own sheet,
  before and after; the mission checks. Not tested: your own sheet, the frame rate on a real machine.
- **Finding lag** (2027-01-02): a recorder always remembers the last 30 seconds: each frame's time, the graphics card's and the processor's share, what guards, team and music cost, what is drawn, floor, guards, alarm and where you are.
  It saves them by itself when the game stays under 45 frames a second, when it is fast again after that, and when one frame takes over 100 ms; F2 saves them any time. The files hold nothing private; Esc, "Lag recordings" opens their folder.
  All of it is for testing: **Bol Debug** on `title/drow_title.tscn`, in the Inspector, shows it, with a Debug tab in Options that turns the recorder on and off. Untick it for a release build.
  F3 pressed again is a fuller page with the same numbers, and whose the pieces in view are. Not tested: a real graphics card.
- Next, after Jyve has tried the raid: a second building and a skybridge; then landing at the car park, and basements; then sites of up to four buildings that remember what you did.
- Next: 5 more kinds of mission and the way in and out made richer, 6 a city that reacts, 7 breadth.
- **Hands that hold the guns** (2027-01-02): on all twelve, in your hands and the team's, each palm lies on the gun and the fingers go round the grip; the grips lean back now, and have a trigger. The silenced burst rifle is held on its hand guard,
  behind the silencer; the minigun by a bar at its side, with the drum under it; both launchers by a grip in front. The compact SMG is for one hand: the other is free, for the team too. The launchers go down out of sight to
  load. The crossbow's bow is 62 cm wide (it was 37); you draw its string, and lay the bolt in on top. Options, Controls, "Gun in your": left hand turns your gun and arms round; shots go where they did, and the team, and your own body
  while you are out of it, stay right-handed. Over the rounds it says which gun you hold, on the range too. How they shoot is as it was.
  Run in Godot 4.8 in the cloud: the people check, which has a part for every gun, the mission check, and looked at in pictures, all with the mannequin. Not tested: your own model's hands, how the crossbow sounds now.
- **Bodies of their own** (2027-01-01): a model with blend shapes gives everybody another body, within limits set in the Characters tab: for all, and for a class
  (Heavy, Scout, Healer, Suppression, or your own). Each of the team, and you, has a class there and keeps the same body; guards get a new one each time. The game has no other use
  for the classes yet. Your first-person arms have your body too, and no longer lose parts with a third map of texture places. Run in Godot 4.8 in the cloud with a character of 22 parts from
  Blender. Not tested: the frame rate on a real machine with such a model for everybody.
- **The city's texture sheet** (2026-12-31): BubbleCity's update with one sheet for all buildings, and the same sheet on the Tower's floors, the lift and the gunship.
  Run in Godot 4.8 in the cloud with a made-up sheet: pictures with and without it, a whole mission both ways. Not tested: your real sheet, the real frame rate, how much longer loading takes.
- **The shared city** (2027-01-02): the full copy of BubbleCity, pizza game included, is out. The city, the vehicles and what both use are fixed copies now (see "City updates"). New here: `player/street_walker.gd`, `fleet/`, `settings/`,
  and the options and pause menus. The game plays as before. What changed: Options has no Driving and Testing tabs, screen shake or touch buttons (they did nothing here), "Building textures" can also show the sheet that comes with the city, and the
  city has what was added to BubbleCity since 31 December (deserts far out, marks on the streets, landing pads on blimps). Run in Godot 4.8 in the cloud, the old version beside the new one: whole missions in all three buildings,
  walking, flying off and back, falling through the world, manholes, swimming, the subway, options saved by the old version, pictures. Not tested: a real machine, your own models and sheet.
- **Elves step lightly** (2027-01-02): the team walks its own way now: on the balls of their feet, which touch down almost without a tread, nearly in one line, the head and the rifle level, short first steps, leaning into a start and out of a
  stop. "Grace" on Tab, "Movement", says how much: 0 is as before, 0.7 to begin with, 1 like a cat. The scout has the most of it and the heavy the least (`fltGrace` in their `.tres`). The guards are people and move as they did. Nobody is faster or slower,
  quieter or harder to hit for it. Run in Godot 4.8 in the cloud: the people check measures it (walking, the head goes up and down 0.7 cm instead of 3.8; running 4.0 instead of 6.4), whole missions, and looked at in pictures. Not tested: how it
  looks to a person in play, your own models.
- **Milestone 8, first magic** (2027-01-02): you and the healer have mana, 100 each, back in 30 seconds, and much faster once the mission is over. Three spells on 3, thrown with the free hand: a **fire bolt** (25 mana) that
  downs an ordinary guard and burns whoever is beside them, never your own; a **healing pulse** (35 mana) with 35 health for everybody of yours within 10 m; a **blink** (25 mana) of up to 10 m to where a ring shows, never through a wall or
  glass. In the healer 3 is still their healing wave first (no mana, 40 s, and the only one that gets people up); hold for the pulse, scroll for the others. By themselves the healer throws fire now and then and sends out a pulse when somebody
  needs it. The other classes have no spells. Tab, "Magic", has sliders for costs, damage, healing and reach, and switches for the healer's own casting and for all of it; which spell is the tap and which the hold is on Tab too.
  Run in Godot 4.8 in the cloud: a part of its own in the check, on the test range, whole missions in all three buildings, and looked at in pictures. Not tested: how it feels or sounds, how strong it is for a person, the frame
  rate on a real machine, a real gamepad. The sounds are placeholders.
- **A blink fools the guards** (2027-01-02): in a fight guards see 80 degrees to either side of where they look, no longer all round, and take about half a second to come right round. Blink, and whoever
  knew of you stares at where you were for 1.5 s (veterans 1 s), then looks to both sides and behind (veterans behind first). Lost any other way, they watch where you went for 5 s (veterans 2.5, zealots 3) first. A shot, or
  steps behind them (running 5 m, walking 2 m, crouched none), brings them round sooner. One who finds you still tells all the others. The team sees and turns as before.
  Run in Godot 4.8 in the cloud: 3 m behind a guard after a blink, standing still, security found you after 3.5 to 4.2 s, a veteran after 1.3 s; whole raids won as before. Not tested: how it feels, how much easier it makes a fight for a person.
- **Body armour, and veterans in pairs** (2027-01-02), for later and harder missions. The campaign has veterans from its second job on and armour in its third, 0.35 of the guards each (`campaign/varrik_sohl.tres`); in the single missions both are 0. To try them anywhere: Options, Debug, "Guards", then start the mission anew.
  **Body armour**: dark plates and a collar with a yellow line on chest and back. It takes three quarters of each hit to the body until it has had 90 damage; then it cracks and falls off. The head isn't covered. To the body, in armour and without: the rifle 5 shots and 3,
  a mate's rifle 11 and 7, the SMG 8 and 5, the machine gun 4 and 4, the crossbow 1 and 1. A fire bolt cracks it but no longer downs them, a grenade close by does; gas goes round it, and the arc gun stuns them as ever. The hit mark is yellow while it holds, with a clank. They go a tenth slower. Any kind of guard can wear it.
  **Veterans**: a red visor and red shoulder lights. They stand, walk and fight in twos: one shoots while the other moves up, they stay about 7 m from each other, and come at you from two sides if there is cover for it. Take one down and the other holds back for 8 s and teams up with another who is left alone.
  Run in Godot 4.8 in the cloud: a part of its own in the check, a whole raid won with half of the guards veterans and half in armour, whole missions as before in all three buildings, and looked at in a picture. Not tested: how hard it is for a person, how it sounds, the frame rate on a real machine, your own guard model.
- **From dial to dial** (2027-01-02): with one dial's key held, pressing another (1, 2, 3, 4, Q; the pad's D-pad) goes straight to that dial, with its menu up at once. Only the last key counts: letting go of it picks, letting go
  of the earlier ones does nothing. A grenade you only aimed is put back. On the pad the left shoulder turns the dial that is held, so it doesn't go on to the dreamwalk from one. Run in Godot 4.8 in the cloud: a part of its own in the
  check of the guns and grenades. Not tested: how it feels, a real gamepad.
- **Side rooms worth a look, and a journal** (2027-01-02): each wide floor of the raid has up to three rooms off the way with something in them; none of it is needed. Besides armour and security's plans, about
  once in each building: a **guard's radio** (until you are out you hear who on your floor is on the move and where to, and see it on the map), a **panel** that cuts the lights on the floor below, a locked **armoury** (4 seconds to force:
  one more of each grenade and a gun none of your mates has, third on 1), a **trinket** (25 more mana for you and the healer), an executive's **private files**, the clan's **archive** (a terminal, or a mirror in the houses that
  live by magic) and a **diary**. The building belongs to one of six clans now, which the briefing says. Files give away the clan's true name word by word and who sits on its board, archives tell about the clan, diaries about the
  other lands. It all goes into the journal, on Tab and on the title, and is kept from raid to raid; once you have read all of a kind you get a plan of the next floor instead. The 41 texts are drafts: they are in
  `lore/clans/*.tres`. Run in Godot 4.8 in the cloud: each find by itself in the raid's check, whole raids, and looked at in pictures. Not tested: whether it is worth the way for a person, how the radio sounds, a gamepad.
- **Suppressors, tech and magic** (2027-01-02): two kinds to pick from on the Team page, and both keep the shockwave. They hold guards up in two ways, which add up: **snared**, somebody moves much slower; **slowed**, they notice, turn, shoot and load slower.
  The **tech** one has the arc gun and the gas launcher, and on 3 **sticky foam** (3 cans a mission: a patch 3.5 m round for 12 s, in which guards move at 35 %) and a **brain jammer** (everybody within 12 m of them, through walls, slowed by half for 8 s; then it
  charges for 28 s). The **magic** one has a lightning wand, which does what the arc gun does, a silenced pistol, and for mana a **snare** of thorns (25, as the foam), a **slow** (25, everybody within 5 m of the spot, for 8 s) and a **disease cloud** (35:
  6 health a second in it, and for 5 s after; guards fight on in it). None of it touches your team. Only you set these off, from inside. Tab, "Magic", has sliders for costs and how much they do. The effects work on anybody, you too: see the guards' own Suppressors, below; `fltResistsSnare`, `fltResistsSlow`, `fltResistsJammer` and `fltResistsStun` in a fighter's `.tres` say who shrugs them off, for bosses. Run in Godot 4.8 in the cloud: a part of its own in the mission check, and looked at in pictures.
  Not tested: how it feels or sounds, how strong it is for a person, a real gamepad, the frame rate on a real machine. The sounds and the wand are placeholders.
- **Guards talk on the radio** (2027-01-02): with a guard's radio you also hear them talk, in white, while nobody on your floor is fighting. They gossip about their bosses: five talks for each of the six clans, and three more once they are
  afraid. What you heard to the end goes into the journal, and what you don't have yet comes first. Ten seconds after a guard falls, another calls their post ("41-3": floor 41, third guard), and nobody answers. The first makes
  them uneasy; from a fifth of those who were left when you took the radio on they are nervous, from not quite half on scared: other words, higher voices, less time between talks. Those who fell before you had the radio make them uneasy at most. It doesn't change how they fight. Run in Godot 4.8 in the cloud: a part of its own
  in the raid's check. Not tested: how it reads and sounds to a person; the sound is the same placeholder crackle, higher or lower, no spoken voices.
- **A campaign of three saved jobs** (2027-01-02): "Campaign" on the title. Against Varrik-Sohl Holdings, in one raid building that stays the same: overload the generator, one floor further down wipe the servers, then empty the vault
  at the bottom. On the last floor of a job a steel shutter closes the stairs further down, and the lift out starts there. What you did stays: with the generator gone about two lamps in three are dead and no camera works; with
  the plans from the servers every floor is on your map; doors you opened are open, and what you saw is on the map. Guards, and what lies in the side rooms, are others each time. From the second job on a third of the guards are veterans.
  It is saved when a job is won (`user://drow_campaign.cfg`); a lost one you try again. Each briefing has both ways in, and "Start over", which takes another building. After a won job, fire opens the next briefing without loading the city again.
  Found on the way, and fixed in the raid too: what stands in a side room could close off the only way through it, in about one building in twelve. Run in Godot 4.8 in the cloud: a scripted player won all three jobs in buildings 1 and 7, and the plans of 54 buildings were checked.
  Not tested: how it plays for a person, how dark is too dark, a gamepad. Not in it yet: the Chairman at the end, loot you keep, more than one building.

- **Gearing up between missions** (2027-01-02), for the campaign alone: "Gear up" in its briefing. Each mission you win for the first time brings each of the four a **skill point**, and **one piece of gear** of three to keep; the second job also teaches your own body one of
  the magic Suppressor's spells. Every class has a tree of two styles with three skills each, 4 to 8% a point, and your own body has one too; points can be moved about at any time, and each class somebody can be keeps its own. Two pieces of gear each, for whoever you like.
  **Side missions**: in side rooms lie halves of old things, pink on the map, up to two a mission, one for each class and one for you. A half helps a little, and its words, in the journal too, tell whose building the rest is in: a smaller raid of four floors, never needed.
  The whole helps more, and comes with a point and gear like any mission. What you find is yours once the mission is won. All of it stays when the campaign starts over (`user://drow_growth.cfg`); "Start the team afresh" on that screen ends it. Single missions are as they were.
  **How hard it is**: each job has a level set by hand (10, 11, 12), and the team has a power: 10 for each with nothing gained, 1 more for a point or a spell, half for a piece of gear, 2 for a whole old thing, and the average of the four. Guards follow a third of the difference: a team of 16 in a
  mission of 10 meets guards of 12. That makes more of them veterans and armoured (8% of them a level), never more guards, never more health, and three in ten always stay ordinary. The briefing says easy, even or hard; with Bol Debug on it also says the numbers.
  Run in Godot 4.8 in the cloud: `check_growth.gd` for the sums, and a scripted player who wins a job, gears up, goes on a side mission and back. Not tested: whether it feels right to a person, a gamepad on the screen, all side missions to the end (one was), a whole campaign with all of them.
  Not in it: boosts for thrown grenades' damage and for what a disease cloud does; bosses should follow less than guards do, when there is one.
- **The necromancer and their pets** (2027-01-02): a sixth class to pick on the Team page, with an SMG and a silenced pistol. In them, tap 3 near a fallen guard to **raise one** (40 mana; stay within 6 m for 3.5 s): it gets up with its own gun, half as much health again and a name, and lasts.
  Keeping it costs mana, 1.2 a second at first and more the longer it goes; after about a minute and a half it costs more than comes back, and 5 s without mana and it drops. Two taps on the living within 12 m keep that going: a **life tap** (hold 3; 15 mana) takes 45 health from a guard, gives you 30
  and your pet 65 % of its health, and leaves what it costs as it is; a **magic tap** takes the magic in somebody, once each, gives mana and sets what a pet costs back to the start. Ordinary guards have half as much magic as zealots. Taps are shared: two pets get 25 % each, three 13 %, four 7 %, and four is the most.
  Their skill is **raise the room**: everybody fallen within 15 m, up to 8, 12 mana each and all the mana goes, weak and clumsy, for 30 s; taps do nothing for those. **Re-absorb** takes pets back in for some mana. A raised body is used up; bosses and anybody else with more than 250 health can't be raised, and there is nothing in the Chairman to tap.
  With pets, 2 in the necromancer is theirs: tap follow me; hold attack there; scroll: move there, wait here, and then the team's follow, cover, hold and attack. They take no cover and walk straight at whoever is there, and guards shoot at them. They don't fit in the lift and turn up after it.
  Out of the necromancer, the necromancer runs it: keeps one pet, taps whoever they fight, sends the pet in to be shot at when mana is low, and takes it back in after 15 s of calm. They never raise the room by themselves. Your last order holds until they need another. If the necromancer goes down, the pets stand still and drop after 5 s.
  In the campaign: two styles, **the keeper** (hardier and cheaper pets, stronger taps) and **the swarm** (a longer, tougher, wider raise the room), and a seventh chain of finds, half a ritual and its bell. Tab, "Magic", has four sliders. Run in Godot 4.8 in the cloud: a part of its own in the mission check, on several towers, and looked at in pictures.
  Not tested: how it feels or sounds, whether one pet is worth it for a person, a real gamepad, the frame rate of a room of eight on a real machine, the ritual's side mission to the end. Sounds and looks are placeholders, and the names and the ritual's words drafts.
- **The guards' own Suppressors** (2027-01-02): two new kinds of guard who hold you and the team up, in the campaign: tech ones from its second job on, and mages too in its third (`fltTechs` and `fltMages` in `campaign/varrik_sohl.tres`), two at most among those put somewhere at once.
  They follow how strong the team is, as veterans do, and three in ten guards stay ordinary. Single missions have none; to try them there: Options, Debug, "Guards". The **mage** (violet, high collar, a pistol) casts a **snare** of thorns
  (3 m round, 9 s, you move at 45 %) or a **slow** (whoever is within 4 m when it goes off shoots, loads and casts at 60 % for 6 s). The **tech** one (blue, a box with aerials on the back) has two cans of **foam** (3 m, 11 s) and a **brain jammer**
  (9 m, through walls, 7 s, then 20 s to charge). There is always a way out: for about a second a ring on the floor shows where it will be, and an arc on your screen on which side they are; a hit, a stun or a flashbang while the hand is up breaks
  it; a mage's thorns wither when the mage goes down (foam stays); a stun puts the jammer out; you can jump out of a body that is held; and 6 s go by between two things they put down, whoever does it. A necromancer's **magic tap** gives twice as much from a mage
  as from an ordinary guard, breaks what they are casting, and they never cast again. Team mates are held too, take no cover in thorns or foam, and have a violet or blue spot by their name. Electronics show the jammer through walls.
  Run in Godot 4.8 in the cloud: a part of its own in the mission check, and looked at in pictures. Not tested: how hard it is for a person, how it feels and sounds (the sounds are your own Suppressors'), the frame rate on a real machine, your own models with their things on.

Keys: W A S D and mouse, left mouse fire, right mouse aim, R reload, Shift run (while your stamina lasts), Space jump, C crouch (Ctrl while held), E (held) a lift's button, the computer, the cameras' switch, what stands in the raid's side rooms; E a guard from behind, or a manhole,
Q dreamwalk (into who you look at, or who is best; and home; hold and scroll for one of them),
1 your main gun; hold 1 the other one (in a team mate: theirs). 3 fire bolt; hold 3 blink; hold 3 and scroll: healing pulse. 3 in a team mate: what their class can do (in the healer, the necromancer and both Suppressors, hold it for their other things; pad: D-pad right). 4 throw an explosive grenade; hold 4 smoke; hold 4 and scroll: flashbang, tear gas. Right mouse calls a throw off.
M the raid's map, N how you see (night sight, heat goggles, electronics), H call the gunship or send it off, T subway train, Esc menu, F3 frame rate (again: a fuller page), F2 save the last half minute for finding lag, F4 where bots can walk, F fly over the city and back (F2, F4, F, Backspace to start over, and F3's fuller page only while testing: Bol Debug on the title).
The team: 2 follow me; hold 2 move there; hold 2 and scroll: cover (by twos; how they start), stick close, hold where you look, attack where you look, fall back behind you. In a necromancer with pets, 2 is the pets' first. Tab: what is on the keys, which two guns you carry, which class each mate has, how strong magic is, how dark the dark is, and the journal.
In the gunship: right mouse zooms at the gun, P the gun or the pilot's seat, G the other door, L land on the roof. Flying: W S A D, Q E sideways, Space up, C down, mouse to look, V view.
Puddles, reflections and how much rooms shine: Esc, Options.
- **Less to draw indoors** (2027-01-02): Jyve saw 37 frames a second on the raid's floor 10, and about as many more milliseconds as there were draw calls. Three things, none of which changes the
  picture: guards on other floors are not drawn, except near the stairs (`TowerMission._show_guards()`; they go on as ever); doors throw one shadow a floor together (`TowerDoors._shade()`), and the
  small parts of lifts, buttons, screens and cameras none, nor the gunship while you are indoors (`GunshipRide.show_shadow()`); and each gun is one mesh but for what moves (`RifleModel.make()`).
  Counted in Godot 4.8 in the cloud, looking all round from one spot, the worst view: floor 10 from 1574 draw calls to 757. Not tested: the frame rate on a real machine.
  Anything new that is small and near many others should have `cast_shadow` off: the moon's shadows draw it up to four times more.
- **The dark, and seeing in it** (2027-01-02): every floor has a yellow fuse box on a wall (hold E: lights out, or on again), and any lamp can be shot out. In the dark guards see you from 4.5 m, 2.5 if you crouch, instead of from across the
  room. What gives you away: a loud shot or a fire bolt for a second, and their torches, which they put on when it gets dark; whoever stands in the beam is seen from as far as ever. After 6 seconds one goes to put the lights on
  again; stop that one and the next goes later. About one guard in five wears heat goggles (three green lenses): no torch, sees in the dark and through smoke.
  N changes how you see, in turn. **Night sight**, which every elf has: dim, blue, 17 m, and dazzled by shots, flashbangs, torches and lamps. **Heat goggles**, once you have walked up to a fallen guard who wore them: whoever is warm is
  orange, also in smoke, and nothing dazzles you. **Electronics**, while you are in a scout or a suppressor (`bolSensesTech` in a class's `.tres`): cameras, locked doors, the fuse box, the vault and goggles show through walls.
  And a fourth spell, **Sense life** (20 mana, 8 seconds), for you and the healer: who lives within 18 m shows through walls; the dead don't. Tab, "Sight", has sliders for the dark; the spell's are under "Magic".
  Your team sees in the dark as ever, the roof is never dark, and cameras see as before. Run in Godot 4.8 in the cloud: a part of its own in the mission check, whole missions in all three buildings, and looked at in pictures; in the same picture about as many
  draw calls in the dark as with the lights on, some 70 more with goggles on and three guards in view. Only the nearest four torches light anything up. Not tested: how dark it is on a real screen, how it feels
  and sounds, the frame rate on a real machine. N has no button on the pad: none is free.
- **Walls stop torches and steps** (2027-01-02): Jyve saw a guard's light through a wall, and was noticed through one. A torch's light and its beam in the air end at walls, shut doors and what stands about; people throw no shadow in it.
  Guards never saw through walls, but they heard you run from 11 m through anything. Steps carry as far as ever straight on, round a corner and through an open door; through a wall, a window or a shut door a third of it (`Fight.hears_steps()`,
  `FLT_THROUGH_WALLS`), in a fight too. Shots, grenades and spells are heard through walls as before. Instead of "Somebody is wondering" the screen says "Somebody heard you" or "Somebody saw something". Run in Godot 4.8 in the cloud: a part
  of its own in the checks of the quiet way in and the dark, and looked at in pictures from the same spots before and after. Four torches in view: 18 draw calls more, of 509. Not tested: the frame rate on a real machine, whether it is too easy now.
  Anything new that should stop torches, and is not part of the floor itself, goes on the render layer `TowerDoors.INT_TORCH_LAYER` as well.
- **The Chairman, a boss fight** (2027-01-02): the end of a raid against Varrik-Sohl, in a boardroom that takes up the whole lowest floor. To try it by itself: the title, "Building: the Chairman", which starts you on the floor above it. Any raid gets it with
  `resBoss` in its settings. It sleeps until you are in the hall. **Armoured**, nothing hurts or holds it: it winds up (a sound, and a red line where it points), fires for 3.5 s, turning slower than you run, and then has to cool for 4.5 s with two vents open on
  its back; hit those from behind, or burn them from any side. **Broken open**, everything hurts it, and foam, slow and stuns work at half; the brain jammer never does. It goes to the wall sockets to recharge: a stun, enough damage or shooting the
  socket stops that, and each works once. **Desperate**, under 35 % of its health, it throws the gun away and runs at whoever hurt it most; a heavy standing fast near it draws it and takes the blow. Then you take its gear, which unlocks the lift, and on the way out choose: your
  clan gets it (one more of each grenade, every mission) or you keep it (its gun, a third one on 1, every mission). Lose after you were in the hall, and you start on the floor above it. Run in Godot 4.8 in the cloud: every step by itself, two whole fights
  played by script (about a minute and a half each, without cover), and looked at in pictures. Not tested: how hard it is for a person, how it sounds and feels, the frame rate. Its lines, sounds and what the choice gives are first drafts.

## Your texture sheet

The city's one texture sheet (neon_shared/docs/OWN_MODELS.md, "One sheet for everything") also paints the Tower's floors, its lift and the gunship. Copy `user_models/shared_sheet/`
from your BubbleCity or NeonPizza folder to the same place here: git ignores it, so it never goes to GitHub. The plain look is the default: pick the sheet in
Options, Picture, "Building textures" (off, or on again, counts from the next time the city loads). Without the files only the city's own sheet is offered there. Which area of the sheet the floors, walls and ceilings of each kind of room get is in `looks/room_looks.tres`; the other parts' are in `looks/sheet_looks.tres`, with how much of each part's own colour and
of the sheet's metal is kept. The people, the rifles, glass, plants and whatever glows keep their own looks.

## Checking a change

```
godot --headless --path . --fixed-fps 60 res://drow/test/check_mission.tscn
```

It takes about two minutes and must end in "ALL GOOD". Run it before every pull request, with `neon_shared/tools/check_warnings.gd`, `check_layers.gd` and `parts.gd` beside it, with `-- wide quick` (the wide building, two minutes; also takes `seed=`), with `-- raid` (the raid, two minutes; also takes `quick` and `seed=`), with `-- campaign` (its jobs one after the other, three minutes; `all` plays each in full; with no other of these checks running, for they use the same file), with `-- growth` and `godot --headless --path . -s drow/tools/check_growth.gd` (what the team gains between missions, a minute and a half together), and with `drow/tools/check_overlaps.gd`
and `drow/tools/check_rooms.gd` (`godot --headless --path . -s drow/tools/check_rooms.gd`) after changing the Tower, the wide building or a room. On every floor it also follows the way from 40 spots to the stairs down, asking for it again at every step, and has to get there each time. `-- seed=5` plays another tower, `-- dream quick` a mission jumping from body to body all the way, `-- quiet` only the quiet way in, `-- weapons` only the guns and grenades (and the gunship's wind), `-- classes` only the team's classes and their guns, `-- magic` only the spells, `-- suppress` only the Suppressors, `-- holds` only the guards' own, `-- necro` only the necromancer and their pets (also takes `seed=`), `-- boss` the Chairman step by step and `-- fight` one whole fight with it, `-- dark` only the dark and seeing in it, `-- fans` only the big fans, `-- pace` only how you move, `-- guards` only how gung-ho the guards are, `-- music` only the sound of the music (40 seconds, and without `--fixed-fps`, with nothing else running), `-- measure` how easily you are noticed on each floor (two minutes); the start of `drow/test/check_mission.gd` says what is checked. To watch it play, open the scene and
press F6. A milestone that adds something to the mission adds its part to this check.

The people's movements have a check of their own, half a minute: `godot --headless --path . --fixed-fps 60 res://drow/test/people.tscn -- --check`.
Opened in the editor (F6), the same scene shows all they do side by side, on your own models too, with the "Grace" slider: the team in front changes with it, the guards behind don't.

## Your own characters

Open the **Characters** tab, at the top of the editor beside 2D, 3D and Script, pick who it is for and choose your `.glb`, whatever it is called. The tab says what is
wrong with it, with a button to fix most of it, and you set its textures, gear and effects there. **Save and test** writes the scene the game loads and opens
`test/people.tscn` with all the moves (for your own arms: the test range). Who is on the list is in `model_characters.cfg`. Everything goes into `user_models/`, which Git ignores.
More about the tab: [ModelOverride's README](https://github.com/JyveAFK/ModelOverride#the-characters-tab).

Without the tab it still works too: `user_models/scenes/people/team.glb` and `guard.glb` are found by their names. Your own arms are the team's; `people/you` gives you
others: a whole character too, of whom only the arms are shown. Without a model, the mannequin is shown.

- They need a humanoid skeleton with the bone names of Mixamo, Unreal, Blender or Godot; bones with other names can be picked in the tab. No animations: their own are switched off.
- Any size, facing either way, in a T or an A pose. One that is far from 1.8 m tall is made that tall. No more than 4 bones for each vertex; `.glb` rather than `.fbx`.
- They hold the game's rifle, so a rifle that is part of the model has to go. Where the hands go on it are the `VC3_` numbers at the top of `people/person_animator.gd`.
- An arm that still touches a bulky vest: the tab's "Arms out" slider keeps the elbows further from the body.
- Blend shapes: "Body shapes" in the tab. Who has a class there is `members` in `model_characters.cfg`; the game asks for them by name (`PersonModel.animated`, `OwnArms.STR_YOU`).
- To compare with the first placeholders: `bolBoxes` in `squad/mate.tres` and `guards/guard.tres`.

## What is where

- `title/drow_title.tscn` (+ `drow_title.gd`): the main scene. Campaign, Quiet way in, Storm the roof, which building, the raid's briefing, Options, Quit.
  **`bolDebug`, in its Inspector: what is only for testing** (Options, Debug; the lag recorder; F3's fuller page; F4; flying over the city with F; starting over with Backspace; those keys in Options). Ask `GameSettings.bolDebug` for anything else of that kind. Scenes opened by themselves in the editor have it on.
- `campaign/varrik_sohl.tres` (`CampaignPlan`, its jobs `CampaignJob`): **the campaign**: whose building, and for each job what it is for, on which floor, its words, what is different in it (`dicSettings`) and in all jobs after it
  (`dicLeaves`): any value of `TowerMissionSettings` by its name. **Another job, such as a boss at the end: one more in `arrJobs`**, with its floor and its settings; a job is won when `TowerMission` says so (`ended`).
  `campaign/campaign.gd` (`Campaign`): how far you are, the file it is kept in, the settings for the next job, and the building as you left it. While `Campaign.bolOn`, `TowerMissionSettings.chosen()` gives that job's.
- `growth/growth.tres` (`GrowthBook`): **what the team can gain**: the gear (`GearPiece`), the halves, wholes and side missions (`SideMission`), and every number, `fltFollows` among them: the share of the team's lead that guards follow. `growth/trees/*.tres` (`SkillTree`, `SkillBranch`, `Skill`):
  a class's skills, each file named as its class is in `TeamClass.DIC_ALL`; `you.tres` is your own body's. **A new class: a file there. A new style: one more branch in it.** `growth/side.tres`: what side missions start from. A job's level and whether it teaches a spell are in the campaign's file (`intLevel`, `bolTeaches`).
  `growth/growth.gd` (`Growth`): what you have and its file, points, choices, the side mission that is next, `dress()` before a mission and `win()` after it, `team_power()`, and `tougher()`, which `TowerMissionSettings` asks for its veterans and armour.
  `growth/boosts.gd` (`Boosts`): one person's shares added up, on their `HitBody`, so dreamwalking takes it along. Whoever works out a number asks there: `nodBody.objBoosts.more(&"damage")`. Another kind: a line in `DIC_WORDS`. `growth/gear_screen.gd` (`GearScreen`): the screen.
- `world/drow_world.tscn` (+ `drow_world.gd`, `DrowWorld`): starts the city and puts you on a street. Follows `bubble_city/world/city_world.gd`, finds the building, and puts up the Tower and the mission.
  The time of night is `enmTime`; how far out the city is built, and the fog with it, is `intCellsCloser`; the building is looked for from `vc3Start` outwards.
- `world/drow_streamer.gd` (`DrowStreamer`): BubbleCity's streamer, which also picks a skyscraper with a fitting roof (or makes one the right height) and makes it lower by as much as the
  Tower stands on it. Also how many districts are made at once: many behind the cover, one while you play.
- `mission/mission.tres` (`TowerMissionSettings`; `mission/wide.tres` for the wide building, `mission/raid.tres` for the raid): **how hard the mission is**: floors, guards on each, how long you may be down.
  `bolStreets`: the mission gets down to street level; off, cars and the streets' walkable map are left out. `bolQuiet` picks the quiet way in when you open the world itself (F6); from the title your choice there counts.
  `mission/tower_mission.gd` (`TowerMission`): the mission: puts the guards there, says what to do next, won or lost.
  `mission/gunship_ride.gd` (`GunshipRide`): the gunship in the mission: ways and circles with nothing in them, the seats and your view from them, when it
  lands, waits, comes and goes. `gunship/door_gun.tres`: what the door gun's bullets do.
- `tower/tower_plan.gd` (`TowerPlan`): what each floor is made of, from a number; plain boxes. `tower/tower.gd` (`Tower`): those boxes built, lit, solid and
  walkable. `tower/tower_mesh.gd` (`TowerMesh`): what you see of them, cut where one room ends (`TowerPlan.Zone`). `tower/tower_lift.gd` (`TowerLift`): a lift, its button and who it waits for; the team gets in with `Squad._board()`. BubbleCity's buildings are empty shells, so the floors are ours.
- `tower/tower_rooms.gd` (`TowerRooms`): **the hand-made rooms**, drawn in letters, one letter a square metre. To add one, copy one and change its letters (what each means is at the
  top of the file), then run `check_rooms.gd`. `tower/wide_plan.gd` (`WidePlan`, a `TowerPlan`): the wide building from them: which floors, which rooms, corridors, doors, ways down.
  `tower/wide_map.gd` (`WideMap`): its walkable map, floor by floor. `tower/tower_doors.gd` (`TowerDoors`): the sliding doors.
- `tower/tower_fan.gd` (`TowerFan`): **a big fan in a wall**: how far it blows, how strong it is, its button. `tower/fan_stream.gd` (`FanStream`): the air before it, where no gas stays. Where they hang and how many: `WidePlan._hang_fans()`, `ARR_FANS`.
  What wind does to gas is in `grenades/gas_cloud.gd`; the gunship's is `GunshipRide.wash_at()`.
- `tower/dungeon_plan.gd` (`DungeonPlan`, a `WidePlan`): **the raid's building**, all of it from a number: what is sealed, blocked and locked, where the card lies, and that all of it can be
  reached. How often each happens is at its top. `raid()` makes one for a mission by itself, `site()` one you come back to, with something to be sent for on several floors (`Goal`). It knows nothing of where it stands, so more buildings can join it later.
  `tower/tower_floors.gd` (`TowerFloors`, `Tower.nodFloors`): makes its floors as you come near, and takes them away behind you.
- `boss/boss_settings.tres` (`BossSettings`, `boss_settings.gd`): **the boss in numbers and words**: its name, how long it fires and cools, what a vent takes, the sockets, the blow, its lines. Its health and noticing are in `boss/chairman.tres`, its gun in `boss/boss_gun.tres`.
  `boss/chairman.gd` (`Chairman`, a `CorpGuard`): what it does and what hurts it. `boss/chairman_gear.gd` (`ChairmanGear`): its plates, vents, steam and blade. `boss/wall_socket.gd` (`WallSocket`): a socket. `boss/boss_fight.gd` (`BossFight`, a part of `TowerMission`): wakes it, says
  what helps, and starting near it. `boss/boss_view.gd` (`BossView`): its bar, its words, the choice. `boss/boss_spoils.gd` (`BossSpoils`): what you chose, in `user://drow_spoils.cfg`; the gun you keep is `boss/chairmans_gun.tres`. The hall itself is in `tower/dungeon_plan.gd` (`_boss_hall`).
  `mission/boss.tres`: the building to try it in. In a campaign: `resBoss` in the `dicSettings` of the job on the lowest floor; its goal's words then come from the boss.
- `music/music.tres` (`MusicSettings`, `music_settings.gd`): **which music plays when**, how loud, and how much of it. Each track (`NtTrack`) is a style of NoiseTunes and a song number: 0 is another each time, and a number
  from the NoiseTunes demo always that one. `music/drow_music.gd` (`DrowMusic`): plays it, from the title on, and watches the mission.
- `use/hold_button.gd` (`HoldButton`): **a button you hold E for**. Put one on a wall (front is +z), set `strWhat`, and listen to `pressed`; with `fltTakes` seconds of waiting, listen to `finished`.
  The mission works whichever you look at (`TowerMission._use_buttons()`); the screen shows it by itself.
- `use/use_screen.gd` (`UseScreen`): **the screen on something you use once**: the cameras' switch, the data vault. Where they are is in the plan (`TowerPlan.Display`, `_display()`); `TowerMission._make_screens()` puts them up.
  For another one: a `DisplayKind` with its words in `UseScreen.setup()`, then `wake()`, `work()` and `done()`. `TowerMission.note()` puts a short message on your screen.
- `raid/raid_explore.gd` (`RaidExplore`, `TowerMission.nodExplore`): key cards, bars, what lies about, what to look for next. `raid/raid_known.gd` (`RaidKnown`): what you know of the building, and
  the briefing's words; what the team's hackers or seers find out goes in with `tell()`. `raid/find_look.gd` (`FindLook`): what each find looks like, its name, and the button and screen of those that stand there.
  `raid/guard_radio.gd` (`GuardRadio`): the radio: who is on the move, what the guards say and how nervous they are. **Their words**: about their bosses in `lore/clans/*.tres` (`arrGossip`, `arrFears`), what any guard says and when they get
  nervous in `raid/radio_talk.tres` (`RadioTalk`). **Another thing to find**: a name in `TowerPlan.FindKind`, where it would rather be in `DungeonPlan.DIC_MORE`, its look in `FindLook`, what it does in `RaidExplore._take()`. `raid/raid_map.gd` (`RaidMap`): draws it, a floor or the building from the side.
  `raid/briefing.gd` (`Briefing`): the briefing on the title. `raid/raid_overlay.gd` (`RaidOverlay`): the map in the mission.
- `lore/clans/*.tres` (`ClanLore`, `LoreText`): **what there is to read**, clan by clan, and `story.tres` about the other lands: open one in the Inspector. They are found in the order they stand in there. Reword them as you like, but never change a
  `strKey` once players have it. `lore/journal.gd` (`Journal`): what you have found, kept in `user://drow_journal.cfg` (delete it to start again). `lore/journal_view.gd` (`JournalView`): its page.
- `player/drow_player.gd` (`DrowPlayer`): you: a `StreetWalker` with the view at the eyes, and armed. `player/street_walker.gd` (`StreetWalker`, a `Rider`): somebody on foot in the city: being put on a road or a floor, swimming, manholes,
  the subway, being caught when they fall through the world. Walking itself is `neon_vehicles/player/walk_controller.gd`.
- `player/pace.tres` (`PaceSettings`, `pace_settings.gd`): **how fast you move and how long you can run**, what there is a slider for, and keeping yours. `player/player_pace.gd` (`PlayerPace`, `DrowPlayer.objPace`):
  does it: speeds, stamina, the shaking aim. `fltBoost` is for magic that speeds you up, later: 1.5 is half as fast again, the team too. `ui/stamina_view.gd` (`StaminaView`): the bar. The team's pace: `Squad._keep_pace()`.
- `settings/game_settings.gd` (`GameSettings`, a `CityOptions`): the options, saving them (`user://settings.cfg`), and the keys you can change. `ui/options_menu.gd` (`OptionsMenu`) on `ui/tabbed_card.gd` (`TabbedCard`): their card.
  `ui/pause_menu.gd` (`PauseMenu`): Esc.
- `fleet/drow_links.gd` (`DrowLinks`): **joins the city and the vehicles to this game**. `fleet/drow_traffic.gd` (`DrowTraffic`) with `fleet/fleet_settings.tres` (`FleetSettings`, `BandCars`): which cars drive and park.
  `fleet/drow_sky.gd` (`DrowSky`) with `fleet/kit_sky_craft.gd` (`KitSkyCraft`): which craft fly.
- `player/drow_controls.gd` (`DrowControls`): the shooter's keys and pad buttons. The triggers fire and aim here instead of driving.
- `keys/key_dial.gd` (`KeyDial`): **a dial on a key**: tap, press and hold, scroll, and on to another with its key; slows time while you point. `keys/dial_list.gd` (`DialList`): what is on it, in your order, and saving that.
  `keys/dial_view.gd` (`DialView`): its menu beside the crosshair. `keys/keys_screen.gd` (`KeysScreen`): Tab: the keys, a page for how you move, one for magic, one for the dark, one for who has which class and the journal (both also on the title). For another dial: a `DialList.shared()`, a `KeyDial` with it, and listen to `chosen`;
  the menu and the screen show it by themselves. The orders' is `Squad.orders_list()`.
- `combat/rifle.tres` and `combat/weapons/*.tres` (`RifleSettings`, `rifle_settings.gd`): **every number of each gun's feel**, for the Inspector.
- `combat/rifle.gd` (`Rifle`): your guns, on the camera: which two you carry and their dial, firing, spread, recoil, aiming, reloading, how they move in your hands. Another gun: a `.tres` and a line in `DIC_GUNS`, or `DIC_CLASS_GUNS` for a class's. In a mate's body: their two.
  `combat/rifle_model.gd` (`RifleModel`): their boxes, joined into one mesh but for what moves (`make_boxes()`: each on its own), and where the hands go on each and how it is loaded (`hold_of()`; `Loads.BELOW` is the magazine from underneath, for an auto crossbow later).
- `classes/heavy.tres`, `scout.tres`, `healer.tres`, `suppressor.tres` (tech), `magic_suppressor.tres`, `necromancer.tres` (`TeamClass`, `team_class.gd`): **each class's numbers**: health, guns, how they fight by themselves, their skill, how long it lasts and takes to come back, and what else is on their 3 (`arrTricks`). Also who has which class (`user://drow_team.cfg`).
- `classes/class_abilities.gd` (`ClassAbilities`): what the five skills do, on 3, and the healing hand. A child of the Squad. In whoever casts, 3 belongs to `Spells`, which has the skill on its dial.
- `magic/magic.tres` (`MagicSettings`, `magic_settings.gd`): **what magic costs and does**, what there is a slider or a switch for, and keeping yours (`user://drow_magic.cfg`).
  `magic/spells.gd` (`Spells`, `Squad.nodSpells`): everybody's mana, the dials on 3 (yours, and one for each class that has more than a skill), casting, the tech Suppressor's foam and jammer, where a blink may land, and what the healer casts by themselves. Who casts: `bolCasts` in a class's `.tres`, `Rifle` for the free hand.
  Another spell: what to add is at the top of `spells.gd`. `magic/fire_bolt.gd` (`FireBolt`): the ball of fire and its burst. `magic/lob.gd` (`Lob`): what flies from the hand to where a snare, foam or a disease cloud comes up.
- `pets/pet.gd` (`Pet`, a `Fighter`): **somebody of yours who takes a mate's orders**: no cover, straight at whoever it is sent at. `pets/pet_pack.gd` (`PetPack`, one for each mate in `Squad.arrPacks`): their orders, where each goes, fetching who is lost, and their list on 2. Neither knows what its pets are, so another kind
  (elementals, robots) uses them as they are: `setup_pet()` and `take_in()`. `pets/necromancy.gd` (`Necromancy`, `Squad.nodNecromancy`): the necromancer's own: raising, the crowd, both taps, re-absorbing, what pets cost, and what the necromancer does without you (`consider()`, `_run_by_itself()`). Its numbers: `magic/magic.tres`, "The necromancer's";
  how much magic is in somebody, and whether there is life in them to tap: `fltMagic` and `bolLiving` in a fighter's `.tres` (the Chairman has neither).
- `combat/hindrance.gd` (`Hindrance`, `HitBody.objHinders`): **snared and slowed**, on anybody, and who resists: `legs()` and `wits()` are what is left of their pace and of how fast they react. `combat/snare_field.gd` (`SnareField`): a patch of foam or thorns.
  The disease cloud itself is in `grenades/grenades.gd` (`brew()`), and what it does to somebody in `Fighter._sicken()`.
- `combat/pulse_ring.gd` (`PulseRing`): a ring that runs out over the floor: the healing wave's, the shockwave's and the healing pulse's.
- `combat/arc_bolt.gd` (`ArcBolt`): a jagged line of light: the arc gun's, the shockwave's and the healing hand's.
- `dark/dark.tres` (`DarkSettings`, `dark_settings.gd`): **how dark it is and how well anybody sees in it**, what there is a slider for, and keeping yours (`user://drow_sight.cfg`).
  `dark/tower_lights.gd` (`TowerLights`, `Tower.nodLights`): which lamps are lit, the fuse boxes, `light_at()`. To make a floor dark from anywhere: `Tower.cut_lights(level)`; `mend_lights()`, `is_dark()`.
  `dark/blackout.gd` (`Blackout`, `TowerMission.nodBlackout`): who of the guards puts a torch on, goes to the fuse box or wears goggles, and you taking a pair. `dark/guard_torch.gd` (`GuardTorch`), `dark/heat_goggles.gd` (`HeatGoggles`).
  How far a guard sees you by what light there is: `CorpGuard.sees_as_far()`; who a shot lights up: `HitBody.fltFlash`, set in `Fight`.
  `dark/night_sight.gd` (`NightSight`): the ways you see, what dazzles, and the world's ambient light and colour, which nothing else may set. `dark/senses.gd` (`Senses`): what glows, through walls or not; whoever should not show to sensing life later goes there.
  `dark/sight_view.gd` (`SightView`): the tint and the words on the screen.
- `grenades/grenades.tres` (`GrenadeSettings`, `grenade_settings.gd`): **what the grenades do**: how many, fuses, damage, how long guards are blind, how long smoke stays.
  `grenades/grenades.gd` (`Grenades`): their dial, throwing, the dots, and what each does to whom. `grenades/grenade.gd` (`Grenade`): one in the air. `grenades/blast.gd` (`Blast`): fire, sparks, flash and bang.
  `grenades/gas_cloud.gd` (`GasCloud`): a box of the building that fills with smoke or gas, on top of `addons/web_gas`. What guards do about it is `Fighter._suffers()`; who sees through it, `Fight.can_see()`.
- `ui/gear_view.gd` (`GearView`): the guns' and grenades' lines over the rounds, and the white of a flashbang.
- `combat/combat.gd` (`Combat`): where bullets go: the ray, tracers, sparks, marks. Whoever can be shot is on `Combat.INT_LAYER` and has
  `take_hit(ShotHit)` (`combat/shot_hit.gd`).
- `combat/hit_body.gd` (`HitBody`): what bullets hit of you, a mate or a guard, their health and body armour; down and up again.
- `combat/shooting_target.gd`: a target, on the test range. `combat/guard_rifle.tres`, `combat/mate_rifle.tres`: their rifles.
- `bots/bot.gd` (`Bot`): somebody who finds their own way (it was `squad/team_mate.gd`). `bots/fighter.gd` (`Fighter`): a Bot that notices, takes cover and
  shoots. `bots/fighter_settings.gd`: **how well**: `guards/guard.tres` and `squad/mate.tres`. What guards see and hear in a fight, how fast they turn and how long a blink fools them: its group "In a fight". `bots/fight.gd` (`Fight`): who is where, what each side
  knows, shots heard, finding cover. `bots/person_model.gd` (`PersonModel`): how people look: your own model, the mannequin, or the first boxes.
- `people/person_animator.gd` (`PersonAnimator`): moves a person, whoever's model it is: all the poses, the hand signals (`_sign()`), falling and getting up. `people/person_pose.gd`
  (`PersonPose`): one pose, and mixing them. `people/person_steps.gd` (`PersonSteps`): where the feet go. **How lightly they step** is `fltGrace` in both: the slider (`PaceSettings`) times `FighterSettings.fltGrace`, which is 0 for
  whoever is no elf; for elves among the guards, later, set it in their `.tres`. `people/human_bones.gd` (`HumanBones`): finds and turns
  the bones of any humanoid skeleton. `people/mannequin.gd` (`Mannequin`): the dark elf and the guard the game comes with, made in code.
- `people/own_arms.gd` (`OwnArms`): your arms, on the camera: cut out of a whole character, put on the Rifle each frame, reloading and signalling. Where the hands go in
  each signal is in `_signal_hand()`.
- `guards/corp_guard.gd` (`CorpGuard`): a corporate security guard. **How gung-ho** each kind is: `fltGungHo` in `guards/guard.tres`, `veteran.tres` and `zealot.tres`; what that does is in the pairs of numbers at the top of the
  script. Another kind: a `.tres`, and a line in `Kind` and `DIC_KINDS`.
- `guards/holds.tres` (`HoldSettings`, `hold_settings.gd`): **what the guards' Suppressors do to you**: how much, how long, how often, and how long you have to get out. `guards/guard_suppressor.gd` (`GuardSuppressor`): the mage and the tech one, a `CorpGuard` each
  (`guards/mage.tres`, `tech.tres`); `make()` makes a guard of any kind. `guards/guard_holds.gd` (`GuardHolds`, `TowerMission.nodHolds`, `Fight.nodHolds`): what they have put down, the rings that warn you, and who is in reach.
- `guards/body_armour.tres` (`PlateSettings`, `combat/plate_settings.gd`): **how much body armour takes**. Who wears it: `fltArmoured` in the mission's settings, or `resPlates` in a kind's own `.tres`. How hard a gun or a grenade hits it: `fltBreaks` in theirs.
  What gets through a hit: `Fighter.gets_through()`, for somebody with armour of their own to override. `guards/guard_kit.gd` (`GuardKit`): what armour, veterans and the two Suppressors look like, and hanging things on anybody's chest or head.
- `quiet/quiet.tres` (`QuietSettings`, `quiet_settings.gd`): **how easily you are noticed** on the quiet way in, the alarm and the cameras.
  `quiet/quiet_way.gd` (`QuietWay`, `TowerMission.nodQuiet`): what the mission does differently then: the alarm, the switch, taking guards down.
  `quiet/security_camera.gd` (`SecurityCamera`): a camera. How a guard notices you is in `guards/corp_guard.gd`; where cameras and switches are in `tower/tower_plan.gd`.
- `nav/nav_tiles.gd` (`NavTiles`): the walkable map: 40 m tiles within 100 m of you, baked from the districts' own collision. `path()`, `walk()`,
  `nearest()`, `has_tile()`. Somebody on their way somewhere asks `path_on()`, never `path()` again and again: Godot's way changes from step to step, and they would go back and forth. All of these look at the whole map, so what is in it makes each of them slower; `bolStreets` off: no tiles while you are high up. It knows nothing of moving cars. `add_place()`: somewhere with a map of its own (the Tower).
- `squad/squad.gd` (`Squad`): the team: the orders, what is on their dial (`orders_list()`), and hand signals (`DIC_SIGNS`), where each should be, who has to be fetched, who gets whom up.
  Following, you lead: they keep behind or beside you and out of your line of fire, and one at a time goes round the side of a group.
  The numbers are at the top of `squad.gd` and `team_mate.gd`.
  `squad/team_mate.gd` (`TeamMate`): one of them, a `Fighter`.
- `squad/squad_pairs.gd` (`SquadPairs`): the order to cover, by twos: you and a partner, and the other two, who cover while you move and then come up to you.
  How far and how long are at its top.
- `dream/dream.tres` (`DreamSettings`): **how dreamwalking works**: how long a mate lets you stay, how long they rest; `bolOn` switches it off.
  `dream/dream_walk.gd` (`DreamWalk`, `Squad.nodDream`): the jump. You are always the `DrowPlayer`: jumping swaps its place, health and magazine with that
  `TeamMate`'s, who is your body from then on. So `nodPlayer` is whoever you are in; ask `home_body()`, `body_of()` and `name_of()` for whose body is whose.
  `ui/dream_view.gd` (`DreamView`): what you see of it. `people/person_mask.gd` (`PersonMask`): the mask, on any model's head.
- `gunship/gunship.tscn` (+ `helicopter_controller.gd`, `HelicopterController`): the helicopter for the drop and the pick-up. It flies
  itself: `fly_along()`, `land_at()`, `hold_at()`, `circle()`; or you do: `sit()`, `read_stick()`, `bolAutopilotOnly`; passengers go at `seat_transform(i)`; each side door has a gun, whose zoom is `fltZoomFov` and heat is `fltHeatSeconds`,
  `fltHotFrom`, `fltHotSpreadDeg` (0: shots don't go wider) and `bolSteam`. Solid only while it stands.
  The model is a placeholder. The script is the same file as in JyveAFK/VehicleControllers: make any fix in both.
- `test/range.tscn` (+ `range.gd`, `range_player.gd`): the test range. Open it and press F6; it loads at once, without the city. Tab has the movement sliders here too.
- `test/check_mission.tscn` (+ `check_mission.gd`): plays a whole mission by itself; see "Checking a change". `test/check_quiet.gd` (`CheckQuiet`): its part for the quiet way in.
  `test/check_boss.gd` (`CheckBoss`): the Chairman; `test/boss_show.tscn` takes pictures of it. `test/check_weapons.gd` (`CheckWeapons`): the guns and grenades. `test/check_spells.gd` (`CheckSpells`): the spells. `test/check_suppressors.gd` (`CheckSuppressors`): the two Suppressors. `test/check_holds.gd` (`CheckHolds`): the guards' own; `test/holds_show.tscn` takes pictures of them. `test/check_necromancer.gd` (`CheckNecromancer`): the necromancer and their pets. `test/check_fans.gd` (`CheckFans`): the big fans. `test/check_pace.gd` (`CheckPace`): how you move. `test/check_guards.gd` (`CheckGuards`): how gung-ho the guards are.
  `test/check_streets.gd` (`CheckStreets`): watches, in every run, that nothing of the streets is made high up.
  `test/check_wide.gd` (`CheckWide`): the wide building. `test/check_raid.gd` (`CheckRaid`): the raid. `test/check_finds.gd` (`CheckFinds`): what is in its side rooms. `test/check_lift.gd` (`CheckLift`): the lift and its button, for both.
- `test/guns.tscn` (+ `guns.gd`): pictures of every gun in your hands and a team mate's, and of loading it: `godot --path . res://drow/test/guns.tscn -- --out=FOLDER` (also `--only=crossbow`, `--left`).
- `test/people.tscn` (+ `people.gd`): all the people do, side by side, and its check (your own arms too).
- `looks/room_looks.tres` (`RoomLooks`, `RoomLook`, `SurfaceLook`): **what each kind of room is made of**: colour, how dull, how metallic, and the sheet's area, for floors, walls and ceilings. Open it in the inspector.
- `looks/sheet_parts.gd` (`SheetParts`, + `sheet_parts.gdshader`): the one material of everything in the Tower that doesn't glow, its doors and its lift, plain or from the city's texture sheet, and of the gunship when a sheet is on. It shows the
  buildings' own pictures, and has the "Indoor shine" option. `looks/sheet_looks.gd` (`SheetLooks`), `sheet_looks.tres`: **which area goes where**.
- `sound/`: placeholder sounds, made by `tools/make_sounds.py`.
- `lag/drow_lag.gd` (`DrowLag`): **tells the lag recorder** (`addons/lag_recorder`, its README says how to read a file) what goes on: floor, guards, alarm, place, and whose the pieces in view are.
  The clocks for guards, team, cover, people's bones and music are in `Fighter`, `Fight`, `PersonAnimator` and `DrowMusic`. What a fighter does in a tick goes in `_tick()`, not `_physics_process()`.
- `tools/check_overlaps.gd`: finds faces of the Tower's boxes in the same place, which flicker. Run it after changing `tower_plan.gd`; the first lines of the
  file say how.
- `tools/check_growth.gd`: what the team gains between missions: files, points, choices, power, and where halves lie.
- `tools/check_rooms.gd`: every drawn room, and wide buildings and raids: right size, all of it can be reached, no way round a locked door, no way to fall out. `-- show=5` draws a building's floors in letters, `-- raid=5` a raid's.
- `ui/mission_view.gd` (`MissionView`): the mission on your screen: what to do, the way, health, orders, hits, the door gun's heat, the end.
- `ui/crosshair.gd` (as wide as the spread, and the hit mark), `ui/ammo_label.gd`, `ui/frame_label.gd` (F3, and its fuller page), `ui/drow_cover.gd` (the loading cover without the pizza, and this game's words for what the city says it is doing, `DIC_WORDS`).

## City updates

The city, the vehicles and what both use are fixed copies from their own repositories; `parts.cfg` says which version each is. To take the newest:

```
godot --headless --path . -s neon_shared/tools/parts.gd -- --update=neon_shared
godot --headless --path . -s neon_shared/tools/parts.gd -- --update=neon_vehicles
godot --headless --path . -s neon_shared/tools/parts.gd -- --update=bubble_city
godot --headless --path . -s neon_shared/tools/parts.gd -- --update=model_override
```

`model_override` comes straight from ModelOverride, as NeonShared's copy is an older one without the Characters tab. Never change any of them here: make the change in its own repository, then update. Without the part after `--` the
same tool checks that nobody did. After an update, look whether `bubble_city/world/city_world.gd` starts something new that belongs in `DrowWorld` too, and whether `city_loading.gd` still says what `DIC_WORDS` in `ui/drow_cover.gd` goes by, then do "Checking a change".

### Ours outside drow/

- `project.godot`: the name gives this game its own settings folder; `game/start_up` runs `GameSettings.setup()` for the city's and the vehicles' own scenes too.
- `addons/web_gas/`, `addons/web_shared/`: smoke and gas, copied from JyveAFK/WebSDFCloud (MIT; its licence is beside them). Only the paths in them differ: make fixes there.
- `addons/lag_recorder/`: the lag recorder, made here, but it knows nothing of this game, so that it can get a repository of its own. Keep it that way; after a change run its check (its README).
- `addons/noise_tunes/`: the music, copied as it is from JyveAFK/NoiseTunes (pull requests 17 and 18). Make changes there, and copy the folder again.
- `model_characters.cfg`: ours, but it has to be in the project's top folder.
