"""Writes the import settings for the tall lightmap EXR: four slices, HDR, compressed for the GPU."""
import os
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "light", "hotel.exr.import")
if not os.path.exists(p):
    open(p, "w").write('''[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/light/hotel.exr"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
slices/horizontal=1
slices/vertical=4
''')
