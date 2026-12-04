// data/states/EXEMenu.hx
// Port of EXEUNOFFICIAL source/states/EXEMenu.hx (Psych Engine) to Codename Engine.
// Loaded by the MainMenuState redirect in data/config/modpack.ini.
//
// Ported: rotating 5-option carousel (positions/scales/alphas/animations identical to the original),
//         mouse wheel / hold-to-scroll / click-on-hitbox, floating logo, shadow, blink-then-select.
// STORY MODE and FREEPLAY remain visible but greyed out; selecting either plays
// sounds/exe/deniedMOMENT.ogg and does not open the mode.
// Removed on purpose: the 'personel' and '2005' secret codes, progress locks, Fatal glitch,
//         Mania email, achievements, dev-mode shortcuts, BurningBot.
import flixel.text.FlxTextBorderStyle;
import funkin.menus.credits.CreditsMain;
import funkin.options.OptionsMenu;
import funkin.menus.ModSwitchMenu;
import funkin.backend.MusicBeatState;

// persists across state reloads, like the original public static
static var selectedOptionIndex:Int = 2;

var TOTAL_OPTIONS:Int = 5;
var CENTER_POSITION:Int = 2;
var HB_NATIVE_W:Float = 1478.0;
var HB_NATIVE_H:Float = 231.0;

var OPTION_TEXTS:Array<String> = ["SOUND TEST", "FREEPLAY", "STORY MODE", "EXTRAS", "OPTIONS"];
var OPTION_POSITIONS:Array<Dynamic> = [
	{x: 175.0, y: -60.0},
	{x: 110.0, y: 65.0},
	{x: 20.0, y: 220.0},
	{x: 110.0, y: 360.0},
	{x: 175.0, y: 480.0}
];
var OPTION_SCALES:Array<Float> = [0.25, 0.30, 0.37, 0.30, 0.25];
var OPTION_ALPHAS:Array<Float> = [0.55, 0.80, 1.00, 0.80, 0.55];

var menuOptions:Array<FlxSprite> = [];
var menuTexts:Array<FlxText> = [];
var menuHitboxes:Array<FlxSprite> = [];
var shadowSprite:FlxSprite;
var menuLogo:FlxSprite;
var menuVideo:Dynamic = null;
var logoBaseOffset:Float = 0;
var logoTime:Float = 0;

var previousSelectedIndex:Int = 2;
var isMovingUpward:Bool = false;
var canInteract:Bool = true;
var introDone:Bool = false;
var cooldownTimer:Float = 0.0;

var isBlinking:Bool = false;
var blinkTimer:Float = 0.0;
var blinkCount:Int = 0;

var shadowTimer:Float = 0.0;
var shadowMoved:Bool = false;

// holding scroll feature
var holdRepeatTimer:Float = 0.0;
var holdDelay:Float = 0.35;
var repeatInterval:Float = 0.08;

// ---------------------------------------------------------------- helpers

function hasImage(key:String):Bool
	return Assets.exists(Paths.image(key));

function playExeSound(name:String, ?volume:Float = 1, ?fallback:String = null):Void {
	var path = Paths.sound("exe/" + name);
	if (Assets.exists(path))
		FlxG.sound.play(path, volume * Options.volumeSFX);
	else if (fallback != null)
		FlxG.sound.play(Paths.sound(fallback), volume * Options.volumeSFX);
}

function goTo(newState:Dynamic, ?skipTransitionIn:Bool = false):Void {
	MusicBeatState.skipTransOut = false;
	MusicBeatState.skipTransIn = skipTransitionIn;
	FlxG.switchState(newState);
}

// looping background video; null when the file or video support is missing (black background is used)
function createLoopingVideo(name:String):Dynamic {
	if (!Assets.exists(Paths.video(name))) return null;
	var cls = Type.resolveClass("hxvlc.flixel.FlxVideoSprite");
	if (cls == null) return null;

	var v = Type.createInstance(cls, []);
	v.antialiasing = true;
	v.bitmap.onFormatSetup.add(function() {
		if (v.bitmap != null && v.bitmap.bitmapData != null) {
			v.setGraphicSize(FlxG.width, FlxG.height);
			v.updateHitbox();
			v.screenCenter();
		}
	});
	add(v);
	if (v.load(Assets.getPath(Paths.video(name)), [":input-repeat=65535"])) {
		v.play();
		return v;
	}
	remove(v);
	v.destroy();
	return null;
}

// ---------------------------------------------------------------- create

function create() {
	if (FlxG.sound.music == null || !FlxG.sound.music.playing)
		CoolUtil.playMusic(Paths.music("exe/menu"), true, 1, true, 102);

	var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
	bg.scrollFactor.set();
	add(bg);

	menuVideo = createLoopingVideo("mainmenu/menu");

	if (hasImage("menus/mainmenu/logo")) {
		menuLogo = new FlxSprite().loadGraphic(Paths.image("menus/mainmenu/logo"));
		menuLogo.scale.set(0.4, 0.4);
		menuLogo.updateHitbox();
		menuLogo.antialiasing = Options.antialiasing;
		logoBaseOffset = menuLogo.offset.y;
		var logoY:Float = 16;
		menuLogo.setPosition(24, logoY - 40);
		menuLogo.alpha = 0;
		FlxTween.tween(menuLogo, {y: logoY, alpha: 1}, 0.9, {ease: FlxEase.quintOut, startDelay: 0.2});
		add(menuLogo);
	}

	shadowSprite = new FlxSprite();
	shadowSprite.loadGraphic(Paths.image("menus/mainmenu/options/shadow"));
	shadowSprite.updateHitbox();
	shadowSprite.alpha = 0;
	add(shadowSprite);

	var menuFont = Paths.font("SonicFont.ttf");
	var maxFontSize:Int = 280;
	var minFontSize:Int = 40;

	for (i in 0...TOTAL_OPTIONS) {
		var option = new FlxSprite();
		option.loadGraphic(Paths.image("menus/mainmenu/options/box"));
		option.updateHitbox();
		option.antialiasing = Options.antialiasing;
		if (i == 1 || i == 2)
			option.color = 0xFF777777;
		option.ID = i;
		add(option);
		menuOptions.push(option);

		var fontSize:Int = maxFontSize;
		var optionText = new FlxText(0, 0, 0, OPTION_TEXTS[i]);
		optionText.setFormat(menuFont, fontSize, 0xFFFFFFFF, "center");
		optionText.borderStyle = FlxTextBorderStyle.OUTLINE;
		optionText.borderColor = (i == 1 || i == 2) ? 0xFF303030 : 0xFF000000;
		optionText.borderSize = 2;
		optionText.antialiasing = Options.antialiasing;
		if (i == 1 || i == 2)
			optionText.color = 0xFF888888;

		while (fontSize > minFontSize && optionText.textField.textWidth > HB_NATIVE_W - 80) {
			fontSize -= 2;
			optionText.size = fontSize;
		}

		optionText.fieldWidth = optionText.textField.textWidth + 4;
		optionText.ID = i;
		add(optionText);
		menuTexts.push(optionText);
	}

	for (i in 0...TOTAL_OPTIONS) {
		var hitbox = new FlxSprite();
		hitbox.loadGraphic(Paths.image("menus/mainmenu/options/hitbox"));
		hitbox.updateHitbox();
		hitbox.visible = false;
		hitbox.ID = i;
		add(hitbox);
		menuHitboxes.push(hitbox);
	}

	refreshSelection();
	changeSelection(0, false, false);

	// slide the five options in from the right, staggered (original intro)
	for (i in 0...TOTAL_OPTIONS) {
		var parts:Array<Dynamic> = [menuOptions[i], menuOptions[i].scale, menuTexts[i], menuTexts[i].scale, menuHitboxes[i], menuHitboxes[i].scale];
		for (part in parts) FlxTween.completeTweensOf(part);

		var delay = 0.1 + ((i - selectedOptionIndex + CENTER_POSITION + TOTAL_OPTIONS) % TOTAL_OPTIONS) * 0.07;
		var sprites:Array<FlxSprite> = [menuOptions[i], menuTexts[i], menuHitboxes[i]];
		for (spr in sprites) {
			var targetX = spr.x;
			spr.x += FlxG.width;
			FlxTween.tween(spr, {x: targetX}, 0.7, {ease: FlxEase.quintOut, startDelay: delay});
		}
	}
	new FlxTimer().start(0.1 + 4 * 0.07 + 0.7, function(_) introDone = true);

	FlxG.mouse.visible = true;
}

// ---------------------------------------------------------------- update

function updateScrollInput(elapsed:Float) {
	var upJustPressed = controls.UP_P;
	var downJustPressed = controls.DOWN_P;
	var upPressed = controls.UP;
	var downPressed = controls.DOWN;

	if ((upJustPressed || downJustPressed) && cooldownTimer <= 0) {
		holdRepeatTimer = 0.0;
		if (upJustPressed) changeSelection(-1, true);
		if (downJustPressed) changeSelection(1, false);
	}
	else if (upPressed || downPressed) {
		holdRepeatTimer += elapsed;
		if (holdRepeatTimer >= holdDelay) {
			holdRepeatTimer -= repeatInterval;
			if (upPressed) changeSelection(-1, true);
			if (downPressed) changeSelection(1, false);
		}
	}
	else
		holdRepeatTimer = 0.0;
}

function update(elapsed:Float) {
	logoTime += elapsed;
	if (menuLogo != null)
		menuLogo.offset.y = logoBaseOffset + Math.sin(logoTime * 1.3) * 8;

	updateBlink(elapsed);

	if (cooldownTimer > 0) cooldownTimer -= elapsed;

	if (introDone) updateShadow(elapsed);

	if (canInteract && introDone && !isBlinking) {
		if (controls.SWITCHMOD) {
			openSubState(new ModSwitchMenu());
			persistentUpdate = false;
			persistentDraw = true;
			return;
		}

		updateScrollInput(elapsed);

		if (controls.BACK) {
			canInteract = false;
			playExeSound("cancelMenu", 1, Flags.DEFAULT_MENU_CANCEL_SOUND);
			goTo(new ModState("EXETitle"));
			return;
		}
		else if (controls.ACCEPT)
			startBlink();

		var wheel = FlxG.mouse.wheel;
		if (wheel != 0 && cooldownTimer <= 0)
			changeSelection(wheel > 0 ? -1 : 1, wheel > 0);

		var centerHitbox = menuHitboxes[selectedOptionIndex];
		centerHitbox.updateHitbox();
		if (FlxG.mouse.justPressed && FlxG.mouse.overlaps(centerHitbox))
			startBlink();
	}
}

// ---------------------------------------------------------------- selection

function changeSelection(dir:Int, up:Bool, ?sound:Bool = true):Void {
	isMovingUpward = up;
	selectedOptionIndex = (selectedOptionIndex + dir + TOTAL_OPTIONS) % TOTAL_OPTIONS;
	cooldownTimer = 0.1;

	if (sound) playExeSound("scrollMenu", 1, Flags.DEFAULT_MENU_SCROLL_SOUND);

	refreshSelection();
	resetShadow();
}

function startBlink():Void {
	// Story Mode and Freeplay are intentionally unavailable in this Cycles-focused port.
	// Keep their carousel slots visible, but reject activation with the original denied sound.
	if (selectedOptionIndex == 1 || selectedOptionIndex == 2) {
		playExeSound("deniedMOMENT", 1, Flags.DEFAULT_MENU_CANCEL_SOUND);
		cooldownTimer = 0.2;
		return;
	}

	playExeSound("confirmMenu", 1, Flags.DEFAULT_MENU_CONFIRM_SOUND);
	isBlinking = true;
	canInteract = false;
	blinkTimer = 0;
	blinkCount = 0;
}

function updateBlink(elapsed:Float):Void {
	if (!isBlinking) return;

	blinkTimer += elapsed;
	if (blinkTimer < 0.05) return;

	blinkTimer = 0;
	blinkCount++;

	var opt = menuOptions[selectedOptionIndex];
	var txt = menuTexts[selectedOptionIndex];

	opt.visible = !opt.visible;
	txt.visible = !txt.visible;
	if (shadowSprite != null) shadowSprite.visible = !shadowSprite.visible;

	if (blinkCount >= 16) {
		opt.visible = true;
		txt.visible = true;
		if (shadowSprite != null) shadowSprite.visible = true;

		isBlinking = false;
		blinkCount = 0;
		executeOption();
	}
}

function executeOption():Void {
	// Defensive guard: disabled entries must never launch, even if this function is called directly.
	if (selectedOptionIndex == 1 || selectedOptionIndex == 2) {
		canInteract = true;
		playExeSound("deniedMOMENT", 1, Flags.DEFAULT_MENU_CANCEL_SOUND);
		return;
	}

	// original keeps the menu music running only when entering Options
	if (selectedOptionIndex != 4 && FlxG.sound.music != null) FlxG.sound.music.fadeOut(0.3);

	switch (selectedOptionIndex) {
		case 0: goTo(new ModState("SoundTestState"), true);
		case 1: return;
		case 2: return;
		case 3: goTo(new CreditsMain()); // original ExtrasMenu is not part of this port; CNE credits is the closest built-in
		case 4: goTo(new OptionsMenu());
	}
}

// ---------------------------------------------------------------- shadow

function resetShadow():Void {
	shadowTimer = 0;
	shadowMoved = false;
	if (shadowSprite != null) {
		FlxTween.cancelTweensOf(shadowSprite);
		shadowSprite.alpha = 0;
	}
}

function updateShadow(elapsed:Float):Void {
	if (shadowMoved || shadowSprite == null) return;

	shadowTimer += elapsed;
	if (shadowTimer < 0.15) return;

	shadowMoved = true;
	shadowSprite.alpha = 1.0;
	FlxTween.tween(shadowSprite, {x: shadowSprite.x + 25, y: shadowSprite.y + 8}, 0.1, {ease: FlxEase.quintOut});
}

// ---------------------------------------------------------------- carousel layout

function refreshSelection():Void {
	for (i in 0...TOTAL_OPTIONS) {
		var visualPos:Int = (i - selectedOptionIndex + CENTER_POSITION + TOTAL_OPTIONS) % TOTAL_OPTIONS;
		var prevVisualPos:Int = (i - previousSelectedIndex + CENTER_POSITION + TOTAL_OPTIONS) % TOTAL_OPTIONS;

		var option = menuOptions[i];
		var text = menuTexts[i];
		var hitbox = menuHitboxes[i];
		FlxTween.cancelTweensOf(option);
		FlxTween.cancelTweensOf(option.scale);
		FlxTween.cancelTweensOf(text);
		FlxTween.cancelTweensOf(text.scale);
		FlxTween.cancelTweensOf(hitbox);
		FlxTween.cancelTweensOf(hitbox.scale);

		var scale:Float = OPTION_SCALES[visualPos];
		var pos = OPTION_POSITIONS[visualPos];
		var alpha:Float = OPTION_ALPHAS[visualPos];

		var txtNW:Float = text.fieldWidth;
		var txtNH:Float = text.textField.textHeight;
		var textPos = {
			x: pos.x + 97.5 + (HB_NATIVE_W - txtNW) / 2,
			y: pos.y + 45.5 + (HB_NATIVE_H - txtNH) / 2 + 10
		};

		if (visualPos == CENTER_POSITION && shadowSprite != null) {
			shadowSprite.scale.set(scale * 0.9, scale * 0.9);
			shadowSprite.updateHitbox();
			shadowSprite.x = pos.x + 535;
			shadowSprite.y = pos.y + 120;
		}

		var wrapping:Bool = (visualPos == 0 && prevVisualPos == 4) || (visualPos == 4 && prevVisualPos == 0);

		if (wrapping) {
			var entering:Bool = (visualPos == 0 && isMovingUpward) || (visualPos == 4 && !isMovingUpward);
			var yOff:Float = (visualPos == 0) ? -80.0 : 80.0;

			if (entering) {
				option.alpha = 0;
				option.x = pos.x;
				option.y = pos.y + yOff;
				option.scale.set(scale, scale);

				text.alpha = 0;
				text.x = textPos.x;
				text.y = textPos.y + yOff;
				text.scale.set(scale, scale);

				hitbox.alpha = 0;
				hitbox.x = pos.x + 557.5;
				hitbox.y = pos.y + yOff + 119.5;
				hitbox.scale.set(scale, scale);

				FlxTween.tween(option, {y: pos.y, alpha: alpha}, 0.45, {ease: FlxEase.quintOut});
				FlxTween.tween(text, {y: textPos.y, alpha: alpha}, 0.45, {ease: FlxEase.quintOut});
				FlxTween.tween(hitbox, {y: pos.y + 119.5, alpha: alpha}, 0.45, {ease: FlxEase.quintOut});
			}
			else {
				option.x = pos.x;
				option.y = pos.y;
				option.scale.set(scale, scale);

				text.x = textPos.x;
				text.y = textPos.y;
				text.scale.set(scale, scale);

				hitbox.x = pos.x + 557.5;
				hitbox.y = pos.y + 119.5;
				hitbox.scale.set(scale, scale);

				FlxTween.tween(option, {y: pos.y + yOff, alpha: 0}, 0.45, {ease: FlxEase.quintOut});
				FlxTween.tween(text, {y: textPos.y + yOff, alpha: 0}, 0.45, {ease: FlxEase.quintOut});
				FlxTween.tween(hitbox, {y: pos.y + yOff + 119.5, alpha: 0}, 0.45, {ease: FlxEase.quintOut});
			}
		}
		else {
			FlxTween.tween(option, {x: pos.x, y: pos.y, alpha: alpha}, 0.45, {ease: FlxEase.quintOut});
			FlxTween.tween(option.scale, {x: scale, y: scale}, 0.45, {ease: FlxEase.quintOut});
			FlxTween.tween(text, {x: textPos.x, y: textPos.y, alpha: alpha}, 0.45, {ease: FlxEase.quintOut});
			FlxTween.tween(text.scale, {x: scale, y: scale}, 0.45, {ease: FlxEase.quintOut});
			FlxTween.tween(hitbox, {x: pos.x + 557.5, y: pos.y + 119.5, alpha: alpha}, 0.45, {ease: FlxEase.quintOut});
			FlxTween.tween(hitbox.scale, {x: scale, y: scale}, 0.45, {ease: FlxEase.quintOut});
		}
	}

	previousSelectedIndex = selectedOptionIndex;
}
