@import Foundation;
@import IOKit;
#import "Bridge.h"
#import "i2c.h"
#import <dlfcn.h>

int lidOpen(void) {
    io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"));
    if (!s) return 0;
    CFTypeRef state = IORegistryEntryCreateCFProperty(s, CFSTR("AppleClamshellState"), NULL, 0);
    IOObjectRelease(s);
    int open = state && CFEqual(state, kCFBooleanFalse);
    if (state) CFRelease(state);
    return open;
}
int setLG(uint32_t id, int enabled) {
    CGError (*configure)(CGDisplayConfigRef, CGDirectDisplayID, int) = dlsym(RTLD_DEFAULT,"CGSConfigureDisplayEnabled");
    CGDisplayConfigRef config;
    if (!configure || !id || CGDisplayIsBuiltin(id) || (!enabled && !lidOpen())) return -1;
    if (CGBeginDisplayConfiguration(&config)) return -2;
    if (configure(config,id,enabled)) { CGCancelDisplayConfiguration(config); return -3; }
    return CGCompleteDisplayConfiguration(config,enabled?kCGConfigureForSession:kCGConfigureForAppOnly);
}
int selectInput(uint32_t id, int input) {
    if (input!=144 && input!=210) return -1;
    DisplayInfos infos[MAX_DISPLAYS]={0};
    int count=getOnlineDisplayInfos(infos);
    int result=-2;
    for(int i=0;i<count;i++){
        if(infos[i].id==id && infos[i].vendor==7789 && infos[i].model==23499){
            DDCTransport transport=getDisplayDDCTransport(&infos[i]);
            if(transport.service){
                DDCPacket packet=createDDCPacket(INPUT_ALT);
                prepareDDCWrite(&packet,input);
                result=performDDCWriteAtChipAddress(transport.service,transport.chipAddress,&packet);
                CFRelease(transport.service);
            }
        }
        if(infos[i].adapter) IOObjectRelease(infos[i].adapter);
    }
    return result;
}
