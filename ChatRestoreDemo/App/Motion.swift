import SwiftUI
import AVFAudio

@available(iOS 17, *)
extension View {
    @ViewBuilder func crGlass<S: Shape>(_ shape: S, interactive: Bool = false) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular.interactive(interactive), in: shape)
        } else {
            self.background(.thinMaterial, in: shape)
        }
    }
    @ViewBuilder func crPrimary() -> some View {
        if #available(iOS 26, *) {
            self.buttonStyle(.glassProminent).buttonBorderShape(.capsule)
        } else { self.buttonStyle(.borderedProminent).buttonBorderShape(.capsule) }
    }
    @ViewBuilder func crCircleAction() -> some View {
        if #available(iOS 26, *) {
            self.buttonStyle(.plain)
                .glassEffect(.regular.tint(Color(uiColor:UIColor { traits in
                    traits.userInterfaceStyle == .dark
                        ? UIColor(red:62.0/255,green:136.0/255,blue:247.0/255,alpha:1)
                        : UIColor.systemBlue
                })).interactive(), in:Circle())
        } else {
            self.buttonStyle(.plain).background(Color.crBlue,in:Circle())
        }
    }
    func crCard() -> some View {
        self.background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 25, style: .continuous))
    }
}

// A passive, recording-only observer. It never accepts a touch or delays
// native controls. The keyboard draws its own key previews.
@available(iOS 17, *)
struct CRContactView: UIViewRepresentable {
    final class Contact: UIView, UIGestureRecognizerDelegate {
        private weak var host: UIWindow?
        private lazy var monitor:UITapGestureRecognizer = {
            let item = UITapGestureRecognizer()
            item.delegate = self
            item.cancelsTouchesInView = false
            item.delaysTouchesBegan = false
            item.delaysTouchesEnded = false
            return item
        }()
        override func didMoveToWindow() {
            super.didMoveToWindow()
            host?.removeGestureRecognizer(monitor)
            host = window
            host?.addGestureRecognizer(monitor)
        }
        func gestureRecognizer(_ gestureRecognizer:UIGestureRecognizer,shouldReceive touch:UITouch) -> Bool {
            guard let window = host, touch.type == .direct, !UIAccessibility.isReduceMotionEnabled else { return false }
            let point = touch.location(in:window)
            guard point.y > window.safeAreaInsets.top else { return false }
            let mark = CAShapeLayer()
            mark.name = "ChatRestore.Contact"
            mark.bounds = CGRect(x:0,y:0,width:116,height:116)
            mark.position = point
            mark.path = UIBezierPath(ovalIn:CGRect(x:9,y:9,width:98,height:98)).cgPath
            // Keep the label visible even at peak contact. A bluer stroke
            // keeps the ring legible against the light wallpaper.
            let ink = traitCollection.userInterfaceStyle == .dark
                ? UIColor(red:0.79,green:0.855,blue:0.995,alpha:1)
                : UIColor(red:0.62,green:0.765,blue:1,alpha:1)
            mark.strokeColor = ink.withAlphaComponent(0.68).cgColor
            mark.fillColor = UIColor.clear.cgColor
            mark.opacity = 0
            mark.zPosition = 999
            let times:[NSNumber] = [0,0.18,0.40,0.61,0.72,1]
            func track(_ key:String,_ values:[NSNumber]) -> CAKeyframeAnimation {
                let item = CAKeyframeAnimation(keyPath:key)
                item.keyTimes = times
                item.values = values
                item.calculationMode = .cubic
                item.duration = 0.53
                return item
            }
            let group = CAAnimationGroup()
            group.animations = [track("opacity",[0,0.68,0.94,0.98,0.78,0]),
                                track("lineWidth",[8,22,25,24,16,2]),
                                track("transform.scale",[1.21,1.15,1.12,0.70,0.72,1.24])]
            group.duration = 0.53
            CATransaction.begin()
            CATransaction.setCompletionBlock { [weak mark] in mark?.removeFromSuperlayer() }
            window.layer.addSublayer(mark)
            mark.add(group,forKey:"contact")
            CATransaction.commit()
            return false
        }
    }
    func makeUIView(context:Context) -> Contact {
        let v = Contact()
        v.isUserInteractionEnabled = false
        return v
    }
    func updateUIView(_ uiView:Contact,context:Context) {}
}
@available(iOS 17, *)
extension Color {
    static let crBlue = Color(red:0.018,green:0.52,blue:0.99)
}
@available(iOS 17, *)
struct CRPhoto: View {
    var name: String
    var size: CGFloat = 49
    var body: some View {
        Group {
            if name == "orbit" {
                ZStack {
                    Color(red:0.21,green:0.22,blue:0.99)
                    ForEach(0..<3,id:\.self) { i in
                        Ellipse().stroke(.white,lineWidth:size*0.044).frame(width:size*0.76,height:size*0.3).rotationEffect(.degrees(Double(i)*60))
                    }
                }
            } else if name == "saved" {
                LinearGradient(colors:[.cyan,.crBlue],startPoint:.topLeading,endPoint:.bottomTrailing)
                    .overlay(Image(systemName:"bookmark.fill").font(.system(size:size*0.48)).foregroundStyle(.white))
            } else if name == "type" {
                Color(white:0.08).overlay(Text("Aa").font(.system(size:size*0.56,weight:.bold)).tracking(-1.5).foregroundStyle(Color(red:0.83,green:1,blue:0.22)))
            } else if name == "wave" {
                Color(red:1,green:0.32,blue:0.12).overlay {
                    HStack(spacing:size*0.03) {
                        ForEach(0..<7,id:\.self) { i in
                            Capsule().fill(.white).frame(width:size*0.07,height:size*[0.23,0.52,0.42,0.66,0.42,0.52,0.23][i])
                        }
                    }
                }
            } else if let ui = UIImage(named:"cr-"+name) {
                Image(uiImage:ui).resizable().scaledToFill()
            } else {
                Circle().fill((name == "red" ? Color.pink : Color.blue).gradient)
                    .overlay(Text(name == "red" ? "A" : name == "lina" ? "J" : String(name.prefix(1)).uppercased())
                        .font(.system(size:size*0.43,weight:.medium)).foregroundStyle(.white))
            }
        }.frame(width:size,height:size).clipShape(Circle()).accessibilityHidden(true)
    }
}
@available(iOS 17, *)
struct CRPaper: View {
    @Environment(\.colorScheme) var colors
    var body: some View {
        let night = colors == .dark
        let hues = night ? [0x020811,0x08050f,0x03070b] : [0xd4e7f2,0xe7edf5,0xd6e8ed]
        ZStack {
            LinearGradient(colors:hues.map { n in
                Color(red:Double(n >> 16)/255,green:Double(n >> 8 & 255)/255,blue:Double(n & 255)/255)
            },startPoint:.topLeading,endPoint:.bottomTrailing)
            RadialGradient(colors:[night ? Color.indigo.opacity(0.065) : Color.white.opacity(0.52),.clear],center:.bottomLeading,startRadius:5,endRadius:410)
            RadialGradient(colors:[night ? Color.teal.opacity(0.045) : Color.white.opacity(0.38),.clear],center:.topTrailing,startRadius:5,endRadius:300)
            if let glyphs = UIImage(named:"cr-doodles") {
                GeometryReader { geo in
                    Image(uiImage:glyphs).renderingMode(.template).resizable().scaledToFill()
                        .foregroundStyle(night ? Color(red:0.36,green:0.52,blue:0.85) : Color(red:0.25,green:0.50,blue:0.71))
                        .opacity(night ? 0.32 : 0.155)
                        .frame(width:geo.size.width,height:geo.size.height).clipped()
                }
            }
        }.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// A pair of independently animated speech bubbles with an inset restore symbol.
@available(iOS 17, *)
struct CRMark: View {
    var size: CGFloat = 110
    var success = false
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var epoch = Date()
    @State private var appeared = false
    var body: some View {
        TimelineView(.animation(minimumInterval:1/60,paused:reduced)) { tick in
            let t = reduced ? 0 : tick.date.timeIntervalSince(epoch)
            ZStack {
                let glow: Color = success ? .green : .cyan
                Circle().fill(RadialGradient(colors:[glow.opacity(0.48),.clear],center:.center,startRadius:3,endRadius:60)).blur(radius:7)
                ForEach(0..<9,id:\.self) { i in
                    let a = Double(i)*2.399 + t*0.11
                    let q = 0.72+0.25*sin(t*3+Double(i)*2.2)
                    Image(systemName:i%2 == 0 ? "sparkle" : "circle.fill")
                        .font(.system(size:i%2 == 0 ? 13 : 5,weight:.medium))
                        .foregroundStyle(i%3 == 0 ? Color.white : Color.cyan)
                        .opacity(q).scaleEffect(q)
                        .offset(x:cos(a)*69,y:sin(a)*49)
                }
                Image(systemName:"bubble.right.fill").resizable().scaledToFit().frame(width:83,height:78)
                    .foregroundStyle(LinearGradient(colors:[.white,Color(red:0.46,green:0.87,blue:1)],startPoint:.top,endPoint:.bottom))
                    .shadow(color:.blue.opacity(0.28),radius:7,y:3)
                    .rotationEffect(.degrees(11+3*sin(t*2))).offset(x:14,y:-12+3*sin(t*2.7))
                Image(systemName:"bubble.left.fill").resizable().scaledToFit().frame(width:86,height:82)
                    .foregroundStyle(LinearGradient(colors:success ? [.mint,.green] : [Color(red:0.23,green:0.85,blue:1),.crBlue,Color.indigo],startPoint:.topLeading,endPoint:.bottomTrailing))
                    .shadow(color:.blue.opacity(0.40),radius:7,y:6)
                    .overlay {
                        Image(systemName:success ? "checkmark" : "clock.arrow.circlepath")
                            .font(.system(size:40,weight:.bold,design:.rounded)).foregroundStyle(.white)
                            .rotationEffect(.degrees(appeared || reduced ? 0 : -60))
                            .offset(y:-6)
                    }
                    .rotationEffect(.degrees(-8+2.5*cos(t*2))).offset(x:-10,y:12-2.8*sin(t*2.7))
            }.frame(width:155,height:120).scaleEffect(size/120)
        }.frame(width:size*1.35,height:size)
         .scaleEffect(appeared || reduced ? 1 : 0.88)
         .onAppear { withAnimation(reduced ? nil : .snappy(duration:0.29)) { appeared = true } }
         .accessibilityHidden(true)
    }
}

@available(iOS 17, *)
struct CRBalloon: Shape {
    let outgoing: Bool
    let joinUp: Bool
    let joinDown: Bool
    func path(in rect:CGRect) -> Path {
        let w=rect.width, h=rect.height
        let r=min(17,h/2,w/2)
        let a=joinUp ? min(6.5,r) : r
        let b=joinDown ? min(6.5,r) : r
        var p=Path()
        p.move(to:CGPoint(x:a,y:0))
        p.addLine(to:CGPoint(x:w-r,y:0))
        p.addArc(center:CGPoint(x:w-r,y:r),radius:r,startAngle:.degrees(-90),endAngle:.zero,clockwise:false)
        p.addLine(to:CGPoint(x:w,y:h-r))
        p.addArc(center:CGPoint(x:w-r,y:h-r),radius:r,startAngle:.zero,endAngle:.degrees(90),clockwise:false)
        p.addLine(to:CGPoint(x:b,y:h))
        if joinDown {
            p.addArc(center:CGPoint(x:b,y:h-b),radius:b,startAngle:.degrees(90),endAngle:.degrees(180),clockwise:false)
        } else {
            p.addQuadCurve(to:CGPoint(x:6,y:h-2.2),control:CGPoint(x:10,y:h))
            p.addCurve(to:CGPoint(x:-5.5,y:h),control1:CGPoint(x:3.3,y:h-0.15),control2:CGPoint(x:-2.3,y:h+0.55))
            p.addCurve(to:CGPoint(x:0,y:h-14),control1:CGPoint(x:-1,y:h-3.1),control2:CGPoint(x:0,y:h-6.3))
        }
        p.addLine(to:CGPoint(x:0,y:a))
        p.addArc(center:CGPoint(x:a,y:a),radius:a,startAngle:.degrees(180),endAngle:.degrees(270),clockwise:false)
        p.closeSubpath()
        return p.applying(CGAffineTransform(a:outgoing ? -1 : 1,b:0,c:0,d:1,tx:outgoing ? rect.maxX : rect.minX,ty:rect.minY))
    }
}

@available(iOS 17, *)
struct CRReadTicks: View {
    var body: some View {
        Path { p in
            p.move(to:.init(x:0.6,y:5.2)); p.addLine(to:.init(x:3.65,y:8)); p.addLine(to:.init(x:10,y:0.8))
            p.move(to:.init(x:6.4,y:6.7)); p.addLine(to:.init(x:7.85,y:8)); p.addLine(to:.init(x:14.25,y:0.8))
        }.stroke(style:StrokeStyle(lineWidth:1.28,lineCap:.round,lineJoin:.round)).frame(width:15,height:9)
            .accessibilityHidden(true)
    }
}

@available(iOS 17, *)
struct CRBubble: View {
    let message: CRMessage
    let outgoing: Bool
    var joinUp=false
    var joinDown=false
    var revealProgress:CGFloat = 1
    @Environment(\.colorScheme) var colors
    var night: Bool { colors == .dark }
    var ink:Color { outgoing || night ? .white : Color(white:0.055) }
    var fill:Color {
        if outgoing { return night ? Color(red:0.015,green:0.606,blue:0.975) : Color(red:0.005,green:0.552,blue:0.953) }
        return night ? Color(red:0.148,green:0.143,blue:0.204) : Color(white:1)
    }
    // Reserve room on the final line, so a timestamp never consumes the
    // text column or creates a second row under a short one-line message.
    private var caption: some View {
        var line=AttributedString(message.text)
        var gap=AttributedString("\u{00a0}\u{2009}" + message.time + (outgoing ? "\u{2007}\u{2007}\u{2007}" : "\u{2009}"))
        gap.foregroundColor = Color.clear
        gap.font = Font.system(size:11.5)
        line.append(gap)
        return Text(line).font(.system(size:17)).foregroundStyle(ink)
            .multilineTextAlignment(.leading).fixedSize(horizontal:false,vertical:true)
            .accessibilityLabel(message.text)
    }
    var body: some View {
        let shape=CRBalloon(outgoing:outgoing,joinUp:joinUp,joinDown:joinDown)
        HStack(spacing:0) {
            if outgoing { Spacer(minLength:47) }
            Group {
                if let seconds = message.voiceSeconds {
                    CRWave(seconds:seconds,outgoing:outgoing) { stamp }
                        .padding(.leading,7).padding(.trailing,10).padding(.vertical,7)
                } else if let name=message.photo, let pic=UIImage(named:"cr-"+name) {
                    VStack(alignment:.leading,spacing:0) {
                        Color.clear.frame(height:148).overlay {
                            Image(uiImage:pic).resizable().scaledToFill()
                        }.clipped().clipShape(UnevenRoundedRectangle(topLeadingRadius:joinUp && !outgoing ? 5 : 16,bottomLeadingRadius:4,bottomTrailingRadius:4,topTrailingRadius:joinUp && outgoing ? 5 : 16))
                            .padding([.top,.horizontal],1.5)
                        caption.frame(maxWidth:.infinity,alignment:.leading)
                            .overlay(alignment:.bottomTrailing) { stamp.offset(y:1.5) }
                            .padding(.horizontal,10).padding(.top,5).padding(.bottom,7)
                    }.frame(maxWidth:266)
                } else {
                    caption.overlay(alignment:.bottomTrailing) { stamp.offset(y:1.5) }
                        .padding(.leading,10).padding(.trailing,9).padding(.top,5.5).padding(.bottom,7.0)
                }
            }
            .background {
                shape.fill(fill)
                    .shadow(color:.black.opacity(night ? 0.1 : 0.11),radius:0.55,y:0.55)
            }
            .modifier(CRRebuild(progress:revealProgress,depth:max(0,6-message.id),outgoing:outgoing))
            if !outgoing { Spacer(minLength:47) }
        }
        .accessibilityElement(children:.contain).accessibilityIdentifier("bubble-\(message.id)")
    }
    var stamp: some View {
        HStack(spacing:2) {
            Text(verbatim:message.time)
            if outgoing { CRReadTicks() }
        }.fixedSize().font(.system(size:11.5)).foregroundStyle(outgoing ? Color.white.opacity(0.82) : Color.secondary)
    }
}

@available(iOS 17, *)
struct CRRebuild: ViewModifier, Animatable {
    var progress:CGFloat
    let depth:Int
    let outgoing:Bool
    @Environment(\.accessibilityReduceMotion) var reduce
    var animatableData:CGFloat {
        get { progress }
        set { progress = newValue }
    }
    // One animation clock for every bubble. Only active bubbles need a
    // sampling layer. Leave the spacer and the rest of the row off the GPU.
    func body(content:Content) -> some View {
        let local = depth <= 6 ? (progress*1.91 - CGFloat(depth)*0.145)/1.04 : (progress >= 1 ? 1 : 0)
        let live = !reduce && local > 0 && local < 1 && depth <= 6 && progress < 1
        let visibility = reduce ? Double(progress) : (local > 0 ? 1.0 : 0.0)
        content.padding(25)
            .layerEffect(ShaderLibrary.chatRestoreDust(.boundingRect,.float(Float(local)),.float(outgoing ? 1 : -1)),
                         maxSampleOffset:CGSize(width:60,height:60),isEnabled:live)
            .padding(-25)
            .opacity(visibility)
    }
}

@available(iOS 17, *)
struct CRWave<Stamp:View>: View {
    let seconds:Int
    let outgoing:Bool
    @ViewBuilder var stamp:()->Stamp
    @State private var player:AVAudioPlayer?
    @State private var active = false
    @State private var elapsed = 0.0
    @Environment(\.colorScheme) var colors
    var tint:Color {
        if outgoing { return .white }
        return colors == .dark ? .cyan : .crBlue
    }
    var body: some View {
        // RMS levels for 40 equal sections of the six-second recording.
        let bars:[CGFloat] = [18,15,21,16,14,20,14,12,15,11,20,14,17,14,13,19,15,18,14,10,19,12,10,15,11,20,15,18,12,9,21,16,13,9,8,8,5,3,3,3]
        HStack(spacing:9) {
            Button {
                if player == nil, let data = NSDataAsset(name:"cr-voice")?.data {
                    player = try? AVAudioPlayer(data:data)
                }
                if let player {
                    if player.isPlaying { player.pause(); active = false }
                    else { active = player.play() }
                }
            } label: {
                Image(systemName:active ? "pause.fill" : "play.fill")
                    .font(.system(size:18,weight:.bold)).offset(x:active ? 0 : 1)
                    .foregroundStyle(outgoing ? Color(red:0.03,green:0.56,blue:0.94) : .white)
                    .frame(width:42,height:42).background(tint,in:Circle())
            }.buttonStyle(.plain)
             .accessibilityLabel(active ? "Pause" : "Play voice message")
             .accessibilityIdentifier("voice")
            VStack(alignment:.leading,spacing:0) {
                HStack(spacing:1.75) {
                    ForEach(0..<bars.count,id:\.self) { i in
                        Capsule().fill(tint.opacity(Double(i)/Double(bars.count) <= elapsed/Double(seconds) ? 1 : 0.52))
                            .frame(width:2.5,height:bars[i])
                    }
                }.frame(height:26)
                HStack {
                    Text(String(format:"0:%02d",active ? Int(elapsed) : seconds)).font(.caption.monospacedDigit()).foregroundStyle(tint)
                    Spacer()
                    stamp()
                }
            }.frame(width:169)
        }.task(id:active) {
            guard active else { return }
            while let player, player.isPlaying, !Task.isCancelled {
                elapsed = player.currentTime
                try? await Task.sleep(for:.milliseconds(75))
            }
            if !Task.isCancelled { active = false; elapsed = 0 }
        }.onDisappear { player?.stop(); active = false }
    }
}

// Press feedback never changes a label's alpha or its material.
@available(iOS 17, *)
struct CRPress: ButtonStyle {
    var scale: CGFloat = 0.966
    @Environment(\.accessibilityReduceMotion) private var reduced
    func makeBody(configuration:Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduced ? scale : 1)
            .animation(reduced ? nil : (configuration.isPressed
                ? .smooth(duration:0.085) : .snappy(duration:0.20)),value:configuration.isPressed)
    }
}

@available(iOS 17, *)
struct CRRequestSurface: View {
    @Environment(\.colorScheme) var colors
    var body: some View {
        let shape=RoundedRectangle(cornerRadius:31,style:.continuous)
        let dark=colors == .dark
        shape.fill(LinearGradient(
            colors:dark ? [Color(red:0.18,green:0.17,blue:0.25),Color(red:0.14,green:0.16,blue:0.21)]
                        : [Color(white:0.995),Color(red:0.92,green:0.95,blue:0.99)],
            startPoint:.leading,endPoint:.trailing))
            .overlay {
                shape.fill(RadialGradient(colors:[Color.cyan.opacity(dark ? 0.14 : 0.10),.clear],
                    center:UnitPoint(x:0.82,y:-0.32),startRadius:0,endRadius:175))
            }
            .overlay {
                shape.strokeBorder(LinearGradient(colors:[.white.opacity(dark ? 0.20 : 0.9),
                    Color.primary.opacity(0.055),Color.primary.opacity(0.105)],
                    startPoint:.top,endPoint:.bottom),lineWidth:0.65)
            }
    }
}
