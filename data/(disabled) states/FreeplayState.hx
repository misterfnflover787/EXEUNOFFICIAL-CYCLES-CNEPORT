// data/states/FreeplayState.hx
// Return hook for the Sound Test.
// Codename Engine always returns to FreeplayState after a non-story song. When the song was launched
// from the Sound Test (PCM 07 / DA 07 -> "cycles"), SoundTestState.hx tags the loaded chart with a
// flag; this script reads and clears that flag and sends the player back to the Sound Test.
// Songs started from anywhere else are not tagged, so Freeplay behaves normally.
import funkin.backend.MusicBeatState;

function create() {
	var song = PlayState.SONG;
	if (song == null || song.meta == null || song.meta.customValues == null) return;

	if (Reflect.field(song.meta.customValues, "exeReturnToSoundTest") == true) {
		Reflect.setField(song.meta.customValues, "exeReturnToSoundTest", false);
		MusicBeatState.skipTransOut = true;
		MusicBeatState.skipTransIn = true;
		FlxG.switchState(new ModState("SoundTestState"));
	}
}
