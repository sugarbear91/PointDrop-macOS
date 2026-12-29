import SwiftUI

struct Thumbnail: View {
    let data: Data
    var body: some View {
        if let im = NSImage(data:data) {
            Image(nsImage:im).resizable().scaledToFit().padding(4).frame(width:45,height:45).background(Board()).clipShape(RoundedRectangle(cornerRadius:7))
        }
    }
}

struct SavedView: View {
    @ObservedObject var s: Studio
    @State private var search = ""
    var body: some View {
        VStack {
            HStack {
                TextField("Search cursors",text:$search).textFieldStyle(.roundedBorder)
                Button("Import…") { s.pick() }
                Button("Export Collection…") { s.export("pdropset") }.disabled(s.library.items.isEmpty)
            }.padding(.horizontal)
            if s.library.items.isEmpty {
                Spacer()
                Text("Your saved cursors will appear here.").foregroundStyle(.secondary)
                Button("Create a Cursor") { s.tab = .edit }
                Spacer()
            } else {
                List(s.library.items.filter { search.isEmpty || $0.meta.name.localizedCaseInsensitiveContains(search) }.sorted { ($0.meta.favorite == true) && ($1.meta.favorite != true) }) { item in
                    HStack {
                        Thumbnail(data:item.image)
                        VStack(alignment:.leading) {
                            Text(item.meta.name).font(.headline)
                            Text("\(item.meta.size ?? 0) px · Revision \(item.meta.revision ?? 1)").foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { s.change { lib in
                            if let i = lib.items.firstIndex(where:{ $0.id == item.id }) { lib.items[i].meta.favorite = item.meta.favorite != true }
                        }} label:{ Image(systemName:item.meta.favorite == true ? "star.fill":"star") }.help("Favorite")
                        Button("Edit") { s.open(item) }
                        Button("Export…") { s.export("pdrop",item:item) }
                        Button { if s.confirm("Remove this cursor and its assignments?") {
                            s.pointer.stop(); s.change { $0.remove(item.id) }
                            if s.editing == item.id { s.editing = nil }
                        }} label:{ Image(systemName:"trash") }.help("Delete cursor")
                    }.buttonStyle(.borderless).padding(.vertical,4).contentShape(Rectangle()).onTapGesture(count:2) { s.open(item) }
                }
            }
        }.padding(.top)
    }
}
struct Choose: View {
    @ObservedObject var s: Studio
    var title: String
    @Binding var key: String
    var body: some View {
        Picker(title,selection:$key) {
            Text("None").tag("")
            ForEach(s.library.items) { item in
                Text("\(item.meta.name) · \(item.meta.size ?? 0) px").tag(item.id)
            }
        }
    }
}
struct RolesView: View {
    @ObservedObject var s: Studio
    var body: some View {
        VStack {
            HStack {
                Text("Assign a cursor to Normal for the desktop overlay.").foregroundStyle(.secondary)
                Spacer()
                Button("Apply Roles") { s.attempt { try s.pointer.start(s.library,reactive:false) } }.buttonStyle(.borderedProminent)
            }.padding(.horizontal)
            Form {
                Section("Desktop overlay") {
                    Text("Other apps may show the Mac pointer alongside the overlay. Recognized shapes use their assigned artwork. Other pointers fall back to Normal. Changes take effect when you apply again.").foregroundStyle(.secondary)
                    ForEach(roles,id:\.self) { r in
                        Choose(s:s,title:r,key:Binding(get:{ s.library.assignments[r] ?? "" },set:{ value in
                            s.change { $0.assignments[r] = value.isEmpty ? nil : value }
                        }))
                    }
                }
                Text("Busy, Working, Move, Help and diagonal resize are saved for exchange with other platforms.").foregroundStyle(.secondary)
            }.formStyle(.grouped)
        }.padding(.top)
    }
}
struct ReactiveView: View {
    @ObservedObject var s: Studio
    @State private var held = ""
    func add(_ only: Bool) {
        s.attempt {
            guard let item = s.library.item(held), only || s.library.frames.count < 32 else { throw Problem("Choose a cursor and keep the sequence under 33 frames.") }
            let frame = Frame(meta:FrameInfo(name:item.meta.name,delay:100),image:try decodeImage(item.master,package:true).square(96).png)
            s.change { lib in lib.frames = only ? [frame] : lib.frames+[frame] }
        }
    }
    var body: some View {
        VStack {
            HStack {
                Button("Import…") { s.pick() }
                Button("Export Animation…") { s.export("pdropanime") }
                Spacer()
                Button("Start Reactive") { s.attempt { try s.pointer.start(s.library,reactive:true) } }.buttonStyle(.borderedProminent)
            }.padding(.horizontal)
            Form {
                Section("When the primary button is released") {
                    Choose(s:s,title:"Released · up to 96 px",key:Binding(get:{ s.library.idle },set:{ v in s.change { $0.idle = v } }))
                }
                Section("While held") {
                    Choose(s:s,title:"Held",key:$held)
                    HStack {
                        Button("Use Only This") { add(true) }.disabled(held.isEmpty)
                        Button("Append") { add(false) }.disabled(held.isEmpty)
                        Button("Add Images or GIF…") { s.pick(frames:true) }
                    }
                    ForEach(Array(s.library.frames.enumerated()),id:\.element.id) { index, f in
                        HStack {
                            Thumbnail(data:f.image)
                            Text(f.meta.name).lineLimit(1)
                            Spacer()
                            Stepper("\(f.meta.delay) ms",onIncrement:{ adjust(f,10) },onDecrement:{ adjust(f,-10) })
                            Button { move(index,-1) } label:{ Image(systemName:"chevron.up") }.disabled(index == 0)
                            Button { move(index,1) } label:{ Image(systemName:"chevron.down") }.disabled(index+1 == s.library.frames.count)
                            Button { s.change { $0.frames.removeAll { $0.id == f.id } } } label:{ Image(systemName:"minus.circle") }
                        }
                    }
                    Stepper("Playback speed · \(s.library.speed)%",value:Binding(get:{ s.library.speed },set:{ v in s.change { $0.speed = v } }),in:25...200,step:5)
                }
                Section("Reactive roles · choose up to four") {
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:160),alignment:.leading)]) {
                        ForEach(roles,id:\.self) { r in
                            Toggle(r,isOn:Binding(get:{ s.library.selected.contains(r) },set:{ value in
                                s.change { lib in
                                    if value && lib.selected.count < 4 { lib.selected.append(r) }
                                    if !value { lib.selected.removeAll { $0 == r } }
                                }
                            })).toggleStyle(.checkbox)
                        }
                    }
                    Text("Start again after editing. Point Drop samples button state during playback. Other apps may also show the Mac pointer.").foregroundStyle(.secondary)
                }
            }.formStyle(.grouped)
        }.padding(.top)
    }
    func adjust(_ f: Frame,_ delta: Int) {
        s.change { lib in
            if let i = lib.frames.firstIndex(where:{ $0.id == f.id }) { lib.frames[i].meta.delay = min(2000,max(25,f.meta.delay+delta)) }
        }
    }
    func move(_ index: Int,_ delta: Int) {
        s.change { $0.frames.swapAt(index,index+delta) }
    }
}
struct RootView: View {
    @ObservedObject var s: Studio
    @ObservedObject var pointer: Pointer
    var body: some View {
        NavigationSplitView {
            List(selection:$s.tab) {
                ForEach(Tab.allCases,id:\.self) { tab in Label(tab.rawValue,systemImage:tab.symbol).tag(tab) }
            }.listStyle(.sidebar).navigationSplitViewColumnWidth(min:155,ideal:180)
            .safeAreaInset(edge:.bottom) {
                if pointer.active {
                    Button("Stop Overlay") { pointer.stop() }.padding().keyboardShortcut(".",modifiers:.command)
                }
            }
        } detail: {
            Group {
                switch s.tab {
                case .edit: CreateView(s:s)
                case .library: SavedView(s:s)
                case .roles: RolesView(s:s)
                case .reactive: ReactiveView(s:s)
                }
            }.navigationTitle(s.tab.rawValue)
            .toolbar {
                Button { s.pick() } label:{ Label("Open",systemImage:"folder") }
                Button { s.save() } label:{ Label("Save",systemImage:"square.and.arrow.down") }.disabled(s.work == nil || s.tab != .edit)
                if pointer.active { Button("Stop Overlay") { pointer.stop() } }
            }
        }.frame(minWidth:900,minHeight:605)
        .alert("Point Drop",isPresented:Binding(get:{ s.error != nil },set:{ _ in s.error = nil })) {
            Button("OK") { s.error = nil }
        } message:{ Text(s.error ?? "") }

    }
}
#if !TESTING
final class SessionDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
struct SessionMenu: View {
    @Environment(\.openWindow) private var openWindow
    @ObservedObject var pointer: Pointer
    var body: some View {
        Button("Open Point Drop") {
            openWindow(id:"studio")
            NSApp.activate(ignoringOtherApps:true)
        }
        Button("Stop Overlay") { pointer.stop() }.disabled(!pointer.active)
        Divider()
        Button("Quit Point Drop") { pointer.stop(); NSApp.terminate(nil) }
    }
}
@main struct PointDropApp: App {
    @NSApplicationDelegateAdaptor(SessionDelegate.self) private var session
    @StateObject private var s = Studio()
    var body: some Scene {
        Window("Point Drop",id:"studio") {
            RootView(s:s,pointer:s.pointer)
                .onOpenURL { url in if url.isFileURL { s.receive(url) } }
        }.defaultSize(width:1120,height:740)
        .commands {
            CommandGroup(replacing:.newItem) {
                Button("Open or Import…") { s.pick() }.keyboardShortcut("o")
                Button("Save Cursor") { s.save() }.keyboardShortcut("s").disabled(s.tab != .edit || s.work == nil)
                Button("Stop Desktop Overlay") { s.pointer.stop() }.keyboardShortcut("k",modifiers:[.command,.shift])
            }
            CommandGroup(after:.pasteboard) {
                Button("Paste Image") { s.paste() }.keyboardShortcut("v",modifiers:[.command,.shift])
            }
            CommandGroup(replacing:.undoRedo) {
                Button("Undo Edit") { s.undo() }.keyboardShortcut("z").disabled(s.tab != .edit)
            }
        }
        MenuBarExtra("Point Drop",systemImage:"cursorarrow.rays") {
            SessionMenu(pointer:s.pointer)
        }
    }
}
#endif
