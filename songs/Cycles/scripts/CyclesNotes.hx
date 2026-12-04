var NOTE_SKIN:String = "game/notes/noteSkins/NOTE_assets";
var SPLASH_SKIN:String = "game/notes/noteSplashes/BloodSplash";
var HOLD_COVER_SKIN:String = "game/notes/holdCovers/BloodSplashHOLD";
var HOLD_COVER_SKIN_FALLBACK:String = "game/notes/holdCovers/BloodSplash_HOLD";

var normalSplashEnabled:Bool = true;
var maxSplashSprites:Int = 6;
var splashFrames:Dynamic = null;
var noteFrames:Dynamic = null;
var splashSprites = [];
var splashCursor:Int = 0;

var backPoseEnabled:Bool = true;
var backPoseQueue = [];

var opponentNoteDrain:Float = 0.005;
var opponentSustainDrain:Float = 0.003;

var smoothSpeed:Float = 10;
var holdCoverFps:Int = 24;
var holdCoverEndFps:Int = 30;
var holdCoverEndEarlyMs:Float = 45;
var holdCoverTimeoutSteps:Float = 1.2;
var holdCoverTimeoutMinMs:Float = 90;
var holdCoverAlpha:Float = 1;
var holdCoverOnCPU:Bool = true;
var holdCoverOffsetX:Float = 0;
var holdCoverOffsetY:Float = 30;
var holdCoverMinSteps:Float = 2;
var holdCoverDebug:Bool = false;
var coverAnchorX:Float = 150;
var coverAnchorY:Float = 158;
var holdCoverFrames:Dynamic = null;
var covers = [];

var atboeDirectionalCameraEnabled:Bool = true;
var atboeCameraStrength:Float = 1.0;

function onNoteCreation(e) {
    if (e == null) return;

    e.noteSprite = NOTE_SKIN;

    if (e.noteType == "Alt Animation")
        e.animSuffix = "-alt";
}

function onStrumCreation(e) {
    e.sprite = NOTE_SKIN;
}

function onPostNoteCreation(e) {
    if (e.note != null && e.note.isSustainNote)
        e.note.alpha = 1.0;
}

function onNoteHit(e) {
    if (e == null || e.note == null) return;

    var note = e.note;
    if (e.showSplash && !note.isSustainNote && normalSplashEnabled) {
        e.showSplash = false;
        var sl = note.strumLine;
        var dir = e.direction;
        if (sl != null && dir >= 0 && dir < sl.members.length) {
            var strum = sl.members[dir];
            if (strum != null) spawnCyclesSplash(strum);
        }
    } else if (e.showSplash) {
        e.showSplash = false;
    }
}

function createCyclesSplash() {
    if (splashFrames == null)
        splashFrames = Paths.getFrames(SPLASH_SKIN);

    var spr = new FlxSprite();
    spr.frames = splashFrames;
    spr.animation.addByPrefix("splash", "Squirt", 24, false);
    spr.scrollFactor.set();
    spr.cameras = [camHUD];
    spr.visible = false;
    spr.active = false;
    add(spr);
    splashSprites.push(spr);
    return spr;
}

function obtainCyclesSplash() {
    for (i in 0...splashSprites.length) {
        var spr = splashSprites[i];
        if (spr != null && !spr.visible)
            return spr;
    }

    if (splashSprites.length < maxSplashSprites)
        return createCyclesSplash();

    if (splashCursor >= splashSprites.length)
        splashCursor = 0;

    var spr = splashSprites[splashCursor];
    splashCursor = (splashCursor + 1) % splashSprites.length;
    spr.visible = false;
    spr.active = false;
    return spr;
}

function spawnCyclesSplash(strum) {
    var spr = obtainCyclesSplash();
    spr.active = true;
    spr.visible = true;
    spr.animation.play("splash", true);
    spr.updateHitbox();
    spr.setPosition(
        strum.x + strum.width * 0.5 - spr.width * 0.5,
        strum.y + strum.height * 0.5 - spr.height * 0.5
    );
}

function forceBloodyStrum(strum) {
    if (strum == null) return;

    var prefixes = ["left", "down", "up", "right"];
    var prefix = prefixes[strum.ID % 4];
    var pressPrefix = prefix == "up" ? "up press copia" : prefix + " press";

    if (noteFrames == null) noteFrames = Paths.getFrames(NOTE_SKIN);
    strum.frames = noteFrames;
    strum.animation.addByPrefix("green", "arrowUP");
    strum.animation.addByPrefix("blue", "arrowDOWN");
    strum.animation.addByPrefix("purple", "arrowLEFT");
    strum.animation.addByPrefix("red", "arrowRIGHT");
    strum.animation.addByPrefix("static", "arrow" + prefix.toUpperCase());
    strum.animation.addByPrefix("pressed", pressPrefix, 24, false);
    strum.animation.addByPrefix("confirm", prefix + " confirm", 24, false);
    strum.antialiasing = true;
    strum.playAnim("static", true);
    strum.updateHitbox();
}

function applyChartNoteType(e):Bool {
    if (e == null || e.note == null) return false;

    switch (e.noteType) {
        case "No Animation":
            e.preventAnim();

            if (e.characters != null) {
                for (char in e.characters) {
                    if (char == null) continue;
                    removeBackPose(char);
                    char.lastHit = Conductor.songPosition;
                }
            }
            return true;

        case "Alt Animation":
            e.animSuffix = "-alt";

        default:
            return false;
    }

    return false;
}

function hookStrumLine(sl) {
    var slIdx:Int = strumLines.members.indexOf(sl);
    if (slIdx < 0) return;

    sl.onHit.add(function(e) {
        if (e.note == null) return;

        if (sl.cpu) {
            if (e.note.isSustainNote)
                health -= opponentSustainDrain;
            else
                health -= opponentNoteDrain;
        }

        var noAnimation:Bool = applyChartNoteType(e);

        if (!e.note.isSustainNote) {
            if (!noAnimation) queueBackPose(e);
            return;
        }

        var dir = e.direction;
        if (dir < 0 || dir > 3) return;

        e.preventAnim();

        if (e.characters != null) {
            for (char in e.characters) {
                if (char != null)
                    char.lastHit = Conductor.songPosition;
            }
        }

        coverTick(sl, slIdx * 4 + dir, dir, e.note);
    });

    sl.onMiss.add(function(e) {
    if (e.note != null) {
        if (e.note.noteType == "Alt Animation")
            e.animSuffix = "miss-alt";
        else if (e.note.noteType == "No Animation")
            e.preventAnim();
    }

    if (sl.characters != null) {
        for (char in sl.characters)
            removeBackPose(char);
    }
});
}

function findHeadSustainEnd(head):Float {
    if (head == null || head.isSustainNote) return -1;

    var endTime:Float = -1;
    var sl = head.strumLine;

    if (sl != null && sl.notes != null) {
        for (part in sl.notes.members) {
            if (part == null || !part.isSustainNote || part.sustainParent != head)
                continue;

            var partEnd:Float = part.strumTime + Math.max(0, part.sustainLength);
            if (partEnd > endTime) endTime = partEnd;
        }
    }

    if (sl != null && sl.data != null && sl.data.notes != null) {
        for (chartNote in sl.data.notes) {
            if (chartNote == null || chartNote.sLen == null ||
                chartNote.sLen <= Conductor.stepCrochet * 0.75)
                continue;

            if (chartNote.id != head.noteData ||
                Math.abs(chartNote.time - head.strumTime) > 1.0)
                continue;

            var chartEnd:Float = head.strumTime + chartNote.sLen;
            if (chartEnd > endTime) endTime = chartEnd;
        }
    }

    return endTime;
}

function queueBackPose(e) {
    if (!backPoseEnabled || e.note == null || e.characters == null ||
        e.noteType == "No Animation") return;

    var direction:Int = e.direction;
    if (direction < 0 || direction > 3) return;

    var suffix:String = e.animSuffix == null ? "" : e.animSuffix;
    var sustainEnd:Float = findHeadSustainEnd(e.note);
    var hasHold:Bool = sustainEnd > e.note.strumTime;
    var releaseAt:Float = hasHold ? sustainEnd + 10 : Conductor.songPosition;

    for (char in e.characters) {
        if (char == null) continue;

        removeBackPose(char);

        var normal:String = char.getSingAnim(direction, suffix);
        if (!char.hasAnimation(normal))
            normal = char.getSingAnim(direction, "");

        var back:String = normal + "-back";
        if (!char.hasAnimation(back) || !char.hasAnimation(normal)) continue;

        backPoseQueue.push({
            char: char,
            normal: normal,
            back: back,
            releaseAt: releaseAt,
            hasHold: hasHold
        });
    }
}

function removeBackPose(char) {
    if (char == null) return;

    var i:Int = backPoseQueue.length - 1;
    while (i >= 0) {
        if (backPoseQueue[i].char == char)
            backPoseQueue.splice(i, 1);
        i--;
    }
}

function processBackPoses() {
    if (!backPoseEnabled || backPoseQueue.length == 0) return;

    var i:Int = backPoseQueue.length - 1;
    while (i >= 0) {
        var state = backPoseQueue[i];
        var char = state.char;

        if (char == null || !char.exists || !char.alive) {
            backPoseQueue.splice(i, 1);
            i--;
            continue;
        }

        var anim:String = char.getAnimName();
        if (anim != state.normal) {
            if (!state.hasHold || (anim != null && !StringTools.startsWith(anim, "idle"))) {
                backPoseQueue.splice(i, 1);
                i--;
                continue;
            }
        }

        var released:Bool = Conductor.songPosition >= state.releaseAt;
        var finished:Bool = anim != state.normal || char.isAnimFinished();

        if (released && finished) {
            backPoseQueue.splice(i, 1);
            char.playAnim(state.back, true);
        }

        i--;
    }
}

function holdEndTime(note):Float {
    var last = note;
    var guard = 0;

    while (last.nextSustain != null && guard < 2048) {
        last = last.nextSustain;
        guard++;
    }

    return last.strumTime + last.sustainLength;
}

function makeCover() {
    var spr = new FlxSprite();
    spr.frames = holdCoverFrames;
    spr.animation.addByPrefix("start", "sustain cover intro", holdCoverFps, false);
    spr.animation.addByPrefix("hold", "sustain cover loop", holdCoverFps, true);
    spr.animation.addByPrefix("end", "sustain cover end", holdCoverEndFps, false);
    spr.scrollFactor.set();
    spr.cameras = [camHUD];
    spr.antialiasing = true;
    add(spr);
    spr.kill();

    return {
        spr: spr,
        active: false,
        state: 4,
        lastTick: 0.0,
        endTime: 0.0,
        cpu: false,
        pendingRelease: 0
    };
}

function placeCover(c, strum) {
    var scale:Float = strum.width / 104;
    c.spr.scale.set(scale, scale);
    c.spr.updateHitbox();
    c.spr.x = strum.x + strum.width * 0.5 - coverAnchorX * scale + holdCoverOffsetX * scale;
    c.spr.y = strum.y + strum.height * 0.5 - coverAnchorY * scale + holdCoverOffsetY * scale;
}

function coverTick(sl, key:Int, dir:Int, note) {
    if (key < 0 || holdCoverFrames == null) return;
    if (sl.cpu && !holdCoverOnCPU) return;

    var strum = sl.members[dir];
    if (strum == null) return;

    var endTime:Float = holdEndTime(note);
    if (Conductor.songPosition >= endTime - holdCoverEndEarlyMs) return;

    var c = (key >= 0 && key < covers.length) ? covers[key] : null;

    if (c != null && c.active && c.state < 2 &&
        Math.abs(c.endTime - endTime) < Conductor.stepCrochet * 0.5) {
        c.lastTick = Conductor.songPosition;
        return;
    }

    if (c == null || !c.active || c.state >= 2) {
        var head = note.sustainParent;
        var lenSteps:Float = head != null
            ? (endTime - head.strumTime) / Conductor.stepCrochet
            : 99;

        if (holdCoverDebug)
            trace("[HoldCovers] hold length = " + (Math.round(lenSteps * 100) / 100) + " steps");

        if (lenSteps < holdCoverMinSteps) return;

        if (c == null) {
            c = makeCover();
            if (key >= covers.length) {
                while (covers.length <= key) covers.push(null);
            }
            covers[key] = c;
        }

        c.cpu = sl.cpu;
        c.endTime = endTime;
        c.lastTick = Conductor.songPosition;
        c.pendingRelease = 0;

        placeCover(c, strum);
        c.spr.revive();
        c.spr.visible = true;
        c.spr.active = true;
        c.spr.alpha = holdCoverAlpha;
        c.spr.animation.play("start", true);
        c.state = 0;
        c.active = true;
    }

    c.lastTick = Conductor.songPosition;
}

function killCover(c) {
    if (c == null) return;
    c.spr.kill();
    c.active = false;
    c.state = 4;
    c.pendingRelease = 0;
}

function finishCover(c) {
    if (c == null || !c.active) return;

    var complete:Bool = c.lastTick >= c.endTime - Conductor.stepCrochet * 2.5;
    c.active = false;

    if (c.cpu) {
        if (c.state == 0) {
            c.pendingRelease = 1;
        } else if (c.state == 1) {
            var loopAnim = c.spr.animation.curAnim;
            if (loopAnim != null) loopAnim.looped = false;
            c.state = 3;
        }
        return;
    }

    if (!complete) {
        killCover(c);
        return;
    }

    if (c.state == 0) {
        c.pendingRelease = 2;
    } else {
        c.spr.animation.play("end", true);
        c.state = 2;
    }
}

function postCreate() {
    try {
        holdCoverFrames = Paths.getFrames(HOLD_COVER_SKIN);
    } catch (err:Dynamic) {
        holdCoverFrames = null;
    }

    if (holdCoverFrames == null) {
        try {
            holdCoverFrames = Paths.getFrames(HOLD_COVER_SKIN_FALLBACK);
        } catch (err:Dynamic) {
            holdCoverFrames = null;
        }
    }

    noteFrames = Paths.getFrames(NOTE_SKIN);

    covers = [];
    for (i in 0...(strumLines.members.length * 4))
        covers.push(null);

    for (sl in strumLines.members) {
        for (char in sl.characters) {
            if (char == null) continue;
            for (name in char.animation.getNameList()) {
                if (StringTools.startsWith(name, "sing")) {
                    var anim = char.animation.getByName(name);
                    if (anim != null) anim.looped = false;
                }
            }
        }

        for (strum in sl.members)
            forceBloodyStrum(strum);

        hookStrumLine(sl);
    }
}

function update(elapsed:Float) {
    for (spr in splashSprites) {
        if (spr != null && spr.visible && spr.animation.finished) {
            spr.visible = false;
            spr.active = false;
        }
    }

    for (c in covers) {
        if (c == null || c.state == 4) continue;

        if (c.state == 0 && c.spr.animation.finished) {
            if (c.pendingRelease == 1) {
                c.spr.animation.play("hold", true);
                var cpuLoop = c.spr.animation.curAnim;
                if (cpuLoop != null) cpuLoop.looped = false;
                c.state = 3;
                c.pendingRelease = 0;
            } else if (c.pendingRelease == 2) {
                c.spr.animation.play("end", true);
                c.state = 2;
                c.pendingRelease = 0;
            } else {
                c.spr.animation.play("hold", true);
                c.state = 1;
            }
        }

        if (c.active) {
            var timeout:Float = Math.max(
                Conductor.stepCrochet * holdCoverTimeoutSteps,
                holdCoverTimeoutMinMs
            );

            if (Conductor.songPosition >= c.endTime - holdCoverEndEarlyMs ||
                Conductor.songPosition - c.lastTick > timeout)
                finishCover(c);
        }

        if (!c.active && (c.state == 2 || c.state == 3) && c.spr.animation.finished)
            killCover(c);
    }
}

function atboeStageCameraDistance(stageName:String):Float {
    if (stageName == "armory-room" || stageName == "park") return 35.0;
    if (stageName == "void") return 40.0;
    if (stageName == "black" || stageName == "hallway" || stageName == "mono") return 20.0;

    if (stageName == "christmas" || stageName == "gartic" || stageName == "house" ||
        stageName == "house_blackout" || stageName == "reactor-room" ||
        stageName == "reactor" || stageName == "rivals" || stageName == "roadblox")
        return 15.0;

    return -1.0;
}

function postUpdate(elapsed:Float) {
    processBackPoses();

    if (!atboeDirectionalCameraEnabled || stage == null || camFollow == null || strumLines == null)
        return;

    var distance:Float = atboeStageCameraDistance(curStage);
    if (distance < 0) return;
    distance *= atboeCameraStrength;

    if (curCameraTarget < 0 || curCameraTarget >= strumLines.members.length)
        return;

    var currentLine = strumLines.members[curCameraTarget];
    if (currentLine == null || currentLine.characters == null)
        return;

    var cameraData = getCharactersCamPos(currentLine.characters);
    if (cameraData == null) return;

    if (cameraData.amount <= 0) {
        cameraData.put();
        return;
    }

    var targetX:Float = cameraData.pos.x;
    var targetY:Float = cameraData.pos.y;
    cameraData.put();

    if (cameraFocusOffset != null) {
        targetX += cameraFocusOffset.x;
        targetY += cameraFocusOffset.y;
    }

    for (character in currentLine.characters) {
        if (character == null || !character.visible || character.animation == null ||
            character.animation.curAnim == null)
            continue;

        var name:String = character.animation.curAnim.name;
        if (StringTools.startsWith(name, "singLEFT")) {
            targetX -= distance;
            break;
        } else if (StringTools.startsWith(name, "singRIGHT")) {
            targetX += distance;
            break;
        } else if (StringTools.startsWith(name, "singUP")) {
            targetY -= distance;
            break;
        } else if (StringTools.startsWith(name, "singDOWN")) {
            targetY += distance;
            break;
        }
    }

    camFollow.setPosition(targetX, targetY);
}
