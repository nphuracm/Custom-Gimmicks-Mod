array_foreach(newAdds,function(_spr, _idx){
    sprite_delete(_spr);
})
if (surface_exists(bgSurface)) {
    surface_free(bgSurface);
}