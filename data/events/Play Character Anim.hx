// Plays an animation on a character. Value 1: anim, Value 2: dad | bf | gf
function onEvent(_) {
	if (_.event.name != "Play Character Anim") return;
	var anim = Std.string(_.event.params[0]);
	var who = StringTools.trim(Std.string(_.event.params[1])).toLowerCase();
	var force = _.event.params.length > 2 ? _.event.params[2] : true;
	var c = switch (who) { case "bf" | "boyfriend" | "player": boyfriend; case "gf" | "girlfriend": gf; default: dad; };
	if (c != null) { c.playAnim(anim, force, "LOCK"); }
}
