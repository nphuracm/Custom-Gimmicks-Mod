ssList=[];
disPrefix=[];
currentWarped=0;

function velocity(t_ms,velo) constructor
{
    velocity=velo;
    time=t_ms;
}

function cmd_addVelo(ms, velo)
{
    if (array_length(ssList) < 131072) array_push(ssList, new velocity(ms, velo));
}

function cmd_addVeloTween(ms, msEnd, stVelo, edVelo, easing = "linear", step = 32)
{
    if (ms > msEnd)
    {
        var tmp = ms;
        ms = msEnd;
        msEnd = tmp;
    }
    var duration = msEnd - ms;
    var increment = 1 / step;
    var count = 1 + floor(duration * step);
    var easeFunc = struct_get(global.eases, easing);
    if (!(step > 0 && ms + increment > ms && count >= 1 && count <= 131072 - array_length(ssList))
        || !is_callable(easeFunc)) return;
    if (duration == 0)
    {
        cmd_addVelo(ms, edVelo);
        return;
    }
    var change = edVelo - stVelo;
    for (var j = 0; j < count; j++)
    {
        var t = j * increment;
        array_push(ssList, new velocity(ms + t, easeFunc(t, stVelo, change, duration)));
    }
}

function vsvNumber(_text)
{
    var value = real(_text);
    if (is_nan(value) || is_infinity(value)) throw "Invalid scroll speed number";
    return value;
}

function vsvLineParser(_line)
{
    var line = string_replace_all(string_trim(_line), " ", "");
    if (line == "" || string_starts_with(line, "//")) return;
    var lb = string_pos("(", line);
    var rb = string_pos(")", line);
    if (lb < 2 || rb != string_length(line) || rb <= lb + 1) return;
    var command = string_copy(line, 1, lb - 1);
    var args = string_split(string_copy(line, lb + 1, rb - lb - 1), ",");
    var n = array_length(args);
    try
    {
        switch (command)
        {
            case "addVelo":
                if (n == 2) cmd_addVelo(vsvNumber(args[0]), vsvNumber(args[1]));
                break;
            case "addVeloTween":
                if (n >= 4 && n <= 6)
                    cmd_addVeloTween(vsvNumber(args[0]), vsvNumber(args[1]), vsvNumber(args[2]), vsvNumber(args[3]),
                        n > 4 && args[4] != "" ? args[4] : "linear", n == 6 ? vsvNumber(args[5]) : 32);
                break;
        }
    }
    catch (_e) { }
}

function loadSSListFromFile(path){
    var lines = cgm_chart_lines(path);
    for (var i = 0; i < array_length(lines) && array_length(ssList) < 131072; i++) vsvLineParser(lines[i]);
    if (array_length(ssList) > 0) ssList=merge_sort(ssList,function(a,b){ return a.time<=b.time; });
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