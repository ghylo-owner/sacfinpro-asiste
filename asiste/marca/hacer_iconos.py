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
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
big = icono(1024)
big.save(os.path.join(out, 'icon.png'))
for n in (32, 64, 128, 256):
    big.resize((n, n), Image.LANCZOS).save(os.path.join(out, f'{n}x{n}.png'))
big.resize((256, 256), Image.LANCZOS).save(os.path.join(out, 'icon256.png'))
tam = [(16,16),(20,20),(24,24),(32,32),(40,40),(48,48),(64,64),(96,96),(128,128),(256,256)]
big.save(os.path.join(out, 'icon.ico'), sizes=tam)
big.save(os.path.join(out, 'tray-icon.ico'), sizes=[(32,32)])
# logo horizontal para la pantalla principal (se muestra máx. 300x60)
logo = Image.open(r'D:\sacfinsql\comercial\web_2026\img\logo.png').convert('RGBA')
logo.save(os.path.join(out, 'logo.png'))
print('ok')
