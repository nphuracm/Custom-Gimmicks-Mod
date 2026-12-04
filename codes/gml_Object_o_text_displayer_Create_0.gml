current_text=""
enable_text_gimmick=false;
text_array = [];
var lines = cgm_chart_lines(text_path);
_ln = "";
text_info = [];
_ln_cnt=0;

for (var i = 0; i < array_length(lines); i++)
{
    _ln = lines[i];
    _ln_cnt++;
    if ((_ln=="\n") or (_ln=="") or (string_starts_with(_ln,"//"))){
        continue;
    }
    text_info = string_split(_ln, ",",true,1);
    text_info[0] = real(text_info[0]);
    text_info[1] = string_replace_all(text_info[1], "{n}", "\n");
    array_push(text_array, text_info);
}
text_array=merge_sort(text_array,
    function(cur,ne){
        return cur[0]<=ne[0]
    }
)

if (array_length(text_array)>0){
    enable_text_gimmick=true
}
text_array_length=array_length(text_array)