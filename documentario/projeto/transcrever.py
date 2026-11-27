import json, sys, glob, os, wave
import numpy as np
def load(f):
    w=wave.open(f); return np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float32)/32768
from faster_whisper import WhisperModel
m = WhisperModel("large-v3", device="cpu", compute_type="int8", cpu_threads=4)
out = {}
prompt = "Revolta de Manuel Congo, 1838, Mariana Crioula, Vale do Paraíba, Paty do Alferes, Vassouras, quilombo, escravizados, café, Guarda Nacional, Duque de Caxias, Francisco Peixoto de Lacerda Werneck."
for f in sorted(glob.glob(sys.argv[1] + "/raw_*.wav")):
    segs, info = m.transcribe(load(f), language="pt", word_timestamps=True, initial_prompt=prompt, vad_filter=False, beam_size=5)
    L = []
    for s in segs:
        L.append({"start": s.start, "end": s.end, "text": s.text, "words": [[w.start, w.end, w.word, w.probability] for w in s.words]})
    k = os.path.basename(f)[4:-4]
    out[k] = L
    print(k, " ".join(x["text"] for x in L), flush=True)
    json.dump(out, open(sys.argv[2], "w"), ensure_ascii=False, indent=1)
