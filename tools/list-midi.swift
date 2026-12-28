import CoreMIDI
func s(_ o: MIDIObjectRef,_ p: CFString)->String{var u:Unmanaged<CFString>?;MIDIObjectGetStringProperty(o,p,&u);return (u?.takeRetainedValue() as String?) ?? "-"}
for i in 0..<MIDIGetNumberOfDevices(){let d=MIDIGetDevice(i);var off:Int32=0;MIDIObjectGetIntegerProperty(d,kMIDIPropertyOffline,&off)
print("DEV",s(d,kMIDIPropertyName),"| manu",s(d,kMIDIPropertyManufacturer),"| model",s(d,kMIDIPropertyModel),"| offline",off)
for e in 0..<MIDIDeviceGetNumberOfEntities(d){let en=MIDIDeviceGetEntity(d,e);print("  ENT",s(en,kMIDIPropertyName));for k in 0..<MIDIEntityGetNumberOfSources(en){print("    src",s(MIDIEntityGetSource(en,k),kMIDIPropertyDisplayName))};for k in 0..<MIDIEntityGetNumberOfDestinations(en){print("    dst",s(MIDIEntityGetDestination(en,k),kMIDIPropertyDisplayName))}}}
