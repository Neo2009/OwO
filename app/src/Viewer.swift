import AppKit
import SwiftUI
import CoreImage
import UniformTypeIdentifiers
import ImageIO

@_silgen_name("browse") func browseIndex(_ i:Int,_ count:Int,_ delta:Int,_ wrap:Bool)->Int
@_silgen_name("zoom") func stepZoom(_ z:Double,_ up:Bool,_ fine:Bool)->Double
@_cdecl("run_viewer") public func runViewer(_ icon:UnsafePointer<UInt8>, _ length:Int, _ dark:UnsafePointer<UInt8>, _ darkLength:Int, _ glow:UnsafePointer<UInt8>, _ glowLength:Int){
 let app = NSApplication.shared
 Viewer.glow = NSImage(data:Data(bytes:glow,count:glowLength))
 let controller = Viewer()
 app.delegate = controller
 app.setActivationPolicy(controller.shot == nil ? .regular : .accessory)
 controller.appIcon = dockIcon(Data(bytes:icon,count:length))
 controller.darkIcon = dockIcon(Data(bytes:dark,count:darkLength))
 controller.updateIcon()
 controller.menu()
 withExtendedLifetime(controller){ app.run() }
}
// Icon Composer exports edge-to-edge artwork. Runtime overrides need
// the same transparent margins as the system's 824/1024 icon face.
private func dockIcon(_ data:Data)->NSImage? {
 guard let source = CGImageSourceCreateWithData(data as CFData,nil),
       let index = (0..<CGImageSourceGetCount(source)).max(by:{ a,b in
        func width(_ i:Int)->Int {
         let props = CGImageSourceCopyPropertiesAtIndex(source,i,nil) as? [String:Any]
         return props?["PixelWidth"] as? Int ?? 0
        }
        return width(a)<width(b)
       }),
       let face = CGImageSourceCreateImageAtIndex(source,index,nil),
       let ctx = CGContext(data:nil,width:1024,height:1024,bitsPerComponent:8,bytesPerRow:0,
        space:CGColorSpace(name:CGColorSpace.displayP3)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)
 else{return nil}
 ctx.interpolationQuality = .high
 ctx.draw(face,in:CGRect(x:100,y:100,width:824,height:824))
 guard let result = ctx.makeImage() else{return nil}
 return NSImage(cgImage:result,size:NSSize(width:512,height:512))
}
func menuIcon(_ name:String)->NSImage? {
 let file = "Icon "+name+".tiff"
 let path = Bundle.main.resourceURL?.appendingPathComponent(file)
 let local = URL(fileURLWithPath:CommandLine.arguments[0]).standardizedFileURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Icons").appendingPathComponent(file)
 let icon = path.flatMap{NSImage(contentsOf:$0)} ?? NSImage(contentsOf:local)
 icon?.size = NSSize(width:22,height:22)
 if name=="Loading Spinner" {icon?.isTemplate = true}
 return icon
}
private func welcomeColors(dark:Bool)->[Color] {
 let stops = dark ? [0x3C393A,0x302E30,0x252427] : [0xFEFDFC,0xF6F5F4,0xECEBEC]
 return stops.map { rgb in
  Color(.sRGB,red:Double(rgb >> 16)/255,green:Double((rgb >> 8) & 255)/255,blue:Double(rgb & 255)/255)
 }
}
private func welcomeRGB(_ hex:Int)->Color {
 Color(.sRGB,red:Double(hex >> 16)/255,green:Double((hex >> 8) & 255)/255,blue:Double(hex & 255)/255)
}
private final class WelcomeHover:ObservableObject {
 @Published var active:String?
 func set(_ key:String,_ inside:Bool){
  if inside {active = key} else if active == key {active = nil}
 }
}
private struct RecentPreview:NSViewRepresentable {
 let url:URL
 private static let queue:OperationQueue = {
  let queue = OperationQueue()
  queue.maxConcurrentOperationCount = 2
  queue.qualityOfService = .userInitiated
  return queue
 }()
 func makeNSView(context:Context)->NSImageView {
  let view = NSImageView()
  view.imageScaling = .scaleProportionallyUpOrDown
  view.image = NSWorkspace.shared.icon(forFile:url.path)
  guard !url.hasDirectoryPath else{return view}
  Self.queue.addOperation { [weak view,url] in
   let options:[CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceThumbnailMaxPixelSize:128,kCGImageSourceCreateThumbnailWithTransform:true]
   guard let src = CGImageSourceCreateWithURL(url as CFURL,nil),
         let thumb = CGImageSourceCreateThumbnailAtIndex(src,0,options as CFDictionary) else{return}
   let scale = min(CGFloat(thumb.width)/25,CGFloat(thumb.height)/18)
   let box = CGRect(x:(CGFloat(thumb.width)-25*scale)/2,y:(CGFloat(thumb.height)-18*scale)/2,width:25*scale,height:18*scale)
   guard let crop = thumb.cropping(to:box) else{return}
   DispatchQueue.main.async { [weak view] in
    view?.wantsLayer = true
    view?.layer?.cornerRadius = 4
    view?.layer?.masksToBounds = true
    view?.image = NSImage(cgImage:crop,size:NSSize(width:25,height:18))
   }
  }
  return view
 }
 func updateNSView(_ view:NSImageView,context:Context){}
}
private struct WelcomePage:View {
 @ObservedObject var hover = WelcomeHover()
 var clear:()->Void = {}
 @Environment(\.colorScheme) var scheme
 var light:NSImage?, dark:NSImage?
 var version = ""
 var recent:[URL] = []
 var open:(URL?)->Void = {_ in}
 private var night:Bool {scheme == .dark}
 private var previewHover:Bool {
  CommandLine.arguments.contains("--screenshot") && CommandLine.arguments.contains("--preview-hover")
 }
 private var clearing:Bool {hover.active=="clear" || previewHover}
 private func rowActive(_ url:URL)->Bool {
  hover.active == url.path || (previewHover && recent.dropFirst(night ? 2:0).first == url)
 }
 private var muted:Color {night ? Color(white:0.76):Color(white:0.38)}
 var body:some View{
  GeometryReader { geo in
   let narrow = geo.size.width<420
   let margin:CGFloat = narrow ? 15:26
   ZStack(alignment:.top){
    HStack(spacing:0){
     IconPair(light:light,dark:dark).frame(width:56,height:56).padding(.leading,-5)
     Text("OwO").font(.system(size:21,weight:.bold)).padding(.leading,7)
     Text(version).font(.system(size:11,weight:.medium))
      .foregroundStyle(night ? Color(red:0.78,green:0.82,blue:0.89):Color(red:0.32,green:0.39,blue:0.49))
      .frame(minWidth:34,minHeight:19)
      .background(Color.blue.opacity(night ? 0.10:0.075),in:RoundedRectangle(cornerRadius:6))
      .padding(.leading,10)
     Spacer(minLength:4)
     if !recent.isEmpty {openButton(narrow)}
    }.padding(.horizontal,margin).padding(.top,7)
    if recent.isEmpty {
     VStack(spacing:18){
      openButton(false)
       .background {
        if let glow = Viewer.glow {
         Image(nsImage:glow).resizable().frame(width:456,height:260).offset(y:-11).allowsHitTesting(false)
        }
       }
      hint
     }.position(x:geo.size.width/2,y:geo.size.height*0.52)
    } else {
     VStack(spacing:0){
      hint.frame(maxWidth:.infinity,alignment:.trailing).padding(.horizontal,margin).padding(.top,68)
      Spacer().frame(height:geo.size.height<300 ? 9:26)
      HStack{
       Text("最近打开").font(.system(size:14,weight:.bold))
       Spacer()
       Button(action:clear){
        Text("清除最近文件").font(.system(size:12))
         .foregroundStyle(clearing ? welcomeRGB(night ? 0xFF9B96:0xBC302A):muted)
         .frame(width:90,height:32)
         .background(LinearGradient(colors:night ? [welcomeRGB(0x513C3D),welcomeRGB(0x503B3C)]:[welcomeRGB(0xF7E7E6),welcomeRGB(0xF6E6E5)],startPoint:.top,endPoint:.bottom).opacity(clearing ? 1:0).clipShape(RoundedRectangle(cornerRadius:8,style:.circular)))
         .contentShape(Rectangle())
       }.buttonStyle(.plain).onHover{hover.set("clear",$0)}
        .help("仅清除打开记录，保留原文件")
      }.padding(.leading,margin).padding(.trailing,margin-9).padding(.bottom,5)
      ScrollView {
       LazyVStack(spacing:4){
        ForEach(recent,id:\.path){ url in
         Button {open(url)} label:{
          HStack(spacing:9){
           Group {
            if url.hasDirectoryPath {
             Image(nsImage:NSWorkspace.shared.icon(forFile:url.path)).resizable().scaledToFit().frame(width:23,height:23)
            } else {RecentPreview(url:url)}
           }.frame(width:25,height:20)
           Text(verbatim:url.lastPathComponent).font(.system(size:13)).lineLimit(1).truncationMode(.middle)
           Spacer(minLength:0)
          }.foregroundStyle(night ? Color(red:0.62,green:0.67,blue:0.74):Color(red:0.39,green:0.45,blue:0.54))
           .padding(.horizontal,10).frame(height:40)
           .background((night ? Color.white:Color.black).opacity(rowActive(url) ? (night ? 0.09:0.053):0),in:RoundedRectangle(cornerRadius:8,style:.circular))
           .contentShape(Rectangle())
         }.buttonStyle(.plain).help(url.path)
          .onHover{hover.set(url.path,$0)}
          .animation(.easeOut(duration:0.1),value:hover.active == url.path)
        }
       }
      }.padding(.horizontal,margin-10).padding(.bottom,18)
     }
    }
   }.frame(width:geo.size.width,height:geo.size.height).clipped()
  }
  .padding(.top,32)
  .background(LinearGradient(colors:welcomeColors(dark:night),startPoint:.top,endPoint:.bottom))
 }
 private func openButton(_ narrow:Bool)->some View{
  let over = hover.active=="open" || previewHover
  let top = night ? (over ? 0x777477:0x706D70):0xFFFFFF
  let bottom = night ? (over ? 0x68666A:0x615F63):(over ? 0xFDFCFE:0xF8F7F7)
  let edge = night ? (over ? 0x908E90:0x868486):(over ? 0xDBDADC:0xE1E0E2)
  return Button {open(nil)} label:{
   Text("打开...").font(.system(size:15,weight:.semibold)).frame(width:narrow ? 100:124,height:42)
    .foregroundStyle(night ? Color.white:welcomeRGB(0x2E2C30))
    .background {
     Capsule(style:.circular).fill(Color.black.opacity(night ? 0.20:0.10)).blur(radius:2).offset(y:2)
     Capsule(style:.circular).fill(LinearGradient(colors:[welcomeRGB(top),welcomeRGB(bottom)],startPoint:.top,endPoint:.bottom))
    }
    .overlay(Capsule(style:.circular).strokeBorder(welcomeRGB(edge),lineWidth:0.75))
    .contentShape(Capsule())
  }.buttonStyle(.plain).help("打开图片或文件夹（⌘O）")
   .onHover{hover.set("open",$0)}
   .animation(.easeOut(duration:0.12),value:over)
 }
 private var hint:some View{Text("拖入图片或文件夹，或按 ⌘O").font(.system(size:12)).foregroundStyle(muted)}
 private struct IconPair:View {
  var light:NSImage?,dark:NSImage?
  @Environment(\.colorScheme) var scheme
  var body:some View {
   if let image = scheme == .dark ? dark:light {Image(nsImage:image).resizable().interpolation(.high)}
  }
 }
}
enum BrowseOrder:Int,CaseIterable {
 // Preserve the preference IDs of the three original ascending orders.
 case nameAZ = 0, nameZA = 3, newest = 4, oldest = 1, largest = 5, smallest = 2
 var label:String {
  switch self {
  case .nameAZ:return "按名称排序：从A到Z"
  case .nameZA:return "按名称排序：从Z到A"
  case .newest:return "按修改时间排序：从新到旧"
  case .oldest:return "按修改时间排序：从旧到新"
  case .largest:return "按大小排序：从大到小"
  case .smallest:return "按大小排序：从小到大"
  }
 }
 var key:String {"sort"+String(rawValue)}
 func sorted(_ files:[URL])->[URL] {
  let descending = self == .nameZA || self == .newest || self == .largest
  let entries = files.map { url -> (URL,Double) in
   switch self {
   case .nameAZ,.nameZA:return (url,0)
   case .newest,.oldest:
    return (url,(try? url.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate?.timeIntervalSince1970) ?? 0)
   case .largest,.smallest:
    return (url,Double((try? url.resourceValues(forKeys:[.fileSizeKey]).fileSize) ?? 0))
   }
  }
  return entries.sorted { a,b in
   if a.1 != b.1 {return descending ? a.1>b.1:a.1<b.1}
   let cmp = a.0.lastPathComponent.localizedStandardCompare(b.0.lastPathComponent)
   if cmp == .orderedSame {return a.0.path<b.0.path}
   return cmp == (self == .nameZA ? .orderedDescending:.orderedAscending)
  }.map{$0.0}
 }
}
extension NSMenuItem {
 func showLeadingIcon(_ icon:NSImage) {
  image = icon
  if #available(macOS 27.0, *) {preferredImageVisibility = .visible}
 }
}
private typealias InfoRows = [(String,String)]
private struct PhotoInspector:View {
 var file:InfoRows = []
 var pixels:InfoRows = []
 var raw:[(String,InfoRows)] = []
 var identity = ""
 var exif = CommandLine.arguments.contains("--screenshot") && CommandLine.arguments.contains("--show-exif")
 var choose:(Bool)->Void = {_ in}
 private func tab(_ name:String,_ symbol:String,_ value:Bool)->some View {
  Button {choose(value)} label:{
   Label(name,systemImage:symbol).font(.system(size:12,weight:.medium))
    .foregroundStyle(exif == value ? Color.white : Color.primary)
    .frame(maxWidth:.infinity,minHeight:29)
    .background(exif == value ? Color.blue : Color.clear,in:Capsule())
    .contentShape(Capsule())
  }.buttonStyle(.plain).accessibilityAddTraits(exif == value ? .isSelected : [])
 }
 private func card(_ rows:InfoRows)->some View {
  VStack(spacing:0){
   ForEach(rows.indices,id:\.self){ i in
    if i>0 {Divider().opacity(0.6)}
    HStack(alignment:.firstTextBaseline,spacing:10){
     Text(verbatim:rows[i].0).fontWeight(.medium).frame(width:exif ? 118:96,alignment:.leading)
     Spacer(minLength:0)
     Text(verbatim:rows[i].1).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
      .textSelection(.enabled).layoutPriority(1)
    }.fixedSize(horizontal:false,vertical:true).padding(.vertical,10)
   }
  }.padding(.horizontal,11).background(Color.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:13))
 }
 var body:some View{
  VStack(spacing:0){
   HStack(spacing:0){tab("图片信息","doc",false);tab("EXIF信息","info",true)}
    .background(Color.primary.opacity(0.09),in:Capsule()).padding(10)
   ScrollView{
    VStack(alignment:.leading,spacing:10){
     if exif {
      if raw.isEmpty {Text("未读取到 EXIF 信息").foregroundStyle(.secondary).frame(maxWidth:.infinity).padding(.top,24)}
      ForEach(raw.indices,id:\.self){i in
       Text(raw[i].0).font(.system(size:12,weight:.semibold)).foregroundStyle(.secondary).padding(.leading,9)
       card(raw[i].1)
      }
     } else {card(file);card(pixels)}
    }.padding(.horizontal,8).padding(.vertical,6)
   }.id(identity + (exif ? "/exif":""))
  }.font(.system(size:12)).background(Color(nsColor:.windowBackgroundColor))
 }
}

class Viewer:NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
 static var glow:NSImage?
 var appIcon:NSImage?, darkIcon:NSImage?
 func updateIcon(){
  let dark = NSApp.effectiveAppearance.bestMatch(from:[.darkAqua,.aqua]) == .darkAqua
  if let icon = (dark ? darkIcon : appIcon) ?? appIcon {NSApp.applicationIconImage = icon}
 }
 let shot:String? = CommandLine.arguments.firstIndex(of:"--screenshot").flatMap{CommandLine.arguments.dropFirst($0+1).first}

 let window = NSWindow(contentRect:NSMakeRect(0,0,856,576),styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
 private let welcome = NSHostingView(rootView:WelcomePage())
 let root = Surface(), canvas = Picture(), status = NSStackView(), divider = NSBox()
 private let panel = NSHostingView(rootView:PhotoInspector())
 let fm = FileManager.default, defaults = CommandLine.arguments.contains("--check-initial") && CommandLine.arguments.contains("--screenshot") ? UserDefaults(suiteName:UUID().uuidString)! : CommandLine.arguments.contains("--verify-sorts") && CommandLine.arguments.contains("--screenshot") ? UserDefaults(suiteName:"local.owo.sort-tests")! : UserDefaults.standard, context = CIContext()
 var image:CGImage?, original:CGImage?, source:CGImageSource?, properties:[String:Any] = [:], urls:[URL] = [], index = 0, history:[Int] = []
 var current:URL? { urls.indices.contains(index) ? urls[index] : nil }
 var types = ["jpg","jpeg","png","heic","heif","webp","gif","tif","tiff","bmp"]
 var frames = 1, frame = 0, animating = false, nextFrame = 0.0
 var scale = 100.0, fit = true, offset = CGPoint.zero
 var undo:[CGImage] = [], redo:[CGImage] = []
 var side = -1, bar = true, order = BrowseOrder.nameAZ, recursive = false, folder:URL?
 var seconds = 5, ticks = 0, running = false, reverse = false, shuffled = false
 var prefs:NSWindow?, options:[String:NSMenuItem] = [:]
 // Preserve the original center across screen-edge clamping, until a user move.
 var resizeAnchor:CGPoint?
 var lastFrame:CGRect?
 var autoResize:Bool { defaults.bool(forKey:"resize") && !full && !window.inLiveResize }
 var chrome:Double { window.frame.height-root.bounds.height }
 var sideWidth:Double {side<0 ? 0:300}
 var loop:Bool { defaults.bool(forKey:"loop") }
 var full:Bool { window.styleMask.contains(.fullScreen) }
 var height:Double { image != nil && bar && !full ? max(18,50-chrome) : 0 }
 var style:Int { defaults.integer(forKey:"style") }
 var title:String {current?.lastPathComponent ?? "OwO"}
 var loading = false, generation = 0, requested:Int?
 var effect:Int { defaults.integer(forKey:"loadingStyle") }
 let decodeQueue = DispatchQueue(label:"OwO.images",qos:.userInitiated)
 func applyAppearance(){
  NSApp.appearance = style==0 ? nil:NSAppearance(named:style==3 ? .aqua:.darkAqua)
  updateIcon()
  canvas.needsDisplay = true
  root.needsDisplay = true
  sync()
 }
 private static var viewers:[Viewer] = []
 private static weak var active:Viewer?
 private var timers:[Timer] = []
 private static var home:NSWindow?
 private static var version:String {Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "2.0"}
 private func activateMenus(){
  Self.active = self
  for item in options.values where item.action == #selector(command(_:)) {item.target = self}
  appMenus.first?.delegate = self
  sync()
 }
 func windowDidBecomeMain(_ notification:Notification){activateMenus()}
 func windowWillClose(_ notification:Notification){
  generation += 1
  timers.forEach{$0.invalidate()};timers.removeAll()
  Self.viewers.removeAll{$0 === self}
  if Self.active === self {
   if let other = Self.viewers.last {other.activateMenus()}
   else {
    (NSApp.delegate as? Viewer)?.activateMenus()
    Self.active = nil
   }
  }
  image = nil;original = nil;source = nil;undo.removeAll();redo.removeAll()
 }
 @discardableResult func newWindow()->Viewer{
  let next = Viewer()
  next.appIcon = appIcon;next.darkIcon = darkIcon
  next.options = options
  next.appMenus = [appMenus[0]]
  next.setup(first:false)
  return next
 }
 private func showHome(){
  if Self.home == nil {
   let page = NSHostingController(rootView:ProjectPage(version:Self.version))
   let panel = NSWindow(contentViewController:page)
   panel.title = "OwO 项目主页";panel.isReleasedWhenClosed = false
   panel.center();Self.home = panel
  }
  Self.home?.makeKeyAndOrderFront(nil)
 }
 private func checkUpdates(){
  let workspace = NSWorkspace.shared
  let id = Bundle.main.bundleIdentifier ?? "local.craft.owo.viewer"
  let versions = workspace.urlsForApplications(withBundleIdentifier:id).compactMap{ url -> (URL,String)? in
   guard let bundle = Bundle(url:url),let version = bundle.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String,
    version.compare(Self.version,options:.numeric) == .orderedDescending else{return nil}
   return (url,version)
  }
  let dialog = NSAlert()
  let latest = versions.max{$0.1.compare($1.1,options:.numeric) == .orderedAscending}
  dialog.messageText = latest.map{"本机发现 OwO "+$0.1} ?? "本机未发现更新版本"
  dialog.informativeText = "当前版本为 OwO "+Self.version+"。尚未配置在线更新地址，本次仅检查了这台 Mac 已注册的 OwO 版本。"
  if latest != nil {dialog.addButton(withTitle:"在访达中显示")}
  dialog.addButton(withTitle:"好")
  if dialog.runModal() == .alertFirstButtonReturn,let latest {workspace.activateFileViewerSelecting([latest.0])}
 }
 var pending:[URL] = []
 func application(_ application:NSApplication,open files:[URL]){
  if canvas.owner == nil { pending = files } else if let f = files.first {let target = Self.active ?? newWindow();target.window.makeKeyAndOrderFront(nil);target.open(f)}
 }
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
 func applicationDidFinishLaunching(_ notification:Notification){
  updateIcon()
  if shot == nil && defaults.object(forKey:"migratedPreferences")==nil {
   if let prior = defaults.persistentDomain(forName:"local.craft.luma.viewer"){
    for (key,value) in prior where defaults.object(forKey:key)==nil {defaults.set(value,forKey:key)}
   }
   defaults.set(true,forKey:"migratedPreferences")
  }
  setup(first:true)
 }
 func setup(first:Bool){
  Self.viewers.append(self)
  window.delegate = self
  window.collectionBehavior = [.fullScreenPrimary,.fullScreenAllowsTiling]
  window.tabbingMode = .disallowed
  defaults.register(defaults:["style":0,"sortOrder":BrowseOrder.nameAZ.rawValue,"loadingStyle":2,"loop":false,"resize":true,"fit":true,"shrinkX":true,"shrinkY":true,"stretchX":true,"stretchY":true,"seconds":5])
  if shot != nil && CommandLine.arguments.contains("--check-initial") {
   precondition(style==0 && effect==2 && defaults.integer(forKey:"sortOrder")==BrowseOrder.nameAZ.rawValue)
  }
  if style==2 {defaults.set(1,forKey:"style")}
  order = BrowseOrder(rawValue:defaults.integer(forKey:"sortOrder")) ?? .nameAZ
  recursive = defaults.bool(forKey:"recursive")
  reverse = defaults.bool(forKey:"reverse")
  shuffled = defaults.bool(forKey:"shuffled")
  if shuffled {reverse = false}
  bar = !defaults.bool(forKey:"hideBar")
  window.level = defaults.bool(forKey:"floating") ? .floating:.normal
  seconds = defaults.integer(forKey:"seconds")
  window.isReleasedWhenClosed = false
  window.contentView = root
  window.minSize = NSMakeSize(320,268)
  window.setContentSize(NSSize(width:580,height:422))
  window.center()
  if let screen = window.screen {resizeAnchor = CGPoint(x:screen.visibleFrame.midX,y:screen.visibleFrame.midY)}
  lastFrame = window.frame
  root.owner = self
  canvas.owner = self
  canvas.clipsToBounds = true
  canvas.allowedTouchTypes = [.indirect]
  welcome.sizingOptions = []
  welcome.safeAreaRegions = []
  canvas.addSubview(welcome)
  canvas.registerForDraggedTypes([.fileURL])
  for v in [canvas,status,divider,panel] as [NSView] {root.addSubview(v)}
  status.orientation = .horizontal
  status.spacing = 6
  status.alignment = .centerY
  divider.boxType = .separator
  panel.sizingOptions = []
  if !first {
   buildPopup()
   if let old = Self.active?.window.frame {
    window.cascadeTopLeft(from:NSPoint(x:old.minX+20,y:old.maxY-20))
    resizeAnchor = CGPoint(x:window.frame.midX,y:window.frame.midY)
    lastFrame = window.frame
   }
  }
  activateMenus();applyAppearance()
  window.makeFirstResponder(canvas)
  layout()
  if shot == nil {window.makeKeyAndOrderFront(nil); NSApp.activate()} else {window.orderFrontRegardless()}
  if shot == nil { window.makeFirstResponder(canvas) }
  let args = CommandLine.arguments.dropFirst().prefix(while:{$0 != "--screenshot"})
  if first,let f = pending.first ?? args.first(where:{!$0.hasPrefix("-")}).map({URL(fileURLWithPath:$0)}) {open(f)}
  if image == nil && !loading {clearImage()}
  timers.append(Timer.scheduledTimer(withTimeInterval:0.1,repeats:true){[weak self] _ in self?.tick()})
  timers.append(Timer.scheduledTimer(withTimeInterval:1.0/60,repeats:true){[weak self] _ in if let o = self,!o.loading,o.animating,ProcessInfo.processInfo.systemUptime>=o.nextFrame{o.showFrame(o.frame+1)}})
  if first && shot != nil && CommandLine.arguments.contains("--verify-viewer") {
   precondition(current != nil && urls.count>1)
   if CommandLine.arguments.contains("--verify-sorts") {verifySorts()}
   else if CommandLine.arguments.contains("--window-cases") {verifyWindows()} else {
   act("first");act("next");precondition(index==1)
   let w = image!.width,h = image!.height
   act("cw");precondition(image!.width==h && image!.height==w)
   act("undo");precondition(image!.width==w)
   act("actual");act("plus");precondition(scale>100 && scale<=150)
   act("fit");act("info")
   }
  }
  timers.append(Timer.scheduledTimer(withTimeInterval:1.0/30,repeats:true){[weak self] _ in
   if let self,loading && effect != 0 {canvas.needsDisplay = true}
  })
  guard first else{return}
  if let path = shot {
   var count = 0
   Timer.scheduledTimer(withTimeInterval:1/60,repeats:true){[self] timer in
    root.needsDisplay = true
    root.displayIfNeeded()
    count += 1
    if count == 60 && CommandLine.arguments.contains("--check-native") {
     let other = newWindow()
     precondition(other.window !== window && other.image == nil && Self.viewers.count==2)
     precondition(other.options["open"]?.target === other)
     other.window.close()
     precondition(Self.active === self && Self.viewers.count==1)
     for m in [NSApp.windowsMenu!,NSApp.helpMenu!] {
      m.update()
      for item in m.items {print(m.title,item.title,item.submenu?.items.map{$0.title} ?? [])}
     }
    }
    if count >= 120 && !loading {
     timer.invalidate()
     if CommandLine.arguments.contains("--check-dock"),let icon = NSApp.applicationIconImage,
        let cg = icon.cgImage(forProposedRect:nil,context:nil,hints:nil),
        let png = NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:]){
      try? png.write(to:URL(fileURLWithPath:path+".dock.png"))
     }
     let view = root.superview ?? root
     if let rep = view.bitmapImageRepForCachingDisplay(in:view.bounds){
      view.cacheDisplay(in:view.bounds,to:rep)
      try? rep.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:path))
     }
     exit(0)
    }
   }
  }
 }
 func verifySorts(){
  func names()->String {urls.map{String($0.lastPathComponent.prefix(1))}.joined()}
  if CommandLine.arguments.contains("--restored") {
   precondition(order == .smallest && names()=="BCA")
   print("Restored",order.label,names());return
  }
  for (choice,expected) in zip(BrowseOrder.allCases,["ABC","CBA","BAC","CAB","ACB","BCA"]){
   let before = current
   let item = options[choice.key]!
   item.menu!.performActionForItem(at:item.menu!.index(of:item))
   precondition(names()==expected && current==before && item.state == .on)
   precondition(BrowseOrder.allCases.filter{options[$0.key]?.state == .on}.count==1)
   act("first");act("next");precondition(title.first == expected.dropFirst().first)
   act("prev");precondition(title.first == expected.first)
   print(item.title,names())
  }
  defaults.synchronize()
 }
 func verifyWindows(){
  func report(_ kind:String){
   let f = window.frame
   print(kind,title,Int(f.minX),Int(NSScreen.screens[0].frame.height-f.maxY),Int(f.width),Int(f.height),scale)
  }
  let center = window.screen!.visibleFrame
  // Replay the reference window's off-center starting position.
  resizeAnchor = CGPoint(x:defaults.double(forKey:"testAnchor"),y:center.midY)
  for i in urls.indices {
   if i==0 {resizeToImage()} else {act("next")}
   report("fit")
  }
  resizeAnchor = CGPoint(x:center.midX,y:center.midY)
  for i in urls.indices {
   go(i);act("actual");report("actual")
  }
  go(0)
  for z in [35.0,50,70,150,200,300,400] {setZoom(z);report("zoom")}
  act("actual")
  for k in ["plus","plus","plus","minus","minus","minus","minus","minus"] {
   act(k);report("step")
  }
  act("actual")
  pinch(0.6);precondition(fit)
  pinch(0.3);precondition(fit)
  pinch(0.2);precondition(!fit && abs(scale-exp(0.6)*100)<0.001)
  pinchLog = nil;act("actual")
  var args = defaults.volatileDomain(forName:UserDefaults.argumentDomain)
  args["resize"] = false
  defaults.setVolatileDomain(args,forName:UserDefaults.argumentDomain)
  let fixed = window.frame
  act("plus");act("next");precondition(window.frame==fixed)
  report("fixed")
  func checkDirection(_ right:Bool){
   precondition(index == (right ? 2:1))
   precondition(title.hasPrefix(right ? "03-":"02-"))
  }
  for right in [true,false] {
   let event = NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:0,windowNumber:window.windowNumber,context:nil,characters:right ? "\u{f703}":"\u{f702}",charactersIgnoringModifiers:right ? "\u{f703}":"\u{f702}",isARepeat:false,keyCode:right ? 124:123)!
   canvas.keyDown(with:event);checkDirection(right)
  }
  for inverted in [true,false] {
   for right in [true,false] {
    let dx:Double = right ? 0.06:-0.06
    canvas.trackPosition(0.5,began:true)
    canvas.trackPosition(0.5+dx,began:false)
    canvas.horizontalScroll(x:inverted ? 42:-42,precise:true,inverted:inverted,phased:true)
    checkDirection(right)
   }
  }
  canvas.trackPosition(nil,began:true)
  for right in [true,false] {
   canvas.horizontalSwipe(right ? -1:1);checkDirection(right)
  }
  func verifyMenu(_ menu:NSMenu){
   for item in menu.items where !item.isSeparatorItem {
    if item.menu === NSApp.windowsMenu || item.menu === NSApp.helpMenu {continue}
    let allowed = ["OwO","关于OwO","退出OwO","隐藏OwO",BrowseOrder.nameAZ.label,BrowseOrder.nameZA.label,"在其他App中打开"]
    precondition(!item.title.isEmpty && (allowed.contains(item.title) || item.title.range(of:"[A-Za-z]",options:.regularExpression)==nil),item.title)
    if let sub = item.submenu,!appMenus.contains(sub) {verifyMenu(sub)}
   }
  }
  fputs("Checking menu titles\n",stderr)
  verifyMenu(NSApp.mainMenu!)
  verifyMenu(canvas.menu!)
  func titles(_ action:String)->[String] {
   options[action]!.menu!.items.map{$0.isSeparatorItem ? "-":$0.title}
  }
  precondition(titles("open")==["新建窗口","打开","关闭","重命名","复制到","移动到","移到废纸篓","-","用作桌面图片","-","在访达中显示","在其他App中打开","-","共享","标签","打印"])
  let editTitles = titles("undo")
  precondition(!editTitles.contains("复制") && !editTitles.contains("粘贴") && !editTitles.contains("裁剪"))
  // macOS appends system writing and dictation commands after the app commands.
  precondition(Array(editTitles.prefix(10))==["撤销","重做","恢复原图","-","顺时针旋转","逆时针旋转","旋转 180°","-","水平镜像↔","垂直镜像↕"])
  let display = titles("resize")
  precondition(display==["放大","缩小","精细放大","精细缩小","-","实际大小","适合屏幕","-","打开时自动适应","适应选项","-","自动调整窗口大小","-","放大时显示像素","-","浮在顶层","显示图片信息","显示状态栏"])
  precondition(NSApp.windowsMenu === options["mini"]?.menu && NSApp.helpMenu === options["updates"]?.menu)
  precondition(NSApp.mainMenu?.items.last?.submenu === NSApp.helpMenu)
  func checkEdits(_ expected:[Bool]){
   precondition(["undo","redo","reset"].map{options[$0]!.isEnabled}==expected)
  }
  checkEdits([false,false,false])
  act("cw");checkEdits([true,false,true])
  act("undo");checkEdits([false,true,false])
  act("redo");checkEdits([true,false,true])
  act("reset");checkEdits([true,false,false])
  act("undo");checkEdits([true,true,true])
  act("mx");checkEdits([true,false,true])
  act("next");checkEdits([false,false,false])
  act("prev");checkEdits([false,false,false])
  precondition((status.arrangedSubviews.last as? NSButton)?.title=="图片信息  ⌘I ")
  func checkIcon(_ item:NSMenuItem) {
   precondition(item.image?.isValid == true && !item.title.isEmpty)
   if #available(macOS 27.0, *) {precondition(item.preferredImageVisibility == .visible)}
  }
  for i in 0...7 {checkIcon(options["label"+String(i)]!)}
  precondition(options["mx"]?.title=="水平镜像↔" && options["my"]?.title=="垂直镜像↕")
  for (left,right) in [("fine-","actual"),("pixels","float")] {
   let item = options[left]!,menu = item.menu!,i = menu.index(of:item)
   precondition(menu.items[i+1].isSeparatorItem && menu.items[i+2] === options[right])
  }
  precondition(appMenus.count==2)
  for sub in appMenus {
   precondition(sub.delegate === self)
   menuNeedsUpdate(sub)
   fputs("App menu count: "+String(sub.numberOfItems)+"\n",stderr)
   precondition(!sub.items.isEmpty)
   sub.items.forEach(checkIcon)
   precondition(sub.items.allSatisfy{($0.representedObject as? [URL])?.first == current})
  }
  precondition(appMenus[0].items.map{$0.title}==appMenus[1].items.map{$0.title})
  print("Applications",appMenus[0].numberOfItems)
 }
 private func refreshWelcome(){
  let paths = defaults.stringArray(forKey:"recentPaths") ?? []
  let files = paths.filter{fm.fileExists(atPath:$0)}.map{URL(fileURLWithPath:$0)}
  welcome.rootView = WelcomePage(clear:{ [weak self] in
   guard let self else{return}
   self.defaults.removeObject(forKey:"recentPaths")
   for viewer in Self.viewers where viewer.image == nil && !viewer.loading {viewer.refreshWelcome()}
  },light:appIcon,dark:darkIcon,version:Self.version,recent:files){ [weak self] url in
   guard let self else{return}
   if let url {self.open(url)} else {self.act("open")}
  }
 }
 private func remember(_ url:URL){
  guard shot == nil else{return}
  let path = url.standardizedFileURL.path
  var paths = defaults.stringArray(forKey:"recentPaths") ?? []
  paths.removeAll{$0==path}
  paths.insert(path,at:0)
  defaults.set(Array(paths.prefix(30)),forKey:"recentPaths")
  for viewer in Self.viewers where viewer.image == nil && !viewer.loading {viewer.refreshWelcome()}
 }
 func clearImage(){
  refreshWelcome()
  urls = []; index = 0; source = nil; frames = 1; animating = false; properties = [:]; folder = nil
  image = nil;side = -1;running = false;history = []
  reset()
 }
 func layout(){
  let w = root.bounds.width,h = root.bounds.height,b = height,s:Double = side<0 ? 0 : 300
  canvas.frame = CGRect(x:0,y:b,width:max(1,w-s),height:h-b)
  welcome.isHidden = image != nil || loading
  welcome.frame = canvas.bounds
  panel.isHidden = side<0
  panel.frame = CGRect(x:w-299,y:b,width:299,height:max(1,h-b))
  status.isHidden = b==0; divider.isHidden = b==0
  status.frame = CGRect(x:9,y:0,width:max(1,w-18),height:b)
  divider.frame = CGRect(x:0,y:b-1,width:w,height:1)
  if fit,let im = image {
   let limit = autoResize ? availableSize : canvas.bounds.size
   scale = fitted(im,limit)
   offset = .zero
  }
  canvas.needsDisplay = true
  updateBar()
 }
 func updateBar(){
  guard let im = image else{return}
  for v in status.arrangedSubviews {status.removeView(v)}
  func entry(_ icon:String,_ text:String,_ action:String){
   let b = NSButton(title:text,target:self,action:#selector(clicked(_:)))
   b.identifier = .init(action)
   b.isBordered = false; b.font = .monospacedDigitSystemFont(ofSize:11,weight:.regular)
   b.image = NSImage(systemSymbolName:icon,accessibilityDescription:nil)?.withSymbolConfiguration(.init(pointSize:10,weight:.regular))
   b.imagePosition = .imageLeading
   b.contentTintColor = .secondaryLabelColor
   b.setContentCompressionResistancePriority(.defaultLow,for:.horizontal)
   status.addArrangedSubview(b)
  }
  entry("folder"," \(index+1) / \(max(1,urls.count))","open")
  entry("magnifyingglass"," "+String(format:"%.0f%%",scale),"fit")
  if frames>1 {entry(animating ? "pause":"play"," \(frame+1)/\(frames)","animate")}
  entry("rectangle.dashed"," \(im.width) × \(im.height)","info")
  let size = current.flatMap{try? $0.resourceValues(forKeys:[.fileSizeKey]).fileSize}
  if let size { entry("doc"," "+ByteCountFormatter.string(fromByteCount:Int64(size),countStyle:.file),"info") }
  let gap = NSView()
  gap.setContentHuggingPriority(.init(1),for:.horizontal)
  status.addArrangedSubview(gap)
  if running {entry("pause.fill"," \(seconds) 秒","run")}
  else {entry("info.circle",side==0 ? " 隐藏信息  ⌘I ":"图片信息  ⌘I ","info")}
 }
 @objc func clicked(_ b:NSButton){act(b.identifier!.rawValue)}
 func toggleInfo(){
  side = side==0 ? -1:0
  defaults.set(side==0,forKey:"showInfo")
  resizeToImage();layout(); info();sync()
 }
 func info(){
  guard side>=0,let im = image else{return}
  let attrs = current.flatMap{try? fm.attributesOfItem(atPath:$0.path)} ?? [:]
  let date = DateFormatter()
  date.locale = Locale(identifier:"zh_CN")
  date.dateFormat = "yyyy年M月d日 HH:mm"
  func stamp(_ key:FileAttributeKey)->String {
   (attrs[key] as? Date).map{date.string(from:$0)} ?? "—"
  }
  let size = (attrs[.size] as? NSNumber).map{ n -> String in
   let bytes = n.int64Value
   if bytes<1000 {return "\(bytes) 字节"}
   let short = ByteCountFormatter.string(fromByteCount:bytes,countStyle:.file)
   return short+" ("+bytes.formatted(.number.locale(Locale(identifier:"zh_CN")))+" 字节)"
  } ?? "—"
  let ext = source.flatMap{CGImageSourceGetType($0)}.flatMap{UTType($0 as String)?.preferredFilenameExtension} ?? current?.pathExtension ?? ""
  let format = ["jpg":"JPEG","tif":"TIFF"][ext] ?? ext.uppercased()
  let file:InfoRows = [("文件名称",title),("文稿类型",format+" 图像"),("文件大小",size),("创建日期",stamp(.creationDate)),("修改日期",stamp(.modificationDate))]
  let dpi = ["DPIWidth","DPIHeight"].compactMap{properties[$0] as? NSNumber}.map{$0.doubleValue.formatted(.number.precision(.fractionLength(0...2)))}
  let resolution = dpi.isEmpty ? "—" : (dpi.first == dpi.last ? dpi[0] : dpi.joined(separator:" × "))+" 像素/英寸"
  var pixels:InfoRows = [("图像大小","\(im.width) × \(im.height) 像素"),("图像 DPI",resolution),("颜色模式",properties["ColorModel"] as? String ?? "—"),("色彩同步描述文件",properties["ProfileName"] as? String ?? "—")]
  if frames>1 {pixels.append(("帧数",String(frames)))}
  var groups:[(String,InfoRows)] = []
  for (key,label) in [("{Exif}","EXIF"),("{ExifAux}","EXIF 辅助信息"),("{TIFF}","TIFF"),("{GPS}","GPS")] {
   guard let data = properties[key] as? [String:Any],!data.isEmpty else{continue}
   let rows:InfoRows = data.keys.sorted().map{ name in
    let value = data[name]!
    if let bytes = value as? Data {return (name,"二进制数据（\(bytes.count) 字节）")}
    if let list = value as? [Any] {return (name,list.map{String(describing:$0)}.joined(separator:", "))}
    return (name,String(describing:value))
   }
   groups.append((label,rows))
  }
  panel.rootView = PhotoInspector(file:file,pixels:pixels,raw:groups,identity:current?.path ?? title,exif:panel.rootView.exif,choose:{[weak self] value in self?.panel.rootView.exif = value})
 }
 func alert(_ message:String){
  if shot != nil {return}
  let a = NSAlert(); a.messageText = message; a.beginSheetModal(for:window)
 }
 func open(_ url:URL){
  let recursive = self.recursive,types = self.types,order = self.order,fm = self.fm
  request(recent:url) {
  let dir = (try? url.resourceValues(forKeys:[.isDirectoryKey]).isDirectory)==true
  let base = dir ? url:url.deletingLastPathComponent()
  let keys:[URLResourceKey] = [.isRegularFileKey,.fileSizeKey,.contentModificationDateKey]
  let e = fm.enumerator(at:base,includingPropertiesForKeys:keys,options:recursive ? [.skipsHiddenFiles,.skipsPackageDescendants]:[.skipsHiddenFiles,.skipsSubdirectoryDescendants])
  var files:[URL] = []
  while let f = e?.nextObject() as? URL {
   if types.contains(f.pathExtension.lowercased()),let v = try? f.resourceValues(forKeys:Set(keys)),v.isRegularFile==true {
    files.append(f)
   }
  }
  var list = order.sorted(files)
  if !dir && types.contains(url.pathExtension.lowercased()) && !list.contains(where:{$0.standardizedFileURL.path==url.standardizedFileURL.path}) {list = [url]}
  guard let i = dir ? list.indices.first:list.firstIndex(where:{$0.standardizedFileURL.path==url.standardizedFileURL.path}) else {return nil}
  return (list,i,base)
  }
 }
 typealias Target = ([URL],Int,URL?)
 func request(recent:URL? = nil,_ target:@escaping ()->Target?){
  generation += 1
  let id = generation
  loading = true; requested = nil;welcome.isHidden = true;sync()
  canvas.needsDisplay = true
  let verify = shot != nil && CommandLine.arguments.contains("--verify-viewer")
  let work = { [self] in
   if !verify && DispatchQueue.main.sync(execute:{generation != id}) {return}
   let selection = target()
   let file = selection.map{$0.0[$0.1]}
   let src = file.flatMap{CGImageSourceCreateWithURL($0 as CFURL,nil)}
   let pic = src.flatMap{CGImageSourceCreateImageAtIndex($0,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary)}
   let finish = { [self] in
    guard generation==id else{return}
    loading = false;requested = nil;canvas.needsDisplay = true
    guard let (list,i,base) = selection,let file,let src,let pic else{
     running = false
     if image == nil || current == nil && !urls.isEmpty {clearImage()}
     sync();alert(file.map{"无法读取 "+$0.lastPathComponent} ?? "没有找到支持的图片");return
    }
    if let base {folder = base;history = [];running = false}
    urls = list;index = i
    install(file,src,pic);reset()
    if let recent {remember(recent)}
   }
   if verify {finish()}else{DispatchQueue.main.async(execute:finish)}
  }
  if verify {work()}else{decodeQueue.async {work()}}
 }
 func loadAt(_ i:Int){
  let list = urls
  request { (list,i,nil) }
  if loading {requested = i}
 }
 func install(_ f:URL,_ src:CGImageSource,_ pic:CGImage){
  source = src; frames = CGImageSourceGetCount(src); frame = 0
  animating = frames>1 && ["gif","webp","png"].contains(f.pathExtension.lowercased())
  let props = CGImageSourceCopyPropertiesAtIndex(src,0,nil) as? [String:Any] ?? [:]
  properties = props
  image = oriented(pic,props["Orientation"] as? Int ?? 1)
  nextFrame = ProcessInfo.processInfo.systemUptime+delay()
 }
 func oriented(_ im:CGImage,_ code:Int)->CGImage{
  if code==1{return im}
  let ci = CIImage(cgImage:im).oriented(forExifOrientation:Int32(code))
  return context.createCGImage(ci,from:ci.extent) ?? im
 }
 func reset(){
  if image != nil && side == -1 && defaults.bool(forKey:"showInfo"){side = 0}
  pinchLog = nil
  original = image; undo = []; redo = [];ticks = 0
  fit = defaults.bool(forKey:"fit");offset = .zero
  if window.styleMask.contains(.fullSizeContentView) != (image == nil) {
   let frame = window.frame
   if image == nil {window.styleMask.insert(.fullSizeContentView)}
   else {window.styleMask.remove(.fullSizeContentView)}
   if !full {window.setFrame(frame,display:false)}
  }
  window.titleVisibility = image == nil ? .hidden:.visible
  window.titlebarAppearsTransparent = image == nil
  window.titlebarSeparatorStyle = image == nil ? .none:.automatic
  window.contentView?.layoutSubtreeIfNeeded()
  window.representedURL = current;window.title = title

  resizeToImage()
  layout();info();sync()
 }
 var availableSize:CGSize {
  guard autoResize,let v = window.screen?.visibleFrame else {return canvas.bounds.size}
  return CGSize(width:max(1,v.width-sideWidth),height:max(1,v.height-chrome-height))
 }
 func fitted(_ im:CGImage,_ limit:CGSize)->Double {
  let x = limit.width*100/Double(im.width), y = limit.height*100/Double(im.height)
  var shrink:[Double] = [], stretch:[Double] = []
  for (axis,ratio) in [("X",x),("Y",y)] {
   if ratio<100 && defaults.bool(forKey:"shrink"+axis){shrink.append(ratio)}
   if ratio>100 && defaults.bool(forKey:"stretch"+axis){stretch.append(ratio)}
  }
  if let smaller = shrink.min(){return smaller}
  if x<100 || y<100 {return 100}
  return min(stretch.min() ?? 100,x,y)
 }
 func resizeToImage(){
  guard autoResize,let im = image,let visible = window.screen?.visibleFrame else{return}
  let old = window.frame
  if lastFrame != old || resizeAnchor == nil {
   let oldCanvas = window.convertToScreen(canvas.convert(canvas.bounds,to:nil))
   resizeAnchor = CGPoint(x:oldCanvas.midX,y:oldCanvas.midY+(chrome-height)/2)
  }
  let anchor = resizeAnchor!
  let limit = availableSize
  if fit {scale = fitted(im,limit)}
  let w = min(limit.width,max(320,(Double(im.width)*scale/100).rounded()))
  let h = min(limit.height,max(268-height-chrome,(Double(im.height)*scale/100).rounded()))
  let width = w+sideWidth,total = h+chrome+height
  func origin(_ mid:Double,_ length:Double,_ low:Double,_ high:Double)->Double{
   min(high-length,max(low,floor(mid+0.25)-floor(length/2+0.25)))
  }
  let x = origin(anchor.x,width-sideWidth,visible.minX,visible.maxX-sideWidth)
  let y = origin(anchor.y,total,visible.minY,visible.maxY)
  let frame = CGRect(x:x,y:y,width:width,height:total)
  if old != frame {window.setFrame(frame,display:true)}
  lastFrame = window.frame
 }
 var pinchLog:Double?
 func pinch(_ amount:Double){
  guard let im = image,amount != 0 else{return}
  let threshold = log(fitted(im,availableSize))
  let start = log(scale)
  let above = start>threshold || (start==threshold && amount>0)
  let value = (pinchLog ?? (start+(above ? 0.5:0)))+amount
  pinchLog = value
  if value<threshold {setZoom(exp(value))}
  else if value>threshold+0.5 {setZoom(exp(value-0.5))}
  else if !fit {fit = true;resizeToImage();layout();sync()}
 }
 func zoomStep(up:Bool,fine:Bool){
  guard let im = image else{return}
  let next = stepZoom(scale,up,fine)
  guard next != scale else{return}
  let target = fitted(im,availableSize)
  if (scale<target && target<=next) || (scale>target && target>=next) {
   fit = true;resizeToImage();layout()
  } else if next != scale {setZoom(next)}
 }
 func go(_ i:Int){
  guard urls.indices.contains(i),i != (requested ?? index) else {running = false;updateBar();return}
  loadAt(i)
 }
 func move(_ d:Int){ go(browseIndex(requested ?? index,urls.count,d,loop)) }
 func random(_ back:Bool=false){
  guard urls.count>1 else {return}
  if back {if let i = history.popLast(){go(i)}} else {history.append(index);go((index+Int.random(in:1..<urls.count))%urls.count)}
 }
 func tick(){
  if running && !loading {ticks += 1;if ticks>=10*seconds {ticks = 0;if shuffled{random()}else{move(reverse ? -1:1)}}}
 }
 func delay()->Double{
  guard let src = source,let p = CGImageSourceCopyPropertiesAtIndex(src,frame,nil) as? [String:Any] else{return 0.1}
  let d = (p["{GIF}"] ?? p["{WebP}"] ?? p["{PNG}"]) as? [String:Any]
  return max(0.02,d?["UnclampedDelayTime"] as? Double ?? d?["DelayTime"] as? Double ?? 0.1)
 }
 func showFrame(_ n:Int){
  guard let src = source, frames>1 else{return}
  frame = (n+frames)%frames
  if let im = CGImageSourceCreateImageAtIndex(src,frame,nil){
   let hadEdits = !undo.isEmpty || !redo.isEmpty
   image = im;original = im;undo = [];redo = []
   nextFrame = ProcessInfo.processInfo.systemUptime+delay();layout()
   if hadEdits {sync()}
  }
 }


 private var appMenus:[NSMenu] = []
 func addOpenWith(to parent:NSMenu){
  let name = "在其他App中打开"
  let item = parent.addItem(withTitle:name,action:nil,keyEquivalent:"")
  let sub = NSMenu(title:name)
  sub.autoenablesItems = false
  sub.addItem(withTitle:"正在查找应用…",action:nil,keyEquivalent:"").isEnabled = false
  sub.delegate = self
  item.submenu = sub
  appMenus.append(sub)
 }
 func menuNeedsUpdate(_ menu:NSMenu){
  menu.removeAllItems()
  guard let file = current else{return}
  let workspace = NSWorkspace.shared
  var seen = Set<String>()
  let apps = workspace.urlsForApplications(toOpen:file).compactMap { url -> (String,URL)? in
   let id = Bundle(url:url)?.bundleIdentifier ?? url.path
   guard id != (Bundle.main.bundleIdentifier ?? "local.craft.owo.viewer"),seen.insert(id).inserted else{return nil}
   var name = fm.displayName(atPath:url.path)
   if name.lowercased().hasSuffix(".app"){name.removeLast(4)}
   return (name,url)
  }.sorted{$0.0.localizedStandardCompare($1.0) == .orderedAscending}
  for (name,url) in apps {
   let item = menu.addItem(withTitle:name,action:#selector(openElsewhere(_:)),keyEquivalent:"")
   item.target = self
   item.representedObject = [file,url]
   let icon = workspace.icon(forFile:url.path).copy() as! NSImage
   icon.size = NSSize(width:18,height:18)
   icon.isTemplate = false
   item.showLeadingIcon(icon)
  }
  if apps.isEmpty {menu.addItem(withTitle:"没有可用的应用",action:nil,keyEquivalent:"").isEnabled = false}
 }
 @objc func openElsewhere(_ item:NSMenuItem){
  guard let pair = item.representedObject as? [URL],pair.count==2 else{return}
  NSWorkspace.shared.open([pair[0]],withApplicationAt:pair[1],configuration:NSWorkspace.OpenConfiguration()){[weak self] _,error in
   if let error {DispatchQueue.main.async {self?.alert(error.localizedDescription)}}
  }
 }
 func menu(){
  let main = NSMenu()
  func group(_ name:String,_ parent:NSMenu?=nil)->NSMenu{
   let m = NSMenu(title:name), item = NSMenuItem(title:name,action:nil,keyEquivalent:"")
   (parent ?? main).addItem(item);item.submenu = m; m.autoenablesItems = false
   return m
  }
  func add(_ m:NSMenu,_ name:String,_ op:String,_ key:String="",_ mask:NSEvent.ModifierFlags = .command){
   let it = m.addItem(withTitle:name,action:#selector(command(_:)),keyEquivalent:key)
   it.target = self;it.identifier = .init(op);it.keyEquivalentModifierMask = mask;options[op] = it
  }
  let app = group("OwO")
  add(app,"关于OwO","about");app.addItem(.separator())
  add(app,"设置…","prefs",",");app.addItem(.separator())
  let sub = group("风格",app)
  for (name,key,icon) in [("跟随系统","style0",""),("浅色模式","style3","Regular"),("暗色模式","style1","Black")] {
   add(sub,name,key)
   options[key]?.image = icon.isEmpty ? NSImage(systemSymbolName:"circle.lefthalf.filled",accessibilityDescription:"跟随系统"):menuIcon(icon)
  }
  sub.addItem(.separator())
  for (name,key,icon) in [("菊花","loader1","Loading Spinner"),("电视雪花","loader2","Loading Noise"),("无效果","loader0","Loading Blank")]{
   add(sub,name,key);options[key]?.image = menuIcon(icon)
  }
  app.addItem(.separator()); add(app,"隐藏OwO","hide","h");add(app,"隐藏其他","hideOthers","h",[.command,.option])
  add(app,"全部显示","showAll");app.addItem(.separator());add(app,"退出OwO","quit","q")
  let f = group("文件")
  add(f,"新建窗口","newWindow","n")
  add(f,"打开","open","o")
  add(f,"关闭","close","w")
  add(f,"重命名","rename","\r")
  add(f,"复制到","copyTo","c",[.command,.shift])
  add(f,"移动到","moveTo","m",[.command,.shift])
  add(f,"移到废纸篓","trash","\u{8}")
  f.addItem(.separator())
  add(f,"用作桌面图片","desktop")
  f.addItem(.separator())
  add(f,"在访达中显示","reveal","f",[.command,.shift])
  addOpenWith(to:f)
  f.addItem(.separator())
  add(f,"共享","share")
  let label = group("标签",f)
  let colors:[NSColor?] = [nil,.systemGray,.systemGreen,.systemPurple,.systemBlue,.systemYellow,.systemRed,.systemOrange]
  for (i,name) in ["无","灰色","绿色","紫色","蓝色","黄色","红色","橙色"].enumerated(){
   let key = "label"+String(i)
   add(label,name,key)
   let color = colors[i]
   let dot = NSImage(size:NSSize(width:16,height:16),flipped:false){_ in
    let circle = NSBezierPath(ovalIn:NSMakeRect(2,2,12,12))
    if let color {color.setFill();circle.fill()}
    else {
     NSColor.secondaryLabelColor.setStroke()
     circle.lineWidth = 1.3;circle.stroke()
     NSBezierPath.strokeLine(from:NSPoint(x:4,y:4),to:NSPoint(x:12,y:12))
    }
    return true
   }
   dot.isTemplate = false
   options[key]?.showLeadingIcon(dot)
  }
  add(f,"打印","print","p")
  let e = group("编辑")
  add(e,"撤销","undo","z");add(e,"重做","redo","z",[.shift,.command])
  add(e,"恢复原图","reset","r",[.command,.shift])
  e.addItem(.separator())
  add(e,"顺时针旋转","cw","r");add(e,"逆时针旋转","ccw");add(e,"旋转 180°","half")
  e.addItem(.separator())
  add(e,"水平镜像↔","mx");add(e,"垂直镜像↕","my")
  let b = group("浏览")
  let dn = "\u{f72d}",up = "\u{f72c}"
  add(b,"下一张","next",dn,[]);add(b,"上一张","prev",up,[]);b.addItem(.separator())
  for (n,k) in [(10,NSEvent.ModifierFlags.shift),(100,.control)] {
   add(b,"前进 \(n) 张","jump\(n)",dn,k);add(b,"后退 \(n) 张","jump-\(n)",up,k)
  }
  b.addItem(.separator());add(b,"第一张","first","\u{f729}",[]);add(b,"最后一张","last","\u{f72b}",[]);b.addItem(.separator())
  add(b,"随机一张","random","r",[]); add(b,"上次随机图片","back","r",.shift)
  b.addItem(.separator())
  for choice in BrowseOrder.allCases {add(b,choice.label,choice.key)}
  b.addItem(.separator())
  add(b,"包括子文件夹","recurse");add(b,"循环浏览","loop","l")
  let s = group("幻灯片")
  add(s,"播放","run"," ",.control)
  let interval = group("切换时间",s)
  for n in [1,2,5,10,30,60]{add(interval,"\(n) 秒","time\(n)")}
  add(interval,"其他…","custom");s.addItem(.separator())
  add(s,"顺序","forward");add(s,"倒序","reverse");add(s,"随机顺序","shuffled")
  let a = group("盯帧")
  add(a,"播放或暂停","animate"," ",.option); add(a,"下一帧","frame+",dn,.option);add(a,"上一帧","frame-",up,.option)
  add(a,"第一帧","frame0","\u{f729}",.option);add(a,"最后一帧","frameEnd","\u{f72b}",.option)
  let v = group("显示")
  add(v,"放大","plus","+",[]);add(v,"缩小","minus","-",[]);add(v,"精细放大","fine+","]",[]);add(v,"精细缩小","fine-","[",[])
  v.addItem(.separator());add(v,"实际大小","actual","0");add(v,"适合屏幕","fit","*",[]);v.addItem(.separator());add(v,"打开时自动适应","auto","*")
  let fitMenu = group("适应选项",v)
  for (k,n) in [("shrinkX","横向缩小"),("shrinkY","纵向缩小"),("stretchX","横向放大"),("stretchY","纵向放大")]{add(fitMenu,n,k)}
  v.addItem(.separator());add(v,"自动调整窗口大小","resize")
  v.addItem(.separator());add(v,"放大时显示像素","pixels","p",[.command,.shift])
  v.addItem(.separator())
  add(v,"浮在顶层","float")
  add(v,"显示图片信息","info","i")
  add(v,"显示状态栏","bar")
  let w = group("窗口")
  add(w,"最小化","mini","m");add(w,"缩放","maximize");add(w,"全屏显示","full","f")
  // Standard responder actions let AppKit validate the window commands and supply tiling menus.
  w.autoenablesItems = true
  for (key,action) in [("mini",#selector(NSWindow.performMiniaturize(_:))),("maximize",#selector(NSWindow.performZoom(_:))),("full",#selector(NSWindow.toggleFullScreen(_:)))] {
   options[key]?.target = nil
   options[key]?.action = action
  }
  let help = group("帮助")
  add(help,"检查更新","updates")
  add(help,"项目主页","homepage")
  NSApp.mainMenu = main
  NSApp.windowsMenu = w
  NSApp.helpMenu = help
  buildPopup()
 }
 func buildPopup(){
  let popup = NSMenu();popup.autoenablesItems = false
  for k in ["open","","reveal","openWith","","plus","minus","actual","fit","","info","share","desktop","rename","trash"]{
   if k.isEmpty {popup.addItem(.separator())}
   else if k=="openWith" {addOpenWith(to:popup)}
   else {let item = options[k]!.copy() as! NSMenuItem;item.target = self;popup.addItem(item)}
  }
  canvas.menu = popup
  sync()
 }
 func canPerform(_ key:String)->Bool {
  switch key {
  case "undo":return !loading && image != nil && !undo.isEmpty
  case "redo":return !loading && image != nil && !redo.isEmpty
  case "reset":return !loading && original != nil && image != nil && image !== original
  default:return image != nil || emptyAction(key)
  }
 }
 func sync(){
  guard Self.active === self else{return}
  for (k,it) in options{
   it.isEnabled = canPerform(k)
   it.state = (["loader\(effect)","style\(style)",order.key,"time\(seconds)"].contains(k) || (["loop":loop,"auto":defaults.bool(forKey:"fit"),"fit":fit,"run":running,"forward":!shuffled && !reverse,"shuffled":shuffled,"reverse":reverse,"recurse":recursive,"float":window.level == .floating,"animate":animating][k] ?? defaults.bool(forKey:k))) ? .on:.off
  }
  let custom = options["time"+String(seconds)] == nil
  options["custom"]?.state = custom ? .on:.off
  options["custom"]?.title = custom ? "其他（"+String(seconds)+" 秒）…":"其他…"
  options["run"]?.title = running ? "停止":"播放"
  options["bar"]?.state = bar ? .on:.off
  options["info"]?.state = side==0 ? .on:.off
  for menu in appMenus {menu.supermenu?.items.first(where:{$0.submenu === menu})?.isEnabled = current != nil}
  for item in canvas.menu?.items ?? [] {
   if let key = item.identifier?.rawValue,let origin = options[key]{
    item.title = origin.title;item.state = origin.state;item.isEnabled = origin.isEnabled
   }
  }
 }
 @objc func command(_ item:NSMenuItem){act(item.identifier!.rawValue)}
 func prompt(_ title:String,_ value:String)->String?{
  let a = NSAlert();a.messageText = title
  let field = NSTextField(string:value); field.frame.size = NSMakeSize(300,24);a.accessoryView = field
  a.addButton(withTitle:"确定");a.addButton(withTitle:"取消");a.window.initialFirstResponder = field
  return a.runModal() == .alertFirstButtonReturn ? field.stringValue:nil
 }
 func edit(_ im:CGImage){
  guard let old = image,old !== im else{return}
  undo.append(old)
  redo = []; image = im; animating = false;resizeToImage();layout();info()
 }
 func setZoom(_ z:Double){
  let old = scale
  fit = false;scale = min(3200,max(3.125,z))
  offset.x *= scale/old;offset.y *= scale/old
  resizeToImage();layout();sync()
 }
 func emptyAction(_ k:String)->Bool{
  ["newWindow","updates","homepage","open","prefs","quit","close","hide","hideOthers","showAll","about","loop","resize","pixels","shrinkX","shrinkY","stretchX","stretchY","auto","recurse","bar","full","float","mini","maximize","custom","forward","reverse","shuffled"].contains(k) || ["style","loader","time","sort"].contains(where:k.hasPrefix)
 }
 func act(_ k:String){
  guard canPerform(k) else{return}
  if loading && !["newWindow","updates","homepage","open","prefs","quit","close","hide","hideOthers","showAll","next","prev","first","last"].contains(k) && !k.hasPrefix("style") && !k.hasPrefix("loader") && !k.hasPrefix("jump"){return}
  defer{sync();canvas.needsDisplay = true}
  let n = Int(k.filter{$0.isNumber || $0=="-"}) ?? 0
  switch k {
  case "newWindow":newWindow()
  case "homepage":showHome()
  case "updates":checkUpdates()
  case "about":
   var info:[NSApplication.AboutPanelOptionKey:Any] = [.applicationName:"OwO",.applicationVersion:Self.version,.version:""]
   if let icon = NSApp.applicationIconImage {info[.applicationIcon] = icon}
   NSApp.orderFrontStandardAboutPanel(options:info)
  case "prefs":
   if let prefs {prefs.makeKeyAndOrderFront(nil);return}
   let p = NSWindow(contentViewController:NSHostingController(rootView:SettingsView(changed:{[weak self] in self?.sync()})))
   p.title = "设置";p.isReleasedWhenClosed = false;p.center();p.makeKeyAndOrderFront(nil);prefs = p
  case "hide":NSApp.hide(nil)
  case "hideOthers":NSApp.hideOtherApplications(nil)
  case "showAll":NSApp.unhideAllApplications(nil)
  case "quit":NSApp.terminate(nil)
  case "close":NSApp.keyWindow?.performClose(nil)
  case "open":
   if Self.active == nil {newWindow().act("open");return}
   let p = NSOpenPanel();p.canChooseDirectories = true;p.allowedContentTypes = types.compactMap{UTType(filenameExtension:$0)}
   if p.runModal() == .OK,let f = p.url {open(f)}
  case "next":move(1)
  case "prev":move(-1)
  case "first":go(0)
  case "last":go(urls.count-1)
  case "random":random()
  case "back":random(true)
  case "loop","resize","pixels","shrinkX","shrinkY","stretchX","stretchY":defaults.set(!defaults.bool(forKey:k),forKey:k);if k != "pixels" && k != "loop" {resizeToImage()};layout()
  case "auto":defaults.set(!defaults.bool(forKey:"fit"),forKey:"fit")
  case "recurse":recursive.toggle();defaults.set(recursive,forKey:"recursive");if let f = current {open(f)}
  case "info":toggleInfo()
  case "copyTo":transfer(copy:true)
  case "moveTo":transfer(copy:false)
  case "bar":bar.toggle();defaults.set(!bar,forKey:"hideBar");resizeToImage();layout()
  case "full":window.toggleFullScreen(nil)
  case "float":window.level = window.level == .normal ? .floating:.normal;defaults.set(window.level == .floating,forKey:"floating")
  case "mini":window.miniaturize(nil)
  case "maximize":window.zoom(nil)
  case "plus","minus","fine+","fine-":zoomStep(up:k=="plus" || k=="fine+",fine:k.hasPrefix("fine"))
  case "actual":setZoom(100)
  case "fit":if fit {fit = false}else{fit = true;resizeToImage();layout()}
  case "run":if urls.count>1 {running.toggle();ticks = 0;updateBar()}else{alert("请先打开包含多张图片的文件夹。")}
  case "custom":if let t = prompt("每张图片显示的秒数",String(seconds)),let i = Int(t),i>0,i<=86400 {act("time\(i)")}
  case "forward","reverse","shuffled":
   reverse = k=="reverse";shuffled = k=="shuffled"
   defaults.set(reverse,forKey:"reverse");defaults.set(shuffled,forKey:"shuffled")
  case "animate":if frames>1 {animating.toggle();updateBar()}
  case "frame+","frame-","frame0","frameEnd":animating = false;showFrame(k=="frame+" ? frame+1:k=="frame-" ? frame-1:k=="frame0" ? 0:frames-1)
  case "cw","ccw","half","mx","my":if let im = image {edit(oriented(im,["cw":6,"ccw":8,"half":3,"mx":2,"my":4][k]!))}
  case "undo":if let im = undo.popLast(){redo.append(image!);image = im;resizeToImage();layout();info()}
  case "redo":if let im = redo.popLast(){undo.append(image!);image = im;resizeToImage();layout();info()}
  case "reset":if let im = original{edit(im)}
  case "share":NSSharingServicePicker(items:[picture()]).show(relativeTo:canvas.bounds,of:canvas,preferredEdge:.minY)
  case "print":
   let v = NSImageView(image:picture());v.frame.size = picture().size
   let p = NSPrintInfo.shared;p.horizontalPagination = .fit;p.verticalPagination = .fit
   NSPrintOperation(view:v,printInfo:p).run()
  default:
   if k.hasPrefix("style"){defaults.set(n,forKey:"style");applyAppearance();return}
   if k.hasPrefix("loader"){defaults.set(n,forKey:"loadingStyle");return}
   if k.hasPrefix("time"){seconds = n;defaults.set(n,forKey:"seconds");ticks = 0;updateBar();return}
   if k.hasPrefix("jump"){move(n);return}
   if k.hasPrefix("sort"),let choice = BrowseOrder(rawValue:n){
    order = choice;defaults.set(n,forKey:"sortOrder")
    if let selected = current {
     urls = choice.sorted(urls)
     index = urls.firstIndex(of:selected) ?? 0
     history.removeAll()
     updateBar()
    }
    return
   }
   guard let f = current else {alert("请先打开本地图片。");return}
   do{
    switch k {
    case "reveal":NSWorkspace.shared.activateFileViewerSelecting([f])
    case "editor":NSWorkspace.shared.open([f],withApplicationAt:URL(fileURLWithPath:"/System/Applications/Preview.app"),configuration:NSWorkspace.OpenConfiguration())
    case "desktop":if let screen = window.screen {try NSWorkspace.shared.setDesktopImageURL(f,for:screen)}
    case "rename":
     if let name = prompt("重命名",title),!name.contains("/"),!name.isEmpty,name != title{
      var to = f.deletingLastPathComponent().appendingPathComponent(name)
      if to.pathExtension.isEmpty {to.appendPathExtension(f.pathExtension)}
      if !types.contains(to.pathExtension.lowercased()){alert("请保留原图片的扩展名");return}
      try fm.moveItem(at:f,to:to);open(to)
     }
    case "trash":
     let a = NSAlert();a.messageText = "将“\(title)”移到废纸篓？";a.addButton(withTitle:"移到废纸篓");a.addButton(withTitle:"取消")
     if a.runModal() == .alertFirstButtonReturn {try fm.trashItem(at:f,resultingItemURL:nil);removed()}
    default:if k.hasPrefix("label"){try (f as NSURL).setResourceValue(n,forKey:.labelNumberKey)}
    }
   }catch{alert(error.localizedDescription)}
  }
 }
 func removed(){
  urls.remove(at:index);history = []
  if urls.isEmpty {clearImage()}else{index = min(index,urls.count-1);image = nil;loadAt(index)}
 }
 func transfer(copy:Bool){
  guard !loading,let file = current else{return}
  let picker = NSOpenPanel()
  picker.canChooseDirectories = true
  picker.canChooseFiles = false
  picker.canCreateDirectories = true
  picker.prompt = copy ? "复制到":"移动到"
  guard picker.runModal() == .OK,let dir = picker.url else{return}
  let to = dir.appendingPathComponent(file.lastPathComponent)
  do {
   if copy {try fm.copyItem(at:file,to:to)}
   else {try fm.moveItem(at:file,to:to);if current == file {removed()}else{urls.removeAll{$0 == file}}}
  }catch{alert(error.localizedDescription)}
 }
 func picture()->NSImage{NSImage(cgImage:image!,size:.zero)}
}
func drawEffect(_ mode:Int,_ box:CGRect){
 guard let c = NSGraphicsContext.current?.cgContext,box.width>0,box.height>0 else{return}
 let t = ProcessInfo.processInfo.systemUptime
 c.saveGState();defer{c.restoreGState()}
 if mode==1{
  let center = CGPoint(x:box.midX,y:box.minY)
  let gradient = CGGradient(colorSpace:CGColorSpaceCreateDeviceGray(),colorComponents:[0.38,1,0.2,1],locations:nil,count:2)
  if let gradient {c.drawRadialGradient(gradient,startCenter:center,startRadius:0,endCenter:center,endRadius:hypot(box.width,box.height)/2,options:.drawsAfterEndLocation)}
  c.translateBy(x:box.midX,y:box.midY)
  let r = min(1,box.height/124,box.width/124)
  c.setLineWidth(16*r)
  for i in 0..<16{
   let a = Double(i)*Double.pi/8
   let v = exp(-3*(t-Double(i)/16).truncatingRemainder(dividingBy:1))
   c.setStrokeColor(gray:v,alpha:1)
   c.addArc(center:.zero,radius:40*r,startAngle:a,endAngle:a+Double.pi/16,clockwise:false);c.strokePath()
  }
 }else if mode==2{
  let w = Int(ceil(box.width/2)),h = Int(ceil(box.height/2))
  var bytes = Data(count:w*h)
  bytes.withUnsafeMutableBytes{(raw:UnsafeMutableRawBufferPointer) in
   guard let ptr = raw.baseAddress else{return}
   arc4random_buf(ptr,w*h)
   for y in 0..<h{
    let band = 0.8+0.2*max(0,sin(Double(y)*2*Double.pi/Double(h)+t*9)-0.4)
    let lut = (0..<256).map{UInt8(51+Double($0)*0.6*band)}
    for x in 0..<w{let i = y*w+x;raw[i] = lut[Int(raw[i])]}
   }
  }
  if let data = CGDataProvider(data:bytes as CFData),let noise = CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:8,bytesPerRow:w,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:[],provider:data,decode:nil,shouldInterpolate:true,intent:.defaultIntent){
   c.interpolationQuality = .low;c.draw(noise,in:box)
  }
 }
}
struct ProjectPage:View{
 let version:String
 var body:some View{
  VStack(alignment:.leading,spacing:16){
   HStack{Text("OwO").font(.system(size:40,weight:.bold,design:.rounded));Spacer();Text("版本 "+version).foregroundStyle(.secondary)}
   Text("在 Mac 上浏览、整理和查看图片。").font(.title3)
   Divider()
   ForEach([["新建独立窗口","⌘N"],["打开图片或文件夹","⌘O"],["上一张与下一张","←  →"],["查看图片信息","⌘I"],["实际大小","⌘0"]],id: \.self){entry in
    HStack {Text(entry[0]);Spacer();Text(entry[1]).foregroundStyle(.secondary)}
   }
   Divider()
   Text("支持 JPEG、PNG、HEIC、GIF、WebP、TIFF 和 BMP").font(.caption).foregroundStyle(.secondary)
  }.padding(28).frame(width:420)
 }
}
struct SettingsView:View{
 let changed:()->Void
 @AppStorage("fit") var fit = true
 @AppStorage("loop") var loop = false
 @AppStorage("fast") var fast = false
 @AppStorage("pixels") var pixels = false
 var body:some View{
  Form{
   Toggle("打开时适应窗口",isOn:$fit)
   Toggle("循环浏览图片",isOn:$loop)
   Toggle("使用滚轮快速浏览（Shift 临时切换）",isOn:$fast)
   Toggle("放大时显示像素",isOn:$pixels)
  }.formStyle(.grouped).frame(width:410,height:196).onChange(of:fit){changed()}.onChange(of:loop){changed()}.onChange(of:pixels){changed()}
 }
}
class Surface:NSView{
 weak var owner:Viewer?
 override func resizeSubviews(withOldSize oldSize:NSSize){super.resizeSubviews(withOldSize:oldSize);owner?.layout()}
 override func draw(_ rect:NSRect){NSColor.windowBackgroundColor.setFill();rect.fill()}
}


class Picture:NSView{
 override func viewDidChangeEffectiveAppearance(){super.viewDidChangeEffectiveAppearance();owner?.updateIcon();needsDisplay = true}
 weak var owner:Viewer!
 var panning = false, horizontal = false, switched = false
 var last = CGPoint.zero, wheel = 0.0,time = 0.0,angle = 0.0
 override var acceptsFirstResponder:Bool{true}
 override var isFlipped:Bool{true}
 override func draggingEntered(_ sender:NSDraggingInfo)->NSDragOperation{.copy}
 override func performDragOperation(_ sender:NSDraggingInfo)->Bool{
  if let f = (sender.draggingPasteboard.readObjects(forClasses:[NSURL.self]) as? [URL])?.first {owner.open(f);return true};return false
 }
 var dest:CGRect{
  guard let im = owner.image else{return .zero}
  let w = max(1,(Double(im.width)*owner.scale/100).rounded()),h = max(1,(Double(im.height)*owner.scale/100).rounded())
  let a = max(0,(w-bounds.width)/2),b = max(0,(h-bounds.height)/2)
  owner.offset.x = min(a,max(-a,owner.offset.x));owner.offset.y = min(b,max(-b,owner.offset.y))
  return CGRect(x:bounds.midX-w/2+owner.offset.x,y:bounds.midY-h/2+owner.offset.y,width:w,height:h)
 }
 override func draw(_ rect:NSRect){
  guard let o = owner else{return}
  let dark = effectiveAppearance.bestMatch(from:[.darkAqua,.aqua]) == .darkAqua
  (dark ? NSColor.black:NSColor.white).setFill();rect.fill()
  if o.loading && o.effect != 0 {drawEffect(o.effect,bounds);return}
  guard o.image != nil else{return}
  let r = dest
  NSGraphicsContext.current?.imageInterpolation = o.scale>100 && o.defaults.bool(forKey:"pixels") ? .none:.high
  o.picture().draw(in:r,from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
 }
 override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
 override func mouseDown(with e:NSEvent){
  panning = owner.full || e.modifierFlags.contains(.option)
  window?.makeFirstResponder(self);last = convert(e.locationInWindow,from:nil)
  if e.clickCount==2 {owner.act(owner.fit ? "actual":"fit")}
  else if !panning {window?.performDrag(with:e)}
 }
 override func mouseDragged(with e:NSEvent){
  let p = convert(e.locationInWindow,from:nil)
  if panning {owner.offset.x += p.x-last.x;owner.offset.y += p.y-last.y}
  last = p;needsDisplay = true
 }
 override func magnify(with e:NSEvent){
  if e.phase == .changed {owner.pinch(e.magnification)}
  else {owner.pinchLog = nil}
 }
 override func rotate(with e:NSEvent){
  angle += Double(e.rotation)
  if abs(angle)>45 {owner.act(angle>0 ? "ccw":"cw");angle = 0}
  if e.phase == .ended {angle = 0}
 }
 // Touch positions increase to the right regardless of the scroll preference.
 private var touchStart:Double?
 private var travel = 0.0
 func trackPosition(_ x:Double?,began:Bool){
  if began {touchStart = x;travel = 0;wheel = 0;switched = false}
  if let x,let start = touchStart {travel = x-start}
 }
 private func readTouches(_ event:NSEvent){
  let touches = event.touches(matching:.touching,in:self)
  guard touches.count==2 else{return}
  let x = touches.reduce(0.0){$0+$1.normalizedPosition.x}/2
  trackPosition(x,began:touchStart==nil)
 }
 override func touchesBegan(with event:NSEvent){readTouches(event)}
 override func touchesMoved(with event:NSEvent){readTouches(event)}
 override func touchesEnded(with event:NSEvent){touchStart = nil;travel = 0}
 override func touchesCancelled(with event:NSEvent){touchStart = nil;travel = 0}
 func horizontalSwipe(_ x:Double){
  guard x != 0 else{return}
  owner.act(x<0 ? "next":"prev")
 }
 func horizontalScroll(x:Double,precise:Bool,inverted:Bool,phased:Bool){
  if phased && switched {return}
  let distance = precise && !inverted ? x:-x
  wheel += precise ? distance/36:distance
  guard abs(wheel)>=1 else{return}
  let right = abs(travel)>0.008 ? travel>0:wheel>0
  wheel = 0;switched = phased
  owner.act(right ? "next":"prev")
 }
 override func swipe(with e:NSEvent){
  if abs(e.deltaX)>abs(e.deltaY) {horizontalSwipe(e.deltaX)}
  else if e.deltaY != 0 {owner.move(e.deltaY>0 ? -1:1)}
 }
 override func scrollWheel(with e:NSEvent){
  let x = e.scrollingDeltaX,y = e.scrollingDeltaY
  if e.modifierFlags.contains(.command){owner.setZoom(owner.scale*exp(y*0.015));return}
  if (owner.defaults.bool(forKey:"fast") != e.modifierFlags.contains(.shift)) || (dest.width<=bounds.width && dest.height<=bounds.height) {
   if e.momentumPhase != [] {return}
   let across = abs(x)>abs(y)
   let phased = !e.phase.isEmpty
   if e.phase.contains(.began) || (!phased && e.timestamp-time>0.25) {
    wheel = 0;switched = false
   }
   time = e.timestamp
   if phased && switched {return}
   if across != horizontal {wheel = 0;horizontal = across}
   if across {
    horizontalScroll(x:x,precise:e.hasPreciseScrollingDeltas,inverted:e.isDirectionInvertedFromDevice,phased:phased)
   }else{
    wheel += e.hasPreciseScrollingDeltas ? e.deltaY*0.25:y
    if abs(wheel)>=1 {owner.move(-Int(wheel));wheel -= Double(Int(wheel))}
   }
  }else{owner.offset.x += x;owner.offset.y += y;needsDisplay = true}
 }
 override func keyDown(with e:NSEvent){
  if e.modifierFlags.intersection([.command,.shift,.option,.control]) == .command && e.charactersIgnoringModifiers=="e" {owner.act("editor");return}
  switch e.keyCode{
  case 123,126:owner.act("prev")
  case 124,125,49:owner.act("next")
  case 36:if owner.image == nil {owner.act("open")}else{owner.act("full")}
  case 53:if owner.running{owner.act("run")}else if owner.full{owner.act("full")}
  default:
   switch e.characters {
   case "=","+":owner.act("plus")
   case "-":owner.act("minus")
   case "0":owner.act("actual")
   default:super.keyDown(with:e)
   }
  }
 }
}


