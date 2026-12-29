import AppKit

let roles = ["Normal","Link","Text","Busy","Working","Move","Precision","Unavailable","Horizontal resize","Vertical resize","Diagonal NE/SW","Diagonal NW/SE","Help","Grab","Grabbing","Copy"]
func newID() -> String { UUID().uuidString.lowercased().replacingOccurrences(of:"-",with:"") }
struct Meta: Codable {
    var name: String
    var hotspot: [Int]
    var detail: Bool? = true
    var favorite: Bool? = false
    var revision: Int? = 1
    var size: Int? = nil
    func valid(_ image: CGImage) -> Bool {
        image.width == image.height && hotspot.count == 2 && hotspot.allSatisfy { (0..<image.width).contains($0) } && name.count <= 256 && image.visible != nil
    }
}
struct Item: Codable, Identifiable {
    var id = newID()
    var meta: Meta
    var image: Data
    var master: Data
}
struct FrameInfo: Codable {
    var name: String
    var delay: Int
}
struct Frame: Codable, Identifiable {
    var id = newID()
    var meta: FrameInfo
    var image: Data
}
struct Catalog: Codable {
    var format = "pointdrop-1"
    var kind: String?
    var items: [String:Meta]
    var roles: [String:String]?
}
struct SequenceInfo: Codable {
    var format = "pointdrop-animation-1"
    var trigger: String
    var idle: Meta
    var roles: [String]
    var speed: Int
    var frames: [FrameInfo]
}
struct Library: Codable {
    var items = [Item]()
    var assignments = [String:String]()
    var idle = ""
    var frames = [Frame]()
    var selected = ["Normal"]
    var speed = 100
    func item(_ key: String) -> Item? { items.first { $0.id == key } }
    mutating func remove(_ key: String) {
        items.removeAll { $0.id == key }
        assignments = assignments.filter { $0.value != key }
        if idle == key { idle = "" }
    }
    func package(_ only: Item? = nil) throws -> Data {
        let list = only.map { [$0] } ?? items
        guard !list.isEmpty, list.count <= 500 else { throw Problem("Choose 1–500 cursors to share with Windows and Linux.") }
        var entries = [String:Data](), info = [String:Meta]()
        var pixels = 0
        for item in list {
            let master = try decodeImage(item.master,package:true)
            let render = try decodeImage(item.image,bound:256,package:true)
            pixels += master.width*master.height + render.width*render.height
            guard pixels <= 64_000_000 else { throw Problem("Export fewer cursors at once.") }
            info[item.id] = item.meta
            entries["images/"+item.id+".png"] = item.image
            entries["masters/"+item.id+".png"] = item.master
        }
        let m = Catalog(kind:only == nil ? "set":"cursor",items:info,roles:assignments.filter { info[$0.value] != nil })
        entries["manifest.json"] = try JSONEncoder().encode(m)
        return try Archive.encode(entries)
    }
    func validateAnimation() throws -> Item {
        guard let cursor = item(idle), try decodeImage(cursor.image,bound:96,package:true).width <= 96,
              (1...32).contains(frames.count), (1...4).contains(selected.count) else {
            throw Problem("Choose a released cursor up to 96 px, 1–32 frames and 1–4 roles.")
        }
        return cursor
    }
    func animation() throws -> Data {
        let c = try validateAnimation()
        let m = SequenceInfo(trigger:"left-hold",idle:c.meta,roles:selected,speed:speed,frames:frames.map(\.meta))
        var d = ["manifest.json":try JSONEncoder().encode(m),"idle.png":c.image,"master.png":c.master]
        for (i,f) in frames.enumerated() { d["frames/\(i).png"] = f.image }
        let data = try Archive.encode(d)
        guard data.count <= 20_000_000 else { throw Problem("Animation exceeds 20 MB.") }
        return data
    }
    mutating func receive(_ data: Data, animation: Bool) throws {
        var entries = try Archive.decode(data,animation:animation)
        guard let json = entries.removeValue(forKey:"manifest.json") else { throw Problem() }
        var next = self, pixels = 0
        func image(_ key: String, _ limit: Int) throws -> CGImage {
            guard let raw = entries.removeValue(forKey:key) else { throw Problem() }
            let im = try decodeImage(raw,bound:limit,package:true)
            pixels += im.width*im.height
            guard pixels <= 64_000_000 else { throw Problem("Collection exceeds 64 megapixels.") }
            return im
        }
        func add(_ meta: Meta, _ path: String, _ source: String, _ maxSize: Int) throws -> String {
            let im = try image(path,maxSize)
            guard meta.valid(im) else { throw Problem() }
            let original = entries[source] == nil ? im : try image(source,1600)
            var m = meta
            m.size = im.width; m.revision = min(1000000,max(1,m.revision ?? 1))
            let cursor = Item(meta:m,image:im.png,master:original.png)
            next.items.append(cursor)
            return cursor.id
        }
        if animation {
            let m = try JSONDecoder().decode(SequenceInfo.self,from:json)
            guard m.format == "pointdrop-animation-1", m.trigger == "left-hold",
                (1...4).contains(m.roles.count), Set(m.roles).count == m.roles.count,
                m.roles.allSatisfy(roles.contains), (25...200).contains(m.speed),
                (1...32).contains(m.frames.count) else { throw Problem() }
            let key = try add(m.idle,"idle.png","master.png",96)
            next.idle = key; next.speed = m.speed; next.selected = m.roles; next.frames = []
            for (i,f) in m.frames.enumerated() {
                let im = try image("frames/\(i).png",96)
                guard im.width == 96, im.height == 96, im.visible != nil, (25...2000).contains(f.delay), f.name.count <= 256 else { throw Problem() }
                next.frames.append(Frame(meta:f,image:im.png))
            }
        } else {
            let m = try JSONDecoder().decode(Catalog.self,from:json)
            guard m.format == "pointdrop-1", m.kind == nil || m.kind == "cursor" || m.kind == "set",
                  (1...1000).contains(m.items.count), m.kind != "cursor" || m.items.count == 1 else { throw Problem() }
            var map = [String:String]()
            for (k,v) in m.items {
                guard k.utf8.count == 32, k.allSatisfy({ "0123456789abcdef".contains($0) }) else { throw Problem() }
                map[k] = try add(v,"images/"+k+".png","masters/"+k+".png",256)
            }
            for (r,id) in m.roles ?? [:] {
                guard let target = map[id] else { throw Problem() }
                if roles.contains(r) && next.assignments[r] == nil { next.assignments[r] = target }
            }
        }
        guard entries.isEmpty else { throw Problem() }
        self = next
    }
}
