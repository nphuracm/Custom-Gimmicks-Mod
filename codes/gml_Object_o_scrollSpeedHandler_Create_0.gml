ssList=[];
disPrefix=[];
currentWarped=0;

function velocity(t_ms,velo) constructor
{
    velocity=velo;
    time=t_ms;
}

function vsvNumber(_text)
{
    var value = real(_text);
    if (is_nan(value) || is_infinity(value)) throw "Invalid scroll speed number";
    return value;
}

function vsvLineParser(_line)
{
    var comment = string_pos("//", _line);
    if (comment > 0) _line = string_copy(_line, 1, comment - 1);
    var line = string_replace_all(string_trim(_line), " ", "");
    if (line == "") return undefined;
    if (string_ends_with(line, ";")) line = string_delete(line, string_length(line), 1);
    var lb = string_pos("(", line);
    var rb = string_pos(")", line);
    if (lb < 2 || rb != string_length(line) || rb <= lb + 1) throw "Invalid command syntax";
    var command = string_copy(line, 1, lb - 1);
    var args = string_split(string_copy(line, lb + 1, rb - lb - 1), ",");
    var n = array_length(args);
    if (command == "addVelo" && n == 2)
        return { ms: vsvNumber(args[0]), velo: vsvNumber(args[1]), samples: 1 };
    if (command != "addVeloTween" || n < 4 || n > 6) throw "Unknown command or wrong argument count";

    var a = vsvNumber(args[0]);
    var b = vsvNumber(args[1]);
    var initial = vsvNumber(args[2]);
    var target = vsvNumber(args[3]);
    var easing = n > 4 && args[4] != "" ? args[4] : "linear";
    var step = n == 6 ? vsvNumber(args[5]) : 32;
    var easeFunc = struct_get(global.eases, easing);
    if (!is_callable(easeFunc)) throw "Unknown easing";
    var ms = min(a, b);
    var duration = abs(b - a);
    if (step <= 0 || is_infinity(duration * step) || is_infinity(target - initial))
        throw "Invalid tween range or step";
    if (is_infinity(1 / step) || ms + 1 / step <= ms) throw "Invalid tween increment";
    if (duration == 0) return { ms: ms, velo: target, samples: 1 };
    return { ms: ms, velo: initial, endMs: max(a, b), target: target, ease: easeFunc,
        increment: 1 / step, samples: 1 + floor(duration * step) };
}

function vsvSampleTween(cmd, count, reduced)
{
    var duration = cmd.endMs - cmd.ms;
    var change = cmd.target - cmd.velo;
    var easeFunc = cmd.ease;
    var increment = reduced ? duration / (count - 1) : cmd.increment;
    var limit = reduced ? count - 1 : count;
    for (var j = 0; j < limit; j++)
    {
        var t = j * increment;
        array_push(ssList, new velocity(cmd.ms + t, easeFunc(t, cmd.velo, change, duration)));
    }
    if (reduced) array_push(ssList, new velocity(cmd.endMs, cmd.target));
}

function loadSSListFromFile(path)
{
    var lines = cgm_chart_lines(path);
    var commands = [];
    var budget = 131072;
    var reserved = 0;
    var interiors = 0;
    var requested = 0;
    var invalid = 0;
    for (var i = 0; i < array_length(lines); i++)
    {
        try
        {
            var cmd = vsvLineParser(lines[i]);
            if (cmd == undefined) continue;
            if (is_infinity(requested + cmd.samples)) throw "Invalid cumulative sample count";
            reserved += struct_exists(cmd, "endMs") ? 2 : 1;
            interiors += max(0, cmd.samples - 2);
            if (reserved > budget && requested + cmd.samples > budget)
            {
                show_debug_message("CGM: " + path + " exceeds VSV command boundary limit at line " + string(i + 1));
                commands = [];
                break;
            }
            requested += cmd.samples;
            array_push(commands, cmd);
        }
        catch (_e)
        {
            invalid++;
            if (invalid <= 8) show_debug_message("CGM: " + path + ":" + string(i + 1) + " " + string(_e));
        }
    }

    // Reserve explicit changes and both tween boundaries before sharing the remaining samples.
    if (array_length(commands) > 0)
    {
        var reduced = requested > budget;
        var available = budget - reserved;
        var carry = 0;
        for (var i = 0; i < array_length(commands); i++)
        {
            var cmd = commands[i];
            if (!struct_exists(cmd, "endMs"))
            {
                array_push(ssList, new velocity(cmd.ms, cmd.velo));
                continue;
            }
            var count = cmd.samples;
            if (reduced)
            {
                var wanted = max(0, count - 2);
                carry += (wanted / interiors) * available;
                var extra = min(wanted, floor(carry));
                carry -= extra;
                count = 2 + extra;
            }
            vsvSampleTween(cmd, count, reduced);
        }
        if (reduced) show_debug_message("CGM: reduced VSV sampling from " + string(requested) + " requested samples");
        show_debug_message("CGM: " + path + " commands=" + string(array_length(commands))
            + " samples=" + string(array_length(ssList)) + " invalid=" + string(invalid));
        ssList = merge_sort(ssList, function(a,b){ return a.time <= b.time; });
    }
    if (array_length(ssList)==0 || ssList[0].time>0)
        array_insert(ssList,0,new velocity(0,1));
    genDistancePrefixList();
}

function genDistancePrefixList()
{
    disPrefix=[0];
    var dis=0;
    for (var i=1;i<array_length(ssList);i++)
    {
        dis+=(ssList[i].time-ssList[i-1].time)*ssList[i-1].velocity;
        array_push(disPrefix,dis);
    }
}

function getNearestPassedVelocityIndex(t)
{
    var l=0,r=array_length(ssList)-1;
    var result=0;
    while (l<=r)
    {
        var mid=(l+r) div 2;
        if (ssList[mid].time<=t)
        {
            result=mid;
            l=mid+1;
        }
        else
        {
            r=mid-1;
        }
    }
    return result;
}

// === 核心查询：W(t) = 从时刻 0 到 t 的视觉总距离 ===

function warpedTime(t)
{
    var idx=getNearestPassedVelocityIndex(t);
    return disPrefix[idx]+(t-ssList[idx].time)*ssList[idx].velocity;
}

// === 缓存所有音符的 W(note.ms)，速度变更时调用 ===

function cacheNoteDistances(noteList)
{
    array_foreach(noteList,function(n){
        n._svCachedDist=warpedTime(n.ms);
        if (n.holdEnd!=undefined)
            n._svCachedHoldEndDist=warpedTime(n.holdEnd);
    });
}