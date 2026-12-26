if (cgm_legacy200_background_enabled()) exit;

if (!surface_exists(bgSurface)) bgSurface = surface_create(320, 180);
surface_set_target(bgSurface);
draw_clear_alpha(c_black, 0);
gpu_set_blendmode(bm_normal);
draw_sprite_stretched_ext(jacket, 0, 0, 0, 320, 180, jacketBlend, jacketAlpha);
for (var i = 0; i < array_length(maskDrawers); i++) {
    var _d = maskDrawers[i];
    if (instance_exists(_d)) {
        with (_d) drawSelf();
    }
}
surface_reset_target();
gpu_set_blendmode_ext(bm_dest_color, bm_zero);
draw_surface_stretched(bgSurface, 0, 0, 320, 180);
gpu_set_blendmode(bm_normal);
