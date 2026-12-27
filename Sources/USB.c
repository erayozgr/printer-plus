#include <CoreFoundation/CoreFoundation.h>
#include "USB.h"
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/usb/IOUSBLib.h>

// Only the scanner worker owns this interface. Discovery never opens the device.
static IOUSBInterfaceInterface190 **port;
static UInt8 input, output;

static int number(io_service_t s, CFStringRef key) {
    CFTypeRef value = IORegistryEntryCreateCFProperty(s,key,NULL,0);
    int n = -1;
    if (value) {
        if (CFGetTypeID(value)==CFNumberGetTypeID())
            CFNumberGetValue(value,kCFNumberIntType,&n);
        CFRelease(value);
    }
    return n;
}
// HP's LEDM and eSCL channels can share this interface signature.
// A ScanCaps response is required before enabling the LEDM scanner.
static io_service_t findHP(uint64_t expected, uint64_t *found) {
    io_iterator_t iter;
    if (IOServiceGetMatchingServices(kIOMainPortDefault,
        IOServiceMatching("IOUSBHostInterface"), &iter)) return 0;
    io_service_t s, match=0;
    while ((s=IOIteratorNext(iter))) {
        uint64_t id=0;
        if (number(s,CFSTR("idVendor"))==0x03f0 &&
            number(s,CFSTR("bInterfaceClass"))==255 &&
            number(s,CFSTR("bInterfaceSubClass"))==204 &&
            number(s,CFSTR("bInterfaceProtocol"))==0 &&
            IORegistryEntryGetRegistryEntryID(s,&id)==KERN_SUCCESS &&
            (!expected || id==expected)) {
            if (match) {
                IOObjectRelease(match);
                IOObjectRelease(s);
                match=0;
                *found=UINT64_MAX;
                break;
            }
            match=s;
            *found=id;
        } else IOObjectRelease(s);
    }
    IOObjectRelease(iter);
    return match;
}
uint64_t scanner_id(void) {
    uint64_t id=0;
    io_service_t s=findHP(0,&id);
    if (s) IOObjectRelease(s);
    return id;
}
int scanner_info(uint64_t id, char *name, int capacity) {
    uint64_t found=0;
    io_service_t s=findHP(id,&found);
    if (!s) return -1;
    int product=number(s,CFSTR("idProduct"));
    CFTypeRef label=IORegistryEntrySearchCFProperty(s,kIOServicePlane,CFSTR("USB Product Name"),
        NULL,kIORegistryIterateRecursively | kIORegistryIterateParents);
    if (label) {
        if (CFGetTypeID(label)==CFStringGetTypeID())
            CFStringGetCString(label,name,capacity,kCFStringEncodingUTF8);
        CFRelease(label);
    }
    IOObjectRelease(s);
    return product;
}
void scanner_close(void) {
    if (!port) return;
    (*port)->USBInterfaceClose(port);
    (*port)->Release(port);
    port=NULL;
}
int scanner_open(uint64_t id) {
    if (!id || id==UINT64_MAX || port) return -1;
    uint64_t found=0;
    io_service_t s=findHP(id,&found);
    if (!s) return -1;
    IOCFPlugInInterface **plugin=NULL;
    SInt32 score;
    int err=IOCreatePlugInInterfaceForService(s,kIOUSBInterfaceUserClientTypeID,
                                             kIOCFPlugInInterfaceID,&plugin,&score);
    IOObjectRelease(s);
    if (err || !plugin) return err ?: -2;
    err=(*plugin)->QueryInterface(plugin,CFUUIDGetUUIDBytes(kIOUSBInterfaceInterfaceID190),(void**)&port);
    (*plugin)->Release(plugin);
    if (err || !port) return err ?: -3;
    err=(*port)->USBInterfaceOpen(port);
    if (err) { (*port)->Release(port); port=NULL; return err; }
    UInt8 count=0,dir,num,type,interval;
    UInt16 packet;
    input=output=0;
    (*port)->GetNumEndpoints(port,&count);
    for (int i=1;i<=count;i++) {
        if ((*port)->GetPipeProperties(port,i,&dir,&num,&type,&packet,&interval) || type!=kUSBBulk) continue;
        if (dir==kUSBIn) input=i;
        if (dir==kUSBOut) output=i;
    }
    if (input && output) return 0;
    scanner_close();
    return -4;
}
int scanner_send(const void *data,uint32_t size) {
    return (*port)->WritePipeTO(port,output,(void*)data,size,5000,10000);
}
int scanner_read(void *data,uint32_t *size) {
    UInt32 n=*size;
    int err=(*port)->ReadPipeTO(port,input,data,&n,50000,60000);
    *size=n;
    return err;
}
