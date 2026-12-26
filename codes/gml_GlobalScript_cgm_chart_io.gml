function cgm_chart_source(_id)
{
    if (!variable_global_exists("csm_chart_resources")) return undefined;
    var api = global.csm_chart_resources;
    return api.version == 1 ? api.active(_id) : undefined;
}

function cgm_current_chart_source()
{
    return variable_global_exists("ch_load") ? cgm_chart_source(global.ch_load) : undefined;
}

// The active backend can differ from the setting when CSM falls back to GameMaker.
function cgm_uses_gamemaker_audio()
{
    if (variable_global_exists("csm_chart_resources"))
    {
        var api = global.csm_chart_resources;
        if (api.version == 1 && struct_exists(api, "uses_gamemaker_audio"))
            return api.uses_gamemaker_audio();
    }
    return global.op_use_gamemaker_audio;
}

function cgm_source_relative(_source, _path)
{
    if (_source.kind != "disk") return _path;
    var path = string_replace_all(_path, "\\", "/");
    var root = string_replace_all(_source.root, "\\", "/");
    if (root != "")
    {
        if (!string_ends_with(root, "/")) root += "/";
        if (string_starts_with(path, root))
            return string_delete(path, 1, string_length(root));
    }
    show_debug_message("CGM: cannot resolve chart path " + _path + " under " + _source.root);
    return undefined;
}

function cgm_chart_exists(_path)
{
    var source = cgm_current_chart_source();
    return source == undefined ? file_exists(_path) : source.exists(cgm_source_relative(source, _path));
}

function cgm_chart_text(_path)
{
    var source = cgm_current_chart_source();
    var text;
    if (source != undefined)
    {
        text = source.read_text(cgm_source_relative(source, _path));
    }
    else
    {
        if (!file_exists(_path)) return undefined;
        var file = file_text_open_read(_path);
        if (file < 0) return undefined;
        text = "";
        while (!file_text_eof(file))
        {
            var line = file_text_read_string(file);
            file_text_readln(file);
            text += line + "\n";
        }
        file_text_close(file);
    }
    if (text != undefined && string_starts_with(text, chr(65279)))
        text = string_delete(text, 1, 1);
    return text;
}

function cgm_chart_lines(_path)
{
    var raw = cgm_chart_text(_path);
    return raw == undefined || raw == "" ? [] : string_split(string_replace_all(raw, "\r", ""), "\n");
}

function cgm_chart_sprite(_path, _frames, _removeback, _smooth, _x, _y)
{
    var source = cgm_current_chart_source();
    return source == undefined ? sprite_add(_path, _frames, _removeback, _smooth, _x, _y)
        : source.load_sprite(cgm_source_relative(source, _path), _frames, _removeback, _smooth, _x, _y);
}

function cgm_chart_list(_root, _dir = "")
{
    var source = cgm_current_chart_source();
    if (source != undefined)
    {
        var rel = cgm_source_relative(source, _root + _dir);
        return rel == undefined ? [] : source.list(rel);
    }
    var out = [];
    if (_root == "") return out;
    var dir = _root + (_dir == "" ? "" : _dir + "/");
    var name = file_find_first(dir + "*", 0);
    while (name != "")
    {
        array_push(out, name);
        name = file_find_next();
    }
    file_find_close();
    array_sort(out, true);
    return out;
}
