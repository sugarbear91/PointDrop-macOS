import SwiftUI

struct Board: View {
    var body: some View {
        Canvas { ctx, size in
            for y in 0...Int(size.height/12) {
                for x in 0...Int(size.width/12) where (x+y)%2 == 0 {
                    ctx.fill(Path(CGRect(x:x*12,y:y*12,width:12,height:12)),with:.color(.secondary.opacity(0.13)))
                }
            }
        }.background(Color(nsColor:.textBackgroundColor))
    }
}
struct EditorCanvas: View {
    @ObservedObject var s: Studio
    let image: CGImage
    @State private var hoverPoint: CGPoint?
    @State private var previous: CGPoint?
    @State private var panOrigin = CGSize.zero
    @State private var pinch = 1.0
    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width,geo.size.height)*0.89*s.zoom
            let scale = side/CGFloat(max(image.width,image.height))
            let width = CGFloat(image.width)*scale, height = CGFloat(image.height)*scale
            let center = CGPoint(x:geo.size.width/2+s.offset.width,y:geo.size.height/2+s.offset.height)
            let origin = CGPoint(x:center.x-width/2,y:center.y-height/2)
            let point = s.work?.hotspot ?? .zero
            ZStack(alignment:.topLeading) {
                Color(nsColor:.underPageBackgroundColor)
                Board().frame(width:side,height:side).position(center)
                Image(decorative:image,scale:1).resizable().interpolation(.high).frame(width:width,height:height).position(center)
                if let crop = s.crop {
                    Rectangle().strokeBorder(.blue,style:StrokeStyle(lineWidth:2,dash:[6,3]))
                        .background(.blue.opacity(0.1))
                        .frame(width:crop.width*scale,height:crop.height*scale)
                        .position(x:origin.x+crop.midX*scale,y:origin.y+crop.midY*scale)
                }
                Path { path in
                    path.addLines(s.points.map { CGPoint(x:origin.x+$0.x*scale,y:origin.y+$0.y*scale) })
                }.stroke(.blue,lineWidth:2)
                ForEach(s.points.indices,id:\.self) { i in
                    Circle().fill(.blue).frame(width:7,height:7)
                        .position(x:origin.x+s.points[i].x*scale,y:origin.y+s.points[i].y*scale)
                }
                Image(systemName:"plus.circle.fill").symbolRenderingMode(.palette).foregroundStyle(.black,.yellow)
                    .font(.system(size:18)).shadow(radius:1)
                    .position(x:center.x+(point.x-0.5)*side,y:center.y+(point.y-0.5)*side)
                if s.tool == .erase, let pt = hoverPoint {
                    Circle().stroke(.black,lineWidth:3)
                        .overlay(Circle().stroke(.white,lineWidth:1))
                        .frame(width:s.brush,height:s.brush).position(pt)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle()).clipped()
            .onContinuousHover(coordinateSpace:.local) { phase in
                switch phase {
                case .active(let p): hoverPoint = p
                case .ended: hoverPoint = nil
                }
            }
            .gesture(DragGesture(minimumDistance:0).onChanged { value in
                let p = CGPoint(x:(value.location.x-origin.x)/scale,y:(value.location.y-origin.y)/scale)
                let start = CGPoint(x:(value.startLocation.x-origin.x)/scale,y:(value.startLocation.y-origin.y)/scale)
                switch s.tool {
                case .hot:
                    if previous == nil { s.checkpoint() }
                    let x = (value.location.x-center.x)/side+0.5
                    let y = (value.location.y-center.y)/side+0.5
                    s.work?.hotspot = CGPoint(x:max(0,min(1,x)),y:max(0,min(1,y)))
                case .pan:
                    if previous == nil { panOrigin = s.offset }
                    s.offset = CGSize(width:panOrigin.width+value.translation.width,height:panOrigin.height+value.translation.height)
                case .crop:
                    let rect = CGRect(x:start.x,y:start.y,width:p.x-start.x,height:p.y-start.y).standardized.intersection(image.bounds)
                    s.crop = rect.isEmpty ? nil : rect
                case .outline:
                    if previous == nil && image.bounds.contains(p) { s.points.append(p) }
                case .erase:
                    hoverPoint = value.location
                    if previous == nil { s.checkpoint() }
                    let r = s.brush/scale/2
                    let current = s.work?.image ?? image
                    s.work?.image = current.edited { c in
                        c.setBlendMode(.clear); c.setLineCap(.round); c.setLineWidth(r*2)
                        c.move(to:previous ?? p); c.addLine(to:p); c.strokePath()
                        c.fillEllipse(in:CGRect(x:p.x-r,y:p.y-r,width:2*r,height:2*r))
                    }
                }
                previous = p
            }.onEnded { _ in previous = nil })
            .simultaneousGesture(MagnificationGesture().onChanged { v in
                s.zoom = min(12,max(0.25,s.zoom*v/pinch)); pinch = v
            }.onEnded { _ in pinch = 1 })
            .contextMenu { Button("Undo") { s.undo() } }
        }
    }
}
struct CreateView: View {
    @ObservedObject var s: Studio
    @State private var hover = false
    var body: some View {
        HSplitView {
            VStack(spacing:0) {
                HStack {
                    Picker("Tool",selection:$s.tool) {
                        ForEach(Tool.allCases,id:\.self) { tool in Image(systemName:tool.symbol).tag(tool).help(tool.rawValue).accessibilityLabel(tool.rawValue) }
                    }.labelsHidden().pickerStyle(.segmented).frame(width:215)
                    .onChange(of:s.tool) { _ in s.points = []; s.crop = nil }
                    Text(s.tool.rawValue).foregroundStyle(.secondary)
                    Spacer()
                    Button { s.undo() } label:{ Image(systemName:"arrow.uturn.backward") }.help("Undo")
                    Button { if let im = s.work?.image, let p = s.work?.hotspot {
                        s.checkpoint(); s.work = Work(image:im.rotated(),hotspot:CGPoint(x:1-p.y,y:p.x)); s.resetView()
                    }} label:{ Image(systemName:"rotate.right") }.help("Rotate clockwise")
                    Button("Trim") { if let box = s.work?.image.visible { s.cut(box) } }
                }.padding(12).disabled(s.work == nil)
                Divider()
                if let im = s.work?.image {
                    EditorCanvas(s:s,image:im)
                } else {
                    VStack(spacing:14) {
                        Image(systemName:"photo.on.rectangle.angled").font(.system(size:50,weight:.light)).foregroundStyle(.secondary)
                        Text("Drop an image here").font(.title2.bold())
                        Text("Open a photo or paste a screenshot with ⇧⌘V.").foregroundStyle(.secondary)
                        Button("Choose Image…") { s.pick() }.controlSize(.large).buttonStyle(.borderedProminent)
                    }.frame(maxWidth:.infinity,maxHeight:.infinity).background(Color(nsColor:.underPageBackgroundColor))
                }
                Divider()
                HStack {
                    if s.tool == .crop { Button("Apply Crop") { if let box = s.crop { s.cut(box) } }.disabled(s.crop == nil) }
                    if s.tool == .outline { Button("Finish Outline") { s.outline() }.disabled(s.points.count < 3) }
                    if s.tool == .erase { Text("Brush"); Slider(value:$s.brush,in:2...100).frame(width:98) }
                    Spacer()
                    Text("\(Int(s.zoom*100))%").monospacedDigit()
                    Slider(value:$s.zoom,in:0.25...12).frame(width:100)
                    Button("Fit") { s.zoom = 1; s.offset = .zero }
                }.padding(12).disabled(s.work == nil)
            }.frame(minWidth:435)
            VStack(alignment:.leading,spacing:14) {
                Text("Cursor").font(.headline)
                TextField("Name",text:$s.name).textFieldStyle(.roundedBorder)
                HStack { Text("Size"); Spacer(); Stepper("\(s.size) px",value:$s.size,in:16...256) }
                Slider(value:Binding(get:{ Double(s.size) },set:{ s.size = Int($0) }),in:16...256,step:1)
                Toggle("Sharpen small sizes",isOn:$s.detail).disabled(s.size > 64)
                Divider()
                Text("Preview").font(.headline)
                HStack(spacing:0) {
                    ForEach([false,true],id:\.self) { dark in
                        ZStack {
                            (dark ? Color.black : Color.white)
                            if let im = s.work?.image.square(s.size,detail:s.detail) {
                                Image(decorative:im,scale:1).resizable().frame(width:CGFloat(min(92,s.size)),height:CGFloat(min(92,s.size)))
                            }
                        }
                    }
                }.frame(height:106).clipShape(RoundedRectangle(cornerRadius:9))
                Text(s.size > 92 ? "Scaled to fit" : "1 point per output pixel").font(.caption).foregroundStyle(.secondary)
                Button { s.tool = .hot } label:{ Label("Click point   \(s.hot[0]), \(s.hot[1])",systemImage:"scope") }
                Spacer()
                Text(s.status).font(.caption).foregroundStyle(.secondary)
                Button { s.save() } label:{ Text("Save Cursor").frame(maxWidth:.infinity) }.buttonStyle(.borderedProminent).controlSize(.large)
                HStack {
                    Button("Save Copy") { s.save(copy:true) }
                    Spacer()
                    Menu("Export") {
                        Button("PNG Image…") { s.export("png") }
                        Button("Windows Cursor…") { s.export("cur") }
                    }.fixedSize()
                }
            }.padding(16).frame(minWidth:224,idealWidth:248,maxWidth:310).disabled(s.work == nil)
        }.overlay { if hover { RoundedRectangle(cornerRadius:10).stroke(.blue,lineWidth:3) } }
        .dropDestination(for:URL.self) { urls,_ in
            guard let url = urls.first else { return false }; s.receive(url); return true
        } isTargeted: { hover = $0 }
    }
}
