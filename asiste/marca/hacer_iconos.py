# Redibuja el círculo del logo Sacfin (azul/verde con S blanca) en alta resolución
# y genera los íconos que reemplazan a los de RustDesk en el motor.
import sys, os
from PIL import Image, ImageDraw, ImageFont
AZUL, VERDE, BLANCO = (11, 67, 145, 255), (95, 177, 69, 255), (255, 255, 255, 255)
def icono(n=1024, margen=0.02):
    k = 4; N = n * k
    im = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    m = Image.new('L', (N, N), 0); ImageDraw.Draw(m).ellipse([N*margen, N*margen, N*(1-margen), N*(1-margen)], fill=255)
    capa = Image.new('RGBA', (N, N), AZUL); d = ImageDraw.Draw(capa)
    s = N / 480.0; c = 470 * s
    d.polygon([(c, 0), (N, 0), (N, N), (0, N), (0, c)], fill=VERDE)
    d.line([(c + 8*s, -8*s), (-8*s, c + 8*s)], fill=BLANCO, width=int(7*s))
    f = ImageFont.truetype(r'C:\Windows\Fonts\timesbd.ttf', int(N * 0.80))
    bb = d.textbbox((0, 0), 'S', font=f)
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((N - w) / 2 - bb[0], (N - h) / 2 - bb[1]), 'S', font=f, fill=BLANCO)
    im.paste(capa, (0, 0), m)
    return im.resize((n, n), Image.LANCZOS)
NARANJA = (245, 130, 32, 255)
def asiste(n):
    """Ícono de Sacfin con el distintivo de soporte (audífonos). En tamaños chicos el distintivo crece para que se lea."""
    k = 8 if n <= 256 else 4
    N = n * k
    im = icono(N // 4 if N > 2048 else N).resize((N, N), Image.LANCZOS)
    f = 0.66 if n <= 24 else 0.60 if n <= 48 else 0.52
    D = N * f; x0 = y0 = N - D; aro = D * 0.07
    ImageDraw.Draw(im).ellipse([x0, y0, N - 1, N - 1], fill=BLANCO)
    d = ImageDraw.Draw(im)
    d.ellipse([x0 + aro, y0 + aro, N - 1 - aro, N - 1 - aro], fill=NARANJA)
    P = lambda x, y: (x0 + D * x, y0 + D * y)
    g = int(D * (0.085 if n <= 48 else 0.065))
    d.arc([*P(0.25, 0.21), *P(0.75, 0.71)], 180, 360, fill=BLANCO, width=g)
    for a, b in ((0.21, 0.36), (0.64, 0.79)):
        d.rounded_rectangle([*P(a, 0.44), *P(b, 0.68)], radius=D * 0.05, fill=BLANCO)
    if n > 24:   # micrófono
        d.arc([*P(0.42, 0.50), *P(0.755, 0.80)], 0, 90, fill=BLANCO, width=int(g * 0.8))
        d.rounded_rectangle([*P(0.45, 0.735), *P(0.61, 0.825)], radius=D * 0.045, fill=BLANCO)
    return im.resize((n, n), Image.LANCZOS)
def ico(ruta, tams):
    ims = [asiste(t) for t in tams]
    ims[-1].save(ruta, sizes=[(t, t) for t in tams], append_images=ims[:-1])
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
asiste(1024).save(os.path.join(out, 'icon.png'))
for n in (32, 64, 128, 256):
    asiste(n).save(os.path.join(out, f'{n}x{n}.png'))
asiste(256).save(os.path.join(out, 'icon256.png'))
ico(os.path.join(out, 'icon.ico'), [16, 20, 24, 32, 40, 48, 64, 96, 128, 256])
ico(os.path.join(out, 'tray-icon.ico'), [32])
# logo horizontal para la pantalla principal (se muestra máx. 300x60)
logo = Image.open(r'D:\sacfinsql\comercial\web_2026\img\logo.png').convert('RGBA')
logo.save(os.path.join(out, 'logo.png'))
print('ok')
