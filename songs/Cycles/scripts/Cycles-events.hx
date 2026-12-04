import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;

var strumTargets:Array<Dynamic> = [];
var strumsHidden:Bool = false;

function captureStrums() {
    if (strumTargets.length > 0 || strumLines == null)
        return;

    for (line in strumLines.members) {
        if (line == null || line.members == null)
            continue;
        if (line.data != null && line.data.position == "girlfriend")
            continue;

        for (strum in line.members) {
            if (strum == null)
                continue;

            strumTargets.push({
                strum: strum,
                y: strum.y
            });
        }
    }
}

function hideStrums() {
    captureStrums();

    var hiddenY:Float = downscroll ? 800 : -200;

    for (entry in strumTargets) {
        FlxTween.cancelTweensOf(entry.strum);
        entry.strum.y = hiddenY;
        entry.strum.alpha = 0;
    }

    strumsHidden = true;
}

function revealStrums() {
    captureStrums();

    for (i in 0...strumTargets.length) {
        var entry = strumTargets[i];

        FlxTween.tween(entry.strum, {
            y: entry.y,
            alpha: 1
        }, 2 + i * 0.1, {
            ease: FlxEase.quartOut
        });
    }

    strumsHidden = false;
}

function postCreate() {
    hideStrums();
}

function onSongStart() {
    hideStrums();
}

function onEvent(_) {
    if (_ == null || _.event == null || _.event.name != "cyclesEvents")
        return;

    var sub = StringTools.trim(Std.string(_.event.params[0]));
    var arg = StringTools.trim(Std.string(_.event.params[1]));

    switch (sub) {
        case "tweenObject":
            var a = arg.split(",");
            var obj = StringTools.trim(a[0]);
            var target = obj == "camHUD" ? camHUD : (obj == "camGame" ? camGame : stage.getSprite(obj));
            if (target != null)
                FlxTween.tween(target, {alpha: Std.parseFloat(StringTools.trim(a[1]))}, Std.parseFloat(StringTools.trim(a[2])));

        case "overlay":
            var o = stage.getSprite("overlay");
            if (o != null)
                o.visible = (arg == "show");
            scripts.call("cyclesEvent", [sub, arg]);

        case "revealHUD":
            revealStrums();
            scripts.call("cyclesEvent", [sub, arg]);

        case "hideEverything":
            camHUD.alpha = 0;
            camGame.visible = false;
            scripts.call("cyclesEvent", [sub, arg]);

        default:
            scripts.call("cyclesEvent", [sub, arg]);
    }
}
