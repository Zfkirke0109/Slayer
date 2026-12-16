"""Two original, seamless arrangements using the Blackthorn synthesis engine."""
from functools import lru_cache
import numpy as np
import music as m


@lru_cache(None)
def brass(note, span):
    """A slightly late, rubbery brass section with a short pitch scoop."""
    t = m.clock(span * m.BEAT + .09)
    f = 440 * 2 ** ((note - 69) / 12)
    phase = m.TAU * f * (t + .003 * np.exp(-42*t)) + .08*np.sin(t*36)
    env = np.minimum(t*55, 1) * np.clip((t[-1]-t)/.09, 0, 1)**2
    return env * (np.sin(phase) + .56*np.sin(2*phase) + .29*np.sin(3*phase)
                  + .21*np.sin(4.006*phase) + .17*np.sin(phase*1.007))


def render(court):
    name, title, bpm = (("verdict", "The Royal Ruckus", 144) if court else
                        ("rollcall", "Roll Call Rag", 128))
    m.BEAT = 60 / bpm
    m.mix = np.zeros((round(96 * m.BEAT * m.RATE), 2))
    m.RNG = np.random.default_rng(190 + int(court))
    for synth in [m.voice, m.drum, brass]:
        synth.cache_clear()
    changes = ("ddbgdcba" "gfbagdca" "dbgcdbga" if court else
               "dfgcbdga" "bbfcggda" "dfgbgdca")
    for bar, chord in enumerate(changes):
        t = bar * 4
        r, third, fifth = m.chords[chord]
        notes = [r, third, fifth, r+12, third+12, fifth+12, r+24]
        phrase = bar // 8
        if court:
            # Heavy downbeat and a galloping answer in the lower strings.
            for j in [0, 1.5, 2, 3.25, 3.5]:
                m.put(t+j, m.drum("bass" if j in [0, 2] else "tom", bar%3), .32)
            for j in range(8):
                pitch = [0, 0, 3, 2, 0, 0, 1, 2][j]
                m.put(t+j*.5, m.voice("bow", notes[pitch]-12, .39), .20, -.24)
            for j in [1, 3]:
                m.put(t+j, m.drum("roll", bar%2), .18, .24)
            for j, pitch in enumerate([r, third, fifth]):
                m.put(t, m.voice("choir", pitch+12, 3.85), .085, (j-1)*.60)
            motif = [[(0, 3, 1.25), (1.5, 2, .36), (2, 4, .66), (3, 5, .68)],
                     [(0, 6, .7), (1, 5, .33), (1.5, 4, .36), (2, 3, 1.65)],
                     [(0, 2, .47), (.75, 2, .45), (1.5, 3, .36), (2, 5, 1.55)]]
            for start, i, span in motif[(bar + phrase) % 3]:
                m.put(t+start, brass(notes[i], span), .137, .18)
                if phrase != 1:
                    m.put(t+start, m.voice("fiddle", notes[i]+12, span), .074, -.32)
        else:
            # Oom-pah bass, swung offbeat plucks and a playful call and response.
            for j in range(4):
                m.put(t+j, m.drum("bass" if j%2==0 else "roll"), .26 if j%2==0 else .15)
                m.put(t+j+.6, m.drum("jingle", j), .075, .46)
                if j%2==0:
                    m.put(t+j, brass([r-12, fifth-12][j//2], .61), .21)
                for k in (1, 2, 3):
                    m.put(t+j+.6+k*.012, m.voice("lute", notes[k]+12, .28), .107, -.42)
            motif = [[3, 4, 5, None, 6, 5, 3, 2], [3, None, 2, 1, 2, None, 0, None],
                     [2, 4, 3, 2, 1, 3, 2, 1], [0, None, 3, None, 4, 3, 2, None]]
            phrase_notes = motif[(bar+phrase)%4]
            for j, i in enumerate(phrase_notes):
                if i is None:
                    continue
                at = t + j//2 + .6*(j%2)
                span = .27 if j%2 else .47
                lead = notes[i]+(12 if phrase == 1 else 0)
                m.put(at, brass(lead, span), .112, .18)
                m.put(at+.02, m.voice("lute", notes[i]+12, .33), .12, -.16)
                if phrase == 2 and j%2==0:
                    m.put(at, m.voice("fiddle", notes[i]+12, span), .07, .38)
        if bar%4 == 0:
            m.put(t, m.drum("wash"), .092, .3)
            m.put(t, m.voice("bell", fifth+24, 1.75), .067, -.27)
        if bar%8 == 7:
            for j in range(4):
                m.put(t+3+j/4, m.drum("roll", j), .095+.03*j, -.25+j*.16)
    m.encode(m.master(m.mix), m.target.with_name(name+".ogg"), "-metadata", "title="+title,
             "-c:a", "libvorbis", "-ar", "32000", "-q:a", "2.0")


if __name__ == "__main__":
    render(False)
    render(True)
