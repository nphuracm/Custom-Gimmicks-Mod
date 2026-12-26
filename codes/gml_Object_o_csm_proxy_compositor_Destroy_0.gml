if (surface_exists(aft))
    surface_free(aft);

if (surface_exists(pixelated_topscreen))
    surface_free(pixelated_topscreen);

if (aftsprite != undefined && sprite_exists(aftsprite))
    sprite_delete(aftsprite);
