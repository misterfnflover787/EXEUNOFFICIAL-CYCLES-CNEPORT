import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextBorderStyle;

var byeByeActivated = false;
var forceVocalsDown = false;

var dadVocals = null;
var dadVocalsVolume = 1.0;

var curWords = [];
var curStringText = "";
var lyricObjs = [];
var lyricBG = null;

var byeSound = null;
var curKey = 0;
var code = "byebye";

function create() {
    FlxG.sound.cache(Paths.sound("DIGA-BYE-BYE"));
    FlxG.sound.cache(Paths.sound("ringSound"));
}

function findDadVocals() {
    if (dadVocals != null || dad == null || strumLines == null)
        return;

    for (line in strumLines.members) {
        if (line == null || line.vocals == null || line.characters == null)
            continue;

        if (line.characters.indexOf(dad) != -1) {
            dadVocals = line.vocals;
            dadVocalsVolume = dadVocals.volume;
            break;
        }
    }
}

function muteDadVocals() {
    findDadVocals();

    forceVocalsDown = true;

    if (dadVocals != null)
        dadVocals.volume = 0;
}

function restoreDadVocals() {
    forceVocalsDown = false;

    if (dadVocals != null) {
        dadVocals.volume = dadVocalsVolume;
        dadVocals = null;
    }
}

function finishByeBye() {
    byeByeActivated = false;
    restoreDadVocals();
    byeSound = null;
}

function clearLyrics() {
    for (o in lyricObjs) {
        remove(o);
        o.destroy();
    }

    lyricObjs = [];

    if (lyricBG != null) {
        remove(lyricBG);
        lyricBG.destroy();
        lyricBG = null;
    }

    curWords = [];
    curStringText = "";
}

function positionLyrics() {
    if (lyricBG == null)
        return;

    lyricBG.scrollFactor.set(0, 0);
    lyricBG.cameras = [camHUD];

    for (t in lyricObjs) {
        t.scrollFactor.set(0, 0);
        t.cameras = [camHUD];

        t.y = Math.floor(
            lyricBG.y + (lyricBG.height - t.height) / 2
        );
    }
}

function isDark(c:Int) {
    var r = (c >> 16) & 0xFF;
    var g = (c >> 8) & 0xFF;
    var b = c & 0xFF;

    return 0.299 * r + 0.587 * g + 0.114 * b < 128;
}

function onEvent(e) {
    if (e == null || e.event == null)
        return;

    var name = e.event.name;
    var params = e.event.params;

    if (name == "triggerByeByeChance" && byeByeActivated) {
        if (byeSound != null && byeSound.playing)
            return;

        muteDadVocals();

        byeSound = FlxG.sound.play(
            Paths.sound("DIGA-BYE-BYE"),
            0.54
        );

        if (byeSound != null) {
            byeSound.onComplete = function() {
                finishByeBye();
            };
        } else {
            finishByeBye();
        }

        if (dad != null)
            dad.playAnim("mispulmones", true);

        return;
    }

    if (name != "Normal Lyrics Bye-Bye" || !byeByeActivated)
        return;

    var v1 = params != null && params.length > 0
        ? Std.string(params[0])
        : "";

    var v2 = params != null && params.length > 1
        ? Std.string(params[1])
        : "";

    if (v1 == "") {
        clearLyrics();
        return;
    }

    var sep = v2.split(",");

    if (curStringText != v1) {
        clearLyrics();

        for (w in v1.split(";")) {
            if (w != "")
                curWords.push(w);
        }

        var texts = [];
        var totalW = 0.0;
        var totalH = 0.0;

        for (w in curWords) {
            var t = new FlxText(0, 0, 0, w, 25);

            t.font = Paths.font("vcr.ttf");
            t.antialiasing = false;
            t.scrollFactor.set(0, 0);
            t.cameras = [camHUD];

            texts.push(t);

            totalW += t.width - 2;
            totalH = t.height + 8;
        }

        var curX = FlxG.width / 2 - totalW / 2;
        var lyricY = Math.floor(FlxG.height * 0.73);

        lyricBG = new FlxSprite(curX, lyricY).makeSolid(
            Std.int(totalW),
            Std.int(totalH),
            0xFF000000
        );

        lyricBG.alpha = 0.6;
        lyricBG.scrollFactor.set(0, 0);
        lyricBG.cameras = [camHUD];

        add(lyricBG);

        for (t in texts) {
            t.x = Math.floor(curX);
            curX += t.width - 2;

            add(t);
            t.cameras = [camHUD];

            lyricObjs.push(t);
        }

        curStringText = v1;
    }

    var dadColor = dad != null ? dad.iconColor : 0xFFFF0000;

    for (i in 0...lyricObjs.length) {
        var t = lyricObjs[i];

        t.color = FlxColor.WHITE;

        t.setBorderStyle(
            FlxTextBorderStyle.OUTLINE,
            FlxColor.BLACK,
            2
        );

        if (i + 1 == Std.parseInt(sep[0])) {
            t.color = (
                sep.length > 1 && StringTools.trim(sep[1]) != ""
            )
                ? FlxColor.fromString("#" + StringTools.trim(sep[1]))
                : dadColor;

            t.setBorderStyle(
                FlxTextBorderStyle.OUTLINE,
                isDark(dadColor) ? FlxColor.WHITE : FlxColor.BLACK,
                2
            );
        }
    }

    positionLyrics();
}

function update(elapsed) {
    if (curBeat < 272 && curKey < code.length) {
        var k = FlxKey.fromString(
            code.charAt(curKey).toUpperCase()
        );

        if (FlxG.keys.anyJustPressed([k])) {
            curKey++;

            if (curKey >= code.length) {
                FlxG.sound.play(Paths.sound("ringSound"));
                byeByeActivated = true;
            }
        }
    }

    if (forceVocalsDown) {
        if (dadVocals == null)
            findDadVocals();

        if (dadVocals != null)
            dadVocals.volume = 0;
    }
}

function onGamePause() {
    if (byeSound != null)
        byeSound.pause();
}

function onSubstateClose() {
    if (byeSound != null)
        byeSound.resume();
}

function destroy() {
    if (byeSound != null) {
        byeSound.stop();
        byeSound = null;
    }

    byeByeActivated = false;
    restoreDadVocals();
    clearLyrics();
}