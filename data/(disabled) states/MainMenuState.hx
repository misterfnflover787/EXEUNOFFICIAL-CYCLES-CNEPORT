// data/states/MainMenuState.hx
// Redirects Codename Engine's built-in MainMenuState to the ported EXE state (data/states/EXEMenu.hx,
// loaded through ModState). The switch is deferred to the first update frame instead of create():
// switching while the built-in state is still being constructed can raise "Null Object Reference".
import funkin.backend.MusicBeatState;

var redirected:Bool = false;

function update(elapsed:Float) {
	if (redirected) return;
	redirected = true;
	MusicBeatState.skipTransOut = true;
	MusicBeatState.skipTransIn = true;
	FlxG.switchState(new ModState("EXEMenu"));
}
