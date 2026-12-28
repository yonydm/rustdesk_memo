import 'dart:ffi' hide Size;

import 'package:ffi/ffi.dart';

import 'package:win32/win32.dart' as win32;

/// Get windows target build number.
///
/// [Note]
/// Please use this function wrapped with `Platform.isWindows`.
int getWindowsTargetBuildNumber_() {
  final rtlGetVersion = DynamicLibrary.open('ntdll.dll').lookupFunction<
      Void Function(Pointer<win32.OSVERSIONINFOEX>),
      void Function(Pointer<win32.OSVERSIONINFOEX>)>('RtlGetVersion');
  final osVersionInfo = _getOSVERSIONINFOEXPointer();
  rtlGetVersion(osVersionInfo);
  int buildNumber = osVersionInfo.ref.dwBuildNumber;
  calloc.free(osVersionInfo);
  return buildNumber;
}

/// Color of the border that Windows 11 draws around the windows of this process, instead of the
/// accent color of the user. Earlier versions reject the attributes, which is harmless.
void setWindowsBorderColor_(int red, int green, int blue) {
  final color = calloc<Uint32>()..value = blue << 16 | green << 8 | red;
  final owner = calloc<Uint32>();
  final pid = win32.GetCurrentProcessId();
  for (final name in ['FLUTTER_RUNNER_WIN32_WINDOW', 'RustdeskMultiWindow']) {
    final className = name.toNativeUtf16();
    var window = win32.FindWindowEx(0, 0, className, nullptr);
    while (window != 0) {
      win32.GetWindowThreadProcessId(window, owner);
      if (owner.value == pid) {
        // The caption too: 1 px of it is left at the top when the title bar is hidden
        for (final attribute in [
          win32.DWMWINDOWATTRIBUTE.DWMWA_BORDER_COLOR,
          win32.DWMWINDOWATTRIBUTE.DWMWA_CAPTION_COLOR
        ]) {
          win32.DwmSetWindowAttribute(
              window, attribute, color, sizeOf<Uint32>());
        }
      }
      window = win32.FindWindowEx(0, window, className, nullptr);
    }
    calloc.free(className);
  }
  calloc.free(owner);
  calloc.free(color);
}

/// Get Windows OS version pointer
///
/// [Note]
/// Please use this function wrapped with `Platform.isWindows`.
Pointer<win32.OSVERSIONINFOEX> _getOSVERSIONINFOEXPointer() {
  final pointer = calloc<win32.OSVERSIONINFOEX>();
  pointer.ref
    ..dwOSVersionInfoSize = sizeOf<win32.OSVERSIONINFOEX>()
    ..dwBuildNumber = 0
    ..dwMajorVersion = 0
    ..dwMinorVersion = 0
    ..dwPlatformId = 0
    ..szCSDVersion = ''
    ..wServicePackMajor = 0
    ..wServicePackMinor = 0
    ..wSuiteMask = 0
    ..wProductType = 0
    ..wReserved = 0;
  return pointer;
}
