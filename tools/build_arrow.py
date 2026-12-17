"""Generate the LevelOfCertainty compass spear from geometry. Requires Pillow 13."""
import io, math, struct
from pathlib import Path
from PIL import Image, ImageDraw

def build():
    atlas = Image.new("RGBA", (512,512))
    for i in range(108):
        a = i*math.tau/108
        c,s = math.cos(a),math.sin(a)
        cell = Image.new("RGBA",(448,336))
        pen = ImageDraw.Draw(cell)
        def face(gray,*points):
            pts=[(round(8*(28+c*x-s*y)),round(8*(21-.765*(s*x+c*y)))) for x,y in points]
            pen.polygon(pts,fill=(gray,gray,gray,255))
        # Split spear head with a recessed central spine and detached tail chevron.
        face(10,(0,24),(-17,-11),(0,-4),(17,-11))
        face(255,(0,20),(-13,-7),(0,-1),(13,-7))
        face(158,(0,17),(0,1),(10,-4))
        face(227,(0,17),(0,1),(-10,-4))
        face(60,(0,11),(-2,1),(0,-1),(2,1))
        face(10,(0,-4),(-12,-10),(-11,-17),(0,-13),(11,-17),(12,-10))
        face(255,(0,-6),(-10,-11),(-9,-14),(0,-10),(9,-14),(10,-11))
        face(165,(0,-8),(0,-10),(9,-14),(10,-12))
        atlas.paste(cell.resize((56,42),Image.Resampling.BOX),((i%9)*56,(i//9)*42))
    offsets,sizes,levels=[0]*16,[0]*16,bytearray()
    for i in range(10):
        side=512>>i
        level=atlas.resize((side,side),Image.Resampling.BOX)
        if side<4:
            level=level.resize((4,4),Image.Resampling.NEAREST)
        buf=io.BytesIO()
        level.save(buf,'DDS',pixel_format='DXT3')
        data=buf.getvalue()[128:]
        assert len(data)==max(4,side)**2
        offsets[i]=1172+len(levels)
        sizes[i]=len(data)
        levels.extend(data)
    header=struct.pack('<4sI4B2I32I',b'BLP2',1,2,8,1,1,512,512,*offsets,*sizes)
    return header+bytes(1024)+levels

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'LevelOfCertainty'/'Art'/'Arrow.blp'
    dest.write_bytes(build())
