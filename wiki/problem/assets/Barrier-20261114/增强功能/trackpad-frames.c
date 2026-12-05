#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <stdio.h>
#include <stdbool.h>
#include <math.h>
typedef void *Device;
typedef struct {float x,y;} BGPoint;
typedef struct {BGPoint position,velocity;} Vector;
typedef struct {
 int frame; double timestamp; int identifier,state,fingerID,handID;
 Vector normalized; float size; int zero1; float angle,majorAxis,minorAxis;
 Vector absolute; int zero2,zero3; float density;
} Touch;
_Static_assert(sizeof(Touch)==96,"Unexpected touch ABI");
typedef int (*Callback)(Device,Touch*,int,double,int);
static int lastCount=-1;static double lastEmit=0;
static int frame(Device device,Touch *touches,int count,double time,int number){
 (void)device;(void)number;
 if(count<0 || count>16)return 0;
 int active=0;double x=0,y=0;
 for(int i=0;i<count;i++){
  Touch *t=&touches[i];
  if(t->state<2 || t->state>5)continue;
  float px=t->normalized.position.x,py=t->normalized.position.y;
  if(!isfinite(px)||!isfinite(py)||px<0||px>1||py<0||py>1)continue;
  active++;x+=px;y+=py;
 }
 if(active){x/=active;y/=active;}
 if(active!=lastCount || (active>=3 && time-lastEmit>=0.005)){
  printf("{\"count\":%d,\"rawCount\":%d,\"x\":%.6f,\"y\":%.6f,\"time\":%.6f,\"wall\":%.6f}\n",active,count,x,y,time,CFAbsoluteTimeGetCurrent()+978307200.0);
  fflush(stdout);lastCount=active;lastEmit=time;
 }
 return 0;
}
int main(void){
 void *h=dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",RTLD_NOW);
 if(!h){fprintf(stderr,"Multitouch framework unavailable\n");return 2;}
 CFArrayRef (*list)(void)=dlsym(h,"MTDeviceCreateList");
 void (*reg)(Device,Callback)=dlsym(h,"MTRegisterContactFrameCallback");
 void (*start)(Device,int)=dlsym(h,"MTDeviceStart");
 if(!list||!reg||!start){fprintf(stderr,"Multitouch API unavailable\n");return 3;}
 CFArrayRef devices=list();CFIndex n=devices?CFArrayGetCount(devices):0;
 fprintf(stderr,"trackpad readers: %ld\n",(long)n);fflush(stderr);
 if(!n)return 4;
 for(CFIndex i=0;i<n;i++){Device d=(Device)CFArrayGetValueAtIndex(devices,i);reg(d,frame);start(d,0);}
 CFRunLoopRun();return 0;
}
