
import funkin.backend.shaders.CustomShader;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import Reflect;

var shine:Dynamic = null;
var chrom:Dynamic = null;
var bw:Dynamic = null;
var colorGame:Dynamic = null;
var colorHUD:Dynamic = null;
var shadersReady:Bool = false;
var tweens:Array<Dynamic> = [];

function setUniform(shader:Dynamic, name:String, value:Dynamic) {
    if (shader != null)
        shader.hset(name, value);
}

function initializeDropShadow(shader:Dynamic) {
    if (shader == null) return;

    setUniform(shader, "uSpriteAlpha", 1.0);

    setUniform(shader, "hue", 0.0);
    setUniform(shader, "saturation", 0.0);
    setUniform(shader, "brightness", 0.0);
    setUniform(shader, "contrast", 0.0);

    setUniform(shader, "dropColor", [0.0, 0.0, 0.0]);
    setUniform(shader, "useMask", false);

    setUniform(shader, "uFrameBounds", [0.0, 0.0, 1.0, 1.0]);

    setUniform(shader, "ang", 0.0);
    setUniform(shader, "angOffset", 0.0);
    setUniform(shader, "dist", 0.0);
    setUniform(shader, "str", 0.0);

    setUniform(shader, "thr", 1.0);
    setUniform(shader, "thr2", 1.0);
    setUniform(shader, "AA_STAGES", 1.0);
}

function postCreate() {
    shadersReady = false;
    tweens = [];

    if (!Options.gameplayShaders || camGame == null || camHUD == null)
        return;

    try {
        chrom = new CustomShader("chromabber");
        bw = new CustomShader("blackwhite");
        shine = new CustomShader("brightness");

        colorGame = new CustomShader("DropShadowShader");
        colorHUD = new CustomShader("DropShadowShader");

        setUniform(chrom, "amount", 0.0);

        setUniform(bw, "grayness", 0.0);

        setUniform(shine, "brightness", 0.0);
        setUniform(shine, "contrast", 1.0);
        setUniform(shine, "saturation", 1.0);

        initializeDropShadow(colorGame);
        initializeDropShadow(colorHUD);

        camGame.addShader(chrom);
        camGame.addShader(bw);
        camGame.addShader(shine);
        camGame.addShader(colorGame);

        camHUD.addShader(colorHUD);

        shadersReady = true;
    } catch (error:Dynamic) {
        shadersReady = false;
        trace("Cycles shaders could not be initialized: " + Std.string(error));
    }
}

function ease(name:String) {
    var f = Reflect.field(FlxEase, StringTools.trim(name));
    return f == null ? FlxEase.linear : f;
}

function cancelTween(key:String) {
    var remaining:Array<Dynamic> = [];

    for (entry in tweens) {
        if (entry.key == key) {
            if (entry.tween != null)
                entry.tween.cancel();
        } else {
            remaining.push(entry);
        }
    }

    tweens = remaining;
}

function flash(key:String, v1:Dynamic, v2:Dynamic, apply:Dynamic) {
    if (!shadersReady || v1 == null || v2 == null)
        return;

    var fromParts = Std.string(v1).split(",");
    var toParts = Std.string(v2).split(",");

    if (fromParts.length < 2 || toParts.length < 1)
        return;

    var from = Std.parseFloat(StringTools.trim(fromParts[0]));
    var to = Std.parseFloat(StringTools.trim(fromParts[1]));
    var time = Std.parseFloat(StringTools.trim(toParts[0]));

    if (Math.isNaN(from) || Math.isNaN(to) || Math.isNaN(time) || time < 0)
        return;

    var tweenEase = toParts.length > 1 ? ease(toParts[1]) : FlxEase.linear;

    cancelTween(key);

    apply(from);

    var tween = FlxTween.num(from, to, time, {ease: tweenEase}, apply);

    tweens.push({
        key: key,
        tween: tween
    });
}

function setColor(prop:String, value:Float) {
    if (!shadersReady)
        return;

    setUniform(colorGame, prop, value);
    setUniform(colorHUD, prop, value);
}

function onEvent(event) {
    if (!shadersReady || event == null || event.event == null || event.event.params == null)
        return;

    var p = event.event.params;

    if (p.length < 2)
        return;

    switch (event.event.name) {
        case "bloomFlash":
            flash("shine", p[0], p[1], function(x) {
                setUniform(shine, "brightness", x * 2.0);
                setUniform(shine, "contrast", 1.0 + x * 4.0);
            });

        case "chromFlash":
            flash("chrom", p[0], p[1], function(x) {
                setUniform(chrom, "amount", x);
            });

        case "bwFlash":
            flash("bw", p[0], p[1], function(x) {
                setUniform(bw, "grayness", x);
            });

        case "hueFlash":
            flash("hue", p[0], p[1], function(x) {
                setColor("hue", x);
            });

        case "contrastFlash":
            flash("contrast", p[0], p[1], function(x) {
                setColor("contrast", x);
            });

        case "brightnessFlash":
            flash("brightness", p[0], p[1], function(x) {
                setColor("brightness", x);
            });

        case "saturationFlash":
            flash("saturation", p[0], p[1], function(x) {
                setColor("saturation", x);
            });
    }
}
