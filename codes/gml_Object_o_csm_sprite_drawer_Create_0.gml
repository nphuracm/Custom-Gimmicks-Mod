images=[];
maskStage=false;
blendType=0;
blendSrc=bm_src_alpha;
blendDst=bm_inv_src_alpha;
blendPreset=bm_normal;
TEMPLATE_VALUE_GMK=[
    ["imgx_{0}",160],
    ["imgy_{0}",90],
    ["imgytime_{0}",cc.ORIGINAL_FROM],
    ["imgrot_{0}",0],
    ["imgscalex_{0}",1],
    ["imgscaley_{0}",1],
    ["imgscaleytime_{0}",cc.ORIGINAL_FROM],
    ["imgskewx_{0}",0],
    ["imgskewy_{0}",0],
    ["imgcolrgb_{0}",c_white],
    ["imgxtime_{0}",cc.ORIGINAL_FROM],
    ["imgalp_{0}",1],
    ["imgxb_{0}",0],
    ["imgyb_{0}",0]
];
LEN_TEMPLATE_VALGMK=array_length(TEMPLATE_VALUE_GMK)

// Draw 里复用的世界矩阵：只写 2D 变换相关的 6 个元素，其余始终保持单位阵的值
mtx=matrix_build_identity();
mtxIdentity=matrix_build_identity();

function sprite(_sprid,_asset,_type,_lyer,_w,_h,_framecnt) constructor
{
    type=_type;
    ID=_sprid;
    asset=_asset;
    lyer=_lyer;
    framecnt=_framecnt;
    // 帧尺寸只取一次，Draw 每帧不再需要 sprite_get_width/height
    sw=sprite_get_width(asset);
    sh=sprite_get_height(asset);
    w=(_w==-1)?sw:_w;
    h=(_h==-1)?sh:_h;
    halfW=-sw/2;
    halfH=-sh/2;
    baseScaleW=(sw!=0)?w/sw:0;
    baseScaleH=(sh!=0)?h/sh:0;
    hDiv=(h!=0)?h:1;   //imgscaleytime 的分母，h 为 0 时退化为 1，避免除零
    lane=0;
    modKeys=[];        //"imgx_名字" 这类裸 gmk 名（注册 mod 时用）
    modNames=[];       //"mod_imgx_名字"（Draw 取值时用）
    idxKey=string("imgidx_{0}",_sprid);
    idxName="mod_"+string("imgidx_{0}",_sprid);

    function setLane(_l){
        self.lane=_l;
    }
}

function addImage(sprid,asset,assettype,lyer,w,h,framecnt=1){
    var spr=new sprite(sprid, asset, assettype, lyer, w, h,framecnt);
    // 预计算全部 mod 变量名：Draw 热路径里不再做 string() 格式化与字符串拼接
    var keys=array_create(LEN_TEMPLATE_VALGMK,"");
    var names=array_create(LEN_TEMPLATE_VALGMK,"");
    for (var j=0;j<LEN_TEMPLATE_VALGMK;j++){
        keys[j]=string(TEMPLATE_VALUE_GMK[j][0], sprid);
        names[j]="mod_"+keys[j];
    }
    spr.modKeys=keys;
    spr.modNames=names;
    array_push(images, spr);
    return spr;
}

function sort(){
    // merge_sort 返回的是新数组（并不原地排序），必须接住返回值
    images=merge_sort(images, function(pre,cur){
        return pre.lyer<=cur.lyer;
    });
}


function addGimmick(c){
    var n=array_length(images);
    for (var i=0;i<n;i++){
        var img=images[i];
        for (var j=0;j<LEN_TEMPLATE_VALGMK;j++){
            c.addExtraMod(img.modKeys[j], 0);
            variable_instance_set(cc, img.modNames[j], TEMPLATE_VALUE_GMK[j][1]);
        }
        if (img.type==1){
            c.addExtraMod(img.idxKey, 0);
            variable_instance_set(cc, img.idxName, 0);
        }
    }
}

function init(){
    if (array_length(images)<1){
        instance_destroy(self);
        exit;
    }
    addGimmick(caller);
    sort();
}

function drawSelf(){
    // mod 变量名已在 addImage 里预计算为 spr.modNames，下标顺序与 TEMPLATE_VALUE_GMK 一致：
    //   0 imgx  1 imgy  2 imgytime  3 imgrot  4 imgscalex  5 imgscaley
    //   6 imgscaleytime  7 imgskewx  8 imgskewy  9 imgcolrgb  10 imgxtime  11 imgalp
    var _n = array_length(images);
    var _drew = false;
    var _customBlend = (blendType != 0);

    if (_customBlend) {
        gpu_push_state();
        if (blendType == 1) {
            gpu_set_blendmode_ext(blendSrc, blendDst);
        }
        else if (blendType == 2) {
            gpu_set_blendmode(blendPreset);
        }
    }

    for (var i = 0; i < _n; i++) {
        var spr = images[i];

        var _alp = variable_instance_get(cc, spr.modNames[11]);
        if (_alp <= 0) {
            continue;
        }

        var curIdx = 1;
        if (spr.type == 1) {
            curIdx = round(variable_instance_get(cc, spr.idxName));
            curIdx = (curIdx < 0) ? 0 : curIdx % spr.framecnt;
        }

        var _imgx   = variable_instance_get(cc, spr.modNames[0]) + variable_instance_get(cc, spr.modNames[12]);
        var _imgy   = variable_instance_get(cc, spr.modNames[1]) + variable_instance_get(cc, spr.modNames[13]);
        var _ytime  = variable_instance_get(cc, spr.modNames[2]);
        var _rot    = variable_instance_get(cc, spr.modNames[3]);
        var _scalex = variable_instance_get(cc, spr.modNames[4]);
        var _scaley = variable_instance_get(cc, spr.modNames[5]);
        var _sctime = variable_instance_get(cc, spr.modNames[6]);
        var _skewx  = variable_instance_get(cc, spr.modNames[7]);
        var _skewy  = variable_instance_get(cc, spr.modNames[8]);
        var _col    = variable_instance_get(cc, spr.modNames[9]);
        var _xtime  = variable_instance_get(cc, spr.modNames[10]);

        // 这三个量必须每张图独立算：旧写法声明在循环外，上一张图设过的值会泄漏给
        // 后面没设置该 gmk 的图（与文档"值为 _ 时不生效"矛盾）
        var _ymove = 0;
        var _xmove = 0;
        var _sct = 1;
        if (_ytime != cc.ORIGINAL_FROM) {
            _ymove = gmlNoteModsY(_ytime, spr.lane, 0);
        }
        if (_xtime != cc.ORIGINAL_FROM) {
            _xmove = gmlNoteModsX(spr.lane, _xtime, 0);
        }
        if (_sctime != cc.ORIGINAL_FROM) {
            var _posO = gmlNoteModsY(0, spr.lane, 0);
            var _posEnd = gmlNoteModsY(_sctime, spr.lane, 0);
            _sct = (_posEnd - _posO) / spr.hDiv;
        }

        // 世界矩阵 = 缩放 → 斜切 → 旋转 → 平移 的合成，等价于原来的
        // MatrixScale/MatrixSkew/MatrixRotateZ/MatrixTranslate + 4 次 matrix_multiply，
        // 但省掉了每张图每帧 8 次数组分配
        var _cos = dcos(_rot);
        var _sin = dsin(_rot);
        var _fsx = _scalex * spr.baseScaleW;
        var _fsy = _scaley * _sct * spr.baseScaleH;
        mtx[0]  = _fsx * (_cos - _skewy * _sin);
        mtx[1]  = _fsx * (_sin + _skewy * _cos);
        mtx[4]  = _fsy * (_skewx * _cos - _sin);
        mtx[5]  = _fsy * (_skewx * _sin + _cos);
        mtx[12] = _imgx + _xmove;
        mtx[13] = _imgy + _ymove;

        matrix_set(matrix_world, mtx);
        draw_sprite_ext(
            spr.asset,
            curIdx,
            spr.halfW,
            spr.halfH,
            1,
            1,
            0,
            col_convert(_col),
            _alp
        );
        _drew = true;
    }

    // 复位放在循环外：每张图都会重设世界矩阵，中间不需要还原
    if (_drew) {
        matrix_set(matrix_world, mtxIdentity);
    }
    if (_customBlend) {
        gpu_pop_state();
    }
}
