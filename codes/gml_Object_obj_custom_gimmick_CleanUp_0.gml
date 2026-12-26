event_inherited();
if (variable_instance_exists(id, "pixelated_shader_surface") && surface_exists(pixelated_shader_surface))
    surface_free(pixelated_shader_surface);
