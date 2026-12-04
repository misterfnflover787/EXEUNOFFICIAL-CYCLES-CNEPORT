// "cyclesEvents": Value 1 = sub-event, Value 2 = argument(s)
//   overlay show|hide      -> toggles a stage sprite named "overlay" (if the stage has one)
//   tweenObject obj,alpha,time
//   revealHUD / hideEverything
// The original Lua for this lived in the stage script (not supplied), so unknown sub-events are
// forwarded to scripts as `cyclesEvent(sub, arg)` so your stage script can handle them.
import flixel.tweens.FlxTween;

function onEvent(_) {
	if (_.event.name != "cyclesEvents") return;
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
			if (o != null) o.visible = (arg == "show");
			scripts.call("cyclesEvent", [sub, arg]);
		case "revealHUD":
			camHUD.visible = true;
			FlxTween.tween(camHUD, {alpha: 1}, 0.5);
			scripts.call("cyclesEvent", [sub, arg]);
		case "hideEverything":
			camHUD.alpha = 0; camGame.visible = false;
			scripts.call("cyclesEvent", [sub, arg]);
		default:
			scripts.call("cyclesEvent", [sub, arg]);
	}
}
