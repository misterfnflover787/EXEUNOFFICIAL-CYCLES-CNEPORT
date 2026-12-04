
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.ui.FlxBar;

var hudFrameAsset:String = "game/healthBar";
var hudFrameWidth:Float = 624;
var healthBarScale:Float = 1.25;
var fillVerticalOffset:Float = 3.0;
var hudCounterBottomMargin:Float = 30;
var hudCounterGap:Float = 4;

var healthDivider:FlxSprite = null;
var healthDividerWidth:Float = 3;
var healthDividerColor:Int = 0xFFFFFFFF;
var iconEdgeInset:Float = 95;
var iconVerticalOffset:Float = -10;
var healthIconScale:Float = 0.85;
var healthSmoothSpeed:Float = 10;
var healthSmoothObject:Dynamic = {value: 0.0};
var healthHudHidden:Bool = false;
var healthHudBgY:Float = 0;
var healthHudBarY:Float = 0;
var healthHudLabelTargets:Array<Dynamic> = [];


function hideHealthHud() {
    if (healthHudHidden || healthBarBG == null || healthBar == null)
        return;

    healthHudBgY = healthBarBG.y;
    healthHudBarY = healthBar.y;

    var offset:Float = 800 - healthHudBgY;
    healthBarBG.y = 800;
    healthBar.y += offset;

    healthHudLabelTargets = [];

    for (label in [accuracyTxt, missesTxt, scoreTxt]) {
        if (label == null)
            continue;

        healthHudLabelTargets.push({
            object: label,
            y: label.y
        });

        label.y += offset;
    }

    healthHudHidden = true;
    updateHealthIconPositions();
    updateHealthDivider();
}

function revealHealthHud() {
    if (!healthHudHidden)
        return;

    FlxTween.cancelTweensOf(healthBarBG);
    FlxTween.cancelTweensOf(healthBar);

    FlxTween.tween(healthBarBG, {y: healthHudBgY}, 0.8, {
        ease: FlxEase.quartOut
    });

    FlxTween.tween(healthBar, {y: healthHudBarY}, 0.8, {
        ease: FlxEase.quartOut
    });

    for (target in healthHudLabelTargets) {
        FlxTween.tween(target.object, {y: target.y}, 0.8, {
            ease: FlxEase.quartOut
        });
    }

    healthHudHidden = false;
}

function onEvent(e) {
    if (e == null || e.event == null || e.event.name != "cyclesEvents" || e.event.params == null)
        return;

    if (e.event.params.length > 0 && Std.string(e.event.params[0]) == "revealHUD")
        revealHealthHud();
}

function updateHealthIconPositions() {
    if (healthBarBG == null || iconArray == null) return;

    var centerY:Float = healthBarBG.y + healthBarBG.height * 0.5 + iconVerticalOffset;

    for (icon in iconArray) {
        if (icon == null) continue;

        icon.sprTracker = null;

        var centerX:Float = icon.isPlayer
            ? healthBarBG.x + healthBarBG.width - iconEdgeInset
            : healthBarBG.x + iconEdgeInset;

        icon.x = centerX - icon.width * 0.5;
        icon.y = centerY - icon.height * 0.5;
    }
}

function updateHealthDivider() {
    if (healthDivider == null || healthBar == null) return;

    var percent:Float = healthBar.percent / 100;
    if (percent < 0) percent = 0;
    if (percent > 1) percent = 1;

    healthDivider.x = healthBar.x + healthBar.width * (1 - percent) - healthDivider.width * 0.5;
    healthDivider.y = healthBar.y + (healthBar.height - healthDivider.height) * 0.5;
}

function postCreate() {
    healthSmoothObject.value = health;

    if (iconArray != null) {
        for (icon in iconArray) {
            if (icon == null) continue;
            icon.scale.set(healthIconScale, healthIconScale);
            icon.updateHitbox();
        }
    }

    var oldBar = healthBar;
    if (oldBar == null || healthBarBG == null) return;

    var barIndex:Int = members.indexOf(oldBar);
    var oldFillDirection = oldBar.fillDirection;

    try {
        healthBarBG.loadGraphic(Paths.image(hudFrameAsset));
    } catch (err:Dynamic) {
        return;
    }

    if (healthBarBG.frameWidth <= 0) return;

    var sourceWidth:Float = healthBarBG.frameWidth;

    var frameScale:Float = (hudFrameWidth / sourceWidth) * healthBarScale;
    healthBarBG.scale.set(frameScale, frameScale);
    healthBarBG.updateHitbox();

    healthBarBG.x = (FlxG.width - healthBarBG.width) * 0.5;
    healthBarBG.y = FlxG.height - healthBarBG.height - hudCounterBottomMargin;

    var fillX:Float = healthBarBG.x + healthBarBG.width * 0.123;
    var fillY:Float = healthBarBG.y + healthBarBG.height * 0.190 + fillVerticalOffset;
    var fillW:Int = Std.int(healthBarBG.width * 0.754);
    var fillH:Int = Std.int(healthBarBG.height * 0.255);

    if (fillW < 1) fillW = 1;
    if (fillH < 1) fillH = 1;

    remove(oldBar, true);

    healthBar = new FlxBar(
        fillX,
        fillY,
        oldFillDirection,
        fillW,
        fillH,
        healthSmoothObject,
        "value",
        0,
        maxHealth
    );

    healthBar.scrollFactor.set();
    healthBar.cameras = [camHUD];

    var leftColor:Int = dad != null && dad.iconColor != null && Options.colorHealthBar
        ? dad.iconColor
        : (opponentMode ? 0xFF66FF33 : 0xFFFF0000);

    var rightColor:Int = boyfriend != null && boyfriend.iconColor != null && Options.colorHealthBar
        ? boyfriend.iconColor
        : (opponentMode ? 0xFFFF0000 : 0xFF66FF33);

    healthBar.createFilledBar(leftColor, rightColor);
    healthBar.numDivisions = fillW;
    healthBar.update(0);

    if (barIndex < 0)
        barIndex = members.indexOf(healthBarBG) + 1;

    insert(barIndex, healthBar);
    oldBar.destroy();

    remove(healthBarBG, true);
    insert(members.indexOf(healthBar) + 1, healthBarBG);

    updateHealthIconPositions();

    healthDivider = new FlxSprite();
    healthDivider.makeGraphic(
        Std.int(Math.max(1, Math.round(healthDividerWidth * healthBarScale))),
        fillH + Std.int(Math.round(6 * healthBarScale)),
        healthDividerColor
    );
    healthDivider.scrollFactor.set();
    healthDivider.cameras = [camHUD];
    healthDivider.alpha = 0.9;

    insert(members.indexOf(healthBarBG), healthDivider);
    updateHealthDivider();

    var counterY:Float = healthBarBG.y + healthBarBG.height + hudCounterGap;
    var counterX:Float = healthBarBG.x + 50;
    var counterWidth:Float = Math.max(1, healthBarBG.width - 100);

    for (label in [accuracyTxt, missesTxt, scoreTxt]) {
        if (label == null) continue;
        label.autoSize = false;
        label.fieldWidth = counterWidth;
        label.x = counterX;
        label.y = counterY;
    }

    hideHealthHud();
}

function update(elapsed:Float) {
    var t:Float = 1 - Math.exp(-elapsed * healthSmoothSpeed);
    healthSmoothObject.value = FlxMath.lerp(healthSmoothObject.value, health, t);

    if (Math.abs(healthSmoothObject.value - health) < 0.0005)
        healthSmoothObject.value = health;
}

function postUpdate(elapsed:Float) {
    updateHealthIconPositions();
    updateHealthDivider();
}
