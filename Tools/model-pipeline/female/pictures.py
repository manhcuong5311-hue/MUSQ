# read/write pictures from Blender's python: the system python has PIL, Blender's has numpy
import subprocess, numpy as np
RD="import sys;from PIL import Image;im=Image.open(sys.argv[1]).convert('RGB');n=int(sys.argv[2]);im=im.resize((n,n),Image.LANCZOS) if n and im.size!=(n,n) else im;sys.stdout.buffer.write(im.size[0].to_bytes(4,'little')+im.size[1].to_bytes(4,'little')+im.tobytes())"
WR="import sys;from PIL import Image;b=sys.stdin.buffer.read();w=int.from_bytes(b[:4],'little');h=int.from_bytes(b[4:8],'little');im=Image.frombytes('RGB',(w,h),b[8:]);q=int(sys.argv[2]);im.save(sys.argv[1],**({'quality':q,'subsampling':0} if sys.argv[1].endswith('.jpg') else {}))"
def rd(p,n=0):
    b=subprocess.run(['/usr/bin/python3','-c',RD,p,str(n)],capture_output=True,check=True).stdout; w=int.from_bytes(b[:4],'little'); h=int.from_bytes(b[4:8],'little'); return np.frombuffer(b[8:],np.uint8).reshape(h,w,3)
def wr(p,a,q=92):
    a=np.ascontiguousarray(np.clip(a,0,255).astype(np.uint8)); r=subprocess.run(['/usr/bin/python3','-c',WR,p,str(q)],input=a.shape[1].to_bytes(4,'little')+a.shape[0].to_bytes(4,'little')+a.tobytes(),capture_output=True); assert r.returncode==0,r.stderr
