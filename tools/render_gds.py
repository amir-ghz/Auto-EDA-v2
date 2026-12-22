# KLayout batch render of a GDS to PNG.
# klayout -zz -r tools/render_gds.py -rd gds=<in.gds> -rd out=<out.png> -rd lyp=<layers.lyp> [-rd w=2400] [-rd hide=<layer/dt,...>]
import pya
w = int(globals().get("w", "2000"))
view = pya.LayoutView()
view.set_config("background-color", "#ffffff")
view.set_config("grid-visible", "false")
view.set_config("text-visible", "false")
idx = view.load_layout(gds, True)
if lyp:
    view.load_layer_props(lyp)
view.max_hier()
view.zoom_fit()
lay = view.cellview(idx).layout()
top = view.cellview(idx).cell
bb = top.dbbox()
h = int(w * bb.height() / bb.width())
view.save_image(out, w, h)
print("rendered", out, w, h, "bbox_um", bb.width(), bb.height())
