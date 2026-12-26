existsSprites={};
existsDrawers={};
ENUM_IMGTYPES={
    "static":0,
    "animated":1
}
ENUM_BLENDMODES={
    "normal":{type:0},
    "add":{type:1,src:bm_src_alpha,dst:bm_one},
    "multiply":{type:1,src:bm_dest_color,dst:bm_zero},
    "inv":{type:1,src:bm_inv_dest_color,dst:bm_zero},
    "screen":{type:1,src:bm_inv_dest_color,dst:bm_one},
    "max":{type:2,preset:bm_max},
    "min":{type:2,preset:bm_min},
    "subtract":{type:2,preset:bm_subtract},
    "custom":{type:3}
}
ENUM_BLENDFACTORS={
    "zero":bm_zero,
    "one":bm_one,
    "src_color":bm_src_color,
    "inv_src_color":bm_inv_src_color,
    "src_alpha":bm_src_alpha,
    "inv_src_alpha":bm_inv_src_alpha,
    "dest_alpha":bm_dest_alpha,
    "inv_dest_alpha":bm_inv_dest_alpha,
    "dest_color":bm_dest_color,
    "inv_dest_color":bm_inv_dest_color,
    "src_alpha_sat":bm_src_alpha_sat
}

function parseBlendFactor(raw){
    var key=string_lower(raw);
    if (struct_exists(ENUM_BLENDFACTORS, key)){
        return struct_get(ENUM_BLENDFACTORS, key);
    }
    if (string_starts_with(key, "bm_")){
        key=string_copy(key, 4, string_length(key)-3);
        if (struct_exists(ENUM_BLENDFACTORS, key)){
            return struct_get(ENUM_BLENDFACTORS, key);
        }
    }
    return undefined;
}

function parseLayer(raw){
    var args=[];
    args=string_split(raw, ",");
    var name=args[0];
    var priority=real(args[1]);
    var stage=(array_length(args)>=3) ? string_lower(args[2]) : "";
    var d;
    if (stage=="mask"||stage=="bg"){
        // 799~702：位于背景区，mask 层会并入曲绘源图后再统一正片叠底
        d=799-clamp(priority,0,97);
    }
    else{
        d=-priority;
        if (abs(d)>=15999){
            d=sign(d)*15999;
        }
    }
    var objEx={
        caller:caller
    }
    var obj=instance_create_depth(0,0,d,o_csm_sprite_drawer,objEx);
    obj.maskStage = (stage=="mask"||stage=="bg");
    var blendName=(array_length(args)>=4) ? string_lower(args[3]) : "normal";
    var blendDef=struct_get_fallback(ENUM_BLENDMODES, blendName, struct_get(ENUM_BLENDMODES, "normal"));
    if (blendDef.type==1){
        obj.blendType=1;
        obj.blendSrc=blendDef.src;
        obj.blendDst=blendDef.dst;
    }
    else if (blendDef.type==2){
        obj.blendType=2;
        obj.blendPreset=blendDef.preset;
    }
    else if (blendDef.type==3){
        var src=undefined;
        var dst=undefined;
        if (array_length(args)>=6){
            src=parseBlendFactor(args[4]);
            dst=parseBlendFactor(args[5]);
        }
        if (src!=undefined && dst!=undefined){
            obj.blendType=1;
            obj.blendSrc=src;
            obj.blendDst=dst;
        }
    }
    struct_set(existsDrawers, name, obj);
}

function parseImage(raw){
    static curLayer="";
    var args=[];
    if (string_ends_with(raw, ":")){
        curLayer=string_copy(raw, 1, string_length(raw)-1);
        return;
    }
    var obj;
    var type,name,path,priority,framecnt=1,h=-1,w=-1,_asset,lane=0;
    args=string_split(raw, ",");
    argscnt=array_length(args);
    type=struct_get(ENUM_IMGTYPES, args[0]);
    name=args[1];
    path=args[2];
    priority=real(args[3]);
    switch (type){
        case 0:
            if(argscnt==5){
                w=real(args[4]);
            }
            else if (argscnt==6){
                w=real(args[4]);
                h=real(args[5]);
            }
            else if(argscnt==7){
                w=real(args[4]);
                h=real(args[5]);
                lane=round(real(args[6]));
            }
            break;
        case 1:
            framecnt=real(args[4]);
            if (argscnt==6){
                w=real(args[5]);
            }
            else if (argscnt==7){
                w=real(args[5]);
                h=real(args[6]);
            }
            else if (argscnt==8){
                w=real(args[5]);
                h=real(args[6]);
                lane=round(real(args[7]));
            }
            break;
    }
    var ky=string(framecnt)+":"+string_replace_all(cc.chartPath+path,"\\","/");
    if (struct_exists(existsSprites, ky)){
        _asset=struct_get(existsSprites, ky);
    }
    else{
        _asset=cgm_chart_sprite(cc.chartPath+path, framecnt, false, false, 0, 0);
        if (!sprite_exists(_asset)) return;
        struct_set(existsSprites, ky, _asset);
    }
    var obj=struct_get(existsDrawers,curLayer);
    //sprid,asset,assettype,lyer,w,h
    var img=obj.addImage(name,_asset,type,priority,w,h,framecnt);
    img.setLane(lane);
}

AREA_HANDLER={
    "Layer":parseLayer,
    "Image":parseImage
};

//! Layer读入depth要取反
area="";
lineHandler=undefined;

var path=cc.chartPath;
filePath=path+string("{0}.vsp",global.df_load);
if (!cgm_chart_exists(filePath)){
    filePath=path+"GLOBAL.vsp";
    if (!cgm_chart_exists(filePath)){
        instance_destroy(self);
        exit;
    }
}
var lines = cgm_chart_lines(filePath);
for (var i = 0; i < array_length(lines); i++){
    var _ln=lines[i];
    _ln=string_trim(_ln);
    _ln=string_replace_all(_ln, " ", "");
    if (string_length(_ln) < 1){
        continue;
    }
    else if(string_starts_with(_ln, "//")){
        continue;
    }
    else if(string_starts_with(_ln, "#")){
        area=string_copy(_ln, 2, string_length(_ln)-1);
        lineHandler=struct_get_fallback(AREA_HANDLER,area,undefined);
    }
    else{
        if (lineHandler==undefined)
            continue;
        lineHandler(_ln);
    }
    
}
with (o_csm_sprite_drawer){
    init();
}

var _maskIDs=[];
var _maskDepths=[];
with (o_csm_sprite_drawer){
    if (maskStage){
        array_push(_maskIDs,id);
        array_push(_maskDepths,depth);
    }
}
for (var i=1;i<array_length(_maskIDs);i++){
    var _id=_maskIDs[i];
    var _dep=_maskDepths[i];
    var j=i-1;
    while (j>=0 && _maskDepths[j]<_dep){
        _maskIDs[j+1]=_maskIDs[j];
        _maskDepths[j+1]=_maskDepths[j];
        j--;
    }
    _maskIDs[j+1]=_id;
    _maskDepths[j+1]=_dep;
}
if (instance_exists(o_csm_jacket)){
    with (o_csm_jacket) maskDrawers=_maskIDs;
}