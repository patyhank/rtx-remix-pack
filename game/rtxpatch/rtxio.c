/*
 * Stands in for NVIDIA's rtxio.dll on Windows 10. The real one imports the IoRing
 * functions of Windows 11, so Windows 10 refuses it and with it the whole Remix
 * runtime, which links to it even though RTX IO (rtx.io.enabled) is off by default
 * and this mod ships no RTX IO packages. Every call here reports failure.
 *
 * gcc -shared -s -Os -nostdlib -e DllMain -o windows10/native/remix-sdk-win64/rtxio.dll rtxio.c
 */
#define FAILS(name) __declspec(dllexport) int name(void) { return 1; }

int __stdcall DllMain(void *module, unsigned long reason, void *reserved) { return 1; }

FAILS(rtxioCreate)
FAILS(rtxioOpenFile)
FAILS(rtxioCloseFile)
FAILS(rtxioFlush)
FAILS(rtxioEnqueueWait)
FAILS(rtxioEnqueueSignal)
FAILS(rtxioEnqueueUpdateRequests)
FAILS(rtxioGetTimelineValue)
FAILS(rtxioVulkanGetInstanceExtensions)
FAILS(rtxioVulkanGetDeviceExtensions)
FAILS(rtxioVulkanGetPhysicalDeviceFeatures)
__declspec(dllexport) int rtxioRelease(void) { return 0; }
/* Unlike the others this one returns whether it worked. */
__declspec(dllexport) int rtxioDecompress(void) { return 0; }
