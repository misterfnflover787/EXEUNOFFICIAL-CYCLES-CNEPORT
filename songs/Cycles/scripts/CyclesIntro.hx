import flixel.FlxSprite;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

var introSprites:Array<FlxSprite> = [];
var introWaitTimer:FlxTimer = null;
var introCleanupTimer:FlxTimer = null;
var cameraDelayTimer:FlxTimer = null;
var cameraUnlockTimer:FlxTimer = null;
var cameraTween:FlxTween = null;

var cameraLocked:Bool = true;
var cameraState = {
    y: 0.0,
    zoom: 1.7
};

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
    cameraDelayTimer = new FlxTimer().start(1, function(_) {
        cameraTween = FlxTween.tween(cameraState, {y: 900.0, zoom: 0.5}, 6, {
            ease: FlxEase.quadOut
        });
    });

    cameraUnlockTimer = new FlxTimer().start(102 * 60 / (156 * 4), function(_) {
        cameraLocked = false;
        PlayState.instance.defaultCamZoom = 0.85;
    });
}

function postUpdate(elapsed:Float) {
    if (!cameraLocked)
        return;

    PlayState.instance.camFollow.setPosition(500, cameraState.y);
    PlayState.instance.defaultCamZoom = cameraState.zoom;
    camGame.zoom = cameraState.zoom;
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

    if (cameraDelayTimer != null)
        cameraDelayTimer.cancel();

    if (cameraUnlockTimer != null)
        cameraUnlockTimer.cancel();

    if (cameraTween != null)
        cameraTween.cancel();
}
