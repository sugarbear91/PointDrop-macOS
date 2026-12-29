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
        print("Point Drop tests passed")
    }
}
