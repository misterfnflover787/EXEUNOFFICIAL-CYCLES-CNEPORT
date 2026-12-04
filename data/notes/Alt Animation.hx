function onNoteHit(event) {
    if (event == null || event.noteType != "Alt Animation") return;
    event.animSuffix = "-alt";
}