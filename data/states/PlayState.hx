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


var sonicIntroCreated:Bool = false;
var sonicIntroTimer:FlxTimer = null;
var sonicIntroSprites:Array<FlxSprite> = [];

function onStartCountdown(event) {
    if (sonicIntroCreated) return;

    var songID:String = curSongID == null ? "" : StringTools.trim(curSongID);
    if (songID == "") return;

    var circleAsset:String = Paths.image("StartScreens/" + songID + "/circle");
    var textAsset:String = Paths.image("StartScreens/" + songID + "/text");

    if (!Assets.exists(circleAsset) || !Assets.exists(textAsset))
        return;

    sonicIntroCreated = true;

    sonicIntroTimer = new FlxTimer().start(0.05, function(_) {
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

        sonicIntroSprites = [black, circle, introText];

        FlxTween.tween(circle, {x: 0}, 1, {
            ease: FlxEase.quintOut,
            onComplete: function(_) {
                if (sonicIntroTimer != null)
                    sonicIntroTimer.cancel();

                sonicIntroTimer = new FlxTimer().start(0.5, function(_) {
                    fadeSonicIntro();
                });
            }
        });

        FlxTween.tween(introText, {x: 0}, 1, {
            ease: FlxEase.quintOut
        });
    });
}

function fadeSonicIntro() {
    for (sprite in sonicIntroSprites) {
        if (sprite != null)
            FlxTween.tween(sprite, {alpha: 0}, 1, {ease: FlxEase.linear});
    }

    if (sonicIntroTimer != null)
        sonicIntroTimer.cancel();

    sonicIntroTimer = new FlxTimer().start(1, function(_) {
        clearSonicIntro();
    });
}

function clearSonicIntro() {
    if (sonicIntroTimer != null) {
        sonicIntroTimer.cancel();
        sonicIntroTimer = null;
    }

    for (sprite in sonicIntroSprites) {
        if (sprite == null) continue;
        FlxTween.cancelTweensOf(sprite);
        remove(sprite);
        sprite.destroy();
    }

    sonicIntroSprites = [];
}

function destroy() {
    clearSonicIntro();
}
