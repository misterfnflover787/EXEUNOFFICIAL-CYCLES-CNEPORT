import funkin.backend.MusicBeatState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

function onStateSwitch(event) {
    if (event == null || event.substate == null)
        return;

    if (Type.getClassName(Type.getClass(event.substate)) != "funkin.menus.FreeplayState")
        return;

    var song = PlayState.SONG;
    if (song == null || song.meta == null || song.meta.customValues == null)
        return;

    if (Reflect.field(song.meta.customValues, "exeReturnToSoundTest") != true)
        return;

    Reflect.setField(song.meta.customValues, "exeReturnToSoundTest", false);
    event.cancelled = true;

    MusicBeatState.skipTransOut = true;
    MusicBeatState.skipTransIn = true;
    FlxG.switchState(new ModState("SoundTestState"));
}

