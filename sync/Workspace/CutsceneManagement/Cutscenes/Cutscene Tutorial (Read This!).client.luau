--[[
Cutscenes Tutorial

Cutscenes usually consist of 3 main elements, voicelines, captions, and camera tweens.
Story cutscenes only apply changes on the client scale, so script those here.
For certain jokes involving audio, you can play voicelines manually. Don't worry, changes are restricted to the cleint.


** Tweens
Tweens are used to move the camera around, the tweenService variable is used.
To make a camera tween, use this syntax:

local (name here) = tweenService:Create(subject, tweenInfo, {properties})
* Subject - The subject of the tween, usually the camera. (Instance)
* TweenInfo - Information about the tween. See below. (TweenInfo)
* Properties - The properties of the subject that are being changed. (Table)
  * For each property changed, use this syntax: PropertyName = newvalue

To make a TweenInfo, use this syntax:

TweenInfo.new(time, easingStyle, easingDirection, repeatCount, reverses, delayTime)
* Time - How long the tween lasts (Float/Integer)
* EasingStyle -  The easing style, check https://create.roblox.com/docs/reference/engine/enums/EasingStyle for more information (Enum.EasingStyle)
* EasingDirection -  The direction of the easing style. (Enum.EasingDirection)
* RepeatCount -  How many times you want the tween to repeat (Integer)
* Reverses -  Whether the tween reverses (Boolean)
* DelayTime -  How much time you want the tween to be delayed (Float/Integer)

Remember, you have to :Play() a tween in order for it to play.                  "meirl" - Demon
Tweens can also be :Pause()'d and :Cancel()'d. :Cancel() undoes the tween.
You can also tween.Completed:Wait() to time certain events.


** Captions
Starting a cutscene automatically hides all other GUIs except for a few core ones.
In the Cutscenes GUI, where cutscenes are parented to, there are 2 caption spaces, BottomCaption and TopCaption.
Edit these as you would any other TextLabel.


** Voicelines
Unfortunately, the VoicelinesManager is in ServerScriptService. That requires a workaround.
Thankfully, we have one! Each cutscene has a normal script inside, VoicelinePlayer!
Simply invoke the remote function GetVoiceline with this syntax:

script.Parent.GetVoiceline:InvokeServer(group, name)
* Group - The group the voiceline is in (String)
* Name - The name of the voiceline (String)

This will return a table. The first value is the sound ID of the voiceline, and the second value is the playback region.
To use a voiceline, make sure your sound has PlaybackRegionsEnabled as true.
Set the PlaybackRegion to the second value and the SoundId to the first value, wait until loaded, and play the sound!
You can place sounds on the GUI for a 2D sound or place them on parts for 3D sounds. Just make sure to adjust the RollOffMaxDistance and RollOffMinDistance accordingly.


** Additional Info
To show cinematic bars, set the BottomBar and TopBar to be visible.
The GUI comes with a solid color frame called Fade, use tweens on it as you see fit.

** In-Script Values
Certain values are parented to the script - here they are:
- MaxDesync: The cutscene will wait for this long for it to be activatable
  if the ActionState CanDialogue is false

** Arguments To Cutscenes
When calling StartCutscene, any arguments after the 1st should automatically be passed on
through a BindableEvent called SetParams. This will automatically occur
in the CutsceneHandler thing lol
]]--