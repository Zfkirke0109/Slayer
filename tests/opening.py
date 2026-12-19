"""Check the release movie and every campfire layout, including both camera cuts."""
import json
from pathlib import Path
import subprocess
import sys

import numpy as np
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools/opening'))
import film

def decoded(path):
    meta=json.loads(subprocess.check_output([
        'ffprobe','-v','error','-show_streams','-of','json',str(path)]))
    video,sound=meta['streams']
    assert video['codec_name']=='h264' and sound['codec_name']=='aac'
    assert (video['width'],video['height'])==(film.W,film.H)
    assert video['r_frame_rate']==f'{film.FPS}/1'
    assert abs(float(video['duration'])-float(sound['duration']))<1/film.FPS
    assert abs(float(sound['duration'])-film.LENGTH)<.001
    timestamps=subprocess.check_output([
        'ffprobe','-v','error','-select_streams','v','-show_entries',
        'frame=best_effort_timestamp_time','-of','json',str(path)])
    pts=[float(f['best_effort_timestamp_time']) for f in json.loads(timestamps)['frames']]
    assert len(pts)==round(film.FPS*film.LENGTH)
    assert all(abs(v-i/film.FPS)<1e-5 for i,v in enumerate(pts))
    subprocess.run(['ffmpeg','-xerror','-v','error','-i',str(path),'-f','null','-'],check=True)
    cuts=[0,round(film.CUT*film.FPS),round(film.CUE*film.FPS)]
    samples=sorted({0,len(pts)-1,60,235,340,415,*cuts,*(i-1 for i in cuts if i)})
    select='+'.join(f'eq(n,{n})' for n in samples)
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-vf',
        f"select='{select}'",'-fps_mode','passthrough','-pix_fmt','rgb24','-f','rawvideo','-'])
    frames=np.frombuffer(raw,dtype=np.uint8).reshape(len(samples),film.H,film.W,3)
    with Image.open(film.DRAW/'scout_first.webp') as poster:
        assert np.array_equal(np.asarray(poster.convert('RGB')),frames[0])
    for i,frame in zip(samples,frames):
        reference=np.asarray(film.shot(i/film.FPS),dtype=np.int16)
        assert np.mean(np.abs(reference-frame))<6,(i,'movie does not match artwork')
    print(len(pts),'frames decoded in sequence, matching poster and cut positions')

def clearance():
    assert len(set(p[0] for p in film.PATROL))==8
    for index in range(round(film.FPS*film.CUE)):
        time=index/film.FPS
        far=time<film.CUT
        scale=1.06*(.64 if far else 1.)
        fx,fy=film.project(far,*film.FIRE)
        for scout,(img,(x,y),_) in enumerate(film.layout(time)):
            alpha=np.asarray(img.getchannel('A'))>96
            yy,xx=np.ogrid[:img.height,:img.width]
            dx=(xx+x-fx)/scale
            dy=(yy+y-fy)/scale
            pit=(dx/120)**2+((dy-4)/40)**2<=1
            assert not (alpha & pit).any(),(index,scout,'overlapping fire ring')
            # Check that every silhouette, including held equipment, stays in frame.
            x1,y1,x2,y2=img.getchannel('A').point(lambda v: 255 if v>96 else 0).getbbox()
            crop=0 if far else 30*film.smooth(film.CUT,film.CUE,time)
            assert crop<x+x1 and x+x2<film.W-crop and y+y1>0 and y+y2<film.H-crop*film.H/film.W,(index,scout,'crop')
    print(index+1,'camp frames with eight complete silhouettes clear of the ring')

if __name__=='__main__':
    decoded(Path(sys.argv[1]) if len(sys.argv)>1 else film.MOVIE)
    clearance()
