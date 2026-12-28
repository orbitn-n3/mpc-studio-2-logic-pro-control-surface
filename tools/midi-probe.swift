// Lists the MPC's endpoints, sends a Universal Device Inquiry, prints whatever arrives.
// usage: swift midi-probe.swift [seconds]
import CoreMIDI
import Foundation
setvbuf(stdout,nil,_IOLBF,0)
func s(_ o: MIDIObjectRef,_ p: CFString)->String{var u:Unmanaged<CFString>?;MIDIObjectGetStringProperty(o,p,&u);return (u?.takeRetainedValue() as String?) ?? "-"}
let secs = Double(CommandLine.arguments.dropFirst().first ?? "3") ?? 3
var c=MIDIClientRef(), out=MIDIPortRef(), inp=MIDIPortRef()
MIDIClientCreateWithBlock("mpc-probe" as CFString,&c,nil)
MIDIOutputPortCreate(c,"o" as CFString,&out)
var names:[Int:String]=[:]
MIDIInputPortCreateWithBlock(c,"i" as CFString,&inp){ l,ref in
  let n=names[Int(bitPattern:ref)] ?? "?"
  for p in l.unsafeSequence(){ let d=withUnsafeBytes(of:p.pointee.data){Array($0.prefix(Int(p.pointee.length)))}
    print("IN  [\(n)]",d.map{String(format:"%02X",$0)}.joined(separator:" ")) } }
for i in 0..<MIDIGetNumberOfSources(){let e=MIDIGetSource(i); if s(e,kMIDIPropertyDisplayName).contains("MPC"){names[i+1]=s(e,kMIDIPropertyName);print("SRC name='\(s(e,kMIDIPropertyName))' model='\(s(e,kMIDIPropertyModel))' manu='\(s(e,kMIDIPropertyManufacturer))'");MIDIPortConnectSource(inp,e,UnsafeMutableRawPointer(bitPattern:i+1))}}
for i in 0..<MIDIGetNumberOfDestinations(){let e=MIDIGetDestination(i); let n=s(e,kMIDIPropertyName); if s(e,kMIDIPropertyDisplayName).contains("MPC"){print("DST name='\(n)'")
  if n.contains("Public"){var pl=MIDIPacketList();let p=MIDIPacketListInit(&pl);let m:[UInt8]=[0xF0,0x7E,0x7F,0x06,0x01,0xF7];MIDIPacketListAdd(&pl,1024,p,0,m.count,m);MIDISend(out,e,&pl);print("OUT [\(n)] device inquiry")}}}
RunLoop.main.run(until:Date(timeIntervalSinceNow:secs))
