# Which texels are coat, trousers, skin, belt, hair and sandals.
import numpy as np; from PIL import Image; from scipy.ndimage import median_filter
def regions():
    b=np.load('b.npz'); T=np.asarray(Image.open('tex_texture_0.png').convert('RGB')).astype(np.float32)/255; P=b['P']; r,g,bl=T[...,0],T[...,1],T[...,2]; z=P[...,2]
    L=T.mean(-1); warm=r-bl
    R=np.zeros(z.shape,np.uint8)          # 0 coat
    R[(z<.97)&(L<.2)&((bl-r)/(L+.004)<.50)]=1   # pants
    R[(warm>.10)&(L>.22)]=2              # skin
    R[(z>.62)&(z<1.16)&(L>.33)&(warm<.24)&(np.abs(P[...,0])<.30)&(warm<.55*L)&(P[...,1]<9)&(r<g*1.22)]=3   # belt
    R[(z>1.40)&(L<.26)&(bl-r<.05)]=4  # hair, brows
    R[(z<.10)&(L<.36)&(warm<.2)]=5      # sandals
    return b,T,median_filter(R,5)
