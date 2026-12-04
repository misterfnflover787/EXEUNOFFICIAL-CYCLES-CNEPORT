// Value 1: "zoom[, true]"  -> sets the default camera zoom; with `true` the camera also tweens to it
// Value 2: "time(seconds), ease"  (only used when Value 1 has `true`)
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;

function onEvent(_) {
	if (_.event.name != "Tween Camera Zoom") return;
	var p = _.event.params;
	var a = Std.string(p[0]).split(",");
	var zoom = Std.parseFloat(StringTools.trim(a[0]));
	var tweenNow = a.length > 1 && StringTools.trim(a[1]) == "true";
	defaultCamZoom = zoom;
	if (!tweenNow) return;
	var tw = Std.string(p[1]).split(",");
	var time = Std.parseFloat(StringTools.trim(tw[0]));
	var ease = FlxEase.linear;
	if (tw.length > 1) { var f = Reflect.field(FlxEase, StringTools.trim(tw[1])); if (f != null) ease = f; }
	FlxTween.cancelTweensOf(camGame, ["zoom"]);
	if (time > 0) FlxTween.tween(camGame, {zoom: zoom}, time, {ease: ease});
	else camGame.zoom = zoom;
}
