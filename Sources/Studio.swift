import SwiftUI
import UniformTypeIdentifiers
import ImageIO

enum Tab: String, CaseIterable {
    case edit = "Create", library = "My Cursors", roles = "Cursor Roles", reactive = "Reactive"
    var symbol: String {
        switch self { case .edit:return "pencil.and.outline"; case .library:return "square.grid.2x2"; case .roles:return "cursorarrow.click"; case .reactive:return "play.circle" }
    }
}
enum Tool: String, CaseIterable {
    case crop = "Crop", outline = "Outline", erase = "Erase", hot = "Click point", pan = "Pan"
    var symbol: String {
        switch self { case .crop:return "crop"; case .outline:return "lasso"; case .erase:return "eraser"; case .hot:return "scope"; case .pan:return "hand.raised" }
    }
}
struct Work {
    var image: CGImage
    var hotspot = CGPoint(x:0.1,y:0.1)
}
final class Studio: ObservableObject {
    @Published var tab: Tab = .edit
    @Published var library = Library()
    @Published var work: Work?
    @Published var name = ""
    @Published var size = 48
    @Published var detail = true
    @Published var tool: Tool = .crop
    @Published var brush = 26.0
    @Published var zoom = 1.0
    @Published var offset = CGSize.zero
    @Published var points = [CGPoint]()
    @Published var crop: CGRect?
    @Published var error: String?
    @Published var status = ""
    @Published var editing: String?
    var history = [Work]()
    var locked = false
    let pointer = Pointer()
    let path: URL
    init() {
        path = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("PointDrop/Library.plist")
        if FileManager.default.fileExists(atPath:path.path) {
            do { library = try PropertyListDecoder().decode(Library.self,from:Data(contentsOf:path)) }
            catch { locked = true; self.error = "Unable to read your library. The saved file has been preserved. Back it up before recovery." }
        }
    }
    func attempt(_ body: () throws -> Void) {
        do { try body() } catch { self.error = error.localizedDescription }
    }
    func commit(_ value: Library) throws {
        guard !locked else { throw Problem("Library is in recovery mode.") }
        try FileManager.default.createDirectory(at:path.deletingLastPathComponent(),withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        let encoder = PropertyListEncoder(); encoder.outputFormat = .binary
        try encoder.encode(value).write(to:path,options:.atomic)
        library = value
    }
    func change(_ body: (inout Library) -> Void) {
        var next = library; body(&next); attempt { try commit(next) }
    }
    func resetView() { zoom = 1; offset = .zero; crop = nil; points = [] }
    func load(_ image: CGImage, title: String, existing: Item? = nil) {
        history = []; resetView(); tab = .edit; name = title; editing = existing?.id
        size = existing?.meta.size ?? 48; detail = existing?.meta.detail ?? true
        var doc = Work(image:image)
        if let item = existing {
            doc.hotspot = CGPoint(x:(Double(item.meta.hotspot[0])+0.5)/Double(size),y:(Double(item.meta.hotspot[1])+0.5)/Double(size))
        }
        work = doc; status = ""; tool = .crop
    }
    func open(_ item: Item) {
        attempt { load(try decodeImage(item.master,package:true),title:item.meta.name,existing:item) }
    }
    func pick(frames: Bool = false) {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = frames
        p.allowedContentTypes = [.image] + (frames ? [] : ["pdrop","pdropset","pdropanime"].compactMap { UTType(filenameExtension:$0) })
        if p.runModal() == .OK { for url in p.urls { receive(url,frames:frames) } }
    }
    func receive(_ url: URL, frames: Bool = false) {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        attempt {
            let data = try readFile(url), title = url.deletingPathExtension().lastPathComponent
            let ext = url.pathExtension.lowercased()
            if frames {
                guard let src = CGImageSourceCreateWithData(data as CFData,nil) else { throw Problem() }
                let count = CGImageSourceGetCount(src)
                var next = library
                guard count > 0, count <= 32-next.frames.count else { throw Problem("Choose up to 32 frames total.") }
                for i in 0..<count {
                    let im = try decodeImage(data,bound:96,index:i).square(96)
                    guard im.visible != nil else { throw Problem("Invisible frame.") }
                    let props = CGImageSourceCopyPropertiesAtIndex(src,i,nil) as? [CFString:Any]
                    let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString:Any]
                    let delay = gif?[kCGImagePropertyGIFDelayTime] as? Double ?? 0.1
                    next.frames.append(Frame(meta:FrameInfo(name:String(title.prefix(100)),delay:Int(min(2,max(0.025,delay))*1000)),image:im.png))
                }
                try commit(next)
            } else if ["pdrop","pdropset","pdropanime"].contains(ext) {
                let animation = ext == "pdropanime"
                var next = library
                try next.receive(data,animation:animation)
                if animation && !library.frames.isEmpty && !confirm("Replace your held animation?") { return }
                try commit(next); tab = animation ? .reactive : .library
            } else { load(try decodeImage(data),title:title) }
        }
    }
    func paste() {
        let pb = NSPasteboard.general
        guard let data = pb.data(forType:.png) ?? pb.data(forType:.tiff) else { error = "Copy an image first."; return }
        attempt { load(try decodeImage(data),title:"Clipboard") }
    }
    func confirm(_ title: String) -> Bool {
        let alert = NSAlert(); alert.messageText = title
        alert.addButton(withTitle:"Continue"); alert.addButton(withTitle:"Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }
    func checkpoint() {
        if let work { history.append(work); if history.count > 16 { history.removeFirst() } }
    }
    func undo() {
        if !points.isEmpty { points.removeLast() }
        else if crop != nil { crop = nil }
        else if let last = history.popLast() { work = last }
    }
    func cut(_ box: CGRect) {
        guard let w = work else { return }
        let rect = box.integral.intersection(w.image.bounds)
        guard rect.width >= 1, rect.height >= 1, let im = w.image.cropping(to:rect) else { return }
        checkpoint()
        let old = max(w.image.bounds.width,w.image.bounds.height), new = max(rect.width,rect.height)
        let x = w.hotspot.x*old - (old-w.image.bounds.width)/2 - rect.minX + (new-rect.width)/2
        let y = w.hotspot.y*old - (old-w.image.bounds.height)/2 - rect.minY + (new-rect.height)/2
        work = Work(image:im,hotspot:CGPoint(x:min(1,max(0,x/new)),y:min(1,max(0,y/new))))
        resetView()
    }
    func outline() {
        guard let w = work, points.count >= 3 else { return }
        checkpoint()
        let c = context(w.image.width,w.image.height)
        c.addLines(between:points); c.closePath(); c.clip()
        paint(c,w.image,w.image.bounds); work?.image = c.makeImage()!; points = []
    }
    var hot: [Int] {
        let p = work?.hotspot ?? .zero
        return [p.x,p.y].map { min(size-1,max(0,Int($0*CGFloat(size)))) }
    }
    func save(copy: Bool = false) {
        guard let w = work else { return }
        attempt {
            let im = w.image.square(size,detail:detail)
            guard im.visible != nil else { throw Problem("A cursor must have visible pixels.") }
            let title = String(name.trimmingCharacters(in:.whitespacesAndNewlines).prefix(100))
            var next = library
            var item = Item(meta:Meta(name:title.isEmpty ? "Untitled" : title,hotspot:hot,detail:detail,size:size),image:im.png,master:w.image.png)
            if !copy, let i = next.items.firstIndex(where:{ $0.id == editing }) {
                item.id = next.items[i].id; item.meta.favorite = next.items[i].meta.favorite
                item.meta.revision = (next.items[i].meta.revision ?? 0)+1; next.items[i] = item
            } else { next.items.append(item) }
            try commit(next); editing = item.id; status = "Saved to My Cursors"
        }
    }
    func export(_ ext: String, item: Item? = nil) {
        attempt {
            let data: Data
            switch ext {
            case "pdropanime": data = try library.animation()
            case "pdrop","pdropset": data = try library.package(item)
            default:
                guard let im = work?.image.square(size,detail:detail), im.visible != nil else { throw Problem("Choose a visible image.") }
                data = ext == "cur" ? im.cur(hot) : im.png
            }
            let panel = NSSavePanel()
            panel.nameFieldStringValue = (item?.meta.name ?? (ext.hasPrefix("pdrop") ? "PointDrop" : name)).replacingOccurrences(of:"/",with:"-")+"."+ext
            if let type = UTType(filenameExtension:ext) { panel.allowedContentTypes = [type] }
            if panel.runModal() == .OK, let url = panel.url { try data.write(to:url,options:.atomic) }
        }
    }
}
