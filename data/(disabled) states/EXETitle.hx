// data/states/EXETitle.hx
// Port of EXEUNOFFICIAL source/states/EXETitle.hx (Psych Engine) to Codename Engine.
// Opened through data/states/TitleState.hx -> new ModState("EXETitle").
//
// Ported: first-boot warning, boot video sequence (optional files), logo float animation,
//         scrolling spikes, "Press Enter" animation, confirm sequence, AFK video (optional file).
// Not ported (depend on systems that are not part of this port): Parallax arrow/state, fridge
//         secret, Fatal/Sonichu/Parallax unlock screens, BurningBot, MasterAccess, language system.
import flixel.addons.display.FlxBackdrop;
import funkin.backend.MusicBeatState;

// persists across state reloads (CNE static script variables)
static var titleInitialized:Bool = false;

var AFK_TIMER_VALUE:Float = 60;
var afkVideos:Array<String> = ["introcutscene"];
var afkTimer:Float = 60;

// scale used by every logo piece in the original
var LOGO_SCALE:Float = 0.4;
// offsets of the logo pieces relative to the ring (original pixel values)
var BANDANA_OFF:Float = 329 * 0.4;
var LOGOTXT_OFF:Float = 711 * 0.4;
var EYES_OFF:Float = 1074 * 0.4;
var BANDANA_Y:Float = 20 + (873 * 0.4);
var LOGOTXT_Y:Float = 20 + (777 * 0.4);
var EYES_Y:Float = 20 + (517 * 0.4);
// Only used when ring.png is missing: eyes.png ends at 1074 + 367 px, so the logo is at least this wide.
var FALLBACK_LOGO_WIDTH:Float = (1074 + 367) * 0.4;

var video:Dynamic = null;
var videoPlaying:Bool = false;
var videoKey:String = null;
var videoFinish:Void->Void = null;
var bootQueue:Array<String> = [];

var screenBg:Dynamic = null;
var spikes:FlxBackdrop;
var titleText:FlxSprite;
var blackScreen:FlxSprite;
var whiteBG:FlxSprite;
var ring:FlxSprite;
var bandana:FlxSprite;
var logotxt:FlxSprite;
var eyes:FlxSprite;
var titleSprites:Array<FlxSprite> = [];

var warningText:FlxText;
var warningText2:FlxText;
var pressContinue:Bool = false;

var canStart:Bool = false;
var transitioning:Bool = false;
var logoSine:Float = 0;
var savedRingX:Float = 0;

// ---------------------------------------------------------------- helpers

function hasImage(key:String):Bool
	return Assets.exists(Paths.image(key));

function hasVideo(name:String):Bool
	return Assets.exists(Paths.video(name));

// Plays sounds/exe/<name>. If it does not exist, plays `fallback` (a CNE sound key) or nothing.
function playExeSound(name:String, ?volume:Float = 1, ?fallback:String = null):Void {
	var path = Paths.sound("exe/" + name);
	if (Assets.exists(path))
		FlxG.sound.play(path, volume * Options.volumeSFX);
	else if (fallback != null)
		FlxG.sound.play(Paths.sound(fallback), volume * Options.volumeSFX);
}

function playMenuMusic(?volume:Float = 1):Void
	CoolUtil.playMusic(Paths.music("exe/menu"), true, volume, true, 102);

function goTo(newState:Dynamic):Void {
	MusicBeatState.skipTransOut = true;
	MusicBeatState.skipTransIn = true;
	FlxG.switchState(newState);
}

// Creates a hxvlc video sprite when video support is compiled in AND the file exists.
// Returns null otherwise, so every caller has a graceful fallback.
function createVideo(name:String, looping:Bool, onEnd:Void->Void):Dynamic {
	if (!hasVideo(name)) return null;
	var cls = Type.resolveClass("hxvlc.flixel.FlxVideoSprite");
	if (cls == null) return null;

	var v = Type.createInstance(cls, []);
	v.antialiasing = true;
	v.bitmap.onFormatSetup.add(function() {
		if (v.bitmap != null && v.bitmap.bitmapData != null) {
			v.setGraphicSize(FlxG.width, FlxG.height);
			v.updateHitbox();
			v.screenCenter();
		}
	});
	if (onEnd != null) v.bitmap.onEndReached.add(onEnd);
	add(v);
	if (v.load(Assets.getPath(Paths.video(name)), looping ? [":input-repeat=65535"] : [])) {
		v.play();
		return v;
	}
	remove(v);
	v.destroy();
	return null;
}

// ---------------------------------------------------------------- lifecycle

function create() {
	var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
	bg.scrollFactor.set();
	add(bg);

	if (!titleInitialized) {
		if (FlxG.save.data.exeFirstBoot == null)
			playWarningScreen();
		else
			runBootSequence();
	}
	else {
		canStart = true;
		buildTitle();
		showTitle();
		if (FlxG.sound.music == null || !FlxG.sound.music.playing)
			playMenuMusic();
	}
}

function destroy() {
	if (video != null) video = null;
}

// ---------------------------------------------------------------- first-boot warning

function playWarningScreen() {
	var mainText = "WELCOME.\n\nBefore you continue any further, you have to be aware this mod contains flashing lights and seizures.\n\nIf you feel uncomfortable or triggered by these events, DO NOT PLAY THIS AND CLOSE THE GAME.\n\nAlso, if you have a weaker device, some issues with loading may occur. Please consider lowering shader quality or playing on a device with more RAM.\n\nViewer discretion is advised.";

	warningText = new FlxText(0, 0, 620, mainText, 40);
	warningText.scale.set(0, 0);
	warningText.setFormat(Paths.font("SonicFont.ttf"), 30, 0xFFFFFFFF, "center");
	warningText.screenCenter();
	add(warningText);

	warningText2 = new FlxText(0, 0, 620, "Press Enter To Continue.", 40);
	warningText2.scale.set(0, 0);
	warningText2.setFormat(Paths.font("SonicFont.ttf"), 30, 0xFFFFFFFF, "center");
	warningText2.screenCenter(FlxAxes.X);
	var warningGap:Float = 40;
	warningText.y = (FlxG.height - (warningText.height + warningGap + warningText2.height)) / 2;
	warningText2.y = warningText.y + warningText.height + warningGap;
	add(warningText2);

	FlxTween.tween(warningText.scale, {x: 1, y: 1}, 2, {ease: FlxEase.cubeOut});
	new FlxTimer().start(2.5, function(_) FlxTween.tween(warningText2.scale, {x: 1, y: 1}, 1, {ease: FlxEase.cubeOut}));
	new FlxTimer().start(4, function(_) pressContinue = true);
}

// ---------------------------------------------------------------- boot video sequence

function runBootSequence() {
	// original order: introexe, then introcutscene on the very first boot or postIntro afterwards
	bootQueue = ["introexe", FlxG.save.data.exeFirstBoot == null ? "introcutscene" : "postIntro"];
	nextBootVideo();
}

function nextBootVideo() {
	if (bootQueue.length == 0) {
		finishBoot();
		return;
	}
	var name = bootQueue.shift();
	if (name != "introexe" && FlxG.save.data.exeFirstBoot == null) {
		FlxG.save.data.exeFirstBoot = true;
		FlxG.save.flush();
	}
	playVideo(name, false, function() nextBootVideo());
}

function finishBoot() {
	if (FlxG.save.data.exeFirstBoot == null) {
		FlxG.save.data.exeFirstBoot = true;
		FlxG.save.flush();
	}
	titleInitialized = true;
	buildTitle();
	revealTitle();
}

// plays a video, or calls onEnd immediately when the video / video support is unavailable
function playVideo(name:String, looping:Bool, onEnd:Void->Void) {
	if (video != null) {
		remove(video);
		video.destroy();
		video = null;
	}
	videoKey = name;
	videoFinish = onEnd;
	videoPlaying = true;
	video = createVideo(name, looping, function() endVideo());
	if (video == null) endVideo();
}

function endVideo() {
	if (!videoPlaying) return;
	videoPlaying = false;
	if (video != null) {
		remove(video);
		video.destroy();
		video = null;
	}
	var f = videoFinish;
	videoFinish = null;
	if (f != null) f();
}

// laugh -> flash -> title (original onVideoEnd tail)
function revealTitle() {
	FlxG.camera.visible = false;
	new FlxTimer().start(0.5, function(_) {
		playExeSound("exelaugh");
		new FlxTimer().start(1.6, function(_) {
			canStart = true;
			transitioning = false;
			afkTimer = AFK_TIMER_VALUE;
			showTitle();
			FlxG.camera.visible = true;
			FlxG.camera.flash(0xFFFF0000, 1);
			whiteBG.alpha = 0.00001;
			whiteBG.color = 0xFFFFFFFF;
			playMenuMusic();
			playExeSound("showMoment");
		});
	});
}

// ---------------------------------------------------------------- title construction

function makeLogo() {
	var path = "menus/title/logo/";

	if (hasImage(path + "ring")) {
		ring = new FlxSprite().loadGraphic(Paths.image(path + "ring"));
		ring.scale.set(LOGO_SCALE, LOGO_SCALE);
		ring.updateHitbox();
		ring.screenCenter(FlxAxes.X);
		add(ring);
		savedRingX = ring.x;
	}
	else
		savedRingX = (FlxG.width - FALLBACK_LOGO_WIDTH) / 2;

	if (hasImage(path + "bandana")) {
		bandana = new FlxSprite(savedRingX + BANDANA_OFF).loadGraphic(Paths.image(path + "bandana"));
		bandana.scale.set(LOGO_SCALE, LOGO_SCALE);
		bandana.updateHitbox();
		add(bandana);
	}
	if (hasImage(path + "sonic")) {
		logotxt = new FlxSprite(savedRingX + LOGOTXT_OFF).loadGraphic(Paths.image(path + "sonic"));
		logotxt.scale.set(LOGO_SCALE, LOGO_SCALE);
		logotxt.updateHitbox();
		add(logotxt);
	}
}

function buildTitle() {
	// looping background video (optional)
	screenBg = createVideo("title/statictitlemenu", true, null);

	makeLogo();

	spikes = new FlxBackdrop(Paths.image("menus/title/spikesdown"), FlxAxes.X);
	spikes.scale.set(0.4, 0.4);
	spikes.updateHitbox();
	spikes.y = FlxG.height - spikes.height;
	spikes.velocity.x = -50;
	add(spikes);

	titleText = new FlxSprite();
	titleText.frames = Paths.getFrames("menus/title/titleEnterNEW");
	titleText.animation.addByPrefix("idle", "Press Enter to Begin instance 1", 24, true);
	titleText.animation.addByPrefix("press", "ENTER PRESSED instance 1", 24, false);
	titleText.animation.play("idle");
	titleText.updateHitbox();
	titleText.screenCenter();
	titleText.y += 80;
	add(titleText);

	blackScreen = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
	blackScreen.alpha = 0.0000001;
	add(blackScreen);

	eyes = new FlxSprite(savedRingX + EYES_OFF).loadGraphic(Paths.image("menus/title/logo/eyes"));
	eyes.scale.set(LOGO_SCALE, LOGO_SCALE);
	eyes.updateHitbox();
	add(eyes);

	whiteBG = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFFFFFFFF);
	whiteBG.alpha = 0.00001;
	whiteBG.screenCenter();
	add(whiteBG);

	titleSprites = [ring, bandana, logotxt, spikes, titleText, blackScreen, eyes, whiteBG];
	hideTitle();
}

function hideTitle() {
	if (screenBg != null) screenBg.visible = screenBg.active = false;
	for (s in titleSprites) if (s != null) s.visible = s.active = false;
}

function showTitle() {
	if (screenBg != null) screenBg.visible = screenBg.active = true;
	for (s in titleSprites) if (s != null) s.visible = s.active = true;
}

// ---------------------------------------------------------------- update

function update(elapsed:Float) {
	var gamepad = FlxG.gamepads.lastActive;
	var pressedEnter:Bool = FlxG.keys.justPressed.ENTER || controls.ACCEPT;
	if (gamepad != null && gamepad.justPressed.START) pressedEnter = true;

	// video playback: everything except the boot "introexe" can be skipped (original behaviour)
	if (videoPlaying) {
		if (videoKey != "introexe" && pressedEnter) endVideo();
		return;
	}

	// AFK timer (only meaningful when an AFK video exists)
	if (!transitioning && canStart && (FlxG.keys.justPressed.ANY || FlxG.mouse.justMoved))
		afkTimer = AFK_TIMER_VALUE;

	if (!transitioning && canStart && afkTimer <= 0) {
		var afkName = afkVideos[FlxG.random.int(0, afkVideos.length - 1)];
		if (hasVideo(afkName)) startAfk(afkName);
		else afkTimer = AFK_TIMER_VALUE;
	}
	else if (afkTimer > 0 && canStart)
		afkTimer -= elapsed;

	// warning screen -> continue
	if (pressContinue && !canStart && controls.ACCEPT) {
		pressContinue = false;
		playExeSound("menumomentclick", 1, Flags.DEFAULT_MENU_CONFIRM_SOUND);
		FlxG.camera.flash(0xFFFF0000, 1);
		warningText.alpha = warningText2.alpha = 0;
		new FlxTimer().start(2, function(_) runBootSequence());
	}

	if (titleInitialized && !transitioning && canStart && pressedEnter)
		confirmStart();

	// logo float animation (identical maths to the original)
	logoSine += elapsed;
	var sinBase:Float = Math.sin(logoSine);
	var sinHalf:Float = Math.sin(logoSine + (Math.PI / 2)) * 0.15;

	if (ring != null) ring.y = 20 + sinBase * 10;
	if (bandana != null) {
		bandana.y = BANDANA_Y + Math.sin(logoSine - 0.05) * 10;
		bandana.angle = sinHalf;
	}
	if (logotxt != null) {
		logotxt.y = LOGOTXT_Y + Math.sin(logoSine - 0.1) * 10;
		logotxt.angle = sinHalf;
	}
	if (eyes != null) {
		eyes.y = EYES_Y + Math.sin(logoSine - 0.15) * 7;
		eyes.angle = Math.sin(logoSine + (Math.PI / 2.5) + 0.15) * 2;
	}
}

function startAfk(name:String) {
	transitioning = true;
	canStart = false;
	afkTimer = AFK_TIMER_VALUE;

	whiteBG.color = 0xFF000000;
	FlxTween.tween(whiteBG, {alpha: 1}, 1, {ease: FlxEase.quadOut});
	FlxTween.tween(FlxG.sound.music, {volume: 0}, 1, {
		ease: FlxEase.quadOut,
		onComplete: function(_) {
			hideTitle();
			FlxG.sound.music.stop();
			playVideo(name, false, function() {
				transitioning = false;
				afkTimer = AFK_TIMER_VALUE;
				revealTitle();
			});
		}
	});
}

function confirmStart() {
	titleText.animation.play("press", true);
	transitioning = true;
	spikes.acceleration.x = -100;

	playExeSound("menulaugh");
	playExeSound("menumomentclick", 1, Flags.DEFAULT_MENU_CONFIRM_SOUND);
	FlxG.camera.flash(0xFFFF0000, 0.5);

	new FlxTimer().start(1, function(_) {
		FlxTween.tween(blackScreen, {alpha: 1}, 1);
		FlxTween.tween(eyes, {alpha: 0}, 1.5, {ease: FlxEase.expoIn});
		new FlxTimer().start(1.5, function(_) goTo(new ModState("EXEMenu")));
	});
}
