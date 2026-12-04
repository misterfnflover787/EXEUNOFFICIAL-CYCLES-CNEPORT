// data/states/SoundTestState.hx
// Port of EXEUNOFFICIAL source/states/SoundTest.hx (Psych Engine) to Codename Engine.
// Opened from the main menu through new ModState("SoundTestState").
//
// The normal Sound Test (PCM / DA keypad, labels, digits, scrolling background, window-title arrows)
// is preserved. The ONLY unlock code kept is the original  PCM 07 / DA 07  entry (extraCodes.json:
// { "code": [7,7], "weekName": "LORDX" }, the week that contains the song "cycles").
// Instead of loading the whole LORDX story week it launches the single song "cycles".
// Every other code of the original (all other extraCodes.json entries, 12-25, 19-91, 09-23, 11-21,
// 24-04 achievement, SoundTestSubState video/image viewer) was removed.
import flixel.addons.display.FlxBackdrop;
import funkin.backend.MusicBeatState;

// ---- the single remaining unlock code -------------------------------------------------------
var CYCLES_PCM:Int = 7;
var CYCLES_DA:Int = 7;
var CYCLES_SONG:String = "cycles";
// stored in PlayState.SONG.meta.customValues so data/states/FreeplayState.hx can send the player
// back here when the song ends / is exited (CNE returns to Freeplay after a non-story song)
var RETURN_FLAG:String = "exeReturnToSoundTest";

var ARROW_ICONS:Array<String> = ["^", "<", "v", ">"];

var backdrop:FlxBackdrop;
var whiteBG:FlxSprite;
var pcmLabel:FlxSprite;
var daLabel:FlxSprite;
var pcmDigits:Array<FlxSprite> = [];
var daDigits:Array<FlxSprite> = [];
var digitFrames:Array<Dynamic> = [];
var errorText:FlxText;

var pcmValue:Int = 0;
var daValue:Int = 0;
var cooldownTimer:Float = 0.1;
var isPCMSelected:Bool = true;
var currentArrowIndex:Int = 0;
var arrowTimer:FlxTimer;
var previousWindowTitle:String = null;

var mouseWasRight:Bool = false;
var changeHold:Float = 0;
var soundCooldown:Bool = true;
var transitioning:Bool = false;

// ---------------------------------------------------------------- helpers

function playExeSound(name:String, ?volume:Float = 1, ?fallback:String = null):Void {
	var path = Paths.sound("exe/" + name);
	if (Assets.exists(path))
		FlxG.sound.play(path, volume * Options.volumeSFX);
	else if (fallback != null)
		FlxG.sound.play(Paths.sound(fallback), volume * Options.volumeSFX);
}

function goTo(newState:Dynamic, ?skipTransitionOut:Bool = true, ?skipTransitionIn:Bool = true):Void {
	MusicBeatState.skipTransOut = skipTransitionOut;
	MusicBeatState.skipTransIn = skipTransitionIn;
	FlxG.switchState(newState);
}

// ---------------------------------------------------------------- create

function create() {
	try {
		if (Application.current != null && Application.current.window != null)
			previousWindowTitle = Application.current.window.title;
	}
	catch (e:Dynamic) {}

	CoolUtil.playMusic(Paths.music("exe/pause"), false, 1, true, 102);

	createBackground();
	createTitle();
	createLabels();
	createNumbers();
	startArrowAnimation();
	updateLabelColors();

	whiteBG = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFFFFFF);
	whiteBG.alpha = 0;
	whiteBG.scrollFactor.set();
	whiteBG.screenCenter();
	add(whiteBG);

	errorText = new FlxText(0, FlxG.height - 60, FlxG.width, "", 24);
	errorText.setFormat(Paths.font("SonicFont.ttf"), 24, 0xFFFFFFFF, "center");
	errorText.alpha = 0;
	add(errorText);
}

function createBackground() {
	backdrop = new FlxBackdrop(Paths.image("menus/soundtest/bgtest"), FlxAxes.XY);
	backdrop.scale.set(3.0, 3.0);
	backdrop.velocity.set(-50.0, -50.0);
	backdrop.antialiasing = false;
	add(backdrop);
}

function createTitle() {
	var title = new FlxSprite().loadGraphic(Paths.image("menus/soundtest/soundtest"));
	title.antialiasing = false;
	title.scale.set(3.0, 3.0);
	title.updateHitbox();
	title.screenCenter(FlxAxes.X);
	title.x = Std.int(title.x);
	title.y = (FlxG.height / 2) - 220.0;
	add(title);
}

function createLabels() {
	var pcmX:Float = (FlxG.width / 6) + 100.0;
	var daX:Float = FlxG.width * 0.6;
	var labelY:Float = (FlxG.height / 2) - 70.0;

	pcmLabel = new FlxSprite(pcmX, labelY);
	pcmLabel.frames = Paths.getFrames("menus/soundtest/pcm");
	pcmLabel.animation.addByPrefix("idle", "pcm idle", 24, false);
	pcmLabel.animation.addByPrefix("selected", "pcm selected", 24, false);
	pcmLabel.animation.play("idle");
	pcmLabel.antialiasing = false;
	pcmLabel.scale.set(3.0, 3.0);
	pcmLabel.updateHitbox();
	add(pcmLabel);

	daLabel = new FlxSprite(daX, labelY);
	daLabel.frames = Paths.getFrames("menus/soundtest/dano");
	daLabel.animation.addByPrefix("idle", "dano idle", 24, false);
	daLabel.animation.addByPrefix("selected", "dano selected", 24, false);
	daLabel.animation.play("idle");
	daLabel.antialiasing = false;
	daLabel.scale.set(3.0, 3.0);
	daLabel.updateHitbox();
	add(daLabel);
}

function createNumbers() {
	var frames = Paths.getFrames("menus/soundtest/numbers");
	for (i in 0...10)
		digitFrames.push(frames.getByName("numbers " + i + "0000"));

	var pcmX:Float = (FlxG.width / 6) + 270.0;
	var daX:Float = (FlxG.width * 0.6) + 150.0;
	var numberY:Float = (FlxG.height / 2) - 70.0;
	var digitScale:Float = 3.0;
	var digitGap:Float = 8.0 * digitScale;

	for (i in 0...2) {
		var pd = new FlxSprite(pcmX + i * digitGap, numberY);
		pd.frames = frames;
		pd.antialiasing = false;
		pd.scale.set(digitScale, digitScale);
		pd.updateHitbox();
		add(pd);
		pcmDigits.push(pd);

		var dd = new FlxSprite(daX + i * digitGap, numberY);
		dd.frames = frames;
		dd.antialiasing = false;
		dd.scale.set(digitScale, digitScale);
		dd.updateHitbox();
		add(dd);
		daDigits.push(dd);
	}
}

// ---------------------------------------------------------------- window title arrows

function startArrowAnimation() {
	updateWindowTitle();
	arrowTimer = new FlxTimer().start(3.0, function(_) {
		currentArrowIndex = (currentArrowIndex + 1) % ARROW_ICONS.length;
		updateWindowTitle();
	}, 0);
}

function updateWindowTitle() {
	try {
		var arrow:String = ARROW_ICONS[currentArrowIndex];
		if (Application.current != null && Application.current.window != null)
			Application.current.window.title = arrow + " SOUND TEST " + arrow;
	}
	catch (e:Dynamic) {}
}

function updateLabelColors() {
	if (isPCMSelected) {
		pcmLabel.animation.play("selected");
		daLabel.animation.play("idle");
	}
	else {
		pcmLabel.animation.play("idle");
		daLabel.animation.play("selected");
	}
}

// ---------------------------------------------------------------- input

function handleSelection() {
	if (controls.RIGHT_P || controls.LEFT_P) {
		isPCMSelected = !isPCMSelected;
		updateLabelColors();
	}

	var mouseRight:Bool = FlxG.mouse.x > FlxG.width / 2;
	if (mouseRight != mouseWasRight) {
		mouseWasRight = mouseRight;
		isPCMSelected = !mouseRight;
		updateLabelColors();
	}
}

function handleValueChange(elapsed:Float) {
	var change:Int = 0;
	var step:Int = FlxG.keys.pressed.SHIFT ? 3 : 1;
	var wheel = FlxG.mouse.wheel;

	if (controls.DOWN_P || wheel < 0) {
		cooldownTimer = 0.1;
		change = step;
		changeHold = 0;
	}
	else if (controls.UP_P || wheel > 0) {
		cooldownTimer = 0.1;
		change = -step;
		changeHold = 0;
	}

	if (controls.DOWN || controls.UP) {
		var checkLastHold:Int = Math.floor((changeHold - 0.3) * 10);
		changeHold += elapsed;
		var checkNewHold:Int = Math.floor((changeHold - 0.3) * 10);

		if (changeHold > 0.3 && checkNewHold - checkLastHold > 0)
			change = (checkNewHold - checkLastHold) * (controls.UP ? -step : step);
	}

	if (change != 0) {
		if (isPCMSelected)
			pcmValue = (pcmValue + change + 70) % 70;
		else
			daValue = (daValue + change + 100) % 100;
	}
}

function setDigitFrames(digits:Array<FlxSprite>, value:Int) {
	digits[0].frame = digitFrames[Std.int(value / 10)];
	digits[1].frame = digitFrames[value % 10];
}

function updateDisplayedValues() {
	setDigitFrames(pcmDigits, pcmValue);
	setDigitFrames(daDigits, daValue);
}

function update(elapsed:Float) {
	if (transitioning) return;

	if (cooldownTimer > 0) cooldownTimer -= elapsed;

	handleSelection();
	handleValueChange(elapsed);
	updateDisplayedValues();

	if (controls.BACK) {
		transitioning = true;
		if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.3);
		goTo(new ModState("EXEMenu"), true, false);
		return;
	}

	if (controls.ACCEPT) {
		if (pcmValue == CYCLES_PCM && daValue == CYCLES_DA) {
			launchCycles();
			return;
		}

		// no code matched: same "denied" feedback as the original (with a cooldown)
		if (soundCooldown) {
			soundCooldown = false;
			playExeSound("deniedMOMENT", 0.6, null);
			if (!Assets.exists(Paths.sound("exe/deniedMOMENT")))
				playExeSound("denied", 0.6, null); // denied.ogg is the only denied sound present in the archive
			new FlxTimer().start(0.8, function(_) soundCooldown = true);
		}
	}
}

// ---------------------------------------------------------------- the Cycles code

// Returns the first existing difficulty chart of the song, or null when the song is not installed.
// Charts are looked up the CNE way: songs/<song>/charts/<difficulty>.json (Paths.chart).
function findCyclesDifficulty():String {
	var candidates:Array<String> = [];

	// difficulties declared in songs/cycles/meta.json (if present) come first
	try {
		var metaPath = Paths.getPath("songs/" + CYCLES_SONG + "/meta.json");
		if (Assets.exists(metaPath)) {
			var meta = Json.parse(Assets.getText(metaPath));
			if (meta.difficulties != null)
				for (d in meta.difficulties) candidates.push(Std.string(d));
		}
	}
	catch (e:Dynamic) {}

	for (d in [Flags.DEFAULT_DIFFICULTY, "normal", "hard", "easy"])
		if (!candidates.contains(d)) candidates.push(d);

	for (d in candidates)
		if (Assets.exists(Paths.chart(CYCLES_SONG, d))) return d;
	return null;
}

function launchCycles() {
	var diff = findCyclesDifficulty();
	if (diff == null) {
		// graceful failure: the song files are not part of the collected archive
		playExeSound("denied", 0.6, null);
		showError("SONG \"" + CYCLES_SONG.toUpperCase() + "\" NOT FOUND - INSTALL songs/" + CYCLES_SONG + "/");
		return;
	}

	transitioning = true;
	playExeSound("confirmMenu", 1, Flags.DEFAULT_MENU_CONFIRM_SOUND);
	if (FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.3);

	whiteBG.alpha = 0;
	FlxTween.cancelTweensOf(whiteBG);
	FlxTween.tween(whiteBG, {alpha: 1}, 1, {
		onComplete: function(_) {
			// single-song launch: loads songs/cycles/charts/<difficulty>.json, isStoryMode = false
			PlayState.loadSong(CYCLES_SONG, diff);

			var meta = PlayState.SONG.meta;
			if (meta.customValues == null) meta.customValues = {};
			Reflect.setField(meta.customValues, RETURN_FLAG, true);

			goTo(new PlayState());
		}
	});
}

function showError(msg:String) {
	errorText.text = msg;
	FlxTween.cancelTweensOf(errorText);
	errorText.alpha = 1;
	FlxTween.tween(errorText, {alpha: 0}, 0.5, {startDelay: 3});
}

// ---------------------------------------------------------------- destroy

function destroy() {
	if (arrowTimer != null) {
		arrowTimer.cancel();
		arrowTimer = null;
	}
	try {
		if (previousWindowTitle != null && Application.current != null && Application.current.window != null)
			Application.current.window.title = previousWindowTitle;
	}
	catch (e:Dynamic) {}
}
