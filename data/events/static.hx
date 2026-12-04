// TV-static overlay (Psych "static" event). Needs images/daSTAT.png/.xml and sounds/staticSound.ogg.
import flixel.util.FlxTimer;
var dastatic:FlxSprite;
var staticTimer:FlxTimer = null;
var staticPlaying = false;
var staticSound = null;

function postCreate() {
	dastatic = new FlxSprite();
	dastatic.frames = Paths.getSparrowAtlas("daSTAT");
	dastatic.animation.addByPrefix("idle", "staticFLASH", 24, true);
	dastatic.animation.play("idle");
	dastatic.setGraphicSize(FlxG.width, FlxG.height);
	dastatic.updateHitbox();
	dastatic.antialiasing = false;
	dastatic.cameras = [camHUD];
	dastatic.alpha = 0.45;
	dastatic.visible = false;
	add(dastatic);
}

function onEvent(_) {
	if (_.event.name != "static") return;
	if (staticTimer != null) staticTimer.cancel();
	staticTimer = new FlxTimer().start(0.15, function(_) {
		staticPlaying = false;
		dastatic.visible = false;
		if (staticSound != null) staticSound.stop();
	});
	if (!staticPlaying) {
		staticPlaying = true;
		dastatic.visible = true;
		staticSound = FlxG.sound.play(Paths.sound("staticSound"), 0.05);
	}
}
