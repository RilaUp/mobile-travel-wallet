#!/usr/bin/env swift
import Foundation
import AppKit
import CoreGraphics
import PDFKit
import Vision

struct MenuItem:Decodable {let label,target:String}
struct Block: Decodable {
    let kind: String
    let text, label, detail, target: String?
    let crop: [Double]?
    let items:[MenuItem]?
}
struct Card: Decodable {let id,label,title,subtitle:String;let role:String?;let blocks:[Block]}
struct Original: Decodable {let id:String;let page:Int;let title:String}
struct Wallet: Decodable {let title:String;let pages:[Card];let originals:[Original];let footer:[[String]]?;let locale:String?;let layoutDirection:String?;let footerTargets:[String]?;let labels:[String:String]?}
struct Jump {let page:Int;let zone:CGRect;let target:String}
struct Failure:Error,CustomStringConvertible {let description:String;init(_ s:String){description=s}}
func require(_ p:Bool,_ s:String)throws {if !p {throw Failure(s)}}
func color(_ hex:Int)->NSColor {
    NSColor(srgbRed:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)
}
func raster(_ p:PDFPage,_ region:CGRect?=nil,limit:Int=1400)->CGImage {
    let r=region ?? p.bounds(for:.mediaBox)
    let scale=CGFloat(limit)/max(r.width,r.height)
    let w=max(1,Int((r.width*scale).rounded())),h=max(1,Int((r.height*scale).rounded()))
    let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(NSColor.white.cgColor);c.fill(CGRect(x:0,y:0,width:w,height:h))
    c.scaleBy(x:CGFloat(w)/r.width,y:CGFloat(h)/r.height);c.translateBy(x:-r.minX,y:-r.minY);p.draw(with:.mediaBox,to:c)
    return c.makeImage()!
}
func detect(_ image:CGImage)throws->[VNBarcodeObservation] {
    let req=VNDetectBarcodesRequest()
    req.symbologies=[.qr,.aztec]
    try VNImageRequestHandler(cgImage:image,options:[:]).perform([req])
    return (req.results ?? []).sorted{$0.boundingBox.width*$0.boundingBox.height>$1.boundingBox.width*$1.boundingBox.height}
}
func printSheets(_ result:PDFDocument, count:Int, folder:URL)throws {
    let fm=FileManager.default;try fm.createDirectory(at:folder,withIntermediateDirectories:true)
    for first in stride(from:0,to:result.pageCount,by:6) {
        let w=930,h=1250
        let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(color(0xE7E4DA).cgColor);c.fill(CGRect(x:0,y:0,width:w,height:h))
        NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(cgContext:c,flipped:false)
        for index in first..<min(first+6,result.pageCount) {
            let i=index-first, x=CGFloat(18+(i%3)*308), y=CGFloat(16+(1-i/3)*624)
            let image=raster(result.page(at:index)!,limit:590)
            let maxW:CGFloat=278,maxH:CGFloat=578,sc=min(maxW/CGFloat(image.width),maxH/CGFloat(image.height))
            let dw=CGFloat(image.width)*sc,dh=CGFloat(image.height)*sc
            c.draw(image,in:CGRect(x:x+(maxW-dw)/2,y:y+25+(maxH-dh)/2,width:dw,height:dh))
            NSAttributedString(string:"\(index+1)  •  " + (index<count ? "REBUILT" : "ISSUER ORIGINAL"),attributes:[.font:NSFont.systemFont(ofSize:15,weight:.semibold),.foregroundColor:color(0x263A31)]).draw(at:CGPoint(x:x,y:y+1))
        }
        NSGraphicsContext.restoreGraphicsState()
        try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!.write(to:folder.appendingPathComponent(String(format:"pages-%02d-%02d.png",first+1,min(first+6,result.pageCount))))
    }
    for index in [0,1,2,4,7,16] where index<count {
        let im = raster(result.page(at:index)!,limit:1040)
        try NSBitmapImageRep(cgImage:im).representation(using:.png,properties:[:])!.write(to:folder.appendingPathComponent("page-\(index+1).png"))
    }
}
func run()throws {
    let argv=CommandLine.arguments
    try require(argv.count==5,"Usage: renderer SPEC SOURCE_PDF OUTPUT_PDF QA_FOLDER")
    let spec=try JSONDecoder().decode(Wallet.self,from:Data(contentsOf:URL(fileURLWithPath:argv[1])))
    try require(!spec.pages.isEmpty,"At least one authored page is required")
    let source: PDFDocument?
    if argv[2]=="-" {
        try require(spec.originals.isEmpty,"An evidence PDF is required when original pages are requested")
        source=nil
    } else {
        guard let pdf=PDFDocument(url:URL(fileURLWithPath:argv[2])), !pdf.isLocked else {throw Failure("Cannot read evidence PDF")}
        source=pdf
    }
    let output=URL(fileURLWithPath:argv[3]),qa=URL(fileURLWithPath:argv[4])
    try require(!FileManager.default.fileExists(atPath:output.path),"Choose a new output file")
    let ids=spec.pages.map(\.id)+spec.originals.map(\.id)
    let locale = (spec.locale ?? "en").replacingOccurrences(of:"_",with:"-").lowercased()
    let base = String(locale.split(separator:"-").first ?? "")
    let key = base=="zh" && ["hant","tw","hk","mo"].contains(where:{locale.split(separator:"-").contains(Substring($0))}) ? "zh-hant" : base
    let rtl = (spec.layoutDirection ?? (["ar","fa","ur","he"].contains(base) ? "rtl" : "ltr"))=="rtl"
    try require(!locale.isEmpty && (spec.layoutDirection==nil || ["ltr","rtl"].contains(spec.layoutDirection!)),"Invalid locale or layout direction")
    let dictionaries:[String:[String:String]] = [
        "en":["home":"HOME","tickets":"TICKETS","proof":"PROOF","localTimes":"TRAVEL WALLET  /  LOCAL TIMES"],
        "zh":["home":"首页","tickets":"票码","proof":"凭证","localTimes":"旅行手册 / 当地时间"],
        "zh-hant":["home":"首頁","tickets":"票券","proof":"憑證","localTimes":"旅行手冊 / 當地時間"],
        "ja":["home":"ホーム","tickets":"チケット","proof":"予約書類","localTimes":"旅行手帳 / 現地時間"],
        "de":["home":"START","tickets":"TICKETS","proof":"BELEGE","localTimes":"REISEMAPPE / ORTSZEIT"]
    ]
    let roles=["home","tickets","proof","localTimes"]
    let custom=spec.labels ?? [:]
    try require(custom.keys.allSatisfy{roles.contains($0)},"Unknown UI label key")
    let ui=(dictionaries[key] ?? [:]).merging(custom){_,v in v}
    try require(roles.allSatisfy{!(ui[$0] ?? "").trimmingCharacters(in:.whitespacesAndNewlines).isEmpty},
        "Provide localized labels for home, tickets, proof and localTimes")
    let destinationKeys=spec.footerTargets ?? ["home","codes","overview"]
    let footer = spec.footer ?? zip(roles.prefix(3),destinationKeys).map{[ui[$0.0]!,$0.1]}
    try require(Set(ids).count==ids.count && footer.count==3 && footer.allSatisfy({$0.count==2 && ids.contains($0[1])}),"Duplicate or missing page ID")
    var proof:[String:PDFPage]=[:]
    for rec in spec.originals {
        guard rec.page>0,let p=source?.page(at:rec.page-1) else {throw Failure("Missing evidence: \(rec.id)")}
        proof[rec.id]=p
    }
    let W:CGFloat=390,H:CGFloat=844,M:CGFloat=28,maxBody:CGFloat=748
    let paper=color(0xF8F4EB),ink=color(0x263A31),pine=color(0x315847),muted=color(0x536259),rule=color(0xD8D3C5),soft=color(0xE9EEE4)
    let tmp=qa.appendingPathComponent("authored.pdf")
    try FileManager.default.createDirectory(at:qa,withIntermediateDirectories:true)
    var media=CGRect(x:0,y:0,width:W,height:H)
    guard let ctx=CGContext(tmp as CFURL,mediaBox:&media,nil) else {throw Failure("Cannot create authored pages")}
    var destinations:[String:Int]=[:],links:[Jump]=[],y:CGFloat=0,idx=0,bottoms:[String:Double]=[:]
    var codes:[(outPage:Int,rect:CGRect,source:PDFPage,crop:CGRect,expected:String?,tag:String)]=[]
    func leadingX(_ x:CGFloat,_ w:CGFloat)->CGFloat {rtl ? W-x-w : x}
    func box(_ top:CGFloat,_ ht:CGFloat,_ x:CGFloat=28,_ w:CGFloat=334)->CGRect {CGRect(x:leadingX(x,w),y:H-top-ht,width:w,height:ht)}
    func style(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight,_ c:NSColor,_ line:CGFloat)->NSAttributedString {
        let p=NSMutableParagraphStyle();p.minimumLineHeight=line;p.maximumLineHeight=line;p.lineBreakMode = .byWordWrapping
        p.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
        p.alignment = rtl ? .right : .left
        let medium = weight == .semibold || weight == .medium
        let preferred: String? = key == "zh" ? (medium ? "PingFangSC-Semibold" : "PingFangSC-Regular") :
            key == "zh-hant" ? (medium ? "PingFangTC-Semibold" : "PingFangTC-Regular") :
            key == "ja" ? (medium ? "HiraginoSans-W6" : "HiraginoSans-W3") : nil
        let font = preferred.flatMap { NSFont(name:$0,size:size) } ?? NSFont.systemFont(ofSize:size,weight:weight)
        return NSAttributedString(string:s,attributes:[.font:font,.foregroundColor:c,.paragraphStyle:p])
    }

    func measured(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight,_ c:NSColor,_ line:CGFloat,_ w:CGFloat)->CGFloat {
        ceil(style(s,size,weight,c,line).boundingRect(with:NSSize(width:w,height:10000),options:[.usesLineFragmentOrigin,.usesFontLeading]).height)+2
    }
    func drawAt(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight,_ c:NSColor,_ line:CGFloat,_ top:CGFloat,_ x:CGFloat,_ w:CGFloat)->CGFloat {
        let a=style(s,size,weight,c,line)
        let h=ceil(a.boundingRect(with:NSSize(width:w,height:10000),options:[.usesLineFragmentOrigin,.usesFontLeading]).height)+2
        a.draw(with:box(top,h,x,w),options:[.usesLineFragmentOrigin,.usesFontLeading]);return max(line,h)
    }
    func txt(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight = .regular,_ c:NSColor?=nil,_ line:CGFloat,_ x:CGFloat=28,_ w:CGFloat=334){
        y += drawAt(s,size,weight,c ?? ink,line,y,x,w)
    }
    func hair(_ at:CGFloat,_ x:CGFloat=28,_ w:CGFloat=334) {
        let origin=leadingX(x,w)
        ctx.setStrokeColor(rule.cgColor);ctx.setLineWidth(0.6);ctx.move(to:CGPoint(x:origin,y:H-at));ctx.addLine(to:CGPoint(x:origin+w,y:H-at));ctx.strokePath()
    }
    func drawChevron(_ top:CGFloat) {
        let r=box(top,20,W-M-12,12), dir:CGFloat=rtl ? -1 : 1
        ctx.saveGState();ctx.setStrokeColor(pine.cgColor);ctx.setLineWidth(1.4);ctx.setLineCap(.round);ctx.setLineJoin(.round)
        ctx.move(to:CGPoint(x:r.midX-dir*2.5,y:r.midY+3.8))
        ctx.addLine(to:CGPoint(x:r.midX+dir*2,y:r.midY))
        ctx.addLine(to:CGPoint(x:r.midX-dir*2.5,y:r.midY-3.8))
        ctx.strokePath();ctx.restoreGState()
    }
    func link(_ title:String,_ target:String,_ compact:Bool=false) {
        let start=y, ht=max(compact ? 41 : 44,measured(title,15,.semibold,pine,20,303)+20)
        hair(start);_ = drawAt(title,15,.semibold,pine,20,start+10,M,303)
        drawChevron(start+9)
        links.append(Jump(page:idx,zone:box(start,ht,M,W-2*M),target:target));y += ht
    }
    for card in spec.pages {
        idx=destinations.count;destinations[card.id]=idx
        ctx.beginPDFPage(nil);NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false)
        ctx.setFillColor(paper.cgColor);ctx.fill(media)
        ctx.setFillColor(pine.cgColor);ctx.fill(box(25,2,M,38))
        y=42;txt(card.label,11,.semibold,pine,15);y += 8
        txt(card.title,30,.semibold,ink,36);y += 7
        txt(card.subtitle,15,.medium,muted,21);y += 22
        for (blockIndex,b) in card.blocks.enumerated() {
            switch b.kind {
            case "row":
                if let label=b.label {
                    if (card.role=="day" || (card.role==nil && card.id.first=="d")),label.range(of:"^[0-9]{1,2}:[0-9]{2}",options:.regularExpression) != nil {
                        txt(label,22,.semibold,pine,27)
                    } else {txt(label,12,.semibold,pine,17)}
                    y += 3
                }
                let start=y
                if let text=b.text {txt(text,18,.semibold,ink,23,M,b.target==nil ? 334 : 308)}
                if let detail=b.detail, !detail.isEmpty{y += 2;txt(detail,15,.regular,muted,21)}
                if let target=b.target {
                    drawChevron(start)
                    links.append(Jump(page:idx,zone:box(start,max(35,y-start),M,W-2*M),target:target))
                }
                y += 16
                if blockIndex+1<card.blocks.count && card.blocks[blockIndex+1].kind=="row"{hair(y);y += 15}
                else {y += 9}
            case "heading":
                y += 11;txt(b.text ?? "",19,.semibold,ink,25);y += 8
            case "body":
                txt(b.text ?? "",17,.regular,ink,25);y += 16
            case "note":
                y += 12;txt(b.text ?? "",14,.regular,muted,20);y += 9
            case "notice":
                y += 4
                let start=y,s=b.text ?? ""
                let a=style(s,15,.regular,ink,22)
                let h=ceil(a.boundingRect(with:NSSize(width:306,height:1000),options:[.usesLineFragmentOrigin,.usesFontLeading]).height)+4
                ctx.setFillColor(soft.cgColor);ctx.fill(box(y,h+24))
                y += 11;txt(s,15,.regular,ink,22,M+14,306)
                y=max(y,start+h+24)+14
            case "link":
                guard let t=b.target,let s=b.text else {throw Failure("Link metadata missing")}
                link(s,t,card.id=="originals")
            case "daygrid":
                let items=b.items ?? []
                try require(!items.isEmpty && items.count<=12 && items.allSatisfy{ids.contains($0.target)},"Invalid jump-grid entries")
                let col:CGFloat=167
                for start in stride(from:0,to:items.count,by:2) {
                    let pair=items[start..<min(start+2,items.count)]
                    let row=max(49,(pair.map{measured($0.label,14,.semibold,pine,20,col-16)}.max() ?? 0)+23)
                    for (i,item) in pair.enumerated(){
                        let x=M+CGFloat(i)*col
                        hair(y,x,col-11)
                        _=drawAt(item.label,14,.semibold,pine,20,y+11,x,col-16)
                        links.append(Jump(page:idx,zone:box(y,row-2,x,col-11),target:item.target))
                    }
                    y += row
                }
                y += 3
            case "code":
                guard let tag=b.target,let p=proof[tag] else {throw Failure("Missing QR source")}
                let full=p.bounds(for:.mediaBox)
                var crop:CGRect
                if let a=b.crop,a.count==4 {crop=CGRect(x:a[0],y:a[1],width:a[2],height:a[3])}
                else {
                    guard let hit=try detect(raster(p)).first else {throw Failure("Cannot locate original code: \(tag)")}
                    let r=hit.boundingBox
                    let bounds=CGRect(x:full.minX+r.minX*full.width,y:full.minY+r.minY*full.height,width:r.width*full.width,height:r.height*full.height)
                    let pad=max(8,max(bounds.width,bounds.height)*0.15)
                    crop=bounds.insetBy(dx:-pad,dy:-pad).intersection(full)
                }
                try require(full.contains(crop) && crop.width>10 && crop.height>10,"Invalid code crop: \(tag)")
                let hit=try detect(raster(p,crop,limit:1100)).first
                let expected=hit?.payloadStringValue
                try require(expected != nil || b.crop != nil,"Could not decode selected source: \(tag)")
                let factor=min(300/crop.width,320/crop.height),w=crop.width*factor,h=crop.height*factor
                let r=box(y,h,(W-w)/2,w)
                ctx.setFillColor(NSColor.white.cgColor);ctx.fill(r.insetBy(dx:-8,dy:-8))
                ctx.saveGState();ctx.clip(to:r);ctx.translateBy(x:r.minX,y:r.minY);ctx.scaleBy(x:factor,y:factor);ctx.translateBy(x:-crop.minX,y:-crop.minY);p.draw(with:.mediaBox,to:ctx);ctx.restoreGState()
                codes.append((idx,r,p,crop,expected,tag));y += h+27
            default:throw Failure("Unsupported block role: \(b.kind)")
            }
        }
        try require(y<maxBody,"Page \(idx+1), \(card.id), overflows body: \(y)")
        bottoms[card.id]=Double(y)
        hair(767)
        for (i,n) in footer.enumerated(){
            let x=M+CGFloat(i)*111.33
            try require(measured(n[0],11,.semibold,pine,15,103)<34,"Shorten a footer label before rendering")
            _=drawAt(n[0],11,.semibold,pine,15,782,x,103)
            links.append(Jump(page:idx,zone:box(771,41,x,104),target:n[1]))
        }
        let footerLineHeight = measured(ui["localTimes"]!,9,.medium,muted,13,255)
        try require(footerLineHeight<=24,"Shorten the local-time footer label")
        _=drawAt(ui["localTimes"]!,9,.medium,muted,13,min(820,842-footerLineHeight),M,255)
        _=drawAt(String(format:"%02d",idx+1),10,.semibold,muted,14,819,W-M-18,18)
        NSGraphicsContext.restoreGraphicsState();ctx.endPDFPage()
    }
    ctx.closePDF()
    guard let layout=PDFDocument(url:tmp) else {throw Failure("Cannot read freshly composed pages")}
    try require(layout.pageCount==spec.pages.count,"Authored page count changed")
    let doc=PDFDocument()
    for i in 0..<layout.pageCount {doc.insert(layout.page(at:i)!.copy() as! PDFPage,at:doc.pageCount)}
    for rec in spec.originals {
        destinations[rec.id]=doc.pageCount
        doc.insert(proof[rec.id]!.copy() as! PDFPage,at:doc.pageCount)
    }
    for jump in links {
        let anno=PDFAnnotation(bounds:jump.zone,forType:.link,withProperties:nil)
        let border=PDFBorder();border.lineWidth=0;anno.border=border
        if let dest=destinations[jump.target],let p=doc.page(at:dest) {
            anno.action=PDFActionGoTo(destination:PDFDestination(page:p,at:CGPoint(x:0,y:p.bounds(for:.mediaBox).maxY)))
        } else if let u=URL(string:jump.target),["https","tel"].contains(u.scheme ?? "") {
            anno.action=PDFActionURL(url:u)
        } else {throw Failure("Unresolved link target: \(jump.target)")}
        doc.page(at:jump.page)!.addAnnotation(anno)
    }
    let outline=PDFOutline()
    for (i,label) in (spec.pages.map(\.title)+spec.originals.map(\.title)).enumerated() {
        let p=doc.page(at:i)!,o=PDFOutline();o.label = label
        o.destination=PDFDestination(page:p,at:CGPoint(x:0,y:p.bounds(for:.mediaBox).maxY));outline.insertChild(o,at:i)
    }
    doc.outlineRoot=outline
    doc.documentAttributes=[PDFDocumentAttribute.titleAttribute:spec.title]
    let validationPDF=qa.appendingPathComponent("validated.pdf")
    try require(doc.write(to:validationPDF),"Cannot serialize PDF")
    guard let saved=PDFDocument(url:validationPDF) else {throw Failure("Cannot validate serialized file")}
    try require(saved.pageCount==ids.count && saved.outlineRoot?.numberOfChildren==ids.count,"Missing page or bookmark: \(saved.pageCount)/\(saved.outlineRoot?.numberOfChildren ?? 0) expected \(ids.count)")
    for j in links {
        let p=saved.page(at:j.page)!
        let matches=p.annotations.filter{abs($0.bounds.minX-j.zone.minX)<0.05 && abs($0.bounds.minY-j.zone.minY)<0.05}
        try require(matches.contains { ann in
            if let to=destinations[j.target],let go=ann.action as? PDFActionGoTo,let target=go.destination.page{return saved.index(for:target)==to}
            if let u=(ann.action as? PDFActionURL)?.url{return u.absoluteString==j.target}
            return false
        },"Bad link on composed page \(j.page+1)")
    }
    let visibleFooter=saved.page(at:0)?.string ?? ""
    let normalize: (String)->String = { $0.precomposedStringWithCompatibilityMapping.replacingOccurrences(of:"⻚",with:"页").components(separatedBy:.whitespacesAndNewlines).joined() }
    if !rtl {
        for label in footer.map({$0[0]})+[ui["localTimes"]!] {
            try require(normalize(visibleFooter).contains(normalize(label)),"Localized footer not extractable")
        }
    }
    var decodeCount=0,pixelCount=0
    for code in codes {
        let original=raster(code.source,code.crop,limit:1100), new=raster(saved.page(at:code.outPage)!,code.rect,limit:1100)
        if let expected=code.expected, let found=try detect(new).first?.payloadStringValue {
            try require(found==expected,"Code changed: \(code.tag)")
            decodeCount += 1
        } else {
            let da=original.dataProvider!.data!, db=new.dataProvider!.data!
            let a=CFDataGetBytePtr(da)!,b=CFDataGetBytePtr(db)!
            try require(original.width==new.width && original.height==new.height,"Code size drift")
            var diff=0
            for k in 0..<original.height {for x in 0..<original.width {
                if (a[k*original.bytesPerRow+x*4]<100) != (b[k*new.bytesPerRow+x*4]<100) {diff += 1}
            }}
            try require(Double(diff)/Double(original.width*original.height)<0.003,"Code pixels changed: \(code.tag)")
            pixelCount += 1
        }
    }
    for rec in spec.originals {
        let p=proof[rec.id]!,q=saved.page(at:destinations[rec.id]!)!
        let a=raster(p,limit:720),b=raster(q,limit:720)
        try require(p.bounds(for:.mediaBox)==q.bounds(for:.mediaBox) && p.string==q.string && a.dataProvider!.data! as Data == b.dataProvider!.data! as Data,"Original page changed: \(rec.id)")
    }
    try printSheets(saved,count:spec.pages.count,folder:qa)
    let receipt:[String:Any]=["locale":locale,"layoutDirection":rtl ? "rtl" : "ltr","labels":ui,"pages":saved.pageCount,"authored":spec.pages.count,"untouchedOriginals":spec.originals.count,"verifiedLinks":links.count,"verifiedPayloads":decodeCount,"verifiedByPixels":pixelCount,"bookmarks":outline.numberOfChildren,"pageMap":destinations.mapValues{$0+1},"bodyBottom":bottoms]
    let receiptData=try JSONSerialization.data(withJSONObject:receipt,options:[.sortedKeys,.prettyPrinted])
    try receiptData.write(to:qa.appendingPathComponent("validation.json"))
    try Data(contentsOf:validationPDF).write(to:output,options:.withoutOverwriting)
    print(String(decoding:receiptData,as:UTF8.self))
}
do {try run()} catch {fputs("Wallet rebuild failed: \(error)\n",stderr);exit(1)}
