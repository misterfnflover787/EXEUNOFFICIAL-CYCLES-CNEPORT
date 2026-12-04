// Tweens the camera's current target offset. Ported from Psych "Tweening Camera" (by Raimbowcore12).
// Value 1: "x, y"   Value 2: "time(seconds), ease"
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;

function getEase(name) {
	var f = Reflect.field(FlxEase, StringTools.trim(name));
	return f == null ? FlxEase.linear : f;
}

function onEvent(_) {
	if (_.event.name != "Tweening Camera") return;
	var p = _.event.params;
	var pos = Std.string(p[0]).split(",");
	var tw = Std.string(p[1]).split(",");
	if (pos.length < 2 || tw.length < 2) { trace("Tweening Camera: invalid params"); return; }
	var x = Std.parseFloat(StringTools.trim(pos[0]));
	var y = Std.parseFloat(StringTools.trim(pos[1]));
	var time = Std.parseFloat(StringTools.trim(tw[0]));
	var ease = getEase(tw[1]);
	FlxTween.cancelTweensOf(camGame.targetOffset);
	if (time <= 0) { camGame.targetOffset.set(x, y); return; }
	FlxTween.tween(camGame.targetOffset, {x: x, y: y}, time, {ease: ease});
}
