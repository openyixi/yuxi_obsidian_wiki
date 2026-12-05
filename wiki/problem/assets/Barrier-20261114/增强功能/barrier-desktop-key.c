#include <ApplicationServices/ApplicationServices.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static void sendKey(CGKeyCode code, bool down, CGEventFlags flags) {
    CGEventRef event = CGEventCreateKeyboardEvent(NULL, code, down);
    if(code==58 || code==59) CGEventSetType(event,kCGEventFlagsChanged);
    CGEventSetFlags(event, flags);
    CGEventPost(kCGHIDEventTap, event);
    CFRelease(event);
    usleep(3000);
}
int main(int argc, char **argv) {
    if (argc != 2 || (strcmp(argv[1], "left") && strcmp(argv[1], "right"))) {
        fprintf(stderr,"usage: barrier-desktop-key left|right\n"); return 2;
    }
    if (!AXIsProcessTrusted()) {fprintf(stderr,"Accessibility permission required\n");return 3;}
    // Barrier's Windows screen mapping converts Option (Alt) to Win (Super).
    CGKeyCode arrow = !strcmp(argv[1], "left") ? 123 : 124;
    CGEventFlags ctrl=kCGEventFlagMaskControl, both=ctrl|kCGEventFlagMaskAlternate;
    sendKey(59,true,ctrl);
    sendKey(58,true,both);
    sendKey(arrow,true,both);
    sendKey(arrow,false,both);
    sendKey(58,false,ctrl);
    sendKey(59,false,0);
    return 0;
}
