"""Rebuild the game's WAV effects only. Keep the Sound soundtrack masters intact."""
from pathlib import Path
import argparse
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game/assets/audio"
RATE = 32000
TAU = 2*np.pi
RNG = np.random.default_rng(5762)


def timebase(duration):
    return np.arange(round(duration*RATE), dtype=np.float64)/RATE


def pitch(key):
    return 440*2**((key-69)/12)


def envelope(t, rise, decay, release):
    return np.minimum(1,t/rise)*np.exp(-t/decay)*np.clip((t[-1]-t)/release,0,1)


def partial(t, hz, wave_type):
    phase = TAU*hz*t
    if wave_type=="pluck":
        return np.sin(phase+2.6*np.sin(phase*2)*np.exp(-17*t))+.24*np.sin(phase*3)
    if wave_type=="arcade":
        return .72*np.tanh(2.42*np.sin(phase))+.18*np.sin(phase*2.002)
    if wave_type=="crystal":
        return np.sin(phase+.85*np.sin(phase*3.003)*np.exp(-4.4*t))+.28*np.sin(2*phase)
    if wave_type=="rubber":
        return .88*np.sin(phase+.83*np.sin(phase))+.32*np.sin(phase*.5)
    if wave_type=="cloud":
        return .57*np.sin(phase*1.003)+.57*np.sin(phase*.997)+.19*np.sin(phase*2)
    return np.sin(phase)


def effect(name,stream):
    samples=np.int16(np.clip(stream,-1,1)*29801)
    with wave.open(str(OUT/(name+".wav")),"wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(samples.tobytes())


def tones():
    earcons={
        "ok":[67,72,76],"reward":[67,72,76,79,84,86,88],"click":[69,81],"star":[84,91],
        "switch":[62,69,79],"warning":[61,58],"warn":[72,66,72],"break":[79,76,72,74],"talk":[72,79],
        "skill":[65,72,77,81,84,89],"ride":[55,58,62,67],"siren":[72,81,72,81],"horn":[64,60],
        "word":[76],"tick":[86],"note0":[60],"note1":[64],"note2":[67],"note3":[72]
    }
    for name,pitches in earcons.items():
        small=name in ["word","tick","talk"]
        delta=.092 if name in ["siren","horn","reward","warn"] else .043
        t=timebase(.073 if small else .32)
        out=np.zeros(round((len(pitches)*delta+.42)*RATE))
        for i,k in enumerate(pitches):
            box=partial(t,pitch(k),"arcade" if name in ["siren","horn","word"] else "crystal")
            start=round(i*delta*RATE)
            out[start:start+len(t)] += box*envelope(t,.003,.035 if small else .109,.042)*(.18 if small else .33)
        effect(name,out)
    for name,start,end,duration,noise in [
        ("boom",175,40,.5,.5),("damage",321,98,.24,.31),("bubble",330,618,.184,.07),
        ("pulse",887,131,.116,.15),("light",1667,223,.46,.115),("pop",423,74,.25,.25),
        ("shutter",862,150,.155,.86),("motor",128,60,.49,.11)]:
        t=timebase(duration)
        phase=np.cumsum(end+(start-end)*np.exp(-5.3*t/duration))*TAU/RATE
        v=RNG.normal(0,noise,len(t))
        if name in ["boom","pop"]:
            v=np.convolve(v,np.ones(10)*.39,mode="same")
        x=(np.sin(phase+.71*np.sin(phase*2))*.48+v)*envelope(t,.004,duration*.28,.033)
        effect(name,x)


def street_effects():
    # Use periodic modulation and whole FFT bins so the three loops have
    # continuous phase and noise across the wrap, including at low RPM.
    rng = np.random.default_rng(312)
    t = timebase(2.0)
    freq = np.fft.rfftfreq(len(t), 1/RATE)

    def band(low, high):
        spectrum = np.fft.rfft(rng.standard_normal(len(t)))
        rolloff = np.exp(-(freq/high)**4) * (1-np.exp(-(freq/low)**4))
        signal = np.fft.irfft(spectrum*rolloff)
        return signal / signal.std()

    crank = TAU*48*t + .20*np.sin(TAU*2.5*t) + .07*np.sin(TAU*7*t)
    combustion = (.52*np.sin(crank)+.34*np.sin(2*crank)+.19*np.sin(3*crank+.45)
                  + .12*np.sin(5*crank+.13)+.055*band(73,565))
    effect("engine", .72*np.tanh(combustion*(.92+.16*np.cos(crank*.5))))
    links = np.exp(5*(np.cos(TAU*16*t+.14*np.sin(TAU*t))-1))
    scrape = .14*band(138,1880) + .16*np.sin(TAU*256*t) + .08*np.sin(TAU*696*t)
    effect("treads", .74*np.tanh((.14+links)*scrape+.105*band(58,315)))
    chop = TAU*14*t + .17*np.sin(TAU*1.5*t)
    rotors = (.34*np.sin(TAU*70*t)+.22*np.sin(TAU*112*t)+.16*band(40,375)
              + .045*band(470,1630))*(.25+np.exp(2.6*(np.cos(chop)-1)))
    effect("rotor", .93*np.tanh(rotors + .084*np.sin(TAU*196*t+.28*np.sin(chop))))
    for name, hz, voice, glide, tail in [
        ("momoi", 744, "arcade", 198, .039), ("midori", 608, "pluck", 85, .052),
        ("yuzu", 514, "cloud", -42, .045), ("arisu", 863, "crystal", 121, .062),
        ("kei", 405, "rubber", -102, .068)
    ]:
        u = timebase(.128)
        syllable = partial(u, hz + glide*u/.256, voice)
        effect("voice_"+name, .28*syllable*envelope(u,.003,tail,.049))
    bass, slap = band(45,200), band(435,3500)
    blast = (.81*np.sin(TAU*(47*t+4.9*(1-np.exp(-30*t)))) + .58*bass + .42*slap*np.exp(-30*t))
    effect("cannon", (.93*np.tanh(blast)*envelope(t,.002,.213,.15))[:RATE])
    latch = (.21*slap+np.sin(TAU*530*t)*.14)*envelope(t,.001,.039,.2)
    slam = (.37*bass+.115*slap+.28*np.sin(TAU*118*t))*envelope(t,.003,.119,.4)
    effect("door", (latch+np.roll(slam,round(.132*RATE)))[:RATE])


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--street", action="store_true", help="Only rebuild vehicle loops, voices, cannon and door")
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True,parents=True)
    street_effects()
    if args.street:
        raise SystemExit(0)
    tones()
