// Port of charts/cameraSettings.json (+ the `cameracenter` event).
// Fixed camera focus points per character, small note-direction camera offsets, optional middle camera.
var cfg = {
	BFx: 800, BFy: 1100, DADx: 250, DADy: 1040, GFx: 250, GFy: 590,
	MiddleX: 520, MiddleY: 930, OverrideZoom: false,
	OGZoom: 0.85, MiddleZoom: 0.5,
	OffsetsBF: 25, OffsetsDAD: 25, OffsetsGF: 25
};
var middleCamera = false;

function postCreate() { defaultCamZoom = cfg.OGZoom; }

function onEvent(_) {
	if (_.event.name != "cameracenter") return;
	middleCamera = StringTools.trim(Std.string(_.event.params[0])) == "true";
	if (!cfg.OverrideZoom) defaultCamZoom = middleCamera ? cfg.MiddleZoom : cfg.OGZoom;
}

function dirOffset(char, amount) {
	var a = char != null && char.getAnimName() != null ? char.getAnimName() : "";
	if (StringTools.startsWith(a, "singLEFT")) return [-amount, 0];
	if (StringTools.startsWith(a, "singRIGHT")) return [amount, 0];
	if (StringTools.startsWith(a, "singUP")) return [0, -amount];
	if (StringTools.startsWith(a, "singDOWN")) return [0, amount];
	return [0, 0];
}

function onCameraMove(e) {
	var offsetX:Float = cameraFocusOffset != null ? cameraFocusOffset.x : 0;
	var offsetY:Float = cameraFocusOffset != null ? cameraFocusOffset.y : 0;

	if (middleCamera) {
		e.position.set(cfg.MiddleX + offsetX, cfg.MiddleY + offsetY);
		return;
	}

	var o;
	switch (e.strumLine.data.position) {
		case "dad": o = dirOffset(dad, cfg.OffsetsDAD); e.position.set(cfg.DADx + o[0] + offsetX, cfg.DADy + o[1] + offsetY);
		case "girlfriend": o = dirOffset(gf, cfg.OffsetsGF); e.position.set(cfg.GFx + o[0] + offsetX, cfg.GFy + o[1] + offsetY);
		default: o = dirOffset(boyfriend, cfg.OffsetsBF); e.position.set(cfg.BFx + o[0] + offsetX, cfg.BFy + o[1] + offsetY);
	}
}
