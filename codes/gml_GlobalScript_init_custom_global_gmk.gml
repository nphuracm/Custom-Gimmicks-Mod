function UnlimitedAddGlobalMod(modName,modWeight,callBack=undefined,endCallBack=undefined){
    static lastIdx = 129;
    variable_struct_set(global.mods, modName, lastIdx);
    global.mod_callbacks[lastIdx] = callBack;
    global.mod_end_callbacks[lastIdx] = endCallBack;
    variable_struct_set(global.mod_weight, modName, modWeight);
    lastIdx++;
}
UnlimitedAddGlobalMod("prsy", 2);
UnlimitedAddGlobalMod("prtrX", 2);
UnlimitedAddGlobalMod("prtrY", 2);
UnlimitedAddGlobalMod("prtrD", 2);
UnlimitedAddGlobalMod("xoffset", 1.5);
UnlimitedAddGlobalMod("xoffsetb", 1.5);
UnlimitedAddGlobalMod("yoffsetb", 1.5);
UnlimitedAddGlobalMod("drawstop", 2);
for (var lane=0;lane<7;lane++){
    UnlimitedAddGlobalMod(string("yoffsetind{0}", lane), 1.5);
    UnlimitedAddGlobalMod(string("xoffsetind{0}", lane), 1.5);
    UnlimitedAddGlobalMod(string("yoffsetindb{0}", lane), 1.5);
    UnlimitedAddGlobalMod(string("xoffsetindb{0}", lane), 1.5);
    UnlimitedAddGlobalMod(string("notealpind{0}", lane), 1.5);
    UnlimitedAddGlobalMod(string("boost_timeind{0}", lane), 2.5);
    UnlimitedAddGlobalMod(string("boost_distanceind{0}", lane), 2.5);
}
function cgm_music_control_enabled()
{
    return instance_exists(cc) && cc.ENABLE_MUSIC_CONTROL;
}

function cgm_seek_music(_seconds)
{
    if (cgm_uses_gamemaker_audio())
    {
        // Only the GameMaker backend creates a sound playback handle.
        if (!variable_instance_exists(cc.id, "playback")) return;
        var sound = cc.playback;
        if (sound == undefined || sound == -1) return;
        audio_sound_set_track_position(sound, _seconds);

        // Begin Step rejects positions behind audio_prev after a backward jump.
        cc.audio_prev = _seconds;
        cc.lagback_time = infinity;
    }
    else
    {
        precise_audio_set_time(_seconds);
    }

    // Jump callbacks run after Begin Step samples the chart clock.
    with (cc)
    {
        cpos = _seconds;
        ppos = cpos;
        timediff = 0;
        currentms = cpos * 1000;
        currentbeataccurate = (array_length(bpmlist) == 0) ? (cpos / bps) : BeatFromBPMListAndTime(bpmlist, cpos, chartoffset);
    }
}

UnlimitedAddGlobalMod("jumpto_beat", 0, function(start, dur, v1, toBeat)
{
    if (cgm_music_control_enabled()) cgm_seek_music(TimeFromBPMListAndBeat(cc.bpmlist, toBeat, cc.chartoffset));
});
UnlimitedAddGlobalMod("jumpto_s", 0, function(start, dur, isSec, v2)
{
    if (cgm_music_control_enabled()) cgm_seek_music(v2 / (isSec ? 1 : 1000));
});
UnlimitedAddGlobalMod("playspeed", 0, function(start, dur, v1, playspeed)
{
    if (cgm_music_control_enabled()) cc.song_speed *= round(playspeed * 100) / 100;
});
UnlimitedAddGlobalMod("reset_scrollspeed",0,function(){
    cc.mod_scrollspeed=(global.op_note_speed / 5) + 1;
});

// Discrete presentation controls: set the destination at the event start.
UnlimitedAddGlobalMod("uimode", 0, function(start, dur, v1, v2)
{
    cgm_set_ui_mode(v2 == cc.ORIGINAL_FROM ? v1 : v2);
});
UnlimitedAddGlobalMod("bgparticles200", 0, function(start, dur, v1, v2)
{
    cc.mod_bgparticles200 = (v2 == cc.ORIGINAL_FROM ? v1 : v2) >= 0.5 ? 1 : 0;
});
