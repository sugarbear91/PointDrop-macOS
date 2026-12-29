import AppKit
import ImageIO
import UniformTypeIdentifiers
import CoreImage

private let previewContext = CIContext()

func readFile(_ url: URL) throws -> Data {
    let f = try FileHandle(forReadingFrom: url)
    defer { try? f.close() }
    guard let data = try f.read(upToCount: 100_000_001), data.count <= 100_000_000 else { throw Problem("Empty file or larger than 100 MB.") }
    return data
}

func decodeImage(_ bytes: Data, bound: Int = 1600, package: Bool = false, index: Int = 0) throws -> CGImage {
    guard let src = CGImageSourceCreateWithData(bytes as CFData, nil),
          index < CGImageSourceGetCount(src),
          let type = CGImageSourceGetType(src) as String?,
          (package ? type == "public.png" : ["public.png","public.jpeg","public.tiff","com.compuserve.gif","public.heic","public.heif","org.webmproject.webp","com.microsoft.bmp","com.microsoft.ico"].contains(type)),
          let props = CGImageSourceCopyPropertiesAtIndex(src,index,nil) as? [CFString:Any],
          let w = props[kCGImagePropertyPixelWidth] as? Int, let h = props[kCGImagePropertyPixelHeight] as? Int,
          w > 0, h > 0, w <= 20000000 / h, !package || (max(w,h) <= bound && CGImageSourceGetCount(src) == 1) else {
        throw Problem("Unsupported image or invalid size. Use a photo up to 20 megapixels or a smaller PNG.")
    }
    let opts: [CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true, kCGImageSourceCreateThumbnailWithTransform:true, kCGImageSourceThumbnailMaxPixelSize:min(bound,max(w,h))]
    guard let im = CGImageSourceCreateThumbnailAtIndex(src,index,opts as CFDictionary) else { throw Problem() }
    return im
}
func context(_ w: Int, _ h: Int) -> CGContext {
    let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.translateBy(x:0,y:CGFloat(h)); ctx.scaleBy(x:1,y:-1)
    return ctx
}
func paint(_ ctx: CGContext, _ image: CGImage, _ box: CGRect) {
    ctx.saveGState()
    ctx.translateBy(x:box.minX,y:box.maxY); ctx.scaleBy(x:1,y:-1)
    ctx.draw(image,in:CGRect(origin:.zero,size:box.size))
    ctx.restoreGState()
}
extension CGImage {
    var bounds: CGRect { CGRect(x:0,y:0,width:width,height:height) }
    var png: Data { NSBitmapImageRep(cgImage:self).representation(using:.png,properties:[:])! }
    var ns: NSImage { NSImage(cgImage:self,size:bounds.size) }
    func square(_ n: Int, detail: Bool = false) -> CGImage {
        let ctx = context(n,n), side = CGFloat(n)
        let ratio = side / CGFloat(max(width,height))
        let w = max(1,(CGFloat(width)*ratio).rounded()), h = max(1,(CGFloat(height)*ratio).rounded())
        paint(ctx,self,CGRect(x:floor((side-w)/2),y:floor((side-h)/2),width:w,height:h))
        let im = ctx.makeImage()!
        if detail && n <= 64 {
            let filtered = CIImage(cgImage:im).applyingFilter("CIUnsharpMask",parameters:[kCIInputRadiusKey:0.65,kCIInputIntensityKey:0.85])
            return previewContext.createCGImage(filtered,from:im.bounds) ?? im
        }
        return im
    }
    func edited(_ body: (CGContext)->Void) -> CGImage {
        let c = context(width,height); paint(c,self,bounds); body(c); return c.makeImage()!
    }
    func rotated() -> CGImage {
        let c = context(height,width)
        c.translateBy(x:CGFloat(height),y:0); c.rotate(by:.pi/2); paint(c,self,bounds)
        return c.makeImage()!
    }
    var visible: CGRect? {
        let c = context(width,height); paint(c,self,bounds)
        let bytes = c.data!.assumingMemoryBound(to:UInt8.self)
        var x0 = width, x1 = -1, y0 = height, y1 = -1
        for y in 0..<height {
            for x in 0..<width where bytes[4*(y*width+x)+3] != 0 {
                x0 = min(x0,x); x1 = max(x1,x); y0 = min(y0,y); y1 = max(y1,y)
            }
        }
        return x1 < 0 ? nil : CGRect(x:x0,y:y0,width:x1-x0+1,height:y1-y0+1)
    }
    func cur(_ hot: [Int]) -> Data {
        let n = width, stride = ((n+31)/32)*4
        let c = context(n,n); paint(c,self,bounds)
        let bytes = c.data!.assumingMemoryBound(to:UInt8.self)
        var d = Data(), mask = Data(count:n*stride)
        d.put(0); d.put(2); d.put(1); d.put((n & 255)*257); d.put(0)
        d.put(hot[0]); d.put(hot[1]); d.put(40+4*n*n+mask.count,4); d.put(22,4)
        d.put(40,4); d.put(n,4); d.put(2*n,4); d.put(1); d.put(32)
        d.put(0,4); d.put(4*n*n,4); d += Data(count:16)
        for y in 0..<n {
            for x in 0..<n {
                let i = ((n-1-y)*n+x)*4, a = Int(bytes[i+3])
                for k in [2,1,0] { d.append(UInt8(clamping:Int(bytes[i+k])*255/max(1,a))) }
                d.append(UInt8(a))
                if a == 0 { mask[y*stride+x/8] |= 128 >> (x%8) }
            }
        }
        return d+mask
    }
}
