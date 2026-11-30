#!/usr/bin/env swift
import Foundation
import AppKit
import PDFKit
import CoreGraphics

struct Wallet: Decodable {let title:String; let pages:[Card]; let navigation:[Nav]?; let originals:[Original]?}
struct Card: Decodable {let id:String; let eyebrow:String; let title:String; let blocks:[Block]}
struct Nav: Decodable {let label:String; let target:String}
struct Original: Decodable {let id:String; let path:String; let page:Int; let title:String}
struct Block: Decodable {let type:String; let text:String?; let label:String?; let value:String?; let target:String?; let url:String?; let original_id:String?; let crop:[Double]?}
struct PendingLink {let page:Int; let rect:CGRect; let target:String; let external:Bool}
struct CodeCheck {let page:Int; let rect:CGRect; let originalID:String; let crop:CGRect}
struct Failure: Error, CustomStringConvertible {let description:String; init(_ text:String){description=text}}
func require(_ ok:Bool,_ message:String)throws {if !ok {throw Failure(message)}}
let args=CommandLine.arguments
func run() throws {
 try require(args.count == 3,"Usage: swift build_mobile_pdf.swift input.json output.pdf")
 let configURL=URL(fileURLWithPath:args[1]).standardizedFileURL
 let outputURL=URL(fileURLWithPath:args[2]).standardizedFileURL
 try require(!FileManager.default.fileExists(atPath:outputURL.path),"Output exists; select a new filename")
 let spec=try JSONDecoder().decode(Wallet.self,from:Data(contentsOf:configURL))
 try require(!spec.pages.isEmpty,"At least one page is required")
 let originals=spec.originals ?? []
 let ids=spec.pages.map(\.id)+originals.map(\.id)
 try require(Set(ids).count==ids.count && ids.allSatisfy({!$0.isEmpty}),"Page/original IDs must be nonempty and unique")
 let navigation=spec.navigation ?? [Nav(label:"HOME",target:spec.pages[0].id)]
 try require(navigation.count <= 3,"At most three footer buttons are supported")
 for n in navigation {try require(ids.contains(n.target),"Missing navigation target: \(n.target)");try require(n.label.count<=14,"Footer label too long")}
 var sources=[String:PDFPage](),sourceDocs=[PDFDocument]()
 for o in originals {
  let url=URL(fileURLWithPath:o.path,relativeTo:configURL.deletingLastPathComponent()).standardizedFileURL
  try require(url != outputURL,"Output must not replace a source")
  guard let doc=PDFDocument(url:url),o.page>=1,o.page<=doc.pageCount,let p=doc.page(at:o.page-1) else {throw Failure("Cannot read original PDF/page: \(o.id)")}
  try require(!doc.isLocked,"Original PDF is locked: \(o.id)")
  sourceDocs.append(doc);sources[o.id]=p
 }
 func externalURL(_ raw:String)throws->URL {
  guard let u=URL(string:raw) else {throw Failure("Invalid external URL")}
  if u.scheme=="https" {try require(u.host != nil && u.user==nil && u.password==nil,"HTTPS URL must have a host and no credentials")}
  else if u.scheme=="tel" {try require(raw.range(of:"^tel:\\+[0-9]{5,15}$",options:.regularExpression) != nil,"Use international tel:+digits")}
  else {throw Failure("Only HTTPS and tel:+ external links are permitted")}
  return u
 }
 for card in spec.pages {for b in card.blocks {
  switch b.type {
  case "text","note","heading": try require(b.text != nil,"Text block requires text")
  case "field":try require(b.label != nil && b.value != nil,"Field requires label and value")
  case "link":
   try require(b.text != nil && ((b.target != nil) != (b.url != nil)),"Link requires text and exactly one target/url")
   if let t=b.target {try require(ids.contains(t),"Missing link target: \(t)")}
   if let u=b.url {_ = try externalURL(u)}
  case "code":
   guard let id=b.original_id,let p=sources[id],let a=b.crop,a.count==4,a.allSatisfy({$0.isFinite}) else {throw Failure("Code requires original_id and four finite crop coordinates")}
   let r=CGRect(x:a[0],y:a[1],width:a[2],height:a[3])
   try require(r.width>0 && r.height>0 && p.bounds(for:.mediaBox).contains(r),"Code crop outside original page")
   try require(p.rotation==0,"Rotate/normalize source deliberately before cropping; rotated pages are unsupported")
  default:throw Failure("Unknown block type: \(b.type)")
  }
 }}
 let W:CGFloat=390,H:CGFloat=844,M:CGFloat=24,bottom:CGFloat=754
 let green=NSColor(calibratedRed:0.13,green:0.34,blue:0.29,alpha:1),ink=NSColor(calibratedWhite:0.15,alpha:1),muted=NSColor(calibratedWhite:0.42,alpha:1),pale=NSColor(calibratedRed:0.92,green:0.95,blue:0.93,alpha:1)
 let temp=FileManager.default.temporaryDirectory.appendingPathComponent("travel-wallet-\(UUID().uuidString).pdf")
 defer {try? FileManager.default.removeItem(at:temp)}
 var media=CGRect(x:0,y:0,width:W,height:H)
 guard let ctx=CGContext(temp as CFURL,mediaBox:&media,nil) else {throw Failure("Cannot create temporary PDF")}
 var y:CGFloat=0,pageIndex = -1,links=[PendingLink](),checks=[CodeCheck](),destinations=[String:Int](),pageTitles=[String](),active:Card?=nil
 func rect(_ top:CGFloat,_ h:CGFloat,_ x:CGFloat=24,_ w:CGFloat=342)->CGRect {CGRect(x:x,y:H-top-h,width:w,height:h)}
 func attributed(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight,_ color:NSColor)->NSAttributedString {let p=NSMutableParagraphStyle();p.lineSpacing=3;p.lineBreakMode = .byWordWrapping;return NSAttributedString(string:s,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color,.paragraphStyle:p])}
 func height(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight = .regular,_ width:CGFloat=342)->CGFloat {ceil(attributed(s,size,weight,ink).boundingRect(with:NSSize(width:width,height:100000),options:[.usesLineFragmentOrigin,.usesFontLeading]).height)+2}
 func draw(_ s:String,_ size:CGFloat=16,_ weight:NSFont.Weight = .regular,_ color:NSColor?=nil){let a=attributed(s,size,weight,color ?? ink);let h=height(s,size,weight);a.draw(with:rect(y,h),options:[.usesLineFragmentOrigin,.usesFontLeading]);y += h}
 func finish(){if pageIndex<0{return};for (i,n) in navigation.enumerated(){let w=(W-2*M-CGFloat(max(navigation.count-1,0))*6)/CGFloat(navigation.count);let x=M+CGFloat(i)*(w+6);ctx.setFillColor(pale.cgColor);ctx.fill(rect(779,30,x,w));let a=attributed(n.label,10.5,.semibold,green);a.draw(at:CGPoint(x:x+8,y:H-800));links.append(PendingLink(page:pageIndex,rect:rect(779,30,x,w),target:n.target,external:false))};let a=attributed("TIMES AS STATED  /  \(pageIndex+1)",9,.regular,muted);a.draw(at:CGPoint(x:M,y:15));NSGraphicsContext.restoreGraphicsState();ctx.endPDFPage()}
 func start(_ c:Card,_ continued:Bool=false)throws {
  finish();pageIndex += 1;active=c;if !continued{destinations[c.id]=pageIndex};let title=c.title+(continued ? " (continued)":"");pageTitles.append(title)
  ctx.beginPDFPage(nil);NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false);ctx.setFillColor(NSColor.white.cgColor);ctx.fill(media);ctx.setFillColor(green.cgColor);ctx.fill(CGRect(x:0,y:H-8,width:W,height:8));y=29;draw(c.eyebrow.uppercased(),11,.semibold,green);y += 8;draw(title,29,.semibold);y += 17
  try require(y<300,"Shorten oversized page header")
 }
 func reserve(_ h:CGFloat)throws {if y+h>bottom{try start(active!,true)};try require(y+h<=bottom,"Block too tall; split or shorten it")}
 func paragraph(_ s:String,_ size:CGFloat,_ weight:NSFont.Weight = .regular,_ color:NSColor?=nil)throws {
  if height(s,size,weight)<=bottom-y{draw(s,size,weight,color);return}
  let words=s.components(separatedBy:" ");var line=""
  for word in words {let candidate=line.isEmpty ? word:line+" "+word
   if height(candidate,size,weight)>bottom-y {
    if !line.isEmpty{draw(line,size,weight,color);line="";try start(active!,true)}
    else if y>300 {try start(active!,true)}
    try require(height(word,size,weight)<=bottom-y,"Unbreakable text is too long")
   }
   line=line.isEmpty ? word:line+" "+word
  }
  if !line.isEmpty{draw(line,size,weight,color)}
 }
 func button(_ title:String,_ target:String,_ external:Bool=false)throws {
  let h=max(40,height(title,14,.semibold,318)+18);try reserve(h+8);let top=y;ctx.setFillColor(pale.cgColor);ctx.fill(rect(top,h));let a=attributed(title,14,.semibold,green);a.draw(with:rect(top+9,h-18,M+12,318),options:[.usesLineFragmentOrigin,.usesFontLeading]);links.append(PendingLink(page:pageIndex,rect:rect(top,h),target:target,external:external));y += h+8
 }
 for c in spec.pages {try start(c);for b in c.blocks {
  switch b.type {
  case "text":try paragraph(b.text!,16);y += 10
  case "note":try paragraph(b.text!,14,.regular,muted);y += 8
  case "heading":try reserve(height(b.text!,20,.semibold)+60);draw(b.text!,20,.semibold,green);y += 9
  case "field":try reserve(height(b.label!.uppercased(),10.5,.semibold)+40);draw(b.label!.uppercased(),10.5,.semibold,muted);try paragraph(b.value!,16);y += 10
  case "link":try button(b.text!,b.target ?? b.url!,b.url != nil)
  case "code":
   let a=b.crop!,crop=CGRect(x:a[0],y:a[1],width:a[2],height:a[3]);let factor=min(320/crop.width,340/crop.height),w=crop.width*factor,h=crop.height*factor;try reserve(h+80);let r=rect(y,h,(W-w)/2,w);ctx.saveGState();ctx.clip(to:r);ctx.translateBy(x:r.minX,y:r.minY);ctx.scaleBy(x:factor,y:factor);ctx.translateBy(x:-crop.minX,y:-crop.minY);sources[b.original_id!]!.draw(with:.mediaBox,to:ctx);ctx.restoreGState();checks.append(CodeCheck(page:pageIndex,rect:r,originalID:b.original_id!,crop:crop));y += h+14;try button("Complete original ticket",b.original_id!)
  default:break
  }
 }}
 finish();ctx.closePDF()
 guard let layout=PDFDocument(url:temp) else {throw Failure("Cannot reopen rendered PDF")}
 let doc=PDFDocument()
 for i in 0..<layout.pageCount {doc.insert(layout.page(at:i)!.copy() as! PDFPage,at:doc.pageCount)}
 for o in originals {destinations[o.id]=doc.pageCount;doc.insert(sources[o.id]!.copy() as! PDFPage,at:doc.pageCount);pageTitles.append(o.title)}
 for l in links {
  let a=PDFAnnotation(bounds:l.rect,forType:.link,withProperties:nil);let border=PDFBorder();border.lineWidth=0;a.border=border
  if l.external {a.action=PDFActionURL(url:try externalURL(l.target))}
  else {guard let i=destinations[l.target],let p=doc.page(at:i) else {throw Failure("Unresolved internal link")};a.action=PDFActionGoTo(destination:PDFDestination(page:p,at:CGPoint(x:0,y:p.bounds(for:.mediaBox).height)))}
  doc.page(at:l.page)!.addAnnotation(a)
 }
 let outline=PDFOutline();for i in 0..<doc.pageCount {let p=doc.page(at:i)!;let o=PDFOutline();o.label=pageTitles[i];o.destination=PDFDestination(page:p,at:CGPoint(x:0,y:p.bounds(for:.mediaBox).height));outline.insertChild(o,at:i)};doc.outlineRoot=outline
 doc.documentAttributes=[PDFDocumentAttribute.titleAttribute:spec.title]
 // Verify a saved serialization before exposing the output as complete.
 let serialized=FileManager.default.temporaryDirectory.appendingPathComponent("travel-wallet-saved-\(UUID().uuidString).pdf")
 defer {try? FileManager.default.removeItem(at:serialized)}
 try require(doc.write(to:serialized),"Cannot serialize PDF")
 guard let saved=PDFDocument(url:serialized) else {throw Failure("Cannot reopen saved PDF")}
 let data=try Data(contentsOf:serialized)
 func pixels(_ p:PDFPage,_ r:CGRect)->[UInt8]{let n=900;var bytes=[UInt8](repeating:255,count:n*n*4);bytes.withUnsafeMutableBytes {b in let c=CGContext(data:b.baseAddress,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!;c.setFillColor(NSColor.white.cgColor);c.fill(CGRect(x:0,y:0,width:n,height:n));c.scaleBy(x:CGFloat(n)/r.width,y:CGFloat(n)/r.height);c.translateBy(x:-r.minX,y:-r.minY);p.draw(with:.mediaBox,to:c)};return bytes}
 for check in checks {let a=pixels(sources[check.originalID]!,check.crop),b=pixels(saved.page(at:check.page)!,check.rect);var differences=0;for i in stride(from:0,to:a.count,by:4){if (a[i]<128) != (b[i]<128){differences += 1}};try require(differences<=810,"Code pattern mismatch; inspect source crop and output");print("Verified original code region on page \(check.page+1): \(differences)/810000 thresholded pixel differences")}
 for i in 0..<saved.pageCount {for a in saved.page(at:i)!.annotations {if let go=a.action as? PDFActionGoTo {try require(go.destination.page != nil,"Broken PDF destination on page \(i+1): \(go.destination)")}}}
 try FileManager.default.createDirectory(at:outputURL.deletingLastPathComponent(),withIntermediateDirectories:true)
 try data.write(to:outputURL,options:.withoutOverwriting)
 print("Created \(saved.pageCount) pages, \(links.count) links, \(checks.count) preserved code regions")
 for id in destinations.keys.sorted(){print("Page \(destinations[id]!+1): \(id)")}
 withExtendedLifetime(sourceDocs){}
}
do {try run()}catch {fputs("Travel wallet build failed: \(error)\n",stderr);exit(1)}
