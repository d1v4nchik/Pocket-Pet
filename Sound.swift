// A tiny synth so the pets can honk, bark, mew and purr without any audio files.

import AVFoundation

final class Synth {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let fmt = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    private var bufs: [String: AVAudioPCMBuffer] = [:]
    private var busyUntil = 0.0
    private var stopWork: DispatchWorkItem?
    /// When the sound system last failed to start: it's tried again at most every few seconds, silent meanwhile.
    private var failedAt = -1e9
    var enabled = true
    private var volumes: [String: Double] = [:]

    /// Each sound belongs to one of these, and each has its own volume in Settings › Advanced.
    static let categories: [(key: String, name: String)] = [("voice", "Voice"), ("purr", "Purring"), ("chime", "Reminders and bell"),
                                                            ("eating", "Eating"), ("toys", "Toys and bumps")]
    private static let category: [String: String] = [
        "honk": "voice", "quack": "voice", "meow": "voice", "mrrp": "voice", "woof": "voice", "dook": "voice", "baa": "voice", "hum": "voice",
        "meh": "voice", "yip": "voice", "twitter": "voice", "huff": "voice", "chitter": "voice", "squeak": "voice", "blub": "voice", "mm": "voice",
        "sigh": "voice", "whistle": "voice",
        "hiss": "voice", "yawn": "voice", "purr": "purr", "chime": "chime", "chomp": "eating",
        "pop": "toys", "boing": "toys", "kick": "toys", "poof": "toys", "whoosh": "toys"]

    func setVolumes(_ v: [String: Double]) {
        volumes = v
        engine.mainMixerNode.outputVolume = Float(0.55 * (v["all"] ?? 1))
    }

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: fmt)
        engine.mainMixerNode.outputVolume = 0.55
        // the output changed (headphones in or out, a new default device): macOS stops the engine, so start fresh
        // with the next sound rather than keep using one that no longer runs
        NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.stopWork?.cancel()
            self.player.stop(); self.engine.stop()
        }
        let tau = 2 * Double.pi
        var ph = 0.0
        ph = 0
        bufs["mrrp"] = make(0.2) { t, p in
            ph += (620 + 120 * p) / 44100
            return sin(tau * ph) * (0.6 + 0.4 * sin(tau * 32 * t)) * sin(Double.pi * p) * 0.18
        }
        ph = 0
        bufs["hum"] = make(0.7) { t, p in
            // a giraffe's hum: low, soft and closed-mouthed, up a little and down again
            ph += (128 + 26 * sin(Double.pi * p)) / 44100
            ph -= floor(ph)
            let x = 0.5 * sin(tau * ph) + 0.4 * sin(2 * tau * ph) + 0.2 * sin(3 * tau * ph)
            return x * (0.88 + 0.12 * sin(tau * 6 * t)) * min(1, t / 0.08) * min(1, (1 - p) / 0.35) * 0.24
        }
        ph = 0
        bufs["dook"] = make(0.3) { t, p in
            let k = (t / 0.075).truncatingRemainder(dividingBy: 1)
            ph += (980 - 250 * k) / 44100
            return sin(2 * Double.pi * ph) * (k < 0.6 ? sin(Double.pi * k / 0.6) : 0) * (1 - p * 0.5) * 0.17
        }
        var lp = 0.0
        bufs["purr"] = make(0.9) { t, p in
            lp += (Double.random(in: -1...1) - lp) * 0.05
            return lp * (0.55 + 0.45 * sin(tau * 24 * t)) * sin(Double.pi * p) * 2.2
        }
        lp = 0
        bufs["hiss"] = make(0.5) { _, p in
            let n = Double.random(in: -1...1)
            lp += (n - lp) * 0.3
            return (n - lp) * sin(Double.pi * min(1, p * 3)) * (1 - p) * 0.3
        }
        ph = 0
        bufs["pop"] = make(0.05) { _, p in
            ph += (700 + 900 * p) / 44100
            return sin(tau * ph) * exp(-p * 4) * 0.25
        }
        lp = 0
        bufs["chomp"] = make(0.07) { _, p in
            lp += (Double.random(in: -1...1) - lp) * 0.2
            return lp * (1 - p) * 1.2
        }
        ph = 0
        bufs["boing"] = make(0.28) { t, p in
            ph += (160 + 260 * p + 25 * sin(tau * 14 * t)) / 44100
            return sin(tau * ph) * (1 - p) * 0.3
        }
        bufs["chime"] = concat([tone(988, 0.1), tone(1319, 0.18)])
        ph = 0
        bufs["kick"] = make(0.09) { _, p in
            ph += (150 - 90 * p) / 44100
            return sin(tau * ph) * (1 - p) * 0.45 + Double.random(in: -1...1) * 0.04 * (1 - p)
        }
        ph = 0; lp = 0
        bufs["yawn"] = make(0.7) { t, p in
            ph += (330 - 140 * p + 6 * sin(tau * 5 * t)) / 44100
            lp += (Double.random(in: -1...1) - lp) * 0.1
            return (0.7 * sin(tau * ph) + 0.6 * lp) * sin(Double.pi * p) * 0.14
        }
        lp = 0
        bufs["poof"] = make(0.18) { _, p in
            lp += (Double.random(in: -1...1) - lp) * 0.45
            return lp * (1 - p) * (1 - p) * 0.5
        }
        lp = 0
        bufs["whoosh"] = make(0.25) { _, p in
            lp += (Double.random(in: -1...1) - lp) * (0.05 + 0.3 * p)
            return lp * sin(Double.pi * p) * 0.9
        }
        makeVoices()
    }

    /// The pets' own voices.
    private func makeVoices() {
        let tau = 2 * Double.pi
        func swell(_ attack: Double, _ release: Double) -> (Double, Double) -> Double {
            { t, p in min(1, t / attack) * min(1, (1 - p) / release) }
        }
        // the goose: a round, slightly raspy honk
        func honk(_ dur: Double, _ f: Double) -> AVAudioPCMBuffer {
            let pitch: (Double, Double) -> Double = { _, p in
                if p >= 0.77 { return f * 0.86 * (1 - 0.3 * (p - 0.77)) }
                return f * (0.86 + 0.3 * sin(Double.pi * p * 1.3))
            }
            return throat(dur, pitch, swell(0.015, 0.4), [(850, 200, 1), (1700, 260, 0.6), (2700, 400, 0.2)], breath: 0.12, rasp: 0.18, raspRate: 34)
        }
        bufs["honk"] = level([honk(0.17, 430), silence(0.05), honk(0.2, 470)])
        bufs["honk2"] = level([honk(0.14, 450), silence(0.04), honk(0.14, 470), silence(0.04), honk(0.2, 440)])      // cross
        bufs["quack"] = level([honk(0.15, 480)])                                                                    // pleased
        // the cats: a little trill, then a mew
        var ph = 0.0
        let trill = make(0.13) { t, p in
            ph += (560 + 200 * p) / 44100
            let x = sin(tau * ph) + 0.3 * sin(2 * tau * ph), roll = 0.6 + 0.4 * sin(tau * 30 * t)
            return x * sin(Double.pi * p) * roll
        }
        let rise: (Double, Double) -> Double = { _, p in
            let q = 1 - p
            return 700 * q * q + 2160 * p * q + 650 * p * p
        }
        let body: (Double, Double) -> Double = { t, p in
            let round = pow(max(0, sin(Double.pi * p)), 0.6)
            return 0.8 * min(1, t / 0.04) * round
        }
        let mew = throat(0.28, rise, body, [(1100, 220, 1), (2300, 350, 0.4), (700, 160, 0.8)], breath: 0.06)
        bufs["meow"] = level([trill, mew])
        // the dog: a puppy's arf arf
        func arf(_ dur: Double, _ f: Double) -> AVAudioPCMBuffer {
            throat(dur, { _, p in f * (0.8 + 0.5 * sin(Double.pi * pow(min(1, p * 1.2), 0.7))) }, swell(0.008, 0.75),
                   [(750, 180, 1), (1500, 260, 0.6), (2600, 400, 0.2)], breath: 0.3)
        }
        bufs["woof"] = level([arf(0.12, 430), silence(0.09), arf(0.14, 470)])
        // the lamb: a small, wobbly meh
        func meh(_ dur: Double, _ f: Double) -> AVAudioPCMBuffer {
            let pitch: (Double, Double) -> Double = { t, p in
                let wobble = 1 + 0.03 * sin(tau * 9 * t)
                return f * (1.05 - 0.12 * p) * wobble
            }
            let edge = swell(0.03, 0.4)
            let amp: (Double, Double) -> Double = { t, p in edge(t, p) * (0.75 + 0.25 * sin(tau * 9 * t)) }
            return throat(dur, pitch, amp, [(900, 180, 1), (1900, 280, 0.5), (3000, 400, 0.15)], breath: 0.06)
        }
        bufs["baa"] = level([meh(0.42, 430)])
        bufs["meh"] = level([meh(0.28, 460)])
        // a fox's yip: quick, up and over, a little hoarse
        func yip(_ f: Double) -> AVAudioPCMBuffer {
            throat(0.15, { _, p in f * (0.72 + 0.5 * pow(sin(Double.pi * min(1, p * 1.15)), 0.8)) }, swell(0.012, 0.55),
                   [(1050, 180, 1), (2300, 300, 0.8), (3600, 500, 0.35)], breath: 0.25)
        }
        bufs["yip"] = level([yip(780), silence(0.07), yip(860)])
        // a red panda's twitter: four soft notes, stepping down
        var run: [AVAudioPCMBuffer] = []
        for (step, gain) in [(0.0, 0.7), (1.0, 0.8), (2.0, 0.9), (3.0, 0.7)] {
            run.append(note(0.075, 1050 - 40 * step, 1350 - 60 * step, 850 - 30 * step, [1, 0.12, 0.04], gain: gain))
            run.append(silence(0.045))
        }
        bufs["twitter"] = level(run)
        // and its huff when it's cross
        func huff(_ dur: Double, _ f: Double) -> AVAudioPCMBuffer {
            throat(dur, { _, p in f * (1.1 - 0.3 * p) }, swell(0.015, 0.7), [(700, 260, 1), (1500, 350, 0.7)], breath: 1.6)
        }
        bufs["huff"] = level([huff(0.14, 210), silence(0.06), huff(0.2, 190)])
        // the bat: three quick, soft chirrups; the rat: eep eep
        run = []
        for f in [1700.0, 1950, 1800] {
            run.append(note(0.05, f, f * 1.3, f * 0.95, [1, 0.18, 0.05]))
            run.append(silence(0.03))
        }
        bufs["chitter"] = level(run)
        bufs["squeak"] = level([note(0.06, 1500, 2000, 1700, [1, 0.12]), silence(0.05), note(0.09, 1550, 2250, 1750, [1, 0.12])])
        // sharks have no voice at all, so it blows bubbles
        func bubble(_ f: Double, _ dur: Double) -> AVAudioPCMBuffer {
            var ph = 0.0
            return make(dur) { t, p in
                ph += f * (1 + 1.1 * pow(p, 1.5)) / 44100
                let x = sin(tau * ph) + 0.12 * sin(2 * tau * ph), fade = min(1, t / 0.004) * min(1, (1 - p) / 0.15)
                return x * fade * exp(-4 * p)
            }
        }
        bufs["blub"] = level([bubble(300, 0.11), silence(0.02), bubble(390, 0.09), silence(0.015), bubble(520, 0.08)])
        // a tortoise: a low "hm?", and a long breath out when it pulls in
        bufs["mm"] = level([throat(0.28, { _, p in 230 + 90 * p * p }, swell(0.04, 0.3), [(330, 110, 1), (1000, 220, 0.25)], breath: 0.06)])
        bufs["sigh"] = level([throat(0.5, { _, _ in 0 }, swell(0.05, 0.75), [(1300, 700, 1), (3200, 900, 0.6)], breath: 1)], to: 0.05)
        // the parrot: a wolf-whistle
        bufs["whistle"] = level([note(0.16, 1300, 1900, 2500, [1, 0.06]), silence(0.04), note(0.24, 2500, 2300, 1400, [1, 0.06])])
    }

    /// A voice: a buzz (and some breath) ringing through a mouth, whose shape is a few resonances (pitch, width, strength).
    private func throat(_ dur: Double, _ pitch: (Double, Double) -> Double, _ amp: (Double, Double) -> Double,
                        _ mouth: [(f: Double, width: Double, gain: Double)], breath: Double, rasp: Double = 0, raspRate: Double = 62) -> AVAudioPCMBuffer {
        let tau = 2 * Double.pi, open = 0.35
        let k = mouth.map { m -> (a: Double, b: Double, g: Double) in
            let r = exp(-Double.pi * m.width / 44100)
            return (2 * r * cos(tau * m.f / 44100), -r * r, (1 - r) * m.gain * 2)
        }
        var ring = [(Double, Double)](repeating: (0, 0), count: mouth.count)
        var ph = 0.0
        return make(dur) { t, p in
            ph += pitch(t, p) / 44100
            ph -= floor(ph)
            let x = (ph < open ? 1 - cos(tau * ph / open) : 0) - open + breath * Double.random(in: -1...1)
            var y = 0.0
            for i in k.indices {
                let v = x * k[i].g + k[i].a * ring[i].0 + k[i].b * ring[i].1
                ring[i] = (v, ring[i].0)
                y += v
            }
            return y * (1 - rasp * (0.5 + 0.5 * sin(tau * raspRate * t))) * amp(t, p)
        }
    }

    /// One whistled note, gliding from a past b to c.
    private func note(_ dur: Double, _ a: Double, _ b: Double, _ c: Double, _ overtones: [Double] = [1, 0.25, 0.1],
                      gain: Double = 1) -> AVAudioPCMBuffer {
        let tau = 2 * Double.pi
        var ph = 0.0
        return make(dur) { _, p in
            ph += (a * (1 - p) * (1 - p) + 2 * b * p * (1 - p) + c * p * p) / 44100
            var x = 0.0
            for (i, h) in overtones.enumerated() { x += h * sin(tau * ph * Double(i + 1)) }
            return x * pow(max(0, sin(Double.pi * p)), 0.8) * gain
        }
    }

    /// Joined up and set to one loudness (measured over the loudest 50 ms), so no pet is louder than the others.
    private func level(_ parts: [AVAudioPCMBuffer], to target: Double = 0.09) -> AVAudioPCMBuffer {
        let b = concat(parts), d = b.floatChannelData![0], n = Int(b.frameLength), w = min(n, 2205)
        var sum = 0.0, top = 0.0, peak = 0.0
        for i in 0..<n {
            sum += Double(d[i] * d[i])
            if i >= w { sum -= Double(d[i - w] * d[i - w]) }
            if i >= w - 1 { top = max(top, sum) }
            peak = max(peak, Double(abs(d[i])))
        }
        guard top > 0, peak > 0 else { return b }
        let g = Float(min(target / (top / Double(w)).squareRoot(), 0.42 / peak))
        for i in 0..<n { d[i] *= g }
        return b
    }

    private func make(_ dur: Double, _ f: (Double, Double) -> Double) -> AVAudioPCMBuffer {
        let n = AVAudioFrameCount(dur * 44100)
        let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n)!
        b.frameLength = n
        let d = b.floatChannelData![0]
        for i in 0..<Int(n) {
            let t = Double(i) / 44100
            d[i] = Float(f(t, t / dur))
        }
        return b
    }

    private func tone(_ f: Double, _ dur: Double) -> AVAudioPCMBuffer {
        make(dur) { t, p in sin(2 * Double.pi * f * t) * exp(-p * 3) * 0.2 }
    }

    private func silence(_ dur: Double) -> AVAudioPCMBuffer { make(dur) { _, _ in 0 } }

    private func concat(_ parts: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer {
        let total = parts.reduce(0) { $0 + $1.frameLength }
        let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: total)!
        b.frameLength = total
        var off = 0
        for p in parts {
            for i in 0..<Int(p.frameLength) { b.floatChannelData![0][off + i] = p.floatChannelData![0][i] }
            off += Int(p.frameLength)
        }
        return b
    }

    func play(_ name: String) {
        let kind = Self.category[name] ?? "toys"
        let vol = volumes[kind] ?? 1
        guard enabled, vol > 0.01, let b = bufs[name] else { return }
        // sounds wait their turn; a voice that would come out late is left out instead
        let start = max(CACurrentMediaTime(), busyUntil)
        if kind == "voice" && start - CACurrentMediaTime() > 0.4 { return }
        player.volume = Float(vol)
        guard player.engine === engine else { return }
        // The engine only runs while something plays, so it never keeps the Mac awake.
        if !engine.isRunning {
            let now = CACurrentMediaTime()
            guard now - failedAt > 5 else { return }                      // the sound system was stuck a moment ago
            let out = engine.outputNode.outputFormat(forBus: 0)
            guard out.sampleRate > 0, out.channelCount > 0 else { failedAt = now; return }
            do { try engine.start() } catch { failedAt = now; return }
        }
        busyUntil = start + Double(b.frameLength) / 44100
        player.scheduleBuffer(b, at: nil, options: [], completionHandler: nil)
        playWhenFlowing(10)
        stopWork?.cancel()
        let w = DispatchWorkItem { [weak self] in
            self?.player.stop()
            self?.engine.stop()
        }
        stopWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: w)
    }

    /// The player is only started once sound is really flowing out: when the sound system is stuck, macOS says the
    /// engine is running but never asks it for audio, and starting the player then crashes the app (an error Swift
    /// can't catch). So it waits up to 0.2 s for the output to start, and otherwise gives up and stays quiet.
    private func playWhenFlowing(_ tries: Int) {
        guard engine.isRunning, !player.isPlaying else { return }
        if engine.outputNode.lastRenderTime?.isSampleTimeValid == true { player.play(); return }
        guard tries > 0 else {
            failedAt = CACurrentMediaTime()
            stopWork?.cancel()
            player.stop(); engine.stop()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { [weak self] in self?.playWhenFlowing(tries - 1) }
    }
}
