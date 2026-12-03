cmake_minimum_required(VERSION 3.16)
project(wangemu_core LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

file(GLOB ALL_CPP "${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp")
list(FILTER ALL_CPP EXCLUDE REGEX ".*/Ui.*\\.cpp$")

add_library(wangemu SHARED
    ${ALL_CPP}
    "${CMAKE_CURRENT_SOURCE_DIR}/src/UiCrt_Charset.cpp"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/i8080.c"
    "${CMAKE_CURRENT_SOURCE_DIR}/ffi_bridge.cpp"
)

target_include_directories(wangemu PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/wx_shim"
)

target_compile_options(wangemu PRIVATE
    -O2
    $<$<COMPILE_LANGUAGE:CXX>:-include cstring>
)
