import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import funkin.backend.utils.CoolUtil;

var zoomTween:FlxTween = null;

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
    if (e == null || e.event == null || e.event.name != "Tween Camera Zoom" || e.event.params == null || e.event.params.length < 1)
        return;

    var zoomParts = Std.string(e.event.params[0]).split(",");
    if (zoomParts.length < 1)
        return;

    var zoom = Std.parseFloat(StringTools.trim(zoomParts[0]));
    if (Math.isNaN(zoom))
        return;

    if (zoomTween != null) {
        zoomTween.cancel();
        zoomTween = null;
    }

    var shouldTween = zoomParts.length > 1 && StringTools.trim(zoomParts[1]).toLowerCase() == "true";

    if (!shouldTween) {
        defaultCamZoom = zoom;
        return;
    }

    if (e.event.params.length < 2)
        return;

    var tweenParts = Std.string(e.event.params[1]).split(",");
    if (tweenParts.length < 2) {
        camGame.zoom = zoom;
        defaultCamZoom = zoom;
        return;
    }

    var duration = Std.parseFloat(StringTools.trim(tweenParts[0]));
    if (Math.isNaN(duration) || duration <= 0) {
        camGame.zoom = zoom;
        defaultCamZoom = zoom;
        return;
    }

    var ease = getEase(tweenParts[1]);

    zoomTween = FlxTween.tween(camGame, {zoom: zoom}, duration, {
        ease: ease,
        onUpdate: function(_) {
            defaultCamZoom = camGame.zoom;
        },
        onComplete: function(_) {
            defaultCamZoom = camGame.zoom;
            zoomTween = null;
        }
    });
}

function destroy() {
    if (zoomTween != null) {
        zoomTween.cancel();
        zoomTween = null;
    }
}
