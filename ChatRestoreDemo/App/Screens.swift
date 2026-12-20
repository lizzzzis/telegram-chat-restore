import SwiftUI

@available(iOS 17, *)
struct CRRoot: View {
    @StateObject private var s = CRStore()
    @Environment(\.accessibilityReduceMotion) var motion
    @Environment(\.dynamicTypeSize) var type
    @Environment(\.scenePhase) var phase
    @Environment(\.colorScheme) var colors
    @FocusState var typing: Bool
    @State private var slideChat = false
    @State private var movingPages = false
    @State private var atEnd = true
    @Namespace private var folders
    var movie = false
    var cancelLabel = "Cancel"

    var body: some View {
        VStack(spacing:0) {
            if !movie { demoBar }
            GeometryReader { frame in
                let inChat = s.page == .thread
                ZStack(alignment:.top) {
                    // Keep the single demo conversation laid out offscreen. The first
                    // push can then move both surfaces on the same display frame.
                    if !inChat || !slideChat || movingPages {
                        inbox.background(Color(uiColor:.systemBackground).ignoresSafeArea())
                            .offset(x:slideChat && !motion ? -frame.size.width*0.31 : 0)
                            .accessibilityHidden(inChat).allowsHitTesting(!inChat)
                            .transition(.identity)
                    }
                    thread(bottomInset: frame.safeAreaInsets.bottom).padding(.top,54).background { CRPaper() }.id(s.person)
                        .offset(x:slideChat || motion ? 0 : frame.size.width)
                        .opacity(motion && !slideChat ? 0 : 1)
                        .allowsHitTesting(inChat).accessibilityHidden(!inChat)
                        .transition(.identity).zIndex(2)
                    CRNavigationBar(s:s,movie:movie && !s.paired,chat:slideChat).zIndex(3)
                }.frame(width:frame.size.width,height:frame.size.height,alignment:.top)
                 .environment(\.colorScheme,s.person == .jane ? .dark : .light)
                 .id(s.person)
                 .transition(motion ? .opacity : .move(edge:s.person == .jane ? .leading : .trailing))
            }
            .onChange(of:s.page == .thread) { _, enter in
                if !enter { typing = false }
                movingPages = true
                let slide: Animation = motion ? .easeOut(duration:0.14)
                    : enter ? .timingCurve(0.28,0.06,0.19,1,duration:0.43)
                    : .timingCurve(0.30,0.42,0.22,1,duration:0.315)
                withAnimation(slide,completionCriteria:.removed) {
                    slideChat = enter
                } completion: {
                    if slideChat == enter { movingPages = false }
                }
            }
             .overlay(alignment:.bottom) {
                if s.state == .undo && s.person == .alice { undoToast.transition(.move(edge:.bottom).combined(with:.opacity)) }
             }
        }
        .background(Color(uiColor:.systemBackground).ignoresSafeArea())
        .background { if movie { CRContactView().allowsHitTesting(false) } }
        .preferredColorScheme(s.person == .jane ? .dark : .light)
        .tint(Color.crBlue)
        .environment(\.locale,Locale(identifier:"en_US"))
        .onChange(of:motion,initial:true) { _, flag in s.reduced = flag }
        .onChange(of:phase) { _, active in if active == .active { s.refresh() } }
        .onChange(of:s.person) { _,_ in typing = false }
        .onChange(of:typing) { _,active in if movie { if active { s.recordFocus() } else { s.recordBlur() } } }
        // The system owns the backdrop, touch blocking and interactive dismissal.
        .sheet(item:$s.modal,onDismiss:{ s.didDismissSheet() }) { m in
            modal(m)
                .presentationDetents(type.isAccessibilitySize ? [.large] : [.height(height(m)),.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(.regularMaterial)
                .presentationBackgroundInteraction(.disabled)
        }
        .sensoryFeedback(.success,trigger:s.state) { _,state in
            if case .approved = state { return !movie }
            return false
        }
        .task { await s.begin(movie:movie,deletion:ProcessInfo.processInfo.arguments.contains("-delete-demo")) }
    }
    var demoBar: some View {
        HStack {
            Button { s.act(.demo) } label: {
                Label("Demo",systemImage:"slider.horizontal.3").font(.subheadline.weight(.medium)).frame(minHeight:44)
            }.accessibilityIdentifier("demo")
            Spacer()
            Button { s.act(.switchPhone) } label: {
                HStack(spacing:6) {
                    CRPhoto(name:s.person.photo,size:24)
                    Text(s.person.rawValue + "’s iPhone")
                    Image(systemName:"arrow.left.arrow.right").foregroundStyle(Color.crBlue)
                }.font(.subheadline.weight(.semibold)).padding(.horizontal,10).frame(minHeight:40).crGlass(Capsule(),interactive:true)
            }.buttonStyle(.plain).accessibilityIdentifier("switchPhone")
              .accessibilityHint("Switch Phones")
        }.padding(.horizontal,16).padding(.bottom,5).dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
    var undoToast: some View {
        HStack(spacing:12) {
            TimelineView(.periodic(from:.now,by:0.1)) { context in
                let t = max(0,(s.deadline ?? context.date).timeIntervalSince(context.date))
                ZStack {
                    Circle().trim(from:0,to:min(1,t/5)).stroke(.white,lineWidth:2).rotationEffect(.degrees(-90))
                    Text(String(Int(ceil(t)))).font(.caption.bold()).monospacedDigit()
                }.frame(width:26,height:26)
            }
            Text("Chat deleted").font(.body)
            Spacer()
            Button("Undo") { s.act(.undo) }.font(.body.bold()).frame(minHeight:44).accessibilityIdentifier("undo")
        }.padding(.horizontal,17).padding(.vertical,4).foregroundStyle(.white)
            .background(.black.opacity(0.82),in:Capsule()).padding(.horizontal,12)
            .padding(.bottom,s.page == .thread ? 68 : 82)
    }
    private var others:[CRPeer] {
        [
            CRPeer("Orbit Studio","orbit","📦  The contact sheets are ready! Pick your three favorites by Friday.","9:04",pinned:true,muted:true,group:2),
            CRPeer("Saved Messages","saved","Photo walk · meet at the east gate, bring a spare roll of film","8:22",pinned:true,group:3),
            CRPeer("Flat 12 🪴","cat","Bea: He’s asleep in the laundry basket again 😭","9:36",badge:4,group:1),
            CRPeer("Nell ✨","iris","See you at the print fair!","9:31",sent:true,group:1),
            CRPeer("Type Club","type","Found this sign in Porto. Anyone know the font?","9:25",badge:27,muted:true,group:2),
            CRPeer("Weekend plans","mountain","Lou: The last ferry leaves at 8 🛳️","9:20",badge:5,group:3),
            CRPeer("Max Turner","drew","Voice message, 0:18","9:18",badge:1,group:1),
            CRPeer("Room Radio","wave","New mix with Ellie & Jules 🎧","9:16",badge:12,muted:true,group:2),
            CRPeer("Sasha","flower","Photo","9:06",sent:true,group:1),
            CRPeer("Coast to Coast","coast","Saturday’s route is up!","8:50",badge:3,group:3),
            CRPeer("Bean There","coffee","We’re brewing Kenya today ☕️","8:37",group:3)
        ]
    }
    // The tab bar is drawn and animated by iOS, including its draggable glass selection.
    var inbox: some View {
        TabView(selection: Binding(get:{ s.page == .contacts ? 0 : 1 },set:{ value in
            if value == 2 { s.act(.demo); return }
            s.folder = 0
            s.act(value == 0 ? .contacts : .chats)
        })) {
            list.tabItem { Label("Contacts",image:"cr-tab-Contacts") }.tag(0)
            list.tabItem { Label("Chats",image:"cr-tab-Chats") }.tag(1)
            Color.clear.tabItem { Label("Settings",image:"cr-tab-Settings") }.tag(2)
        }
    }

    var list: some View {
        let contacts=s.page == .contacts
        return VStack(spacing:8) {
            Color.clear.frame(height:47).accessibilityHidden(true)
            HStack(spacing:6) {
                if s.query.isEmpty { Spacer(minLength:0) }
                Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
                TextField("Search",text:$s.query).autocorrectionDisabled().accessibilityIdentifier("search")
                    .fixedSize(horizontal:s.query.isEmpty,vertical:false).frame(minWidth:55)
                Spacer(minLength:0)
                if !s.query.isEmpty { Button { s.query = "" } label: { Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary) } }
            }.padding(.horizontal,13).frame(height:44).background(colors == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.065),in:Capsule()).padding(.horizontal,16)
            if !contacts {
                HStack(spacing:1) {
                    ForEach(0..<4,id:\.self) { i in
                        Button {
                            withAnimation(s.moving) { s.folder = i }
                        } label: {
                            HStack(spacing:4) {
                                Text(["All","Friends","Studio","Weekend"][i]).font(.system(size:15.5,weight:.medium))
                                if i == 1 || i == 2 {
                                    Text("2").font(.system(size:12,weight:.semibold)).frame(width:18,height:18).foregroundStyle(.white).background(i == 2 ? Color.crBlue : Color.secondary.opacity(0.50),in:Circle())
                                }
                            }.fixedSize().padding(.horizontal,i == 0 ? 11 : 4)
                                .frame(maxWidth:i == 0 ? nil : .infinity,minHeight:34)
                                .foregroundStyle(Color.primary)
                                .background {
                                    if s.folder == i {
                                        Capsule().fill(colors == .dark ? Color.black.opacity(0.42) : Color.black.opacity(0.075))
                                            .matchedGeometryEffect(id:"selected-folder",in:folders)
                                    }
                                }
                        }.buttonStyle(.plain)
                    }
                }.padding(3).crGlass(Capsule(),interactive:true).padding(.horizontal,16)
            } else {
                Text("Frequent Contacts").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                    .frame(maxWidth:.infinity,alignment:.leading).padding(.leading,16).padding(.top,5)
            }
            List {
                let show=(contacts || s.showRow) && matches(s.peer.rawValue) && (contacts || s.folder < 2)
                if show && (contacts || s.folder == 1) { heroRow(contacts) }
                ForEach(others) { row in
                    if matches(row.name) && (contacts ? row.group == 1 : s.folder == 0 || row.group == s.folder) {
                        CRListRow(row:row,contacts:contacts).listRowInsets(EdgeInsets()).listRowSeparator(.hidden)
                            .listRowBackground(pinBackground(row.pinned && !contacts))
                    }
                    if row.photo == "saved" && !contacts && s.folder == 0 && show { heroRow(false) }
                }
                Color.clear.frame(height:75).listRowSeparator(.hidden)
            }.listStyle(.plain).scrollDismissesKeyboard(.immediately)
                .environment(\.defaultMinListRowHeight,1)
        }.padding(.top,3)
            .background {
                if !contacts {
                    // The pinned surface continues behind the status area and folder controls.
                    // Keep the subtle highlight confined to the header, never the last row.
                    LinearGradient(stops:[
                        .init(color:pinTint,location:0),
                        .init(color:colors == .dark ? Color(red:0.120,green:0.120,blue:0.124) : Color(white:0.976),location:0.135),
                        .init(color:pinTint,location:0.24),
                        .init(color:pinTint,location:1)
                    ],startPoint:.top,endPoint:.bottom).ignoresSafeArea(edges:.top)
                }
            }
    }
    // Telegram-iOS DefaultDarkPresentationTheme and DefaultDayPresentationTheme.
    private var pinTint:Color {
        colors == .dark
            ? Color(.sRGB,red:28.0/255,green:28.0/255,blue:29.0/255,opacity:1)
            : Color(white:247.0/255)
    }
    private func pinBackground(_ pinned:Bool) -> Color {
        pinned ? pinTint : (colors == .dark ? .black : .white)
    }
    func matches(_ name: String) -> Bool { s.query.isEmpty || name.localizedCaseInsensitiveContains(s.query) }
    func heroRow(_ contacts:Bool) -> some View {
        let canSwipe = !contacts && s.state == .intact && s.person == .alice
        let typingPreview = s.person == .jane && s.storyMode && (s.loopTyping || s.received == 0)
        let preview = typingPreview ? "typing…" : s.state == .pending ? "Chat history request" : s.rows.last?.text ?? ""
        let pinned = !contacts && s.folder == 0 && s.storyMode && s.person == .jane
        let row=CRPeer(s.peer.rawValue,s.peer.photo,preview,typingPreview ? "9:41" : s.rows.last?.time ?? "9:41",badge:s.unread,pinned:pinned)
        return Button { s.act(.open) } label: {
            CRListRow(row:row,contacts:contacts,isTyping:typingPreview)
        }.buttonStyle(.plain).accessibilityIdentifier("open")
            .listRowBackground(pinBackground(pinned))
            .listRowInsets(EdgeInsets()).listRowSeparator(.hidden)
            .swipeActions(edge:.trailing,allowsFullSwipe:false) {
                if canSwipe {
                    Button(role:.destructive) { s.act(.remove) } label: {
                        Label("Delete",systemImage:"trash.fill")
                    }.accessibilityIdentifier("remove")
                }
            }
            .contextMenu { if canSwipe { Button("Delete Chat",role:.destructive) { s.act(.remove) } } }
    }
    private func thread(bottomInset: CGFloat) -> some View {
        VStack(spacing:0) {
            if s.displayedPrompt && s.showBanner {
                Button { s.act(.ask) } label: {
                    topLine(icon:"clock.arrow.circlepath",title:"Restore Chat History",subtitle:"Ask Jane to restore this chat",accessory:"chevron.right")
                }.buttonStyle(CRBannerPress()).accessibilityIdentifier("ask")
                    .transition(motion ? .opacity : .offset(y:-5).combined(with:.opacity))
            } else if s.displayedPrompt && !s.showBanner {
                Color.clear.frame(height:57)
            } else if s.displayedState == .pending && s.person == .alice {
                Button { s.act(.pending) } label: {
                    topLine(icon:"clock",title:"Request Sent",subtitle:"Waiting for Jane",accessory:"chevron.right")
                }.buttonStyle(CRBannerPress()).accessibilityIdentifier("pending")
            } else if !s.reveal && s.person == .alice {
                Color.clear.frame(height:57).accessibilityLabel("Restoring chat history")
            } else if let pin = s.rows.last(where: { $0.pinned }) {
                Button { s.act(.jump) } label: {
                    topLine(icon:nil,title:"Pinned Message",subtitle:pin.text,accessory:"pin.fill")
                }.buttonStyle(CRPress(scale:0.985)).accessibilityIdentifier("pin")
                    .transition(motion ? .opacity : .offset(y:-8).combined(with:.opacity))
            }
            if let error = s.status { serviceText(error) }
            history
                .mask { LinearGradient(stops:[.init(color:.clear,location:0),.init(color:.white,location:0.046),.init(color:.white,location:1)],startPoint:.top,endPoint:.bottom) }
            if let reply = s.suggestion, !typing {
                Button { s.act(.suggest) } label: {
                    HStack(spacing:8) {
                        Image(systemName:"arrowshape.turn.up.left.fill").foregroundStyle(Color.crBlue)
                        Text(reply).font(.subheadline).lineLimit(2).multilineTextAlignment(.leading)
                    }.padding(.horizontal,13).frame(minHeight:51).crGlass(RoundedRectangle(cornerRadius:17),interactive:true)
                }.buttonStyle(CRPress(scale:0.985)).accessibilityIdentifier("suggest").padding(.horizontal,15)
            }
            composer(bottomInset: bottomInset)
        }
    }
    // The request occupies the same scroll content as the bubbles above it.
    @ViewBuilder private var requestRow: some View {
        if s.person == .jane && s.displayedState == .pending {
            Button {
                guard s.recipientCard, !s.cardLeaving, s.state == .pending else { return }
                s.act(.review)
            } label: {
                CRInlineSlot(progress:s.cardExpanded ? 1 : 0) {
                    VStack(spacing:0) {
                        if typing || type.isAccessibilitySize || !s.draft.isEmpty {
                            HStack(spacing:10) {
                                Image(systemName:"clock.arrow.circlepath").foregroundStyle(Color.crBlue)
                                Text("Chat history request").font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("Review").font(.subheadline.weight(.medium)).foregroundStyle(Color.crBlue)
                            }.padding(.horizontal,15).frame(minHeight:50).crGlass(RoundedRectangle(cornerRadius:20),interactive:true)
                        } else {
                            requestCard.padding(.vertical,8)
                        }
                    }
                    .fixedSize(horizontal:false,vertical:true)
                    .opacity(s.cardLeaving ? 0 : 1)
                    .scaleEffect(s.cardLeaving && !motion ? 0.91 : 1,anchor:.bottom)
                }
                .clipped()
                .contentShape(Rectangle())
            }
            .buttonStyle(CRPress(scale:0.988))
            .accessibilityLabel("Review Request")
            .accessibilityHint("Alice wants to restore your entire chat history on her phone.")
            .accessibilityIdentifier("review")
            .accessibilityHidden(!s.recipientCard || s.cardLeaving)
            .transition(.identity)
        }
    }
    var history: some View {
        let visible = Array(s.rows.suffix(s.windowSize))
        return ScrollViewReader { reader in
            ScrollView {
                VStack(spacing:0) {
                    if s.rows.count > s.windowSize {
                        Button("Load Earlier Messages") {
                            let anchor = visible.first?.id
                            s.windowSize += 80
                            if let anchor { reader.scrollTo(anchor,anchor:.top) }
                        }.font(.footnote.weight(.medium)).padding(10).crGlass(Capsule())
                            .accessibilityIdentifier("earlier").opacity(s.reveal ? 1 : 0).disabled(!s.reveal)
                    }
                    ForEach(Array(visible.enumerated()),id:\.element.id) { index,m in
                        messageRow(m,items:visible,index:index)
                        if m.id == s.resultAnchor, s.reveal, case let .approved(n) = s.displayedState {
                            serviceText(s.person == .alice ? "\(number(n)) messages restored" : "You restored Alice’s chat history")
                                .padding(.top,7).padding(.bottom,5)
                                .transition(motion ? .opacity : .move(edge:.bottom).combined(with:.opacity))
                        }
                    }
                    requestRow
                    if s.displayedState == .cancelled || s.displayedState == .expired || s.displayedState == .declined {
                        serviceText(s.displayedState == .expired ? "Request expired" : s.displayedState == .cancelled ? "Request cancelled" : "Request declined")
                    }
                    if s.rows.isEmpty && s.displayedState == .unavailable { serviceText("No messages here yet") }
                    Color.clear.frame(height:1).id("end")
                }.padding(.horizontal,10).padding(.top,7)
            }.crFollowEnd($atEnd)
                .defaultScrollAnchor(.bottom).scrollDisabled(!s.reveal).scrollDismissesKeyboard(.interactively)
                .simultaneousGesture(TapGesture().onEnded {
                    if typing { typing = false }
                })
                .onChange(of:s.sentCount) { _,_ in
                    // At the bottom the growing row is already the scroll driver.
                    // An additional scrollTo would compete with the keyboard.
                    if !atEnd { withAnimation(s.moving) { reader.scrollTo("end",anchor:.bottom) } }
                }
                .onChange(of:s.jump) { _,_ in if let pin = s.rows.last(where:{ $0.pinned }) { withAnimation(s.moving) { reader.scrollTo(pin.id,anchor:.center) } } }
        }
    }
    @ViewBuilder func messageRow(_ m:CRMessage,items:[CRMessage],index:Int) -> some View {
        let earlier = index == 0 ? nil : items[index-1]
        let later = index == items.count-1 ? nil : items[index+1]
        let outgoing = m.author == s.person
        let hidden = !s.reveal && s.person == .alice && s.service.restoredIDs.contains(m.id)
        let firstOnDay = earlier?.daysAgo != m.daysAgo
        let joined = earlier?.author == m.author && !firstOnDay && earlier?.id != s.resultAnchor && !(m.id == 7 && s.storyMode)
        let next = later?.author == m.author && later?.daysAgo == m.daysAgo && m.id != s.resultAnchor && !(m.id == 6 && s.storyMode)
        if firstOnDay {
            serviceText(dayLabel(m.daysAgo)).padding(.vertical,5).opacity(hidden ? 0 : 1)
        }
        // Grow just the new row. The transcript remains anchored while the bubble rises.
        let arriving = s.arrivingID == m.id
        CRInlineSlot(progress:arriving ? 0 : 1) {
            CRBubble(message:m,outgoing:outgoing,joinUp:joined,joinDown:next,
                     revealProgress:hidden ? s.rebuildProgress : 1)
                .accessibilityHidden(hidden).allowsHitTesting(!hidden)
                .padding(.top,joined ? 2 : 5)
                .opacity(arriving ? 0 : 1)

        }.transition(.identity)
            .onAppear { if arriving { s.revealMessage(m.id) } }
    }
    func number(_ n:Int) -> String { n.formatted(.number.locale(Locale(identifier:"en_US"))) }
    func dayLabel(_ day:Int) -> String {
        if day == 0 { return "Today" }
        if day == 1 { return "Yesterday" }
        return (Calendar.current.date(byAdding:.day,value:-day,to:.now) ?? .now)
            .formatted(Date.FormatStyle(date:.abbreviated,time:.omitted,locale:Locale(identifier:"en_US")))
    }
    func serviceText(_ text: String) -> some View {
        Text(text).font(.system(size:12.5,weight:.medium)).foregroundStyle(.white).multilineTextAlignment(.center)
            .padding(.horizontal,9).padding(.vertical,3).background(colors == .dark ? Color(red:0.16,green:0.13,blue:0.2) : Color(red:0.42,green:0.56,blue:0.64).opacity(0.65),in:Capsule())
    }
    func topLine(icon:String?,title:String,subtitle:String,accessory:String) -> some View {
        HStack(spacing:10) {
            if let icon {
                Image(systemName:icon).font(.system(size:23,weight:.medium)).foregroundStyle(Color.crBlue)
                    .frame(width:36,height:36).background(Color.crBlue.opacity(0.13),in:Circle())
            } else { Capsule().fill(Color.crBlue).frame(width:3,height:34) }
            VStack(alignment:.leading,spacing:2) {
                Text(title).foregroundStyle(Color.crBlue).font(.system(size:14,weight:.semibold))
                Text(subtitle).font(.system(size:15)).lineLimit(1)
            }
            Spacer(minLength:2)
            Image(systemName:accessory).font(.system(size:16,weight:.medium)).foregroundStyle(.secondary)
        }.padding(.horizontal,14).frame(height:54).crGlass(RoundedRectangle(cornerRadius:20))
            .padding(.horizontal,13).padding(.bottom,3)
    }
    var requestCard: some View {
        VStack(spacing:8) {
            CRMark(size:96)
            Text("Chat History Request").font(.headline).accessibilityAddTraits(.isHeader)
            Text("Alice wants to restore your entire chat history on her phone.")
                .font(.subheadline).multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
            Text("Review Request").font(.body.weight(.semibold))
                .foregroundStyle(.white).frame(maxWidth:.infinity,minHeight:52)
                .background(Color.crBlue,in:Capsule())
        }.padding(.horizontal,20).padding(.vertical,15).frame(maxWidth:297)
            .background { CRRequestSurface() }
    }
    @ScaledMetric(relativeTo:.body) private var messageLine: CGFloat = 21
    private func composer(bottomInset: CGFloat) -> some View {
        // Follow the safe area, so focus alone cannot move the bar before the
        // keyboard starts rising. The iPhone 17 Pro resting margin is 28 pt.
        let resting = bottomInset > 0 && bottomInset <= 44
        let canSend = !s.draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
        return HStack(alignment:.bottom, spacing:6) {
            Image(systemName:"paperclip").font(.system(size:21))
                .frame(width:40,height:40).crGlass(Circle()).accessibilityHidden(true)
            HStack(alignment:.bottom, spacing:0) {
                TextField("",text:$s.draft,axis:.vertical)
                    .font(.body).accessibilityLabel("Message").accessibilityIdentifier("message").focused($typing)
                    .lineLimit(1...(s.draft.isEmpty ? 1 : 4)).autocorrectionDisabled(movie)
                    .keyboardType(movie ? .asciiCapable : .default)
                    .textInputAutocapitalization(.sentences)
                    .frame(height:s.draft.isEmpty ? max(22,messageLine) : nil,alignment:.leading)
                    .clipped()
                    .padding(.vertical,6).frame(minHeight:40,alignment:.leading)
                    .overlay(alignment:.leading) {
                        if s.draft.isEmpty {
                            Text("Message").font(.body).lineLimit(1).accessibilityIdentifier("hint")
                                .foregroundStyle(Color(uiColor:.placeholderText)).allowsHitTesting(false)
                                .accessibilityHidden(true).transition(.identity)
                        }
                    }
                    .padding(.leading,13).padding(.trailing,6)
                Image("cr-emoji").renderingMode(.template).resizable()
                    .foregroundStyle(.secondary).frame(width:24,height:24)
                    .frame(width:46,height:40).allowsHitTesting(false).accessibilityHidden(true)
                if canSend {
                    Button { s.act(.send) } label: {
                        Image("cr-send").renderingMode(.template).resizable()
                            .frame(width:30,height:30).foregroundStyle(.white)
                            .frame(width:40,height:34).crSendSurface()
                            .frame(width:44,height:44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical,-2).padding(.leading,-2).padding(.trailing,1)
                    .accessibilityIdentifier("send").accessibilityLabel("Send")
                }
            }
            .crGlass(RoundedRectangle(cornerRadius:20,style:.continuous))
            if !canSend {
                Image(systemName:"mic").font(.system(size:21))
                    .frame(width:40,height:40).crGlass(Circle()).accessibilityHidden(true)
            }
        }
        .padding(.horizontal, resting ? 26 : 8)
        .padding(.top, resting ? 13 : 6)
        .padding(.bottom, resting ? 28 - bottomInset : 6)
    }

    func height(_ m: CRStore.Modal) -> CGFloat {
        switch m { case .delete: return 332; case .review: return 488; case .demo: return 526; default: return 435 }
    }
    func primary(_ title:String,_ action:CRStore.Action) -> some View {
        Button { s.act(action) } label: {
            Text(title).font(.body.weight(.semibold)).multilineTextAlignment(.center).frame(maxWidth:.infinity,minHeight:40)
        }.crPrimary().tint(Color.crBlue).accessibilityIdentifier(action.rawValue)
    }
    func alternate(_ title:String,_ action:CRStore.Action,red:Bool = false) -> some View {
        Button { s.act(action) } label: {
            Text(title).font(.body.weight(.medium)).frame(maxWidth:.infinity,minHeight:46).contentShape(Rectangle())
        }.tint(red ? Color.red : Color.crBlue).accessibilityIdentifier(action.rawValue)
    }
    func caption(_ title:String,_ body:String) -> some View {
        VStack(spacing:8) {
            Text(title).font(.title2.bold()).minimumScaleFactor(0.83).accessibilityAddTraits(.isHeader)
            Text(body).foregroundStyle(.secondary).font(.body)
        }.multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
    }
    func modal(_ m: CRStore.Modal) -> some View {
        VStack(spacing:0) {
            ScrollView {
                VStack(spacing:14) {
                    switch m {
                    case .delete:
                        CRPhoto(name:"lina",size:62)
                        Text("Delete chat with Jane?").font(.title3.bold())
                        VStack(spacing:1) {
                            alternate("Delete for Me",.onlyMe,red:true)
                            Divider()
                            alternate("Delete for Me and Jane",.both,red:true)
                        }.padding(.vertical,4).crCard()
                    case .ask:
                        CRMark(size:112)
                        caption("Restore Chat History?", "If Jane agrees, all available messages from before you deleted this chat will reappear here with their original dates.")
                        HStack(spacing: 5) {
                            Image(systemName: "clock")
                                .font(.footnote.weight(.semibold))
                                .accessibilityHidden(true)
                            Text("Your request expires in 24 hours")
                                .font(.footnote.weight(.medium))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(Color(uiColor: UIColor { traits in
                            traits.userInterfaceStyle == .dark
                                ? UIColor(red: 0.39, green: 0.76, blue: 1.0, alpha: 1)
                                : UIColor(red: 0.025, green: 0.386, blue: 0.72, alpha: 1)
                        }))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.crBlue.opacity(0.105), in: Capsule())
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("requestExpiry")
                    case .pending:
                        CRMark(size:105)
                        caption("Waiting for Jane","You can keep chatting. The request expires after 24 hours.")
                    case .review:
                        HStack(spacing:7) {
                            CRPhoto(name:"red",size:31)
                            Text("Alice").font(.headline)
                        }.padding(.vertical,5).padding(.leading,6).padding(.trailing,15).crGlass(Capsule())
                        caption("Restore Chat History?", "Alice will regain access to the entire history shown below. Your copy won’t change.")
                        if let ticket = s.review, ticket.count > 0 {
                            scope(ticket)
                        } else { Text("No messages are available to restore.").foregroundStyle(.secondary) }
                    case .demo:
                        Text("Chat Restore").font(.title2.bold())
                        Text("Both phones use fictional messages stored on this device.").multilineTextAlignment(.center).foregroundStyle(.secondary)
                        alternate("Switch Phones",.switchPhone)
                        alternate("Restart Story",.story)
                        alternate("Try Chat Deletion",.deletionDemo)
                        if s.state == .pending {
                            alternate("Expire Request",.expire)
                            alternate("Remove the Cabin Photo for Both",.revoke)
                            alternate("Block Requests",.block,red:true)
                        }
                    }
                }.padding(.top,25).padding(.horizontal,16).padding(.bottom,12)
            }.scrollBounceBehavior(.basedOnSize)
            VStack(spacing:1) {
                switch m {
                case .delete: alternate(cancelLabel,.close)
                case .ask: primary("Send Request",.request); alternate(cancelLabel,.close)
                case .pending: primary("Back to Chat",.close); alternate("Cancel Request",.cancel,red:true)
                case .review:
                    primary("Restore Entire Chat",.approve).disabled((s.review?.count ?? 0) == 0)
                    alternate("Decline Request",.decline,red:true)
                case .demo: primary("Done",.close)
                }
            }.padding(.horizontal,16).padding(.top,7).padding(.bottom,10)
        }.tint(Color.crBlue)
    }
    func scope(_ ticket: CRReview) -> some View {
        VStack(spacing:0) {
            scopeRow("calendar",ticket.range)
            Divider().padding(.leading,48)
            scopeRow("bubble.left.and.bubble.right","\(number(ticket.count)) messages")
            Divider().padding(.leading,48)
            scopeRow("photo.on.rectangle",ticket.media)
        }.padding(.vertical,3)
            .background(colors == .dark ? Color.white.opacity(0.098) : Color.black.opacity(0.057),
                        in:RoundedRectangle(cornerRadius:23,style:.continuous))
            .overlay {
                RoundedRectangle(cornerRadius:23,style:.continuous)
                    .strokeBorder(Color.primary.opacity(0.055),lineWidth:0.5)
            }
    }
    func scopeRow(_ icon:String,_ text:String) -> some View {
        HStack(spacing:11) {
            Image(systemName:icon).frame(width:26).foregroundStyle(Color.crBlue)
            Text(text).font(.body).fixedSize(horizontal:false,vertical:true)
            Spacer(minLength:0)
        }.frame(minHeight:47).padding(.horizontal,13)
    }
}

@available(iOS 17, *)
struct CRPeer: Identifiable {
    let name:String, photo:String, preview:String, time:String
    var badge:Int, pinned:Bool, muted:Bool, sent:Bool, group:Int
    var id:String { photo }
    init(_ name:String,_ pic:String,_ text:String,_ time:String,badge:Int=0,pinned:Bool=false,muted:Bool=false,sent:Bool=false,group:Int=0) {
        self.name=name; photo=pic; preview=text; self.time=time
        self.badge=badge; self.pinned=pinned; self.muted=muted; self.sent=sent; self.group=group
    }
}
@available(iOS 17, *)
struct CRListRow:View {
    let row:CRPeer
    let contacts:Bool
    var isTyping=false
    var body: some View {
        HStack(spacing:10) {
            CRPhoto(name:row.photo,size:contacts ? 49 : 59)
            VStack(alignment:.leading,spacing:2) {
                HStack(spacing:4) {
                    Text(row.name).font(.system(size:16.5,weight:.semibold)).lineLimit(1)
                    if row.muted && !contacts { Image(systemName:"speaker.slash.fill").foregroundStyle(.secondary).font(.system(size:11)) }
                    Spacer(minLength:2)
                    if !contacts {
                        if row.sent { CRReadTicks().foregroundStyle(Color.crBlue) }
                        Text(row.time).font(.system(size:13.6)).foregroundStyle(.secondary)
                    }
                }
                HStack(alignment:.center,spacing:5) {
                    let txt = contacts ? "last seen recently" : row.preview
                    if !contacts && (row.photo == "red" || row.photo == "lina") {
                        CRPreviewLine(text:txt,isTyping:isTyping)
                    } else {
                        Text(txt).font(.system(size:15.6)).foregroundStyle(.secondary)
                            .lineLimit(2).multilineTextAlignment(.leading)
                            .frame(maxWidth:.infinity,alignment:.leading)
                    }
                    if !contacts {
                        if row.badge > 0 {
                            Text(String(row.badge)).font(.system(size:13.5,weight:.medium)).monospacedDigit()
                                .contentTransition(.numericText()).foregroundStyle(.white)
                                .padding(.horizontal,6).frame(minWidth:21,minHeight:21)
                                .background(row.muted ? Color.gray.opacity(0.68) : Color.crBlue,in:Capsule())
                                .animation(.smooth(duration:0.23),value:row.badge)
                        } else if row.pinned { Image(systemName:"pin.fill").rotationEffect(.degrees(42)).font(.system(size:13.5)).foregroundStyle(.secondary) }
                    }
                }.frame(maxHeight:.infinity,alignment:.top)
            }.padding(.top,8).padding(.trailing,15).frame(height:contacts ? 62 : 75)
                .overlay(alignment:.bottom) { Rectangle().fill(Color(uiColor:.separator)).frame(height:0.33).padding(.trailing,15) }
        }.padding(.leading,15).foregroundStyle(Color.primary).contentShape(Rectangle())
    }
}

// Grow only the new entry, keeping preceding bubbles together in the same viewport.
// Measure the uncompressed card each pass so large type and compact mode both work.
@available(iOS 17, *)
private struct CRInlineSlot: Layout {
    var progress: CGFloat
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    func sizeThatFits(proposal:ProposedViewSize,subviews:Subviews,cache:inout ()) -> CGSize {
        guard let row = subviews.first else { return .zero }
        let size = row.sizeThatFits(.init(width:proposal.width,height:nil))
        return CGSize(width:size.width,height:size.height * max(0,min(1,progress)))
    }
    func placeSubviews(in bounds:CGRect,proposal:ProposedViewSize,subviews:Subviews,cache:inout ()) {
        subviews.first?.place(at:CGPoint(x:bounds.midX,y:bounds.minY),anchor:.top,
                              proposal:.init(width:bounds.width,height:nil))
    }
}

// Keep the interactive surfaces mounted while the list and the conversation
// travel underneath. Only the contents of the three glass controls change.
@available(iOS 17, *)
private struct CRNavigationBar: View {
    @ObservedObject var s: CRStore
    let movie: Bool
    @Environment(\.accessibilityReduceMotion) var reduced
    @Environment(\.colorScheme) var colors
    let chat: Bool
    private var swap: AnyTransition { reduced ? .opacity : AnyTransition(.blurReplace) }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let edge: CGFloat = width < 360 ? 10 : 16
            let trailing = width - edge - 22
            let tools: CGFloat = width < 360 ? 74 : 90
            let nameWidth: CGFloat = width < 360 ? 102 : 116
            let right = trailing - 32 - tools/2
            let start: CGFloat = edge + 56
            let room = max(74, right - tools/2 - start - 8)
            ZStack(alignment:.topLeading) {
                HStack(spacing:4) {
                    Text(s.page == .contacts ? "Contacts" : "Chats").font(.headline)
                    if s.page != .contacts { Text("🪼").font(.system(size:16)) }
                }.lineLimit(1).minimumScaleFactor(0.82)
                    .frame(width:room,height:44)
                    .offset(x:chat && !reduced ? -width*0.31 : 0)
                    .clipped().opacity(chat ? 0 : 1)
                    .position(x:start+room/2,y:27).accessibilityHidden(chat)
                leading.position(x:chat ? edge+22 : edge+28,y:27)
                ZStack {
                    if chat {
                        VStack(spacing:0) {
                            Text(s.peer.rawValue).font(.system(size:17,weight:.semibold))
                            Text("online").font(.system(size:12)).foregroundStyle(colors == .dark ? Color.cyan : Color.crBlue)
                        }.fixedSize().transition(swap)
                    } else {
                        HStack(spacing:width < 360 ? 8 : 14) {
                            Image(systemName:"shield.lefthalf.filled")
                            Image(systemName:"plus.circle.dashed")
                        }.font(.system(size:20,weight:.medium)).fixedSize().transition(swap)
                    }
                }
                .frame(width:chat ? nameWidth : tools,height:chat ? 46 : 44)
                .crGlass(Capsule())
                .position(x:chat ? width/2 : right,y:27)
                .accessibilityHidden(!chat)
                trailingControl.position(x:trailing,y:27)
            }
        }
        .frame(height:54)
        .dynamicTypeSize(...DynamicTypeSize.large)
        // Inherit the page animation so the glass controls travel with the content.
    }
    private var leading: some View {
        Button { s.act(chat ? .back : .demo) } label: {
            ZStack {
                if chat {
                    Image(systemName:"chevron.left").font(.system(size:19,weight:.semibold)).transition(swap)
                } else {
                    Text("Edit").font(.system(size:16)).fixedSize().transition(swap)
                }
            }.foregroundStyle(.primary)
             .frame(width:chat ? 45 : 56,height:45).contentShape(Capsule())
             .crGlass(Capsule(),interactive:true)
        }.buttonStyle(CRPress()).accessibilityLabel(chat ? "Back" : "Edit")
            .accessibilityIdentifier(chat ? "back" : "edit")
    }
    private var trailingControl: some View {
        Button {
            if !chat { s.act(.contacts) }
            else if movie { s.act(.switchPhone) }
        } label: {
            ZStack {
                if chat {
                    CRPhoto(name:s.peer.photo,size:40)
                        .overlay(Circle().strokeBorder(.white.opacity(0.18),lineWidth:0.5))
                        .transition(swap)
                } else {
                    Image(systemName:"square.and.pencil").font(.system(size:20,weight:.medium))
                        .foregroundStyle(.white).transition(swap)
                }
            }
            .frame(width:44,height:44).contentShape(Circle())
            .background {
                Circle().fill(Color.crBlue.gradient)
                    .overlay(Circle().strokeBorder(.white.opacity(0.16),lineWidth:0.7))
                    .scaleEffect(chat ? 0.88 : 1).opacity(chat ? 0 : 1)
            }
        }
        .buttonStyle(CRPress())
        .allowsHitTesting(!chat || movie).accessibilityHidden(chat && !movie)
        .accessibilityIdentifier(chat && movie ? "switchPhone" : "compose")
        .accessibilityLabel(chat ? "Switch phones" : "New Message")
    }
}

@available(iOS 17, *)
private extension View {
    @ViewBuilder func crFollowEnd(_ atEnd: Binding<Bool>) -> some View {
        if #available(iOS 18, *) {
            self.onScrollGeometryChange(for:Bool.self) { metrics in
                metrics.contentSize.height - metrics.visibleRect.maxY <= 44
            } action: { _, pinned in atEnd.wrappedValue = pinned }
        } else {
            self.onAppear { atEnd.wrappedValue = false }
        }
    }
}

// Fixed bounds keep the time, badge and adjacent rows still during delivery.
@available(iOS 17, *)
private struct CRPreviewLine: View {
    let text:String
    let isTyping:Bool
    @Environment(\.accessibilityReduceMotion) var reduced
    var body: some View {
        ZStack(alignment:.leading) {
            Text(text)
                .font(.system(size:15.6)).lineLimit(1)
                .foregroundStyle(isTyping ? Color.crBlue : Color.secondary)
                .id(text)
                .transition(reduced ? .opacity : .asymmetric(insertion:.offset(y:9).combined(with:.opacity),removal:.offset(y:-9).combined(with:.opacity)))
        }
        .frame(maxWidth:.infinity,alignment:.leading)
        .frame(height:21)
        .clipped()
        .animation(reduced ? .easeOut(duration:0.16) : .timingCurve(0.2,0.52,0.23,1,duration:0.315),value:text)
    }
}

@available(iOS 17, *)
private struct CRBannerPress:ButtonStyle {
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.overlay {
            RoundedRectangle(cornerRadius:20,style:.continuous)
                .fill(Color.crBlue.opacity(configuration.isPressed ? 0.09 : 0))
                .padding(.horizontal,13).padding(.bottom,3).allowsHitTesting(false)
                .animation(.easeOut(duration:0.15),value:configuration.isPressed)
        }
    }
}
