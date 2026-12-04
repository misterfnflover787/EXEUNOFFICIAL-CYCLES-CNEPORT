import flixel.FlxSprite;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

var introStarted:Bool = false;
var introTimer:FlxTimer = null;
var introSprites:Array<FlxSprite> = [];

function onStartCountdown(event) {
    if (introStarted) return;

    event.cancelled = true;
    introStarted = true;

    var circleAsset = Paths.image("StartScreens/cycles/circle");
    var textAsset = Paths.image("StartScreens/cycles/text");

    introTimer = new FlxTimer().start(0.05, function(_) {
        camGame.snapToTarget();

        var black = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
        var circle = new FlxSprite(FlxG.width, 0).loadGraphic(circleAsset);
        var introText = new FlxSprite(-FlxG.width, 0).loadGraphic(textAsset);

        for (sprite in [black, circle, introText]) {
            sprite.scrollFactor.set(0, 0);
            sprite.cameras = [camHUD];
        }

        add(black);
        add(circle);
        add(introText);
        introSprites = [black, circle, introText];

        FlxTween.tween(circle, {x: 0}, 1, {
            ease: FlxEase.quintOut,
            onComplete: function(_) {
                introTimer = new FlxTimer().start(0.5, function(_) {
                    fadeIntro();
                });
            }
        });

        FlxTween.tween(introText, {x: 0}, 1, {
            ease: FlxEase.quintOut
        });
    });
}

function fadeIntro() {
    for (sprite in introSprites) {
        if (sprite != null)
            FlxTween.tween(sprite, {alpha: 0}, 1, {ease: FlxEase.linear});
    }

    introTimer = new FlxTimer().start(1, function(_) {
        clearIntro();
        PlayState.instance.startCountdown();
    });
}

function clearIntro() {
    if (introTimer != null) {
        introTimer.cancel();
        introTimer = null;
    }

    for (sprite in introSprites) {
        if (sprite == null) continue;
        FlxTween.cancelTweensOf(sprite);
        remove(sprite);
        sprite.destroy();
    }

    introSprites = [];
}
