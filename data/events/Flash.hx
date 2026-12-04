// Value 1: "color, duration"   Value 2: camera (game | hud)
import flixel.util.FlxColor;
function onEvent(_) {
	if (_.event.name != "Flash") return;
	var a = Std.string(_.event.params[0]).split(" ").join("").split(",");
	var hex = a[0] == "" ? "FFFFFF" : a[0];
	var dur = a.length > 1 ? Std.parseFloat(a[1]) : 1;
	var camName = StringTools.trim(Std.string(_.event.params[1]));
	var cam = (camName == "hud" || camName == "other" || camName == "camHUD") ? camHUD : camGame;
	cam.flash(FlxColor.fromString("#" + hex), dur, null, true);
}
