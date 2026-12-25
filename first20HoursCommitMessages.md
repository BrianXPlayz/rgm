# Preface
Most of these notes are related to building and stuff I clearly remember. Apart from that, check the actual commit notes on Github.
Note that some hours will have little to no changes. This is because they were not counted in full by Hackatime, and at that time I was probably on a meal break or doing my college essays. This entire project was made during an extremely stressful time.
Any gaps of more than 1 hour are times I took a break.

Altogether this added to around 20 Hackatime hours, despite appearing as more. I believe that figure is accurate.

THERE MAY BE DISCREPANCIES, because this is a while ago.

# 11/26/2026
## 9:03 PM
Started work on the project. At this point, the only thing I had was an icon for repairable hazards and the ingame UI. Both went through revisions.
Anything present at this point framework-wise was either a direct rip or basic modifications from the BCEGC framework.
## 9:40 PM
CharPack was split into the current CharacterHandler system. VFX on Damaging status of hazard indicator added, and some renaming.
At this point my phone's battery died and I had to go to sleep early.

# 11/27/2026
## 8:28AM
Start of day.
Added steering, braking, and backwards inputs to Stride kicks. Didn't work yet, but inputs did.
SP is renamed to Surge.
## 9:12AM
Full Stride was added as a feature. Stride, at this point, seemed to work.
## 10:09AM
Started work on the reactor model, replaced placeholder particles in Stride somewhat
## 11:05AM
Finished the now-final Stride particles for the base effects (looks kinda like surfing!)
## 12:01PM
Added the effects for charging a Stride, boosting, and charging/using a Full Stride
## 12:58PM
Stride now fully (mostly) functions as a movement ability. It can only be used in certain states, it sets character state to Kicks, and it plays all the particles and sounds needed.
(At this point, I took a break.)
## 1:54PM
Started working on the core chamber and added a splash effect to Stride, because when you kick off from one... well, it logically follows
## 2:51PM
Finished work on the core chamber, except for a few lights. I remember that at the time, I was listening to an aGameScout video about the Dr. Mario speed world record being broken mid tournament, and the guy LOST that game!
## 3:43PM
Started working on the core control room, and also added the main screen UI to the control room. Did some more work on the reactor chamber. Lights went in.
## 4:31PM
Designed the hallway model, and the hallway corner model. Both created the first path out of the control room (as well as the sign showing where it led to)
## 5:12PM
Scorer was added to keep track of players' runs, which was a modified version of BCEGC's DisasterScorer and MissionScorer. It was in a very rough state.
Probably took a dinner break around this point, then got back to modeling the first room.
## 6:00PM
Gamemodes added as a folder w/ ModuleScripts. Each one runs per gamemode, from Scorer. Integrity was added and you fail at 0.
Given a planned Versus mode after the jam, a Facilities folder was added.
## 7:00PM
Very basic Test mode was added, and sections advanced when you got enough power. COOL/STALE system in place, as well as a function to add Rank Points.
## 7:40PM
Every player gets their own facility. FacilityPack was created, and would later run per facility. Managed by the Gamemode that a player starts.
Non-testers are no longer kicked.
## 8:36PM
HazardManager added to FacilityPack. At this point, there was no distinction between Obstacles (repairable hazards) and Hazards (persistent).
## 9:33PM
Made the layout for the first room finished hallways wise, and had three more floors placed down for other rooms.
## 10:25PM
Layout was expanded to about half of the floors for the planned rooms being done at this point. Sometime in this period, a model for a hallway divider was created (placed at the end of a hallway)
## 11:20PM
All floors for the planned rooms, and by extension, all of the hallways, were placed.
## 11:41PM
Around half of the rooms at this point had walls and a ceiling, but no lights. This was a semi-manual, painful, agonizing process.
I went to sleep.

# 11/28/2026
## 9:27AM
Start of day.
## 9:55AM
A few more rooms had walls and ceilings at this point. Took a break.
## 12:33PM
Came back from the break.
At this point, only a few rooms (3-4 iirc) had no walls or ceilings. All were named.
## 1:13PM
The first boulder reached the top of the hill.
All rooms had appropriate walls and a ceiling. Lights still nowhere to be found some places.
Furthermore, did some tuning to Stride, which was now RMB instead of LCTRL. Packages linking back to BCEGC code removed for this-game-specific modifications.
## 2:09PM
Started working on the structure of any facility (preparing it for actual navigation). Obstacles folder created.
FacilityPack is now loaded by every gamemode.
## 3:02PM
Added a bunch of audio from BCEGC to the game, and removed some placeholder references I used to develop Scorer.
HazardManager got turned to its near-final state, now serving both obstacles and hazards.
At this point I took a break.
## 6:41PM
Came back from my break.
Started tracking down the graph for rooms, and the hallways between each.
## 7:39PM
Nodes added to be used for my own navigation while building.
All rooms are now graphed in an adjacency "matrix".  
## 8:31PM
Obstacles now have classes (only 1 so far), and an intensity curve exists. ToggleObstacle now reads the new IntensityInfo attribute of a tracker to determine warn/damage time.
## 9:31PM
Obstacles that are cleared now fire an event. This is to prevent a circular dependency between ObstacleManager & [the running gamemode module]
## 10:01PM
Obstacles now progress between Warning, Active, Damaging states on dt.
Attributes used to prevent instance clutter if I had used Values
End of day.

# 11/29/2026
## 11:32AM
Start of day. Nothing changed

## 12:32PM
Obstacles now belong to players, so you can't shut off your opponent's obstacles in VS (once I do it).
The Chain system started production. It was unbalanced.
## 1:29PM
Obstacles can now chain successfully. However, as I'd later find out, this system made some rooms too rare. Chains activate one hallway, then the next depending on where they left off.
Chains yield until all obstacles cleared.
## 2:09PM
Chains can now be reset and cancelled. Why didn't I think of that earlier?
You can toggle multiple obstacles at a time.
## 3:09PM
Runs now have StartRequest, and Scene events control stuff like READY/GO. Runs don't begin yet.
## 3:50PM
The READY/GO animation and loading screen started production.
## 4:22PM
SP-related events have been, correctly, renamed to Surge events (add, remove, set). Assets now preload before you enter the game.
END OF DAY
## Extra Notes
When going through version history, I saw 2 extra times at 5:39PM and 9:11PM. Both were just me going idle, no work was done.

# 11/30/2026
## 11:24AM
Start of day. This commit was at lunch in the school cafeteria.
Added a very basic title screen with only a start button. It wasn't even used.
## 12:05PM
Entered my Latin class, and I were allowed my devices. I finished work early.
Scorer can now handle start and restart requests. Run data is now sent to the client, via 2 channels: ReliableUpdateData and UpdateData.
## 12:55PM
Section times are now, instead of just incrementing on dt, a list of start/stop times.
Add up the space in between to get the full time of a section.
A utility to resolve a total time from a list of intervals was added.
Utilities modules removed.
After this commit, the remaining classes didn't allow devices.
## 3:40PM - 3:45PM
This was listed in version history, but after further comparison was just me idling. Not counted
## 4:46PM
ModeStarted now sends the mode name so that runInfo could be set (wasn't finished)
## 5:30PM
READY/GO animation continued production, and probably finished.
SettingVote was fixed, and the IntervalResolve module was expanded to have an ignoreEnds feature
## 5:54PM
TEST mode now had the full start sequence: show "SHIFT START / REACTOR GRANDMASTERS / (MODE NAME)" then READY/GO and then clock starts
Rank table added to ModeInfo; this would not stick as the place I put it
Full Stride now gives 70 speed
After this point, normal commit history resumed.