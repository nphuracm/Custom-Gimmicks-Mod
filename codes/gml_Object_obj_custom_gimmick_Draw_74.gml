if (main_shader != -1)
{
    draw_set_alpha(1);
    draw_set_color(c_white);
    var _crt = noone;
    if (cc.ENABLE_NON_BASE_FX && variable_instance_exists(cc, "mod_fx_crt") && cc.mod_fx_crt >= 1)
        _crt = instance_find(o_csm_crt_renderer, 0);
    var _crtCaptured = (_crt != noone) && _crt.beginCapture();
    if (cc.PIXELIZED_CUSTOM_SHADER)
    {
        if (!surface_exists(pixelated_shader_surface))
            pixelated_shader_surface = surface_create(320, 180);
        surface_set_target(pixelated_shader_surface);
        draw_clear_alpha(c_black, 0);
        main_shader();
        draw_surface_stretched(application_surface, 0, 0, 320, 180);
        shader_reset();
        surface_reset_target();
        var _texFilter = gpu_get_tex_filter();
        gpu_set_tex_filter(false);
        if (_crtCaptured)
            draw_surface_stretched(pixelated_shader_surface, 0, 0, _crt.crtWidth, _crt.crtHeight);
        else
            draw_surface_stretched(pixelated_shader_surface, 0, 0, 320, 180);
        gpu_set_tex_filter(_texFilter);
    }
    else
    {
        var _drawW = 320;
        var _drawH = 180;
        if (_crtCaptured)
        {
            _drawW = _crt.crtWidth;
            _drawH = _crt.crtHeight;
        }
        main_shader();
        draw_surface_stretched(application_surface, 0, 0, _drawW, _drawH);
        shader_reset();
    }
    if (_crtCaptured)
        _crt.finishCapture();
}
