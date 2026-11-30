// Built-in ambient tone and optional microphone. No audio files.
// `toneScore` is the tone's amplitude envelope. Live visuals read the
// analyser, which follows that envelope; headless capture reads the score
// directly because the audio thread may not be clocked.

function clamp01(value) {
  if (value < 0) return 0;
  if (value > 1) return 1;
  return value;
}

export function toneScore(t) {
  const time = Math.max(0, t);
  const breath = 0.5 + 0.5 * Math.sin((time * Math.PI * 2) / 11);
  const cycle = time % 7.5;
  const bloom = Math.exp(-((cycle - 5.2) ** 2) / 0.05);
  const shimmer = 0.5 + 0.5 * Math.sin(time * 1.9 + 0.4);
  return {
    low: clamp01(0.18 + 0.42 * breath + 0.95 * bloom),
    mid: clamp01(0.1 + 0.34 * (0.55 * breath + 0.45 * shimmer)),
    high: clamp01(0.04 + 0.2 * shimmer + 0.7 * bloom),
    level: 0.045 + 0.04 * breath + 0.03 * bloom,
  };
}

export function createAudio() {
  let ctx = null;
  let master = null;
  let analyser = null;
  let data = null;
  let mode = "off";
  const nodes = [];
  let stream = null;

  function context() {
    if (ctx) return ctx;
    const AudioCtx = window.AudioContext || window.webkitAudioContext;
    if (!AudioCtx) throw new Error("WebAudio is not available.");
    ctx = new AudioCtx();
    master = ctx.createGain();
    master.gain.value = 0;
    analyser = ctx.createAnalyser();
    analyser.fftSize = 1024;
    analyser.smoothingTimeConstant = 0.72;
    data = new Uint8Array(analyser.frequencyBinCount);
    master.connect(analyser);
    analyser.connect(ctx.destination);
    return ctx;
  }

  function stopSources() {
    for (const node of nodes) {
      try { node.stop(); } catch { /* already stopped */ }
      try { node.disconnect(); } catch { /* already disconnected */ }
    }
    nodes.length = 0;
    if (stream) {
      for (const track of stream.getTracks()) track.stop();
      stream = null;
    }
  }

  function hashNoise(length) {
    const channel = new Float32Array(length);
    let seed = 0x12345678;
    for (let i = 0; i < length; i += 1) {
      seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
      channel[i] = (seed / 4294967296) * 2 - 1;
    }
    return channel;
  }

  return {
    get mode() {
      return mode;
    },
    requestMic() {
      if (!navigator.mediaDevices?.getUserMedia) {
        return Promise.reject(new Error("This browser has no microphone API."));
      }
      return navigator.mediaDevices.getUserMedia({
        audio: { echoCancellation: true, noiseSuppression: true },
        video: false,
      });
    },
    async startTone() {
      const audio = context();
      stopSources();
      const voices = [
        { type: "sine", freq: 110, gain: 0.55 },
        { type: "triangle", freq: 164.81, gain: 0.16 },
        { type: "sine", freq: 220.5, gain: 0.1 },
        { type: "sine", freq: 329.63, gain: 0.045 },
      ];
      for (const voice of voices) {
        const osc = audio.createOscillator();
        const gain = audio.createGain();
        osc.type = voice.type;
        osc.frequency.value = voice.freq;
        gain.gain.value = voice.gain;
        osc.connect(gain);
        gain.connect(master);
        osc.start();
        nodes.push(osc);
      }
      const buffer = audio.createBuffer(1, audio.sampleRate * 2, audio.sampleRate);
      buffer.copyToChannel(hashNoise(buffer.length), 0);
      const noise = audio.createBufferSource();
      noise.buffer = buffer;
      noise.loop = true;
      const filter = audio.createBiquadFilter();
      filter.type = "lowpass";
      filter.frequency.value = 380;
      const noiseGain = audio.createGain();
      noiseGain.gain.value = 0.07;
      noise.connect(filter);
      filter.connect(noiseGain);
      noiseGain.connect(master);
      noise.start();
      nodes.push(noise);
      mode = "tone";
      master.gain.setValueAtTime(toneScore(0).level, audio.currentTime);
      await audio.resume();
    },
    async startMic(pending) {
      const audio = context();
      const live = await pending;
      stopSources();
      stream = live;
      const source = audio.createMediaStreamSource(live);
      source.connect(master);
      nodes.push(source);
      mode = "mic";
      master.gain.setValueAtTime(1, audio.currentTime);
      await audio.resume();
    },
    follow(t) {
      if (!master || !ctx || mode !== "tone") return;
      master.gain.setTargetAtTime(toneScore(t).level, ctx.currentTime, 0.08);
    },
    bands(t, capture) {
      if (capture || mode !== "mic") {
        if (capture || !analyser || mode === "off") return toneScore(t);
      }
      if (!analyser || !data) return toneScore(t);
      analyser.getByteFrequencyData(data);
      const nyquist = ctx.sampleRate / 2;
      const binHz = nyquist / data.length;
      const avg = (f0, f1) => {
        const i0 = Math.max(0, Math.floor(f0 / binHz));
        const i1 = Math.min(data.length - 1, Math.ceil(f1 / binHz));
        let sum = 0;
        let count = 0;
        for (let i = i0; i <= i1; i += 1) {
          sum += data[i];
          count += 1;
        }
        return count ? sum / count / 255 : 0;
      };
      const measured = {
        low: Math.min(1, avg(28, 140) * 1.8),
        mid: Math.min(1, avg(140, 700) * 2.2),
        high: Math.min(1, avg(700, 4200) * 3.2),
      };
      if (mode === "mic") return measured;
      const score = toneScore(t);
      return {
        low: Math.max(measured.low, score.low * 0.85),
        mid: Math.max(measured.mid, score.mid * 0.85),
        high: Math.max(measured.high, score.high * 0.85),
      };
    },
  };
}
