"""Speak assets/story/lines.json with Piper (VCTK voices, CC BY 4.0) and put each speaker inside their own body.
   python3 make_voice.py [line id prefix ...]      SD_VOICE = path of en_GB-vctk-medium.onnx"""
import json, os, sys, zlib
from multiprocessing import Pool
from scipy.signal import resample_poly, iirpeak
from synth import *

MODEL = os.environ.get("SD_VOICE", "/opt/sd_tools/voice/en_GB-vctk-medium.onnx")
#        speaker  speed  noise  width  pause between sentences, semitones
CAST = {"gf": ("p254", 1.10, .42, .62, .52, -1.9), "ml": ("p232", 1.16, .40, .55, .34, -.5), "io": ("p298", 1.13, .45, .60, .36, .3), "pa": ("p276", 1.16, .30, .45, .55, 0)}
SAY = {"modelled": "modelled", "un-fall": "un-fall", "Ior": "Eye-or"}
SLOW = {"gf_ready_4": 1.10, "gf_after_2": 1.12, "gf_second_2": 1.10, "gf_under_3": 1.15, "gf_after_1": 1.15, "ml_plinth_1": 1.35, "pa_4": 1.1, "ml_back_1": 1.08, "gf_wind_1": 1.06}
GAP = {"pa_4": 1.5, "gf_first_2": .7, "gf_after_2": .9, "gf_second_1": .8, "gf_who_1": .6, "gf_key_1": .7, "ml_plinth_2": .5}
_v = None


def ring(x, freqs, q, g):
    """Something the voice sets humming."""
    o = np.zeros_like(x)
    for f in freqs: b, a = iirpeak(f / (SR / 2), q); o += lfilter(b, a, x)
    return o * g


def old_man(x):         # a tall wooden case with a door that does not quite shut
    x = lp(hp(x, 62), 6400, 1); box = ring(x, (92, 148, 231, 352, 517), 9, .30); d = np.zeros_like(x); 
    for ms, g in ((1.3, .20), (2.9, -.16), (4.7, .13), (7.9, .10)): k = int(ms * SR / 1000); d[k:] += x[:-k] * g
    y = x + box + lp(d, 1900); return space(sat(y * 1.2, 1.15), .55, .10, 1700, pre=.004).mean(1)


def lathe(x):           # hollow stone, polished; no mouth, so nothing to pop a P with
    x = hp(x, 88); k = int(.00105 * SR); c = x.copy(); c[k:] += x[:-k] * .26; c[2 * k:] += x[:-2 * k] * .10
    return space(c + ring(x, (820, 1240, 1870), 14, .13), .5, .07, 5200, pre=.003).mean(1)


def glass_man(x):       # clear all the way through, and a little late
    x = hp(x, 150); n = np.arange(len(x)); k = int(.009 * SR); w = np.interp(n - k - 30 * np.sin(TAU * .7 * n / SR), n, x, left=0)
    r = ring(x, (1174.7, 1760, 2349, 2637, 3520), 55, .16); return space(x + w * .30 + r, .7, .10, 8000, pre=.004).mean(1)


def tannoy(x):
    x = bp(x, 380, 3300, 3); x = sat(x / np.abs(x).max() * 2.2, 1.6); y = st(x); return space(echo(y, .155, .32, 3, .22, 2200), 2.4, .30, 2400, pre=.03)


BODY = {"gf": old_man, "ml": lathe, "io": glass_man, "pa": tannoy}


def job(a):
    global _v
    from piper import PiperVoice, SynthesisConfig
    if _v is None: _v = PiperVoice.load(MODEL); _v.ids = json.load(open(MODEL + ".json"))["speaker_id_map"]
    id, text = a; p = id[:2]; who, ls, ns, nw, gap, semi = CAST[p]; k = SLOW.get(id, 1.0); r = 2 ** (semi / 12)
    for q, w in SAY.items(): text = text.replace(q, w)
    parts = []; best = None
    for c in _v.synthesize(text, SynthesisConfig(speaker_id=_v.ids[who], length_scale=ls * k * r, noise_scale=ns, noise_w_scale=nw)):
        y = c.audio_float_array; i = np.nonzero(np.abs(y) > .007)[0]; y = y[max(0, i[0] - 900):i[-1] + 1500] if len(i) else y
        if parts: parts.append(np.zeros(int(GAP.get(id, gap) * 22050)))
        parts.append(y)
    y = np.concatenate(parts); up, down = 20000, int(round(10000 * r)); x = resample_poly(y, up // 4, down // 4) if semi else resample_poly(y, 2, 1)
    x = BODY[p](np.concatenate([np.zeros(600), x, np.zeros(2600)])); x = trim(loudness(x, -19), -50); save("voice/" + id, x, .5, p != "pa"); return id, len(x) / SR


if __name__ == "__main__":
    L = json.load(open(os.path.join(OUT, "..", "story", "lines.json"))); jobs = [(p + "_" + k, t) for p, v in L.items() for k, t in v["lines"].items() if not sys.argv[1:] or any((p + "_" + k).startswith(w) for w in sys.argv[1:])]
    with Pool(2) as P: R = P.map(job, jobs, chunksize=8)
    print(len(R), "lines, %.0f s of speech; longest %s" % (sum(r[1] for r in R), sorted(R, key=lambda r: -r[1])[:3]))
