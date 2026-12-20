// Snow at Eight · Original cue for Jane's six-second message.
// Four bars of 6/8. All instruments are synthesized here. No recorded samples.
import Foundation
import AVFoundation

let rate = 48_000
let frames = rate * 6
let tau = Double.pi * 2
var left = [Double](repeating: 0, count: frames)
var right = left
var seed: UInt64 = 24122026
func randomUnit() -> Double {
    seed = seed &* 6364136223846793005 &+ 1442695040888963407
    return Double(seed >> 32) / 4294967296.0
}
func note(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }
func mix(_ time: Double, _ length: Double, _ pan: Double, _ level: Double, tone: (Double) -> Double) {
    let a = Int(time * Double(rate))
    let l = min(frames - a, Int(length * Double(rate)))
    let lp = level * sqrt(1 - pan), rp = level * sqrt(1 + pan)
    for i in 0..<l {
        let x = tone(Double(i) / Double(rate)) * min(1, Double(l - i) / 640)
        left[a+i] += lp*x
        right[a+i] += rp*x
    }
}
func bell(_ at: Double, _ midi: Int, _ v: Double, _ pan: Double) {
    let w = tau * note(midi)
    mix(at, 2.45, pan, v) { t in
        let p = w*t
        let core = (sin(p) + 0.21*sin(p*1.0019)) * exp(-4.4*t)
        let chime = 0.30*sin(2.003*p)*exp(-6*t) + 0.17*sin(3.018*p)*exp(-12*t)
        let tip = (0.13*sin(5.43*p) + 0.075*sin(7.14*p))*exp(-24*t)
        return (1-exp(-780*t))*(core+chime+tip)
    }
}
func pluck(_ at: Double, _ midi: Int, _ v: Double, _ pan: Double) {
    let w = tau * note(midi)
    mix(at, 1.15, pan, v) { t in
        let p = w*t + 0.028*sin(29*t)
        let upper = 0.45*sin(2*p) + 0.20*sin(p*3.003) + 0.095*sin(4*p)
        return (1-exp(-245*t))*(sin(p)+upper*exp(-7*t))*exp(-6.3*t)
    }
}
func strings(_ at: Double, _ chord: [Int], _ duration: Double) {
    for (i,key) in chord.enumerated() {
        let w = tau*note(key)
        for side in [-1.0,1.0] {
            let detune = 1 + side*(0.0014+randomUnit()*0.0012)
            let phase = randomUnit()*tau
            mix(at, duration + 0.46, side*0.49, 0.066) { t in
                let p = w*detune*t+0.052*sin(31*t+phase)+phase
                let env = (1-exp(-13*t))*exp(-7*max(0,t-duration))
                return env*(sin(p)+0.26*sin(2*p)+0.11*sin(3*p)+0.05*sin(4*p))/(1+0.16*Double(i))
            }
        }
    }
}
func sleigh(_ at: Double, _ volume: Double, _ pan: Double) {
    for _ in 0..<13 {
        let w = tau*(3150 + 6200*randomUnit())
        let dt = 0.026*randomUnit()
        let d = 13+25*randomUnit()
        mix(at + dt, 0.35, pan+randomUnit()*0.27, 0.0105*volume) { t in
            (1-exp(-2400*t))*exp(-d*t)*(sin(w*t)+0.36*sin(1.502*w*t))
        }
    }
}
// Harp and string voicings. The last two beats let the bells ring out.
let harmony: [(Double, [Int], Double)] = [
    (0,[50,57,62,66],1.27), (1.5,[47,54,62,69],1.24),
    (3,[43,55,59,62],0.56), (3.75,[45,55,61,64],0.57), (4.5,[38,57,62,66,71],0.94)
]
for (t, chord, len) in harmony {
    strings(t, chord, len)
    pluck(t+0.025,chord[0],0.49,-0.05)
    for (i, key) in chord.dropFirst().enumerated() {
        pluck(t+0.258+Double(i)*0.014,key,0.12,0.18)
    }
    if len>1 {
        pluck(t+0.761,chord[1],0.31,0.15)
        pluck(t+1.013,chord[2]+12,0.103,-0.32)
        pluck(t+1.249,chord[3],0.136,0.29)
    }
}
let tune: [(Double,Int,Double)] = [
    (0,69,0.36),(1,74,0.46),(2,78,0.42),(3,81,0.51),(4.5,78,0.32),(5,76,0.33),
    (6,74,0.47),(7,71,0.36),(8,73,0.34),(9,74,0.4),(10,78,0.43),(11,81,0.32),
    (12,83,0.43),(13.5,81,0.32),(14,79,0.34),(15,76,0.4),(16,73,0.35),(17,69,0.25),
    (18,74,0.51)
]
for (index,n) in tune.enumerated() {
    let t = 0.039 + n.0*0.25 + 0.004*randomUnit()
    bell(t,n.1,n.2,index.isMultiple(of:2) ? -0.15 : 0.12)
    if n.0 == 3 || n.0 == 9 || n.0 == 12 { bell(t+0.011,n.1+12,0.078,0.43) }
}
for (i,midi) in [78,81,86].enumerated() {
    bell(4.608 + 0.111*Double(i),midi,0.145-Double(i)*0.023,Double(i)*0.34-0.31)
}
for beat in 0..<6 {
    let t = Double(beat)*0.75
    sleigh(t+0.016,0.86,-0.63)
    sleigh(t+0.496,0.48,0.46)
    if beat%2==1 { sleigh(t+0.627,0.33,0.14) }
}
sleigh(4.525,0.92,0.34)
// Reflections and the short natural decay at the loop boundary.
for (delay, level) in [(1576,0.087),(2781,0.07),(4663,0.046),(8319,0.033),(13091,0.018)] {
    for i in delay..<frames {
        left[i] += right[i-delay]*level
        right[i] += left[max(0,i-delay-41)]*level
    }
}
let format = AVAudioFormat(standardFormatWithSampleRate:Double(rate),channels:2)!
let buffer = AVAudioPCMBuffer(pcmFormat:format,frameCapacity:AVAudioFrameCount(frames))!
buffer.frameLength = buffer.frameCapacity
let peak = max(left.map(abs).max()!,right.map(abs).max()!)
for i in 0..<frames {
    let fade = min(1,Double(frames-i)/13920)
    let gain = 0.90*fade*fade*(3-2*fade)/tanh(1.55)
    buffer.floatChannelData![0][i] = Float(gain*tanh(1.55*left[i]/peak))
    buffer.floatChannelData![1][i] = Float(gain*tanh(1.55*right[i]/peak))
}
guard CommandLine.arguments.count == 2 else { fatalError("Provide a new .wav file path.") }
let url=URL(fileURLWithPath:CommandLine.arguments[1])
guard !FileManager.default.fileExists(atPath:url.path) else {fatalError("Choose a new file.")}
let file = try AVAudioFile(forWriting:url,settings:[AVFormatIDKey:kAudioFormatLinearPCM,
    AVSampleRateKey:Double(rate),AVNumberOfChannelsKey:2,AVLinearPCMBitDepthKey:16,
    AVLinearPCMIsFloatKey:false,AVLinearPCMIsBigEndianKey:false,AVLinearPCMIsNonInterleaved:false])
try file.write(from:buffer)
file.close()

