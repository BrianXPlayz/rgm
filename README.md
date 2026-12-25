# REACTOR GRANDMASTERS ~ Powerful Pulse
REACTOR GRANDMASTERS ~ Powerful Pulse is a concept that combines elements of ARIKA's TGM series... with REACTOR CORE GAMES.

## why I made it
I've had the idea in the back of my head for a long while now. It originated as a joke I had with some other members of the reactor core game community, but now, thanks to Taiyaki, I've had the incentive to bring it to life. This isn't actually the first reactor core game I've worked on with in-depth movement, but it's the one that leans the most into movement, to the point the reactor core is just the setting. The movement system was inspired by the concept of a Limiter Cut in Crazy Taxi.

## controls
- WASD - move
- LCTRL - fast fall (invincible during fastfall)
- LSHIFT - dash (invincible during dash)
- LALT - lock camera
- M2 - (Hold) Stride Stance, (Release) End Stride

## Stride Stance
Stride Stance makes you drift around and maintain speed when held.
When not holding movement keys while in Stride Stance, you will charge a Stride.
When holding the key to move BACKWARD while in Stride Stance, you will charge a Full Stride, but lose speed.
Stride is available when a yellow ring flashes on your character. Full Stride is available when a cyan ring flashes on your character.
Release M2 to execute a Stride or Full Stride. The Full Stride is faster.

## Dashing / Fast Falling
Attacks with a BLUE FLASH beforehand can be **parried**. Dash into them to do so.
Unparryable attacks will simply be dodged if you dash into them.
There is **NO PARRY BUTTON.**

Using these abilities costs Flow, the blue bar below your health on the bottom left. You can still dash without Flow, but you won't be intangible during it.
Dashing and fast falling also **attack** nearby enemies. Combine your abilities to take care of any raiders in the facility.

## how to play
Go to https://www.roblox.com/games/72701298736394/Reactor-Grandmasters-Powerful-Pulse to access the game, and install Roblox if need be.
From there, follow ingame instructions, and good luck!

## ai disclaimer
- The ONLY AI used for code was Roblox Studio Script Editor's built-in autocomplete. AI was never used to generate entire sections of code or to generate specific functions, algorithms, or logic. No more than 1-2 lines were generated at a time, and the only approved suggestions were from when the AI suggested exactly what I had been thinking, character for character. It was used infrequently and only for minor purposes such as the following:
```lua
local tempTweens = {
	ts:Create(sScreen.Cool, infoIn, {Position = UDim2.fromScale(0, 0)}),
	-- AI suggested the following line
	ts:Create(sScreen.Cool, infoOut, {Position = UDim2.fromScale(-1, 0)}),
}
```
- This was not marked as AI by hackatime, but I am putting it here JUST TO BE SAFE.
- Outside of code, AI was only used to find bugs, propose solutions to problems that were truly too difficult for me to solve in a timely manner, and to double-check my logic. No code was directly added by AI to fix said bugs.
- This includes a problem where some rooms were being visited far less often than others. To make the distribution between rooms relatively even, I suggested rooms be picked with a weighted approach, then AI suggested a "semi-weighted" approach, where the probability of picking any room to be sent to after the last was (some floor %) + (weighted pick %). AI then generated a suggested table of weights. This problem was far beyond my knowledge. Around 2-3 minutes of coding time may be logged during the process of adding the weights, the only thing that is AI-generated. They are not implemented yet, every room has weight 1 as we speak.
- When recovering my missing commit history, Claude Sonnet 5.6 was used to report what it thought happened. I then double-checked with the actual commits and then wrote commit notes based on that, not copypasted from the actual AI report.
## asset reuse notice
The following was reused from an older project. Some AI code (<5%) was mixed in during that older project. Collaborators on the older project were contacted for permission to use the assets they worked on, if any.
Copypasting these in did not count any Hackatime minutes, as far as I know. 10 seconds each, at most.
These were later modified, but only to add features and values relevant to this game.
- All of CharacterHandler
- ReplicatedStorage.DataStoreHandler
- ValueInit and CharInitiation and CollectionsHandler in ServerScriptService.Globals
- Everything in GlobalPScripts
- Settings, Cutscenes, Popups, and Music GUI (scripts only)
- ReplicatedStorage.CombatItems (for hitboxes and stuff)
- Buffers, ValueTables, part of Databases.CombatInfo (ReplicatedStorage.Modules)
- Audio in game.Workspace and the sounds used there (not counting sounds for Stride kicks)
## non-first party assets
This game uses Adonis. It is not shown in the repo for commits after 12/24, 12:05PM.
Sound effects were sourced from the Roblox Creator Store. Sources include, but are not limited to:
- Team Fortress 2
- Half-Life 1/2
- Pro Sound Effects
- pixabay
- Bandlab Samples (Free)
- Metal Gear Rising: Revengeance
- The Battle Bricks
- Escape From Tarkov
- FNAF ("I always come back")
- Samsung
Textures for VFX, UI, and other things (such as the job application jumpscare) were also sourced from the Roblox Creator Store. Sources here are even more unclear, but include the images from:
- Better Particles (Plugin)
- Lucide
## commit time notice
(For reviewers)
I didn't know that all code had to be put into GitHub until ~20 hours in, and this was my first Hack Club project.
Some of the first 20 hours was building the walls, floors, and ceilings of the facility, as well as the Stride movement ability. The other half was setting up the actual systems behind the game, like the scorer. Aside from datastore, I had to make these from (relatively) scratch, with some code copypasted from older projects with similar systems.

The file "first20HoursCommitMessages.md" contains a list of "commit messages" for those first 20 hours. (WIP)
Alternatively, check the branch "first-20-hours-versions" for a view of the source code during those commits. It has retroactively timestamped commits showing what happened during those hours.
**These commits DO NOT HAVE DESCRIPTIONS!** Go to **first20HoursCommitMessages.md** to see the descriptions!

### Irregular Time Distribution
Furthermore, Hackatime would often not count full minutes during the process of placing all of the hazards and lights around the facility. However, it would often overcount full minutes when designing more detailed models.
According to my estimations, these two phenomena ended up canceling each other out. I took every step possible to avoid overstating my hours on Hackatime.

Some coding time may also seem inflated. But this project was never meant to be a one-and-done. I made the code such that, months or even years in the future, I won't go back to this project and have a spaghetti codebase to look at. Every safeguard and every redundancy I put in was so I wouldn't do triple the work in three months. This is a habit I've built over three years of serious coding.