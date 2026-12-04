var fadeOverlay:FlxSprite = null;
var fadeTween:FlxTween = null;
var finishImmediately:Bool = false;

function getStateName(target:Dynamic):String {
	if (target == null) return "";

	var scriptName = Reflect.field(target, "scriptName");
	if (scriptName != null && Std.string(scriptName) != "")
		return Std.string(scriptName);

	var cls = Type.getClass(target);
	if (cls == null) return "";

	var fullName = Type.getClassName(cls);
	var dot = fullName.lastIndexOf(".");
	return dot >= 0 ? fullName.substr(dot + 1) : fullName;
}

function isSoundTestReturn():Bool {
	var song = PlayState.SONG;
	return song != null
		&& song.meta != null
		&& song.meta.customValues != null
		&& Reflect.field(song.meta.customValues, "exeReturnToSoundTest") == true;
}

function isExeMenuState(name:String):Bool {
	return name == "TitleState"
		|| name == "MainMenuState"
		|| name == "EXETitle"
		|| name == "EXEMenu"
		|| name == "OptionsMenu"
		|| name == "CreditsMain"
		|| name == "FreeplayState";
}

function create(event):Void {
	var fromState = getStateName(FlxG.state);
	var toState = event.newState == null ? fromState : getStateName(event.newState);

	if (event.transOut && fromState == "EXEMenu" && toState == "SoundTestState") {
		event.cancelled = true;
		finishImmediately = true;
		return;
	}

	if (!event.transOut && fromState == "SoundTestState") {
		event.cancelled = true;
		finishImmediately = true;
		return;
	}

	if (toState == "FreeplayState" && isSoundTestReturn())
		return;

	if (!isExeMenuState(fromState) && !isExeMenuState(toState))
		return;

	event.cancelled = true;

	var isOut:Bool = event.transOut;
	fadeOverlay = new FlxSprite().makeGraphic(
		transitionCamera.width,
		transitionCamera.height,
		0xFF000000
	);
	fadeOverlay.scrollFactor.set();
	fadeOverlay.cameras = [transitionCamera];
	fadeOverlay.alpha = isOut ? 0 : 1;
	add(fadeOverlay);

	fadeTween = FlxTween.tween(
		fadeOverlay,
		{alpha: isOut ? 1 : 0},
		0.55,
		{
			ease: isOut ? FlxEase.quadIn : FlxEase.quadOut,
			onComplete: function(_) {
				fadeTween = null;
				finish();
			}
		}
	);
}

function postUpdate(elapsed:Float):Void {
	if (!finishImmediately) return;
	finishImmediately = false;
	finish();
}

function destroy():Void {
	if (fadeTween != null) {
		fadeTween.cancel();
		fadeTween = null;
	}
	fadeOverlay = null;
	finishImmediately = false;
}
