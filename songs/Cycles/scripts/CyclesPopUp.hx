var popupAssetRoot:String = "game/";

var popupCenterOffsetX:Float = 0;
var popupCenterOffsetY:Float = 15;
var popupRatingOffsetY:Float = 10;
var popupComboOffsetY:Float = -50;
var popupDigitGap:Float = 0;

var popupRatingScale:Float = 0.54;
var popupDigitScale:Float = 0.5;
var popupMinCombo:Int = 1;

// Visible alpha bounds of the supplied 83x82 num0..num9 images.
// Using the visible bounds prevents transparent margins inside the PNGs
// from creating large visual gaps between adjacent digits.
var popupDigitBounds:Array<Array<Int>> = [
    [0, 83], [9, 67], [8, 76], [11, 71], [8, 73],
    [10, 76], [10, 75], [17, 76], [8, 75], [6, 75]
];

var popupBopScale:Float = 1.20;
var popupBopSpeed:Float = 16;
var popupHoldTime:Float = 0.8;
var popupFadeDuration:Float = 0.22;

var popupMaxRatingSprites:Int = 1;
var popupMaxDigitSprites:Int = 12;
var popupAntialiasing:Bool = true;

var popupRatingPool:Array<Dynamic> = [];
var popupDigitPool:Array<Dynamic> = [];
var popupActiveDigitEntries:Array<Dynamic> = [];
var popupActiveDigitCenterX:Float = 0;
var popupActiveDigitCenterY:Float = 0;
var popupPending:Dynamic = null;
var popupInitialized:Bool = false;

function create() {
    defaultDisplayRating = false;
    defaultDisplayCombo = false;
    minDigitDisplay = -1;
}

function postCreate() {
    if (popupInitialized) return;
    popupInitialized = true;

    defaultDisplayRating = false;
    defaultDisplayCombo = false;
    minDigitDisplay = -1;

    for (strumLine in strumLines.members) {
        if (strumLine == null) continue;

        strumLine.onHit.add(function(e) {
            if (e == null) return;

            e.showRating = false;
            e.displayRating = false;
            e.displayCombo = false;

            if (!e.player || e.note == null || e.note.isSustainNote) return;

            var ratingName:String = e.rating == null || e.rating == ""
                ? "sick"
                : e.rating.toLowerCase();

            if (ratingName != "sick" && ratingName != "good" &&
                ratingName != "bad" && ratingName != "shit")
                ratingName = "sick";

            var nextCombo:Int = combo;
            if (e.misses) {
                nextCombo = 0;
            } else if (e.countAsCombo) {
                nextCombo++;
            }

            // Keep only the latest hit. Older popups are replaced on the next update.
            popupPending = {
                ratingPath: popupAssetRoot + ratingName,
                combo: nextCombo
            };
        });
    }
}

function popupGetSideBounds(wantOpponent:Bool):Dynamic {
    var left:Float = 1000000000;
    var right:Float = -1000000000;
    var top:Float = 1000000000;
    var bottom:Float = -1000000000;
    var count:Int = 0;

    for (line in strumLines.members) {
        if (line == null || line.opponentSide != wantOpponent || line.members == null)
            continue;

        for (strum in line.members) {
            if (strum == null || !strum.exists || !strum.visible)
                continue;

            left = Math.min(left, strum.x);
            right = Math.max(right, strum.x + strum.width);
            top = Math.min(top, strum.y);
            bottom = Math.max(bottom, strum.y + strum.height);
            count++;
        }
    }

    if (count == 0) return null;

    return {
        left: left,
        right: right,
        top: top,
        bottom: bottom,
        centerX: (left + right) * 0.5,
        centerY: (top + bottom) * 0.5
    };
}

function popupGetAnchor():Dynamic {
    var opponent:Dynamic = popupGetSideBounds(true);
    var player:Dynamic = popupGetSideBounds(false);

    var centerX:Float = FlxG.width * 0.5;
    var centerY:Float = FlxG.height * 0.5;

    if (opponent != null && player != null) {
        var horizontalGap:Float = 0;
        var verticalGap:Float = 0;

        if (opponent.right <= player.left)
            horizontalGap = player.left - opponent.right;
        else if (player.right <= opponent.left)
            horizontalGap = opponent.left - player.right;

        if (opponent.bottom <= player.top)
            verticalGap = player.top - opponent.bottom;
        else if (player.bottom <= opponent.top)
            verticalGap = opponent.top - player.bottom;

        if (horizontalGap > 0 && horizontalGap >= verticalGap) {
            if (opponent.centerX <= player.centerX)
                centerX = (opponent.right + player.left) * 0.5;
            else
                centerX = (player.right + opponent.left) * 0.5;

            var overlapTop:Float = Math.max(opponent.top, player.top);
            var overlapBottom:Float = Math.min(opponent.bottom, player.bottom);
            centerY = overlapBottom >= overlapTop
                ? (overlapTop + overlapBottom) * 0.5
                : (opponent.centerY + player.centerY) * 0.5;
        } else if (verticalGap > 0) {
            if (opponent.centerY <= player.centerY)
                centerY = (opponent.bottom + player.top) * 0.5;
            else
                centerY = (player.bottom + opponent.top) * 0.5;

            var overlapLeft:Float = Math.max(opponent.left, player.left);
            var overlapRight:Float = Math.min(opponent.right, player.right);
            centerX = overlapRight >= overlapLeft
                ? (overlapLeft + overlapRight) * 0.5
                : (opponent.centerX + player.centerX) * 0.5;
        } else {
            centerX = (opponent.centerX + player.centerX) * 0.5;
            centerY = (opponent.centerY + player.centerY) * 0.5;
        }
    }

    return {
        x: centerX + popupCenterOffsetX,
        y: centerY + popupCenterOffsetY
    };
}

function popupAcquire(pool:Array<Dynamic>, path:String, maxCount:Int):Dynamic {
    for (entry in pool) {
        if (entry != null && !entry.active) {
            if (entry.path != path) {
                entry.sprite.loadGraphic(Paths.image(path));
                entry.sprite.updateHitbox();
                entry.path = path;
            }

            entry.sprite.revive();
            entry.sprite.visible = true;
            entry.active = true;
            return entry;
        }
    }

    if (pool.length >= maxCount) {
        var oldest = pool[0];

        for (entry in pool) {
            if (entry.age > oldest.age) oldest = entry;
        }

        oldest.sprite.kill();
        oldest.active = false;

        if (oldest.path != path) {
            oldest.sprite.loadGraphic(Paths.image(path));
            oldest.sprite.updateHitbox();
            oldest.path = path;
        }

        oldest.sprite.revive();
        oldest.sprite.visible = true;
        oldest.active = true;
        return oldest;
    }

    var spr = new FlxSprite();
    spr.loadGraphic(Paths.image(path));
    spr.scrollFactor.set(0, 0);
    spr.cameras = [camHUD];
    spr.antialiasing = popupAntialiasing;
    add(spr);
    spr.kill();

    var created = {
        sprite: spr,
        path: path,
        active: false,
        age: 0.0,
        centerX: 0.0,
        centerY: 0.0,
        baseScale: 1.0,
        visualOffsetX: 0.0,
        visibleLeft: 0.0,
        visibleRight: 0.0
    };

    pool.push(created);
    created.active = true;
    spr.revive();
    spr.visible = true;
    return created;
}

function popupLaunchCentered(entry:Dynamic, centerX:Float, centerY:Float, baseScale:Float, visualOffsetX:Float = 0) {
    var spr = entry.sprite;

    spr.revive();
    spr.visible = true;
    spr.alpha = 1;
    spr.scale.set(baseScale * popupBopScale, baseScale * popupBopScale);
    spr.updateHitbox();

    entry.active = true;
    entry.age = 0;
    entry.centerX = centerX;
    entry.centerY = centerY;
    entry.baseScale = baseScale;
    entry.visualOffsetX = visualOffsetX;

    spr.x = centerX - spr.width * 0.5 - visualOffsetX * spr.scale.x;
    spr.y = centerY - spr.height * 0.5;
}

function popupShowRating(path:String, anchor:Dynamic) {
    var entry = popupAcquire(popupRatingPool, path, popupMaxRatingSprites);
    popupLaunchCentered(
        entry,
        anchor.x,
        anchor.y + popupRatingOffsetY,
        popupRatingScale
    );
}

function popupShowCombo(value:Int, anchor:Dynamic) {
    if (value < popupMinCombo) return;

    var comboText:String = Std.string(value);
    while (comboText.length < 3)
        comboText = "0" + comboText;

    var digits = comboText.split("");
    popupActiveDigitEntries.resize(0);
    popupActiveDigitCenterX = anchor.x;
    popupActiveDigitCenterY = anchor.y + popupComboOffsetY;

    for (digit in digits) {
        var digitValue:Int = Std.parseInt(digit);
        var bounds:Array<Int> = popupDigitBounds[digitValue];

        var entry = popupAcquire(
            popupDigitPool,
            popupAssetRoot + "num" + digit,
            popupMaxDigitSprites
        );

        var spr = entry.sprite;
        var frameWidth:Float = spr.frameWidth;
        if (frameWidth <= 0) frameWidth = 83;

        var visibleLeft:Float = bounds[0];
        var visibleRight:Float = bounds[1];
        var visualCenterOffset:Float = (visibleLeft + visibleRight) * 0.5 - frameWidth * 0.5;

        popupLaunchCentered(
            entry,
            anchor.x,
            popupActiveDigitCenterY,
            popupDigitScale,
            visualCenterOffset
        );

        entry.visibleLeft = visibleLeft;
        entry.visibleRight = visibleRight;
        entry.visualOffsetX = visualCenterOffset;
        popupActiveDigitEntries.push(entry);
    }

    popupLayoutActiveDigits();
}

function popupLayoutActiveDigits() {
    var totalWidth:Float = 0;
    var activeCount:Int = 0;

    for (entry in popupActiveDigitEntries) {
        if (entry == null || !entry.active) continue;

        var visibleWidth:Float = (entry.visibleRight - entry.visibleLeft) * entry.sprite.scale.x;
        totalWidth += visibleWidth;
        activeCount++;
    }

    if (activeCount > 1)
        totalWidth += popupDigitGap * (activeCount - 1);

    var x:Float = popupActiveDigitCenterX - totalWidth * 0.5;

    for (entry in popupActiveDigitEntries) {
        if (entry == null || !entry.active) continue;

        var spr = entry.sprite;
        var visibleWidth:Float = (entry.visibleRight - entry.visibleLeft) * spr.scale.x;
        var visualCenterX:Float = x + visibleWidth * 0.5;

        entry.centerX = visualCenterX;
        entry.centerY = popupActiveDigitCenterY;

        spr.x = visualCenterX - spr.width * 0.5 - entry.visualOffsetX * spr.scale.x;
        spr.y = popupActiveDigitCenterY - spr.height * 0.5;

        x += visibleWidth + popupDigitGap;
    }
}

function popupClearActive() {
    popupActiveDigitEntries.resize(0);

    for (entry in popupRatingPool) {
        if (entry == null || !entry.active) continue;
        entry.sprite.kill();
        entry.active = false;
    }

    for (entry in popupDigitPool) {
        if (entry == null || !entry.active) continue;
        entry.sprite.kill();
        entry.active = false;
    }
}

function update(elapsed:Float) {
    if (popupPending != null) {
        var pending = popupPending;
        popupPending = null;

        // Only one rating and one three-digit combo are visible at any time.
        popupClearActive();

        var anchor = popupGetAnchor();
        popupShowRating(pending.ratingPath, anchor);
        popupShowCombo(pending.combo, anchor);
    }

    for (entry in popupRatingPool) {
        if (entry == null || !entry.active) continue;
        popupUpdateEntry(entry, elapsed);
    }

    for (entry in popupDigitPool) {
        if (entry == null || !entry.active) continue;
        popupUpdateEntry(entry, elapsed);
    }

    // Reflow digits using their current animated scale so the spacing stays tight
    // throughout the bop instead of spreading apart as they shrink.
    popupLayoutActiveDigits();
}

function popupUpdateEntry(entry:Dynamic, elapsed:Float) {
    entry.age += elapsed;

    var spr = entry.sprite;
    var lerpAmount:Float = 1 - Math.exp(-popupBopSpeed * elapsed);
    var targetScale:Float = entry.baseScale;
    var currentScale:Float = spr.scale.x;

    var nextScale:Float = currentScale + (targetScale - currentScale) * lerpAmount;
    spr.scale.set(nextScale, nextScale);
    spr.updateHitbox();

    spr.x = entry.centerX - spr.width * 0.5 - entry.visualOffsetX * spr.scale.x;
    spr.y = entry.centerY - spr.height * 0.5;

    if (entry.age <= popupHoldTime) {
        spr.alpha = 1;
    } else {
        var fadeProgress:Float = (entry.age - popupHoldTime) / popupFadeDuration;
        spr.alpha = 1 - Math.max(0, Math.min(1, fadeProgress));
    }

    if (entry.age >= popupHoldTime + popupFadeDuration) {
        spr.kill();
        entry.active = false;
    }
}
