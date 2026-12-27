// Which processor cores the game's main thread runs on. Newer processors mix
// fast and slow cores, and Windows may move a game to the slow ones when it
// takes it for background work. Only this process asks for itself here; no
// priority, no system setting and no other program is touched.
#ifndef _WIN32
// macOS and Linux place the main thread well by themselves.
int coresAsk(int){return 0;}
int coresHere(){return -1;}
#else
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#define _WIN32_WINNT 0x0A00
#include <windows.h>
#include <vector>

static std::vector<ULONG> fast;
static unsigned char kind[1024];
static int classes=0;

static void look(){
    if(classes)return;
    classes=1;
    ULONG size=0;
    GetSystemCpuSetInformation(nullptr,0,&size,GetCurrentProcess(),0);
    if(!size)return;
    std::vector<unsigned char> raw(size);
    if(!GetSystemCpuSetInformation(reinterpret_cast<PSYSTEM_CPU_SET_INFORMATION>(raw.data()),size,&size,GetCurrentProcess(),0))return;
    int low=255,high=0;
    for(int pass=0;pass<2;pass++)for(ULONG at=0;at+sizeof(SYSTEM_CPU_SET_INFORMATION)<=size;){
        auto* s=reinterpret_cast<PSYSTEM_CPU_SET_INFORMATION>(raw.data()+at);
        if(!s->Size)break;
        if(s->Type==CpuSetInformation){
            int c=s->CpuSet.EfficiencyClass,i=s->CpuSet.Group*64+s->CpuSet.LogicalProcessorIndex;
            if(!pass){if(c<low)low=c;if(c>high)high=c;}
            else {if(i<1024)kind[i]=c==high?1:0;if(c==high)fast.push_back(s->CpuSet.Id);}
        }
        at+=s->Size;
    }
    if(high>low)classes=2;
}

// bit 1: never throttle this process as background work. bit 2: the calling
// thread prefers the fast cores. 0 gives both back to Windows.
int coresAsk(int mode){
    look();
    PROCESS_POWER_THROTTLING_STATE s{};
    s.Version=PROCESS_POWER_THROTTLING_CURRENT_VERSION;
    s.ControlMask=mode&1?PROCESS_POWER_THROTTLING_EXECUTION_SPEED:0;
    int got=SetProcessInformation(GetCurrentProcess(),ProcessPowerThrottling,&s,sizeof(s))?1:0;
    bool pick=(mode&2) && classes==2 && !fast.empty();
    if(SetThreadSelectedCpuSets(GetCurrentThread(),pick?fast.data():nullptr,pick?ULONG(fast.size()):0) && pick)got|=2;
    return got;
}

// 1 on a fast core, 0 on a slow one, -1 where all cores are alike.
int coresHere(){
    look();
    if(classes!=2)return -1;
    PROCESSOR_NUMBER n;GetCurrentProcessorNumberEx(&n);
    int i=n.Group*64+n.Number;
    return i<1024?kind[i]:-1;
}
#endif
