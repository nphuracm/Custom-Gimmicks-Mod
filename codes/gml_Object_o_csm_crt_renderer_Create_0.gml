crtWidth = 320;
crtHeight = 180;
srcSurface = -1;
bufSurface0 = -1;

texNoise = sprite_get_texture(sprNoise1, 0);
texStatic = sprite_get_texture(sprStatic1, 0);
texDirt = sprite_get_texture(sprNoise1, 0);
texChromatic = sprite_get_texture(sprChromatic1, 0);
texScanline = sprite_get_texture(sprScanline1, 0);
texMask = sprite_get_texture(sprMaskWide1, 0);

smpNoise = shader_get_sampler_index(sh_OLDTVFilter_Noise, "t_texNoise");
smpStatic = shader_get_sampler_index(sh_OLDTVFilter_Noise, "t_texStatic");
smpDirt = shader_get_sampler_index(sh_OLDTVFilter_Noise, "t_texDirt");
smpChromatic = shader_get_sampler_index(sh_OLDTVFilter_Chromatic, "t_texChromatic");
smpScanline = shader_get_sampler_index(sh_OLDTVFilter_Scanline, "t_texScanline");
smpMask = shader_get_sampler_index(sh_OLDTVFilter_Tube, "t_texMask");

uNoiseMag = shader_get_uniform(sh_OLDTVFilter_Noise, "f_magnetudeNoise");
uNoiseOffset = shader_get_uniform(sh_OLDTVFilter_Noise, "f_offsetNoise");
uStaticMag = shader_get_uniform(sh_OLDTVFilter_Noise, "f_magnetudeStatic");
uDirtMag = shader_get_uniform(sh_OLDTVFilter_Noise, "f_magnetudeDirt");

uCompWidth = shader_get_uniform(sh_OLDTVFilter_Composite, "f_screenWidth");
uCompHeight = shader_get_uniform(sh_OLDTVFilter_Composite, "f_screenHeight");
uCompDistortion = shader_get_uniform(sh_OLDTVFilter_Composite, "f_distortion");
uCompArtifact = shader_get_uniform(sh_OLDTVFilter_Composite, "f_artifact");
uCompFringing = shader_get_uniform(sh_OLDTVFilter_Composite, "f_fringing");
uCompKernel = shader_get_uniform(sh_OLDTVFilter_Composite, "a_kernel");

uBleedWidth = shader_get_uniform(sh_OLDTVFilter_Bleeding, "f_screenWidth");
uBleedHeight = shader_get_uniform(sh_OLDTVFilter_Bleeding, "f_screenHeight");
uBleed = shader_get_uniform(sh_OLDTVFilter_Bleeding, "f_bleeding");

uTvWidth = shader_get_uniform(sh_OLDTVFilter_Television, "f_screenWidth");
uTvBrightness = shader_get_uniform(sh_OLDTVFilter_Television, "f_brightness");
uTvContrast = shader_get_uniform(sh_OLDTVFilter_Television, "f_contrast");
uTvSaturation = shader_get_uniform(sh_OLDTVFilter_Television, "f_saturation");
uTvSharpness = shader_get_uniform(sh_OLDTVFilter_Television, "f_sharpness");

uChromaticMag = shader_get_uniform(sh_OLDTVFilter_Chromatic, "f_magnetudeChromatic");

uScanWidth = shader_get_uniform(sh_OLDTVFilter_Scanline, "f_screenWidth");
uScanHeight = shader_get_uniform(sh_OLDTVFilter_Scanline, "f_screenHeight");
uScanMag = shader_get_uniform(sh_OLDTVFilter_Scanline, "f_magnetude");

uTubeMag = shader_get_uniform(sh_OLDTVFilter_Tube, "f_magnetudeTube");

compKernel = [1, -2, 1];

ensureSurfaces = function() {
    var _scale = max(1, min(window_get_width() / 320, window_get_height() / 180));
    var _w = max(1, floor(320 * _scale));
    var _h = max(1, floor(180 * _scale));
    if (_w != crtWidth || _h != crtHeight)
    {
        crtWidth = _w;
        crtHeight = _h;
        if (surface_exists(srcSurface))
        {
            surface_resize(srcSurface, crtWidth, crtHeight);
            if (surface_get_width(srcSurface) != crtWidth || surface_get_height(srcSurface) != crtHeight)
            {
                if (surface_exists(srcSurface)) surface_free(srcSurface);
                srcSurface = -1;
            }
        }
        if (surface_exists(bufSurface0))
        {
            surface_resize(bufSurface0, crtWidth, crtHeight);
            if (surface_get_width(bufSurface0) != crtWidth || surface_get_height(bufSurface0) != crtHeight)
            {
                if (surface_exists(bufSurface0)) surface_free(bufSurface0);
                bufSurface0 = -1;
            }
        }
    }
    if (!surface_exists(srcSurface)) srcSurface = surface_create(crtWidth, crtHeight);
    if (!surface_exists(bufSurface0)) bufSurface0 = surface_create(crtWidth, crtHeight);
    return surface_exists(srcSurface) && surface_exists(bufSurface0);
};

beginCapture = function() {
    if (!ensureSurfaces()) return false;
    draw_set_alpha(1);
    draw_set_color(c_white);
    surface_set_target(srcSurface);
    draw_clear_alpha(c_black, 1);
    return true;
};

finishCapture = function() {
    surface_reset_target();

    if (!surface_exists(srcSurface) || !surface_exists(bufSurface0))
        return;

    var _oldTexFilter = gpu_get_tex_filter();
    gpu_set_tex_filter(true);
    var _w = crtWidth;
    var _h = crtHeight;
    var _aspect = 225 / _h;
    var _screenW = 1 / (_w * _aspect);
    var _screenH = 1 / (_h * _aspect);
    var _cur = srcSurface;
    var _dst = bufSurface0;
    var _tmp;

    gpu_set_texrepeat_ext(smpNoise, true);
    gpu_set_texrepeat_ext(smpStatic, true);
    gpu_set_texrepeat_ext(smpDirt, true);
    surface_set_target(_dst);
    shader_set(sh_OLDTVFilter_Noise);
    texture_set_stage(smpNoise, texNoise);
    shader_set_uniform_f(uNoiseMag, cc.mod_fx_crt_noise);
    shader_set_uniform_f(uNoiseOffset, 0);
    texture_set_stage(smpStatic, texStatic);
    shader_set_uniform_f(uStaticMag, 0.025 * 0.025);
    texture_set_stage(smpDirt, texDirt);
    shader_set_uniform_f(uDirtMag, cc.mod_fx_crt_dirt * cc.mod_fx_crt_dirt);
    draw_surface(_cur, 0, 0);
    shader_reset();
    surface_reset_target();
    _tmp = _cur;
    _cur = _dst;
    _dst = _tmp;

    surface_set_target(_dst);
    shader_set(sh_OLDTVFilter_Composite);
    shader_set_uniform_f(uCompWidth, _screenW);
    shader_set_uniform_f(uCompHeight, _screenH);
    shader_set_uniform_f(uCompDistortion, cc.mod_fx_crt_distortion);
    shader_set_uniform_f(uCompArtifact, 0.02);
    shader_set_uniform_f(uCompFringing, 0.1);
    shader_set_uniform_f_array(uCompKernel, compKernel);
    draw_surface(_cur, 0, 0);
    shader_reset();
    surface_reset_target();
    _tmp = _cur;
    _cur = _dst;
    _dst = _tmp;

    if (cc.mod_fx_crt_bleeding != 0)
    {
        surface_set_target(_dst);
        shader_set(sh_OLDTVFilter_Bleeding);
        shader_set_uniform_f(uBleedWidth, _screenW);
        shader_set_uniform_f(uBleedHeight, _screenH);
        shader_set_uniform_f(uBleed, cc.mod_fx_crt_bleeding);
        draw_surface(_cur, 0, 0);
        shader_reset();
        surface_reset_target();
        _tmp = _cur;
        _cur = _dst;
        _dst = _tmp;
    }

    surface_set_target(_dst);
    shader_set(sh_OLDTVFilter_Television);
    shader_set_uniform_f(uTvWidth, _screenW);
    shader_set_uniform_f(uTvBrightness, 0.1);
    shader_set_uniform_f(uTvContrast, (1.016 * (0.1 + 1)) / (1.016 * (1.016 - 0.1)));
    shader_set_uniform_f(uTvSaturation, -((0.5 * 2) - 1));
    shader_set_uniform_f(uTvSharpness, cc.mod_fx_crt_sharpness);
    draw_surface(_cur, 0, 0);
    shader_reset();
    surface_reset_target();
    _tmp = _cur;
    _cur = _dst;
    _dst = _tmp;

    if (cc.mod_fx_crt_chromatic != 0)
    {
        gpu_set_texrepeat_ext(smpChromatic, true);
        surface_set_target(_dst);
        shader_set(sh_OLDTVFilter_Chromatic);
        texture_set_stage(smpChromatic, texChromatic);
        shader_set_uniform_f(uChromaticMag, cc.mod_fx_crt_chromatic * cc.mod_fx_crt_chromatic);
        draw_surface(_cur, 0, 0);
        shader_reset();
        surface_reset_target();
        _tmp = _cur;
        _cur = _dst;
        _dst = _tmp;
    }

    if (cc.mod_fx_crt_scanline > 0)
    {
        gpu_set_texrepeat_ext(smpScanline, true);
        surface_set_target(_dst);
        shader_set(sh_OLDTVFilter_Scanline);
        shader_set_uniform_f(uScanWidth, _w * (360 / _h));
        shader_set_uniform_f(uScanHeight, 360);
        texture_set_stage(smpScanline, texScanline);
        shader_set_uniform_f(uScanMag, 1 - cc.mod_fx_crt_scanline);
        draw_surface(_cur, 0, 0);
        shader_reset();
        surface_reset_target();
        _tmp = _cur;
        _cur = _dst;
        _dst = _tmp;
    }

    if (cc.mod_fx_crt_tube > 0)
    {
        surface_set_target(_dst);
        shader_set(sh_OLDTVFilter_Tube);
        texture_set_stage(smpMask, texMask);
        shader_set_uniform_f(uTubeMag, cc.mod_fx_crt_tube);
        draw_surface(_cur, 0, 0);
        shader_reset();
        surface_reset_target();
        _tmp = _cur;
        _cur = _dst;
        _dst = _tmp;
    }

    gpu_set_tex_filter(_oldTexFilter);
    draw_set_alpha(1);
    draw_set_color(c_white);
    draw_surface_stretched(_cur, 0, 0, 320, 180);
};
