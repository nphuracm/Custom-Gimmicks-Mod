function cgm_source_for_chart(chart)
{
    var chartId = is_struct(chart) ? struct_get_fallback(chart, "chart_id", undefined) : chart;
    return is_string(chartId) ? cgm_chart_source(chartId) : undefined;
}

function get_chart_path_from_chartid(chart)
{
    var source = cgm_source_for_chart(chart);
    if (source != undefined) return source.kind == "disk" ? source.root : "";
    if (is_struct(chart))
        return struct_get_fallback(chart, "chart_path", "Charts/" + string(struct_get_fallback(chart, "chart_id", "")) + "/");
    
    for (var i = 0; i < array_length(global.song_list); i++)
    {
        if (global.song_list[i].chart_id == chart)
            return struct_get_fallback(global.song_list[i], "chart_path", "Charts/" + chart + "/");
    }
    
    for (var i = 0; i < array_length(global.shatter_list); i++)
    {
        if (global.shatter_list[i].chart_id == chart)
            return struct_get_fallback(global.shatter_list[i], "chart_path", "Charts/" + chart + "/");
    }
    
    return "";
}

function is_custom_chart(chart)
{
    if (cgm_source_for_chart(chart) != undefined) return true;
    if (is_struct(chart))
        return struct_get_fallback(chart, "is_custom", false);
    
    for (var i = 0; i < array_length(global.song_list); i++)
    {
        if (global.song_list[i].chart_id == chart)
            return struct_get_fallback(global.song_list[i], "is_custom", false);
    }
    
    for (var i = 0; i < array_length(global.shatter_list); i++)
    {
        if (global.shatter_list[i].chart_id == chart)
            return struct_get_fallback(global.shatter_list[i], "is_custom", false);
    }
    
    return false;
}

