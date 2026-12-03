#!/usr/bin/env swift
import AppKit
import Foundation
import PDFKit

let args=CommandLine.arguments
guard args.count==3,
      let doc=PDFDocument(url:URL(fileURLWithPath:args[1])),
      doc.pageCount>=3 else {
    fputs("Usage: swift render_editorial_preview.swift synthetic-editorial.pdf output.png\n",stderr)
    exit(1)
}
guard let cover=doc.page(at:0)?.string, cover.contains("Fictional itinerary"),
      cover.contains("No real booking") else {
    fputs("Refusing to render a public preview from anything other than the fictional fixture.\n",stderr)
    exit(1)
}
func color(_ hex:Int)->NSColor {
    NSColor(srgbRed:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)
}
let W=1560,H=1110
let ctx=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:W*4,
    space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
let backdrop=color(0xE7E6DC),ink=color(0x263A31),muted=color(0x536259),pine=color(0x315847),edge=color(0xD8D3C5)
ctx.setFillColor(backdrop.cgColor);ctx.fill(CGRect(x:0,y:0,width:W,height:H))
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false)
func text(_ value:String,_ size:CGFloat,_ weight:NSFont.Weight,_ fill:NSColor,_ x:CGFloat,_ y:CGFloat,_ tracking:CGFloat=0){
    NSAttributedString(string:value,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:fill,.kern:tracking]).draw(at:CGPoint(x:x,y:y))
}
text("MOBILE TRAVEL WALLET",14,.semibold,pine,112,1066,2.2)
text("Your trip, at a glance.",40,.semibold,ink,112,1014,-1.1)
text("A fictional itinerary rendered with the same template as the travel wallet.",17,.regular,muted,112,984)
for (i,label) in ["01  /  START HERE","02  /  JOURNEY OVERVIEW","03  /  TODAY’S PLAN"].enumerated() {
    let x=CGFloat(112+i*472), y:CGFloat=79, page=doc.page(at:i)!
    text(label,13,.semibold,pine,x,947,1.35)
    let r=CGRect(x:x,y:y,width:390,height:844)
    ctx.saveGState()
    ctx.setShadow(offset:CGSize(width:0,height:-6),blur:13,color:color(0xA6A49B).withAlphaComponent(0.38).cgColor)
    ctx.setFillColor(color(0xF8F4EB).cgColor);ctx.fill(r)
    ctx.restoreGState()
    ctx.saveGState()
    let bounds=page.bounds(for:.mediaBox)
    ctx.translateBy(x:r.minX,y:r.minY)
    ctx.scaleBy(x:r.width/bounds.width,y:r.height/bounds.height)
    ctx.translateBy(x:-bounds.minX,y:-bounds.minY)
    page.draw(with:.mediaBox,to:ctx)
    ctx.restoreGState()
    ctx.setStrokeColor(edge.cgColor);ctx.setLineWidth(0.75);ctx.stroke(r.insetBy(dx:0.35,dy:0.35))
}
text("FICTIONAL SAMPLE  /  NO REAL BOOKINGS OR VALID TICKETS",12,.semibold,muted,112,31,1.35)
NSGraphicsContext.restoreGraphicsState()
let file=URL(fileURLWithPath:args[2])
let data=NSBitmapImageRep(cgImage:ctx.makeImage()!).representation(using:.png,properties:[:])!
try data.write(to:file,options:.atomic)
print("Rendered three actual editorial PDF pages (\(W) × \(H))")
