// usage: swift midi-send.swift file.syx [listen-seconds]   (sends to MPC Public, then lists what arrives)
import CoreMIDI
import Foundation
setvbuf(stdout,nil,_IOLBF,0)
func s(_ o: MIDIObjectRef,_ p: CFString)->String{var u:Unmanaged<CFString>?;MIDIObjectGetStringProperty(o,p,&u);return (u?.takeRetainedValue() as String?) ?? "-"}
let a=CommandLine.arguments, data=[UInt8](try! Data(contentsOf:URL(fileURLWithPath:a[1])))
var c=MIDIClientRef(),inp=MIDIPortRef(); MIDIClientCreateWithBlock("mpc-send" as CFString,&c,nil)
var dst=MIDIEndpointRef()
for i in 0..<MIDIGetNumberOfDestinations(){let e=MIDIGetDestination(i);if s(e,kMIDIPropertyDisplayName).contains("MPC Studio"),s(e,kMIDIPropertyName)=="MPC Public"{dst=e}}
guard dst != 0 else {print("MPC Public not found");exit(1)}
var msgs:[[UInt8]]=[],cur:[UInt8]=[]
for b in data{cur.append(b);if b==0xF7{msgs.append(cur);cur=[]}}
for m in msgs{ let buf=UnsafeMutablePointer<UInt8>.allocate(capacity:m.count);buf.initialize(from:m,count:m.count)
  let r=UnsafeMutablePointer<MIDISysexSendRequest>.allocate(capacity:1)
  r.initialize(to:MIDISysexSendRequest(destination:dst,data:UnsafePointer(buf),bytesToSend:UInt32(m.count),complete:false,reserved:(0,0,0),completionProc:{_ in},completionRefCon:nil))
  MIDISendSysex(r); var n=0; while !r.pointee.complete.boolValue && n<300 {usleep(10000);n+=1}
  print("sent",m.count,r.pointee.complete.boolValue ? "ok":"TIMEOUT") }
let secs=a.count>2 ? Double(a[2])!:0
if secs>0{ MIDIInputPortCreateWithBlock(c,"i" as CFString,&inp){l,_ in for p in l.unsafeSequence(){let d=withUnsafeBytes(of:p.pointee.data){Array($0.prefix(Int(p.pointee.length)))}
    if d.first != 0xF0 {print("IN",d.map{String(format:"%02X",$0)}.joined(separator:" "))}}}
  for i in 0..<MIDIGetNumberOfSources(){let e=MIDIGetSource(i);if s(e,kMIDIPropertyName)=="MPC Public"{MIDIPortConnectSource(inp,e,nil)}}
  RunLoop.main.run(until:Date(timeIntervalSinceNow:secs)) }
