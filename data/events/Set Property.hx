// Generic property setter (Psych "Set Property"). Psych names are mapped to Codename equivalents.
// Value 1: property path (e.g. camHUD.alpha)   Value 2: number / true / false / text
function onEvent(_) {
	if (_.event.name != "Set Property") return;
	var path = StringTools.trim(Std.string(_.event.params[0]));
	var raw = StringTools.trim(Std.string(_.event.params[1]));
	var val:Dynamic = raw;
	if (raw == "true") val = true;
	else if (raw == "false") val = false;
	else if (!Math.isNaN(Std.parseFloat(raw))) val = Std.parseFloat(raw);

	// Psych -> Codename mappings
	switch (path) {
		case "camZoomingMult": camZoomingStrength = val; return;
		case "camZoomingDecay": // Psych decay 1 == Codename default lerp (0.05); 0 == no decay
			camGameZoomLerp = 0.05 * val; camHUDZoomLerp = 0.05 * val; return;
		case "cameraSpeed": camGame.followLerp = Math.min(1, 0.04 * val); return;
	}
	var parts = path.split(".");
	var obj:Dynamic = PlayState.instance;
	for (i in 0...parts.length - 1) obj = Reflect.getProperty(obj, parts[i]);
	Reflect.setProperty(obj, parts[parts.length - 1], val);
}
