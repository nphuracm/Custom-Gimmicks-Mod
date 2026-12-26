var _caller = caller;

if (!instance_exists(_caller))
{
    instance_destroy();
    exit;
}

if (_caller.proxyCount <= 0)
    exit;

if (aftsprite != undefined && sprite_exists(aftsprite))
{
    sprite_delete(aftsprite);
    aftsprite = undefined;
}

if (!surface_exists(aft))
    aft = surface_create(320, 180);

if (!surface_exists(pixelated_topscreen))
    pixelated_topscreen = surface_create(320, 180);

var beat = cc.currentbeataccurate;

surface_set_target(aft);
draw_set_alpha(1);
draw_rectangle_colour(0, 0, 320, 180, c_black, c_black, c_black, c_black, 0);
draw_set_color(c_white);
draw_surface_stretched(application_surface, 0, 0, 320, 180);
surface_reset_target();

var _alp = 1 - cc.mod_hom;

surface_set_target(pixelated_topscreen);
draw_set_alpha(_alp);
draw_rectangle_colour(0, 0, 320, 180, c_black, c_black, c_black, c_black, 0);
draw_surface_general(aft, 0, 0, 81, 180, 0, 0, 1, 1, 0, 16777215, 16777215, 16777215, 16777215, _alp);
draw_surface_general(aft, 239, 0, 81, 180, 239, 0, 1, 1, 0, 16777215, 16777215, 16777215, 16777215, _alp);
draw_surface_general(aft, 81, 165, 158, 15, 81, 165, 1, 1, 0, 16777215, 16777215, 16777215, 16777215, _alp);

draw_set_alpha(1 - cc.mod_uialpha);
draw_rectangle_colour(0, 165, 320, 180, c_black, c_black, c_black, c_black, 0);

draw_set_alpha(1);
var i = _caller.proxyCount;

while (i-- > 0)
{
    with (_caller.proxies[i])
    {
        var _xsc = przm * przmb * przmc * przx * cos(degtorad(prrx));
        var _ysc = przm * przmb * przmc * przy * cos(degtorad(prry));
        var _ang = prrz + prrzb;
        var _x = 160 + prx + prxb + prxc + prxd;
        var _y = 82 + pry + pryb + pryc + pryd;
        var _alpha = pra;
        var _skewx = prsx;
        var _skewy = prsy;
        var _prtrX = prtrX;
        var _prtrY = prtrY;
        var _prtrD = prtrD;
        var top = 0;
        var bottom = 165;
        var left = 113 - shxa;
        var right = left + 95 + (2 * shxa);
        var oleft = 113 - shxa;

        if (prct != 0.08 || prcb != 0)
        {
            top = (180 * prcb) - 1;
            bottom = 180 - ceil(180 * prct);
        }

        if (prcl != 0.35 || prcr != 0.35)
        {
            left = prcl;
            right = prcr;
        }

        var _wreal = right - left;
        var _hreal = bottom - top;
        var rotdir = 1;

        if (variable_instance_exists(cc, "mod_rotdir"))
            rotdir = cc.mod_rotdir;

        var MSkew = MatrixSkew(-_skewx, -_skewy);
        var MTrans = MatrixTranslate(_x, _y);
        var MScale = MatrixScale(_xsc, _ysc);
        var MRot = MatrixRotateZ(_ang * rotdir);
        //角度制分支：物距先写死 320px（按"缩放后/屏幕px"计，越大透视越弱），之后要调再改成设置项/gmk
        var MTrape=cc.NEW_PRTRX_CALCULATION?MatrixTrapezoidalNew(_prtrX,_prtrY,_prtrD):MatrixTrapezoidal(_prtrX,_prtrY);
        var M = _caller.i_matrix;
        M = matrix_multiply(M, _caller.MToOrigin);
        M = matrix_multiply(M, MScale);
        M = matrix_multiply(M, MRot);
        M = matrix_multiply(M,MTrape);
        M = matrix_multiply(M, MSkew);
        M = matrix_multiply(M, MTrans);
        M = matrix_multiply(M, _caller.MFromOrigin);
        matrix_set(2, M);

        if (_alpha > 0.001 && abs(_xsc) > 0.001 && abs(_ysc) > 0.001)
        {
            shader_set(shader_00_sine);
            shader_set_uniform_f(_caller.uTime, cc.currentbeataccurate);
            var tex = surface_get_texture(other.aft);
            shader_set_uniform_f(_caller.uTexel, texture_get_texel_width(tex), texture_get_texel_height(tex));
            shader_set_uniform_f(_caller.uXSpd, shxs);
            shader_set_uniform_f(_caller.uXPer, shxp);
            shader_set_uniform_f(_caller.uXAmp, shxa);
            shader_set_uniform_f(_caller.uYSpd, shys);
            shader_set_uniform_f(_caller.uYPer, shyp);
            shader_set_uniform_f(_caller.uYAmp, shya);
            shader_set_uniform_f(_caller.uCt, shct);
            shader_set_uniform_f(_caller.uFt, shft);
            shader_set_uniform_f(_caller.uCb, shcb);
            shader_set_uniform_f(_caller.uFb, shfb);
            shader_set_uniform_f(_caller.uCl, shcl);
            shader_set_uniform_f(_caller.uFl, shfl);
            shader_set_uniform_f(_caller.uCr, shcr);
            shader_set_uniform_f(_caller.uFr, shfr);
            draw_surface_general(other.aft, left, top, _wreal, _hreal, left - oleft, top, 1, 1, 0, 16777215, 16777215, 16777215, 16777215, _alpha);
            shader_reset();
        }

        matrix_set(2, _caller.i_matrix);
    }
}

var hom = cc.mod_hom != 0;

if (hom)
{
    aftsprite = sprite_create_from_surface(pixelated_topscreen, 0, 0, 320, 180, false, false, 160, 90);
    var _xsc = 1.03;
    var _ysc = 1.03;
    var _ang = 2 * sin((beat * pi) / 16);
    var _x = 160;
    var _y = 90;
    var _alpha = cc.mod_hom * 0.96;
    draw_sprite_ext(aftsprite, 0, _x, _y, _xsc, _ysc, _ang, c_white, _alpha);
}

surface_reset_target();

draw_set_alpha(1);
draw_set_color(c_white);
draw_clear_alpha(c_black, 1);
draw_surface_stretched(
    pixelated_topscreen,
    0, 0,
    surface_get_width(application_surface),
    surface_get_height(application_surface)
);
