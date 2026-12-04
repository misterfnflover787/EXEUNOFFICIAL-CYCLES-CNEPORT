import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import funkin.backend.utils.CoolUtil;

var cameraOffsetTween:FlxTween = null;

function getEase(value:String) {
    var name = StringTools.trim(value);
    var suffix = "";

    if (StringTools.endsWith(name, "InOut")) {
        suffix = "InOut";
        name = name.substr(0, name.length - suffix.length);
    } else if (StringTools.endsWith(name, "Out")) {
        suffix = "Out";
        name = name.substr(0, name.length - suffix.length);
    } else if (StringTools.endsWith(name, "In")) {
        suffix = "In";
        name = name.substr(0, name.length - suffix.length);
    }

    var result = CoolUtil.flxeaseFromString(name, suffix);
    return result == null ? FlxEase.linear : result;
}

function onEvent(e) {
    if (e == null || e.event == null || e.event.params == null)
        return;

    if (e.event.name == "Camera Movement") {
        if (e.event.params.length == 1 && cameraFocusOffset != null) {
            var params = e.event.params;
            while (params.length < 7)
                params.push(null);

            params[5] = cameraFocusOffset.x;
            params[6] = cameraFocusOffset.y;
        }
        return;
    }

    if (e.event.name != "Tweening Camera" || e.event.params.length < 2 || cameraFocusOffset == null)
        return;

    var offsetParts = Std.string(e.event.params[0]).split(",");
    var tweenParts = Std.string(e.event.params[1]).split(",");
    if (offsetParts.length < 2 || tweenParts.length < 2)
        return;

    var offsetX = Std.parseFloat(StringTools.trim(offsetParts[0]));
    var offsetY = Std.parseFloat(StringTools.trim(offsetParts[1]));
    var duration = Std.parseFloat(StringTools.trim(tweenParts[0]));

    if (Math.isNaN(offsetX) || Math.isNaN(offsetY) || Math.isNaN(duration))
        return;

    if (cameraOffsetTween != null) {
        cameraOffsetTween.cancel();
        cameraOffsetTween = null;
    }

    if (duration <= 0) {
        cameraFocusOffset.set(offsetX, offsetY);
        return;
    }

    var ease = getEase(tweenParts[1]);

    cameraOffsetTween = FlxTween.tween(cameraFocusOffset, {
        x: offsetX,
        y: offsetY
    }, duration, {
        ease: ease,
        onComplete: function(_) {
            cameraOffsetTween = null;
        }
    });
}

function destroy() {
    if (cameraOffsetTween != null) {
        cameraOffsetTween.cancel();
        cameraOffsetTween = null;
    }
}
