function onNoteHit(event) {
    if (event == null || event.noteType != "No Animation") return;
    event.preventAnim();
}
