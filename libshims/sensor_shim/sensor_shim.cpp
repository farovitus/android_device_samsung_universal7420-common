
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

namespace android {

	extern "C" void _ZN7android8String16aSEOS0_();
	extern "C" void _ZN7android8String16aSEOS0_(){}

	extern "C" void _ZN7android8String16C1EOS0_();
	extern "C" void _ZN7android8String16C1EOS0_(){}

	extern "C" void _ZN7android9SingletonINS_13SensorManagerEE5sLockE();
	extern "C" void _ZN7android9SingletonINS_13SensorManagerEE5sLockE(){}

	extern "C" void _ZN7android9SingletonINS_13SensorManagerEE9sInstanceE();
	extern "C" void _ZN7android9SingletonINS_13SensorManagerEE9sInstanceE(){}

	extern "C" void _ZN7android13SensorManager16createEventQueueEv();
	extern "C" void _ZN7android13SensorManager16createEventQueueEv(){}

	extern "C" void _ZN7android13SensorManagerC1Ev();
	extern "C" void _ZN7android13SensorManagerC1Ev(){}

	// libsensor-mod (gpsd) takes these two from libpermission, a
	// system library vendor code can't load on Android 17. No AppOps
	// op maps to its permission.
	extern "C" void _ZN7android13AppOpsManagerC1Ev(void *);
	extern "C" void _ZN7android13AppOpsManagerC1Ev(void *){}

	extern "C" int32_t _ZN7android13AppOpsManager18permissionToOpCodeERKNS_8String16E(void *, const void *);
	extern "C" int32_t _ZN7android13AppOpsManager18permissionToOpCodeERKNS_8String16E(void *, const void *){ return -1; }

	// libsensor-mod also takes IPermissionController::asInterface from the
	// system libbinder; the vendor libbinder has no IPermissionController.
	// Both callers (Sensor::Sensor and SensorManager::getInstanceForPackage)
	// reach it only after getService("permission") returns a binder, which
	// the vendor service manager never does, so this is never called.
	// It returns an sp<>, which is not trivially destructible, so the
	// result goes through the caller's slot in x8; return an empty one.
	struct NullSp { void *ptr; ~NullSp() {} };
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wreturn-type-c-linkage"
	extern "C" NullSp _ZN7android21IPermissionController11asInterfaceERKNS_2spINS_7IBinderEEE(const void *);
	extern "C" NullSp _ZN7android21IPermissionController11asInterfaceERKNS_2spINS_7IBinderEEE(const void *){ return NullSp{nullptr}; }
#pragma clang diagnostic pop

}
