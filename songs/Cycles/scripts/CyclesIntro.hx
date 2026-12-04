import flixel.FlxSprite;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;
import funkin.backend.system.Conductor;

var introSprites:Array<FlxSprite> = [];
var introWaitTimer:FlxTimer = null;
var introCleanupTimer:FlxTimer = null;
var cameraDelayTimer:FlxTimer = null;

var cameraLocked:Bool = true;
var transitionStarted:Bool = false;
var currentCamY:Float = 0;
var currentZoom:Float = 1.7;
var transitionStartTime:Float = 0;

function postCreate() {
    var black = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xFF000000);

    var circle = new FlxSprite().loadGraphic(Paths.image("StartScreens/cycles/circle"));
    circle.screenCenter();
    var circleCenterX = circle.x;
    circle.y = (FlxG.height - circle.height) / 2;
    circle.x = FlxG.width;

    var introText = new FlxSprite().loadGraphic(Paths.image("StartScreens/cycles/text"));
    introText.screenCenter();
    var textCenterX = introText.x;
    introText.y = (FlxG.height - introText.height) / 2;
    introText.x = -introText.width;

    for (sprite in [black, circle, introText]) {
        sprite.scrollFactor.set(0, 0);
        sprite.cameras = [camHUD];
    }

    add(black);
    add(circle);
    add(introText);
    introSprites = [black, circle, introText];

    PlayState.instance.camFollow.setPosition(500, 0);
    PlayState.instance.defaultCamZoom = 1.7;
    camGame.zoom = 1.7;
    camGame.snapToTarget();

    FlxTween.tween(circle, {x: circleCenterX}, 1, {
        ease: FlxEase.quintOut,
        onComplete: function(_) {
            introWaitTimer = new FlxTimer().start(0.5, function(_) {
                fadeIntro();
            });
        }
    });

    FlxTween.tween(introText, {x: textCenterX}, 1, {
        ease: FlxEase.quintOut
    });
}

function onCountdown(event) {
    if (event != null)
        event.cancelled = true;
}

function onSongStart() {
    cameraLocked = true;
    transitionStarted = false;
    currentCamY = 0;
    currentZoom = 1.7;

    cameraDelayTimer = new FlxTimer().start(1, function(_) {
        transitionStarted = true;
        transitionStartTime = Conductor.songPosition / 1000;
    });
}

function postUpdate(elapsed:Float) {
    if (!cameraLocked)
        return;

    if (transitionStarted) {
        var time = Conductor.songPosition / 1000 - transitionStartTime;
        var progress = Math.max(0, Math.min(time / 6, 1));
        var eased = 1 - Math.pow(1 - progress, 2);

        currentCamY = 900 * eased;
        currentZoom = 1.7 + (0.5 - 1.7) * eased;
    }

    PlayState.instance.camFollow.setPosition(500, currentCamY);
    PlayState.instance.defaultCamZoom = currentZoom;
    camGame.zoom = currentZoom;
}

function stepHit(step:Int) {
    if (cameraLocked && step > 101)
        cameraLocked = false;
}

function fadeIntro() {
    for (sprite in introSprites) {
        if (sprite != null)
            FlxTween.tween(sprite, {alpha: 0}, 1, {ease: FlxEase.linear});
    }

    introCleanupTimer = new FlxTimer().start(1, function(_) {
        clearIntro();
    });
}

function clearIntro() {
    if (introWaitTimer != null) {
        introWaitTimer.cancel();
        introWaitTimer = null;
    }

    if (introCleanupTimer != null) {
        introCleanupTimer.cancel();
        introCleanupTimer = null;
    }

    for (sprite in introSprites) {
        if (sprite == null) continue;
        FlxTween.cancelTweensOf(sprite);
        remove(sprite);
        sprite.destroy();
    }

    introSprites = [];
}

function destroy() {
    clearIntro();

    if (cameraDelayTimer != null) {
        cameraDelayTimer.cancel();
        cameraDelayTimer = null;
    }
}
