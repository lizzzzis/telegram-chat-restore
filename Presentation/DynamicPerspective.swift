// Dynamic presentation. Both camera feeds share a single retimed playback clock.
// Input is the original pair of simulator MP4s plus their Jane.txt and Alice.txt cue logs.
import AVFoundation
import CoreImage
import SwiftUI
import AppKit

let args=CommandLine.arguments
// Version 04 keeps the plane upright except at send and restore actions.
// Without the flag this renderer also reproduces version 03.
let buttonsOnly=args.contains("--buttons-only")
let root=URL(fileURLWithPath:args[1],isDirectory:true)
let side=args.count>3 ? Int(args[3])! : 1440
let frame=CGRect(x:0,y:0,width:side,height:side)
let space=CGColorSpace(name:CGColorSpace.sRGB)!
let ci=CIContext(options:[.cacheIntermediates:false,.workingColorSpace:space])
func smooth(_ x:Double)->Double {
    let v=min(1,max(0,x))
    return v*v*v*(10+v*(-15+v*6))
}
func color(_ n:Int,_ alpha:Double=1)->CGColor {
    CGColor(colorSpace:space,components:[CGFloat(n>>16)/255,CGFloat((n>>8)&255)/255,CGFloat(n&255)/255,alpha])!
}
func drawing(_ w:Int,_ h:Int,_ block:(CGContext)->Void)->CIImage {
    let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,space:space,
        bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    block(ctx)
    return CIImage(cgImage:ctx.makeImage()!)
}
func gradient(_ colors:[Int],_ stops:[CGFloat]? = nil)->CGGradient {
    CGGradient(colorsSpace:space,colors:colors.map{ color($0) } as CFArray, locations:stops)!
}
func surround(_ dark:Bool)->CIImage {
    drawing(side,side) { ctx in
        let colors = dark
            ? [0x040B20,0x102955,0x235388,0x7EA4CA]
            : [0x98C9F7,0xBDDEFF,0xDDEEFF,0xF4F4FF]
        ctx.drawLinearGradient(gradient(colors,[0,0.31,0.66,1]),start:CGPoint(x:frame.midX,y:frame.maxY),end:CGPoint(x:frame.midX,y:0),options:[])
        let tint = dark ? 0x67C2FF : 0xFAFEFF
        let glow=CGGradient(colorsSpace:space,colors:[color(tint,dark ? 0.23 : 0.36),color(tint,0)] as CFArray,locations:nil)!
        let center=CGPoint(x:frame.width*(dark ? 0.21:0.73),y:frame.height*0.25)
        ctx.drawRadialGradient(glow,startCenter:center,startRadius:0,endCenter:center,endRadius:frame.width*0.81,options:[])
    }
}
let night=surround(true),day=surround(false)
let screen=CGRect(x:0,y:0,width:1206,height:2622)
let inset=210
func silhouette(_ offset:CGFloat)->CGPath {
    RoundedRectangle(cornerRadius:186+offset,style:.continuous).path(in:screen.insetBy(dx:-offset,dy:-offset)).cgPath
}
let mask=drawing(1206,2622) { c in
    c.addPath(silhouette(0))
    c.setFillColor(color(0xffffff))
    c.fillPath()
}
func hardware(_ dark:Bool)->CIImage {
    let w=1206+2*inset,h=2622+2*inset
    return drawing(w,h) { c in
        c.translateBy(x:CGFloat(inset),y:CGFloat(inset))
        let graphite=[0x33394E,0xAAAFBF,0x232634,0x71798A,0x191C28,0x979DAF,0x313344]
        let silver=[0x818FA4,0xFFFFFF,0xB0BDC9,0xFAFAFE,0xA2AAB6,0xFFFFFF,0x9EAEBA]
        let steel=gradient(dark ? graphite:silver,[0,0.09,0.22,0.46,0.73,0.92,1])
        func shell(_ pad:CGFloat,_ fill:CGColor) {
            c.addPath(silhouette(pad)); c.setFillColor(fill); c.fillPath()
        }
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-33),blur:84,color:color(0x01081E,0.52))
        shell(32,color(0x0C1420))
        c.restoreGState()
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-9),blur:15,color:color(0x061126,0.38))
        shell(31,color(0x0C1420))
        c.restoreGState()
        for (x,y,len) in [(-44,2041,106),(-44,1794,198),(-44,1550,198),(1235,1642,324)] {
            c.saveGState()
            let button=CGRect(x:x,y:y,width:15,height:len)
            c.addPath(CGPath(roundedRect:button,cornerWidth:7,cornerHeight:7,transform:nil))
            c.clip()
            c.drawLinearGradient(steel,start:CGPoint(x:button.minX,y:0),end:CGPoint(x:button.maxX,y:0),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
            c.restoreGState()
        }
        c.saveGState()
        c.addPath(silhouette(33)); c.clip()
        c.drawLinearGradient(steel,start:CGPoint(x:55,y:2670),end:CGPoint(x:1170,y:-30),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        c.restoreGState()
        shell(31,color(dark ? 0x484E62:0xDFE6EF))
        c.saveGState()
        c.addPath(silhouette(29)); c.clip()
        c.drawLinearGradient(steel,start:CGPoint(x:1220,y:2620),end:CGPoint(x:12,y:-30),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        c.restoreGState()
        shell(23,color(0x1C1D22))
        shell(20,color(0x030305))
        shell(1,color(0x060609))
    }.transformed(by:CGAffineTransform(translationX:-CGFloat(inset),y:-CGFloat(inset)))
}

// The iOS 27.2 Simulator burns the translucent Home indicator into Jane's
// recording even when automatic hiding is requested. Correct only its 144 x 5 pt
// footprint in the bottom safe area of a 402 x 874 pt @3x capture.
func withoutHomeIndicator(_ display: CIImage) -> CIImage {
    let area = CGRect(x: 387, y: 24, width: 432, height: 15)
    let margin = 12
    let sample = area.insetBy(dx: -CGFloat(margin), dy: -5)
    let width = Int(area.width), stride = 4 * Int(sample.width)
    var rgba = [UInt8](repeating: 0, count: stride * Int(sample.height))
    ci.render(display, toBitmap: &rgba, rowBytes: stride, bounds: sample, format: .RGBA8, colorSpace: space)
    let src = rgba
    func pixel(_ x: Int, _ y: Int, _ c: Int = 1) -> Int { Int(src[y * stride + (x + margin) * 4 + c]) }
    // Estimate the underlying tones from the two untouched edges. Preserve
    // lettering and wallpaper detail by normalizing the contrast on each row.
    func levels(_ y: Int, _ c: Int) -> [Int] {
        (8..<(width - 8)).map { pixel($0, y, c) }.sorted()
    }
    let top = (0...2).map { levels(2, $0) }, bottom = (0...2).map { levels(22, $0) }
    let surface = max(top[1][65], bottom[1][65]) > 25
    let ink = !surface && max(top[1][390], bottom[1][390]) > 104
    let contrast = levels(12, 1)[65] - (top[1][65] + bottom[1][65]) / 2
    guard contrast > 7 || ink || surface else { return display }
    // Keys move through the safe area while the keyboard opens. Sample them
    // vertically. Read the bottom edge of the confirmation sheet horizontally.
    let keyboard = surface && max(top[1][390], bottom[1][390]) > 54
    // Follow the darker falloff in the wallpaper across the phone.
    let wallpaper = (0...2).map { channel in
        (0..<9).map { zone in
            let i = zone * 48
            let row = (i..<(i + 48)).map { pixel($0, 2, channel) }
            let other = (i..<(i + 48)).map { pixel($0, 22, channel) }
            return Double((row + other).sorted()[32])
        }
    }
    for y in 5..<20 {
        let row = levels(y, 1)
        let fraction = Double(y - 4) / 16
        let strength = max(0.0, 7.5 - sqrt(max(0, 56.25 - pow(Double(y - 12), 2))))
        let gain = ink ? 146.0 / Double(max(35, row[395] - row[115])) : 2.65
        let paper = (0...2).map { (pixel(-8, y, $0) + pixel(width + 8, y, $0)) / 2 }
        for x in 0..<width {
            let edge = min(x, width - x - 1)
            let coverage = min(1.0, max(0, 1.65 + Double(edge) - strength))
            if coverage == 0 { continue }
            let local = min(width - 21, max(20, x))
            let base = surface || ink ? row[115] : (local-20...local+20).map { pixel($0, y) }.sorted()[12]
            let detail = Double(max(0, pixel(x, y) - base - 1)) * gain
            for c in 0..<3 {
                let above = keyboard ? pixel(x, 4, c) : top[c][80]
                let below = keyboard ? pixel(x, 20, c) : bottom[c][80]
                let background = keyboard && abs(above - below) > 85
                    ? Double(min(above, below))
                    : Double(above) + fraction * Double(below - above)
                let weight = ink ? 1.0 : [0.64, 1.0, 1.75][c]
                let tone = ink ? background : wallpaper[c][x / 48]
                let corrected = surface ? (keyboard ? background : Double(paper[c])) : tone + weight * detail
                let v = corrected * coverage + Double(pixel(x, y, c)) * (1 - coverage)
                rgba[y * stride + (x + margin) * 4 + c] = UInt8(clamping: Int(v.rounded()))
            }
        }
    }
    let strip = CIImage(bitmapData: Data(rgba), bytesPerRow: stride, size: sample.size,
                        format: .RGBA8, colorSpace: space)
        .transformed(by: CGAffineTransform(translationX: sample.minX, y: sample.minY))
    // Include a few unchanged pixels beyond the correction. The perspective
    // transform then samples a clean edge even at fractional coordinates.
    return strip.cropped(to: area.insetBy(dx: -3, dy: -3)).composited(over: display)
}

final class Phone {
    let hideHomeIndicator: Bool
    let reader:AVAssetReader
    let output:AVAssetReaderTrackOutput
    var next:CMSampleBuffer?
    var image:CIImage?
    let shell:CIImage
    let cues:[String:Double]
    let duration:Double
    var count=0
    init(_ name:String) throws {
        let url=root.appendingPathComponent(name+".mp4")
        let asset=AVURLAsset(url:url)
        duration=asset.duration.seconds
        let track=asset.tracks(withMediaType:.video).first!
        precondition(track.naturalSize == screen.size)
        reader=try AVAssetReader(asset:asset)
        output=AVAssetReaderTrackOutput(track:track,outputSettings:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
        output.alwaysCopiesSampleData=false
        reader.add(output)
        hideHomeIndicator = name == "Jane"
        shell=hardware(name=="Jane")
        var data=[String:Double]()
        for row in try String(contentsOf:root.appendingPathComponent(name+".txt"),encoding:.utf8).split(separator:"\n") {
            let pair=row.split(separator:" ")
            data[String(pair[1])]=Double(pair[0])!
        }
        let epoch=data["running"]! - 0.53
        cues=data.mapValues{$0-epoch}
        precondition(reader.startReading())
        next=output.copyNextSampleBuffer()
    }
    func read(_ t:Double) {
        var newest:CMSampleBuffer?
        while let f=next, image == nil && newest == nil || CMSampleBufferGetPresentationTimeStamp(f).seconds <= t {
            newest=f
            next=output.copyNextSampleBuffer()
            count+=1
        }
        if let latest=newest,let pb=CMSampleBufferGetImageBuffer(latest) {
            let recorded = CIImage(cvPixelBuffer: pb)
            let display = hideHomeIndicator ? withoutHomeIndicator(recorded) : recorded
            image=display.applyingFilter("CIBlendWithAlphaMask",parameters:[kCIInputBackgroundImageKey:shell,kCIInputMaskImageKey:mask])
                .cropped(to:shell.extent)
        }
    }
    // Pitch the display, frame and its contact shadow as a single rigid plane.
    // CI uses an upward Y axis. Near points below the center have a smaller divisor.
    func draw(_ stage:CIImage,x:Double,y:Double,width:Double,angle:Double,pitch:Double) -> CIImage {
        let scale=Double(side)/1200.0, s=width/1206*scale
        let image=self.image!
        if pitch < 0.000001 {
            let t=CGAffineTransform(translationX:x*scale,y:y*scale).rotated(by:angle).scaledBy(x:s,y:s).translatedBy(x:-603,y:-1311)
            return image.transformed(by:t).composited(over:stage).cropped(to:frame)
        }
        let lens = 2150.0
        let a=cos(angle), b=sin(angle), sn=sin(pitch), cs=cos(pitch)
        let size=width/1206
        let edge=1344.0*size
        // Compensate for the lower edge getting closer. Keep some downward
        // motion at the fingertip but preserve the border even on the tight shot.
        let rise=0.84 * edge * (cs/(1-edge*sn/lens)-1)
        func project(_ u:Double,_ v:Double) -> CIVector {
            let X=(u-603)*size,Y=(v-1311)*size
            let perspective=1/(1+Y*sn/lens)
            let x2=(X*a-Y*cs*b)*perspective
            let y2=(X*b+Y*cs*a)*perspective
            return CIVector(x:(x+x2)*scale,y:(y+rise+y2)*scale)
        }
        let r=image.extent
        return image.applyingFilter("CIPerspectiveTransform",parameters:[
            "inputTopLeft":project(r.minX,r.maxY), "inputTopRight":project(r.maxX,r.maxY),
            "inputBottomLeft":project(r.minX,r.minY), "inputBottomRight":project(r.maxX,r.minY)
        ]).composited(over:stage).cropped(to:frame)
    }
}
let j=try Phone("Jane"), a=try Phone("Alice")
let originalLength=max(j.duration,a.duration)
precondition(abs(j.duration-a.duration)<0.40)
func jTime(_ key:String)->Double { j.cues[key]! }
func aTime(_ key:String)->Double { a.cues[key]! }

// Each window specifies original media time. Integrate the reciprocal speed
// smoothly at the edges, then invert once per output frame. The two originals
// always advance together. The capture already contains the real touches.
struct Ramp {
    let a:Double, b:Double, speed:Double, fade:Double
    init(_ a:Double, _ b:Double, _ speed:Double, _ fade:Double) {
        precondition(b-a > 2*fade && speed > 1)
        self.a=a; self.b=b; self.speed=speed; self.fade=fade
    }
    func saved(_ t:Double)->Double {
        func integral(_ z:Double)->Double {
            if z<=0 { return 0 }
            if z>=fade {return z-0.5*fade}
            let q=z/fade
            return fade*q*q*q*(1-0.5*q)
        }
        return (1-1/speed)*(integral(t-a)-integral(t-b+fade))
    }
}
let keys = [
    Ramp(jTime("key-1")-0.61,min(jTime("key-31")+0.39,jTime("send")-0.36),2.50,0.22),
    Ramp(aTime("key-1")-0.86,min(aTime("key-12")+0.40,aTime("send")-0.36),2.20,0.23)
]
let contacts=[jTime("typing"),jTime("send"),aTime("ask"),aTime("created"),
              jTime("review"),jTime("confirmed"),aTime("typing"),aTime("send"),jTime("back")]
let ramps=(keys+contacts.map{ Ramp($0-0.35,$0+0.29,1.32,0.105) }).sorted{$0.a < $1.a}
for (prev,next) in zip(ramps,ramps.dropFirst()) {precondition(prev.b<=next.a)}
func edit(_ raw:Double)->Double {
    let result=raw-ramps.reduce(0.0){$0+$1.saved(raw)}
    return result
}
let duration=edit(originalLength)
func source(_ t:Double)->Double {
    var lo=t,hi=originalLength
    for _ in 0..<26 {
        let q=(lo+hi)*0.5
        if edit(q)<t { lo=q } else { hi=q }
    }
    return t==0 ? 0 : (lo+hi)*0.5
}
// The simulator can timestamp several frames in one burst. Keep one
// captured sample per distinct step in the opening slide, in order.
// Exclude the status bar and the tap ring when comparing the screens.
func readPush(_ hit:Double) throws -> [Double] {
    let source=AVURLAsset(url:root.appendingPathComponent("Jane.mp4"))
    let reader=try AVAssetReader(asset:source)
    let stream=AVAssetReaderTrackOutput(track:source.tracks(withMediaType:.video).first!,
        outputSettings:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
    // The test logs the tap before the simulator displays the first moving
    // frame. Allow for that latency independently of the 0.43 s animation.
    let maxStartDelay = 0.16
    let maxSlideDuration = 0.50
    reader.timeRange = CMTimeRange(
        start: CMTime(seconds: hit - 0.085, preferredTimescale: 60000),
        end: CMTime(seconds: hit + maxStartDelay + maxSlideDuration, preferredTimescale: 60000)
    )
    reader.add(stream)
    guard reader.startReading() else { return [] }
    var samples=[Double](), last=[Int]()
    var scores=[Double]()
    while let sample=stream.copyNextSampleBuffer(),let pb=CMSampleBufferGetImageBuffer(sample) {
        let time=CMSampleBufferGetPresentationTimeStamp(sample).seconds
        CVPixelBufferLockBaseAddress(pb,.readOnly)
        let plane=CVPixelBufferGetBaseAddressOfPlane(pb,0)!.assumingMemoryBound(to:UInt8.self)
        let pitch=CVPixelBufferGetBytesPerRowOfPlane(pb,0)
        var row=[Int]()
        for y in stride(from:590,to:2310,by:24) where y<1000 || y>1510 {
            for x in stride(from:20,to:1190,by:11) {row.append(Int(plane[pitch*y+x]))}
        }
        CVPixelBufferUnlockBaseAddress(pb,.readOnly)
        if last.isEmpty || time<=hit {last=row;continue}
        let energy=Double(zip(last,row).reduce(0){$0+abs($1.0-$1.1)})/Double(row.count)
        if energy>1.18 {
            samples.append(time)
            scores.append(energy)
            last=row
        }
    }
    // Validate the interval between visible steps, independent of tap latency.
    // The order and easing come from the captured UI. Only drop repeated frames.
    guard reader.status == .completed, (21...28).contains(samples.count),
          let start = samples.first, let finish = samples.last,
          start - hit <= maxStartDelay, finish - start <= maxSlideDuration,
          abs((finish - start) - Double(samples.count - 1) / 60) <= 0.080 else {
        print("Opening slide not detected reliably. Keeping the original timestamps.")
        return []
    }
    for (sample,score) in zip(samples,scores) {print("Slide",sample,score)}
    return samples
}
// Detect the caret and distinct positions of the iOS keyboard in Jane's recording.
struct KeyboardFrames {
    let caret: Double
    let rise: [Double]
    let key: Double
}
func readKeyboard(_ url: URL, hit: Double, firstKey: Double) throws -> KeyboardFrames? {
    guard firstKey > hit + 0.5 else { return nil }
    let asset = AVURLAsset(url: url)
    let reader = try AVAssetReader(asset: asset)
    let stream = AVAssetReaderTrackOutput(track: asset.tracks(withMediaType: .video)[0],
        outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    reader.timeRange = CMTimeRange(start: CMTime(seconds: hit - 0.18, preferredTimescale: 60000),
                                    end: CMTime(seconds: firstKey + 0.09, preferredTimescale: 60000))
    stream.alwaysCopiesSampleData = false
    reader.add(stream)
    guard reader.startReading() else { return nil }
    var caret: Double?
    var positions: [Double] = [], last: [Int] = []
    while let sample = stream.copyNextSampleBuffer(), let pb = CMSampleBufferGetImageBuffer(sample) {
        let t = CMSampleBufferGetPresentationTimeStamp(sample).seconds
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        let base = CVPixelBufferGetBaseAddress(pb)!.assumingMemoryBound(to: UInt8.self)
        guard CVPixelBufferGetWidth(pb) == 1206, CVPixelBufferGetHeight(pb) == 2622 else { return nil }
        let pitch = CVPixelBufferGetBytesPerRow(pb)
        // Portrait iPhone 17 Pro. Measure the vertical accent stroke at the start of the composer.
        var height = 0
        if caret == nil {
            for x in 200...275 {
                var n = 0
                for y in 2340...2520 {
                    let p = base.advanced(by: y * pitch + x * 4)
                    if Int(p[0]) > 155 && Int(p[0]) - Int(p[2]) > 105 && Int(p[0]) - Int(p[1]) > 38 { n += 1 }
                }
                height = max(n, height)
            }
        }
        var grid = [Int]()
        grid.reserveCapacity(13000)
        for y in stride(from: 1630, to: 2616, by: 6) {
            for x in stride(from: 600, to: 1120, by: 7) { grid.append(Int(base[y * pitch + 4*x + 1])) }
        }
        if last.isEmpty {last = grid; continue}
        let energy = Double(zip(grid, last).reduce(0){$0 + abs($1.0 - $1.1)}) / Double(grid.count)

        if caret == nil && height > 34 && t > hit-0.08 { caret = t }
        // The left side contains the touch ring. Measure the keyboard only on the right.
        guard energy > (positions.isEmpty ? 1.15 : 0.37) else { continue }
        last = grid
        guard let caret else { continue }
        // A distinct key pop follows the last settled position. Leave the key
        // itself and all later events on the original presentation clock.
        if let end = positions.last, t-end > 0.07 {
            guard (16...34).contains(positions.count), positions[0]-caret > 0.065,
                  abs(firstKey-t) < 0.16 else { return nil }
            return KeyboardFrames(caret: caret, rise: positions, key: t)
        }
        positions.append(t)
    }
    return nil
}

// Re-space only the idle wait and the first software-keyboard transition.
// Use real frames in capture order. Neither the caret nor the keys are drawn here.
struct FocusTiming {
    let capture: KeyboardFrames
    let keyboardFrame: Int
    let leadIn: Double
    let firstKeyFrame: Int
    private let tapFrames = 10
    var contact: Double { Double(keyboardFrame - tapFrames / 2) / 60 }

    init?(_ capture: KeyboardFrames) {
        // Simulators sometimes deliver several positions in one frame interval.
        // Sample the rise at 60 Hz. Keep the first visible motion and final position.
        let steps = capture.rise
        guard let start = steps.first, let end = steps.last,
              (0.25...0.52).contains(end - start) else { return nil }
        let count = min(24, steps.count)
        var samples = [Double]()
        for frame in 0..<count {
            let time = start + (end - start) * Double(frame) / Double(count - 1)
            let closest = steps.min { abs($0 - time) < abs($1 - time) }!
            samples.append(closest)
        }
        let key = Int(ceil(edit(capture.key) * 60))
        let rise = key - 2 - samples.count
        guard Double(rise)/60 > edit(capture.caret),
              Double(rise)/60 < edit(capture.caret) + 0.95 else { return nil }
        self.capture = KeyboardFrames(caret: capture.caret, rise: samples, key: capture.key)
        keyboardFrame = rise
        firstKeyFrame = key
        leadIn = edit(capture.caret - 0.62)
    }

    func mediaTime(_ t: Double, nominal: Double) -> Double {
        let index = Int((t * 60).rounded())
        guard t >= leadIn, index < firstKeyFrame else { return nominal }
        let touch = Double(keyboardFrame - tapFrames) / 60
        if t < touch {
            // Keep the reading pause before the touch, while the chat is still.
            return capture.caret - 0.62 + 0.18 * (t - leadIn) / (touch - leadIn)
        }
        if index < keyboardFrame {
            let progress = (t - touch) * 60 / Double(tapFrames)
            return capture.caret - 0.44 * (1 - progress)
        }
        // The first moving frame already contains the native insertion point.
        let step = min(index - keyboardFrame, capture.rise.count - 1)
        return capture.rise[step] + 0.00001
    }
}
let focusTiming = (try? readKeyboard(root.appendingPathComponent("Jane.mp4"),
                                      hit: jTime("typing"), firstKey: jTime("key-1"))).flatMap(FocusTiming.init)
if let timing = focusTiming {
    print("Jane focus frames",timing.contact,timing.keyboardFrame,timing.firstKeyFrame,
          "steps",timing.capture.rise.count,"raw",timing.capture.caret,timing.capture.rise[0])
}

let push=try readPush(jTime("open"))
let firstPush = Int((edit(push.first ?? 0) * 60).rounded())
if !push.isEmpty {
    print("Opening slide at 60 fps", firstPush, firstPush + push.count - 1, "steps", push.count)
}
func paced(_ t:Double)->Double {
    let baseTime=source(t)
    let nominal=focusTiming?.mediaTime(t, nominal:baseTime) ?? baseTime
    guard !push.isEmpty else {return nominal}
    let index=Int((t*60.0).rounded())-firstPush
    if index<0 {return nominal}
    if index<push.count {return push[index]+0.00001}
    return max(nominal,push.last!+0.00001)
}
let jc=j.cues.mapValues{edit($0)}, ac=a.cues.mapValues{edit($0)}
func jane(_ key:String)->Double {jc[key]!}
func alice(_ key:String)->Double {ac[key]!}
let crossings=[jane("blur")+0.91,alice("created")+1.23,jane("receipt")+0.82,alice("blur")+0.88]
for (index,t) in crossings.enumerated(){print("Both",index+1,t)}
print("Duration",duration,"Original",originalLength)
for (name,cues) in [("Jane",jc),("Alice",ac)] {
    for s in cues.sorted(by:{$0.value<$1.value}) where !s.key.hasPrefix("pair-") {print(name,s.key,s.value)}
}
for i in keys {print("Typing",i.speed,i.a,i.b,edit(i.a),edit(i.b))}

func shot(_ t:Double)->CIImage {
    let media=paced(t)
    j.read(media)
    a.read(media)
    // Each move sweeps past a shared two-phone composition. The leading
    // and trailing edges have different acceleration without a hard stop.
    var first=0.0,second=0.0,lean=0.0,lift=0.0
    for (i,cross) in crossings.enumerated() {
        let q=(t-cross)/1.12+0.5
        let sign:Double = (i%2 == 0 ? 1 : -1)
        let whole=smooth(q)
        let lead=0.86*smooth(q/0.55)+0.14*whole
        let trail=0.86*smooth((q-0.45)/0.55)+0.14*whole
        if sign>0 {first+=lead;second+=trail} else {first-=trail;second-=lead}
        if q>0 && q<1 {
            let wave=sin(Double.pi*q)
            if !buttonsOnly { lean=sign*0.044*sin(2*Double.pi*q)*wave }
            lift=13*wave*wave
        }
    }
    let x=max(0.0,min(1.0,0.5*(first+second)))
    let together=first-second
    let base:CIImage
    if x < 0.00001 {base=night}
    else if x>0.99999 {base=day}
    else {base=night.applyingFilter("CIDissolveTransition",parameters:["inputTargetImage":day,"inputTime":x])}
    let jw=600-283*first-708*second
    let aw=1591-708*first-283*second
    func pulse(_ hit:Double)->Double {
        let relative=t-hit
        if relative < -0.245 || relative > 0.39 {return 0}
        let press=smooth((relative+0.245)/0.222)
        let release=smooth((relative+0.023)/0.34)
        return press*(1-release)
    }
    func focus(_ start:Double,_ end:Double,_ attack:Double,_ release:Double)->Double {
        let q=(t-start)/attack
        // Ease past the destination by 3.5 percent, then settle.
        let inMove = smooth(q/0.78)*1.035 - 0.035*smooth((q-0.69)/0.31)
        return inMove*(1-smooth((t-end)/release))
    }
    let list=focus(0.39,jane("open")+0.070,0.72,0.755)
    let touch=focusTiming?.contact ?? jane("typing")
    let jTyping=focus(touch-0.65,jane("blur")-0.45,0.62,0.54)
    let jReview=focus(jane("incoming")-0.28,jane("confirmed")+0.17,0.63,0.58)
    let jThank=focus(jane("received-thanks")-0.23,jane("back")-0.75,0.43,0.46)
    let aBanner=focus(alice("banner")-0.55,alice("ask")-0.012,0.56,0.55)
    let aRequest=focus(alice("ask")+0.04,alice("created")+0.05,0.64,0.50)
    let aTyping=focus(alice("typing")-0.63,alice("blur")-0.42,0.61,0.54)
    let aParticles=focus(alice("dust")-0.50,alice("restore")+0.05,0.81,0.61)
    func present(_ phone:Phone, _ under:CIImage,_ center:Double,_ dark:Bool)->CIImage {
        if center < -364 || center>1564 {return under}
        let top,bottom,breath:Double
        if dark {
            top=0.57*list+0.24*pulse(jane("back"))
            bottom=0.37*jTyping+0.48*jReview+0.21*jThank
            breath=0.0
        } else {
            top=0.57*aBanner
            bottom=0.43*aRequest+0.39*aTyping
            breath=0.060*aParticles
        }
        let z=top+bottom+breath
        var width=504-52*together+504*z
        var cx=center,cy=600+lift+bottom*572-top*600
        // A fingertip press has a short approach and a more gradual return.
        // Keep the focus move and touch feedback independent of the pitch.
        var pitch=0.0
        func hit(_ time:Double,_ px:Double,_ py:Double,_ amplitude:Double,_ radians:Double, button:Bool = false) {
            let rel=t-time
            let ease=smooth((rel+0.295)/0.353)*(1-smooth((rel-0.058)/0.515))
            if button || !buttonsOnly { pitch+=radians*ease }
            let k=pulse(time)*amplitude
            guard k>0.00001 else{return}
            cx-=(px-0.5)*width*k
            cy-=(0.5-py)*width*(2622.0/1206.0)*k
            width*=1+k
        }
        if dark {
            hit(jane("open"),0.50,0.49,0.038,0.038)
            hit(touch,0.51,0.934,0.027,0.155)
            hit(jane("send"),0.93,0.628,0.043,0.213,button:true)
            hit(jane("review"),0.50,0.834,0.039,0.217,button:true)
            hit(jane("confirmed"),0.50,0.833,0.035,0.239,button:true)
            hit(jane("back"),0.074,0.09,0.040,0.042)
        } else {
            hit(alice("ask"),0.50,0.153,0.056,0.060)
            hit(alice("created"),0.50,0.86,0.038,0.239,button:true)
            hit(alice("typing"),0.51,0.937,0.028,0.155)
            hit(alice("send"),0.93,0.628,0.043,0.213,button:true)
        }
        if buttonsOnly && pitch>0.000001 { print("Pitch",dark ? "Jane" : "Alice",Int((t*60).rounded()),pitch) }
        return phone.draw(under,x:cx,y:cy,width:width,angle:lean,pitch:pitch)
    }
    return present(a,present(j,base,jw,true),aw,false)
}
let writer=try AVAssetWriter(outputURL:URL(fileURLWithPath:args[2]),fileType:.mp4)
let colorSettings:[String:Any]=[AVVideoColorPrimariesKey:AVVideoColorPrimaries_ITU_R_709_2,AVVideoTransferFunctionKey:AVVideoTransferFunction_ITU_R_709_2,AVVideoYCbCrMatrixKey:AVVideoYCbCrMatrix_ITU_R_709_2]
// Keep the square frame and use HEVC for the full-resolution presentation.
let is4K = side == 3840
var compression: [String: Any] = [
    AVVideoAverageBitRateKey: is4K ? 59_000_000 : 15_750_000,
    AVVideoExpectedSourceFrameRateKey: 60,
    AVVideoMaxKeyFrameIntervalKey: 120
]
if !is4K { compression[AVVideoProfileLevelKey] = AVVideoProfileLevelH264HighAutoLevel }
let settings: [String: Any] = [
    AVVideoCodecKey: is4K ? AVVideoCodecType.hevc : AVVideoCodecType.h264,
    AVVideoWidthKey: side, AVVideoHeightKey: side,
    AVVideoColorPropertiesKey: colorSettings,
    AVVideoCompressionPropertiesKey: compression
]
let input=AVAssetWriterInput(mediaType:.video,outputSettings:settings)
let adapter=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:[
    kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:side,
    kCVPixelBufferHeightKey as String:side,kCVPixelBufferMetalCompatibilityKey as String:true,
    kCVPixelBufferIOSurfacePropertiesKey as String:[:]])
writer.add(input)
precondition(writer.startWriting())
writer.startSession(atSourceTime:.zero)
let frames=Int(ceil(duration*60.0))
var priorSample = -1.0
for index in 0..<frames {
    let current = paced(Double(index)/60.0)
    precondition(current >= priorSample, "Source clock moved backward")
    priorSample = current
}
for i in 0..<frames {
    autoreleasepool {
        let t=Double(i)/60
        let image=shot(t)
        while !input.isReadyForMoreMediaData {
            if writer.status == .failed { fatalError(writer.error!.localizedDescription) }
            Thread.sleep(forTimeInterval:0.003)
        }
        var storage:CVPixelBuffer?
        precondition(CVPixelBufferPoolCreatePixelBuffer(nil,adapter.pixelBufferPool!,&storage)==kCVReturnSuccess)
        ci.render(image,to:storage!,bounds:frame,colorSpace:space)
        precondition(adapter.append(storage!,withPresentationTime:CMTime(value:Int64(i),timescale:60)))
    }
    if i%600==0 {print("Frame",i);fflush(stdout)}
}
input.markAsFinished()
let gate=DispatchSemaphore(value:0)
writer.finishWriting { gate.signal() }
gate.wait()
precondition(writer.status == .completed)
print("Read",j.count,"Jane samples and",a.count,"Alice samples. Wrote",frames,"frames at 60 fps.")

