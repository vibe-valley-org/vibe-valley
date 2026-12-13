class_name GridProjection
extends RefCounted
## Projection entre l'écran et le plan du sol.
##
## Une seule implémentation du lancer de rayon sert au survol du placement et
## aux tests. La caméra est passée en argument, donc aucun noeud n'est retenu
## ici et la classe reste testable en headless.


## Point du plan du sol sous un point de l'écran, ou `null` sans intersection.
static func point_at_screen(camera: Camera3D, screen: Vector2) -> Variant:
    if camera == null:
        return null
    var from := camera.project_ray_origin(screen)
    var direction := camera.project_ray_normal(screen)
    return Plane(Vector3.UP, 0.0).intersects_ray(from, direction)


## Case de la grille sous un point de l'écran, ou `null` sans intersection.
static func cell_at_screen(camera: Camera3D, screen: Vector2, grid: GridMath) -> Variant:
    var point: Variant = point_at_screen(camera, screen)
    if point == null:
        return null
    return grid.cell_at(point)
