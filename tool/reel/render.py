"""Renders the Instagram reel  →  export/reel_buckme_instagram.mp4

    python tool/reel/render.py

Steps
 1. HDR (HLG / Dolby Vision iPhone) → SDR BT.709, 1080x1920 30 fps  (cached)
 2. Cut + speed-ramp the footage on a 120 BPM grid, punch-in zoom on cuts,
    1 s freeze-frame on the face gag
 3. Generate soundtrack (make_audio.py) and composite the graphics layer
    (make_overlay.py) piped as raw RGBA, loudness -14 LUFS, H.264 + AAC
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(__file__))
import make_audio  # noqa: E402
import make_overlay  # noqa: E402

SRC = 'assets/reel_buckme.MP4'
WORK = 'build/reel'
SDR = f'{WORK}/sdr.mp4'
SRC_FINAL = 'assets/final_part.MOV'
SDR_FINAL = f'{WORK}/sdr_final.mp4'
BODY = f'{WORK}/body.mp4'
OUT = 'export/reel_buckme_instagram.mp4'
W, H, FPS = 1080, 1920, 30

# (src_start, src_end, out_duration, punch_zoom)   — out times in comments
SEGMENTS = [
    (0.0, 1.5, 1.5, False),    # 0.0  face + hook text
    (1.5, 3.0, 1.5, False),    # 1.5  (covered by the brand card)
    (1.0, 2.5, 1.0, True),     # 3.0  tap on the app icon
    (4.0, 7.5, 2.0, True),     # 4.0  splash with logo → Home
    (7.5, 11.0, 2.5, True),    # 6.0  Home, scroll, mascot
    (11.5, 16.9, 1.5, True),   # 8.5  at the desk
    ('freeze', 16.967, 1.0, True),  # 10.0 face gag (single frame in the source)
    (17.0, 21.4, 1.5, True),   # 11.0 typing, fast-forward
    (22.5, 29.0, 4.0, True),   # 12.5 Conto corrente → Paga qualcuno
    (32.0, 34.5, 2.0, True),   # 16.5 Quantità
    (38.5, 41.0, 2.0, True),   # 18.5 Conto per famiglie
    (42.5, 47.0, 3.0, True),   # 20.5 Google Maps
    (48.0, 55.5, 3.0, True),   # 23.5 FAQ
    (55.5, 57.5, 2.0, True),   # 26.5 Home
]
# --no-face: the desk shot fills the freeze-frame second (same total length,
# every later cut stays on the beat). The face is a single frame at 16.967 s,
# outside both ranges.
SEGMENTS_NO_FACE = [s for s in SEGMENTS if s[0] not in (11.5, 'freeze', 17.0)]
SEGMENTS_NO_FACE[5:5] = [
    (11.5, 16.9, 2.0, True),   # 8.5  at the desk
    (17.0, 21.4, 2.0, True),   # 10.5 typing, fast-forward
]
# --final-part: the overhead table demo (12.5 → 28.5) is replaced by
# assets/final_part.MOV (first-person at the desk). 5th field = input 1.
# Same 16 s, so music, cut grid and outro stay where they are.
FINAL_PART = [
    (18.5, 24.2, 3.5, True, 1),   # 12.5 Home → Conto corrente → Paga qualcuno
    (25.5, 29.2, 2.0, True, 1),   # 16.0 Quantità → Transazioni
    (31.5, 36.8, 2.5, True, 1),   # 18.0 Conto per famiglie
    (38.0, 42.4, 1.5, True, 1),   # 20.5 Home scroll → Trova sportello
    (44.0, 46.2, 1.5, True, 1),   # 22.0 Google Maps
    (48.5, 53.0, 1.5, True, 1),   # 23.5 FAQ
    (54.8, 56.0, 1.0, True, 1),   # 25.0 video (clouds)
    (56.3, 61.0, 2.5, True, 1),   # 26.0 back to Home, phone down on the desk
]
DEMO_START = (22.5, 29.0, 4.0, True)  # first overhead-demo segment in SEGMENTS


def with_final_part(segments):
    i = segments.index(DEMO_START)
    return segments[:i] + FINAL_PART

OUTRO_HOLD = 3.0               # 28.5 → 31.5 covered by the outro card


def run(cmd):
    print('>', ' '.join(cmd[:6]), '...')
    subprocess.run(cmd, check=True)


def make_sdr(src=SRC, dst=SDR):
    if os.path.exists(dst):
        return
    run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', src, '-an', '-vf',
         'zscale=t=linear:npl=203,format=gbrpf32le,zscale=p=bt709,tonemap=hable:desat=0,'
         f'zscale=t=bt709:m=bt709:r=tv:w={W}:h={H}:f=spline36,format=yuv420p,'
         f'eq=saturation=1.08:contrast=1.04,fps={FPS}',
         '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '14', dst])


def punch(chain, amount=0.07, dur=0.25):
    """Quick zoom-out from (1+amount) to 1 at the start of a segment."""
    z = f'(1+{amount}*max(0\\,1-t/{dur}))'
    return (chain + f",scale=w='trunc({W}*{z}/2)*2':h='trunc({H}*{z}/2)*2':eval=frame,"
            f"crop={W}:{H}")


def make_body(segments=SEGMENTS):
    assert abs(sum(s[2] for s in segments) + OUTRO_HOLD - make_overlay.DUR) < 1e-6
    parts, labels = [], []
    for i, seg in enumerate(segments):
        a, b, d, zoom = seg[:4]
        src = seg[4] if len(seg) > 4 else 0
        if a == 'freeze':
            frame = round(b * FPS)
            # Hold one frame; punch in, then a little shake.
            z = "(1+0.16*min(1\\,t/0.12))"
            c = (f"[0:v]trim=start_frame={frame}:end_frame={frame + 1},setpts=PTS-STARTPTS,"
                 f"loop=loop={int(d * FPS) - 1}:size=1:start=0,setpts=N/{FPS}/TB,"
                 f"scale=w='trunc({W}*{z}/2)*2':h='trunc({H}*{z}/2)*2':eval=frame,"
                 f"crop={W}:{H}:x='(iw-{W})/2+8*sin(t*55)*max(0\\,1-t/0.4)':y='(ih-{H})/2'")
        else:
            speed = (b - a) / d
            c = f"[{src}:v]trim=start={a}:end={b},setpts=(PTS-STARTPTS)/{speed:.5f},fps={FPS}"
            if zoom:
                c = punch(c)
        c += f",trim=duration={d},setpts=PTS-STARTPTS,format=yuv420p[v{i}]"
        parts.append(c)
        labels.append(f'[v{i}]')
    graph = ';'.join(parts) + ';' + ''.join(labels) + f'concat=n={len(labels)}:v=1:a=0,' \
        f'tpad=stop_mode=clone:stop_duration={OUTRO_HOLD}[out]'
    inputs = ['-i', SDR] + (['-i', SDR_FINAL] if any(len(s) > 4 for s in segments) else [])
    run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', *inputs, '-filter_complex', graph,
         '-map', '[out]', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '14', '-r', str(FPS), BODY])


def composite():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    total = make_overlay.DUR
    n_frames = int(round(total * FPS))
    cmd = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y',
           '-i', BODY,
           '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
           '-i', make_audio.OUT,
           '-filter_complex',
           '[0:v][1:v]overlay=0:0:format=auto,format=yuv420p[v];'
           '[2:a]loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000[a]',
           '-map', '[v]', '-map', '[a]', '-t', str(total),
           '-c:v', 'libx264', '-preset', 'slow', '-crf', '18', '-profile:v', 'high', '-level', '4.1',
           '-pix_fmt', 'yuv420p', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709',
           '-r', str(FPS), '-g', str(FPS * 2),
           '-c:a', 'aac', '-b:a', '192k', '-ar', '48000',
           '-movflags', '+faststart', OUT]
    print('> compositing', n_frames, 'frames')
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for i in range(n_frames):
        p.stdin.write(make_overlay.render_frame(i / FPS).tobytes())
        if i % 150 == 0:
            print(f'  frame {i}/{n_frames}')
    p.stdin.close()
    if p.wait() != 0:
        raise SystemExit('ffmpeg failed')


if __name__ == '__main__':
    segments, suffix = SEGMENTS, ''
    if '--no-captions' in sys.argv:
        # Same edit without the captions over the footage (hook and logo cards stay).
        make_overlay.SHOW_CAPTIONS = False
        make_audio.CAPTION_POPS = False
        suffix += '_senza_caption'
    if '--no-face' in sys.argv:
        # Without the face freeze-frame gag and its sounds.
        segments = SEGMENTS_NO_FACE
        make_audio.FACE_GAG = False
        suffix += '_senza_gag'
    if '--no-card-text' in sys.argv:
        # Logo only on the intro/outro cards (no tagline, no call to action).
        make_overlay.SHOW_CARD_TEXT = False
        suffix += '_senza_testi'
    if '--final-part' in sys.argv:
        segments = with_final_part(segments)
        make_sdr(SRC_FINAL, SDR_FINAL)
        suffix += '_finale_nuovo'
    make_audio.OUT = f'{WORK}/audio{suffix}.wav'
    OUT = f'export/reel_buckme_instagram{suffix}.mp4'
    os.makedirs(WORK, exist_ok=True)
    make_sdr()
    make_body(segments)
    make_audio.main()
    composite()
    print('done:', OUT)
