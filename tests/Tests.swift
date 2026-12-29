import AppKit
@main struct Tests {
    static func main() throws {
        let d = ["manifest.json":Data("hello".utf8)]
        let result = try Archive.decode(Archive.encode(d),animation:false)
        precondition(result == d)
        let ctx = context(5,3)
        ctx.setFillColor(NSColor.red.cgColor)
        ctx.fill(CGRect(x:0,y:0,width:1,height:1))
        let image = ctx.makeImage()!
        precondition(image.visible == CGRect(x:0,y:0,width:1,height:1))
        precondition(image.rotated().visible == CGRect(x:2,y:0,width:1,height:1))
        let cursor = image.square(32).cur([1,2])
        precondition(cursor[2] == 2 && cursor[10] == 1 && cursor[12] == 2)
        for key in ["cursor","set","anime"] {
            let input = try Data(contentsOf:URL(fileURLWithPath:"tests/"+key+".b64"))
            let bytes = Data(base64Encoded:input,options:.ignoreUnknownCharacters)!
            var lib = Library()
            try lib.receive(bytes,animation:key == "anime")
            precondition(lib.items.count == (key == "set" ? 2 : 1))
            let id = (key == "anime" ? lib.idle : lib.assignments["Normal"])!
            precondition(lib.item(id)?.meta.hotspot == [3,7])
            var copy = Library()
            let output = try key == "anime" ? lib.animation() : lib.package()
            try copy.receive(output,animation:key == "anime")
            precondition(copy.items.count == lib.items.count)
            precondition(copy.frames.count == lib.frames.count)
            var bad = bytes
            bad[45] ^= 1
            do {
                try lib.receive(bad,animation:key == "anime")
                fatalError("Corruption accepted")
            } catch { precondition(copy.items.count == lib.items.count) }
        }
        let unsafe = try Archive.encode(["../escape":Data([1])])
        do { _ = try Archive.decode(unsafe,animation:false); fatalError("Unsafe path") } catch {}
        print("Point Drop tests passed")
    }
}
