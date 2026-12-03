Pod::Spec.new do |s|
  s.name             = 'wangemu_core'
  s.version          = '0.1.0'
  s.summary          = 'Wang 2200 C++ emulator core'
  s.description      = 'Native C++ core for Wang 2200 emulator via Dart FFI.'
  s.homepage         = 'https://github.com'
  s.license          = { :type => 'GPL-2.0' }
  s.author           = { 'tynbendad' => 'tynbendad@://github.com' }
  s.source           = { :path => '.' }

  s.platform         = :ios, '13.0'
  s.source_files     = 'ffi_bridge.cpp', 'src/*.{cpp,c,h}', 'src/UiCrt_Charset.{cpp,h}', 'wx_shim/**/*.{h,hpp}'
  s.exclude_files    = 'src/Ui*.cpp', 'src/Ui*.h'
  s.public_header_files = 'ffi_bridge.cpp'
  s.libraries        = 'c++'

  s.pod_target_xcconfig = {
    'CLANG_CXX_LANGUAGE_STANDARD' => 'c++17',
    'CLANG_CXX_LIBRARY' => 'libc++',
    'HEADER_SEARCH_PATHS' => '"$(PODS_TARGET_SRCROOT)/src" "$(PODS_TARGET_SRCROOT)/wx_shim"',
    'OTHER_CPLUSPLUSFLAGS' => '-O2 -include cstring',
    'GCC_SYMBOLS_PRIVATE_EXTERN' => 'NO'
  }
end
