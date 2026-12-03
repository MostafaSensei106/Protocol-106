# The Linux side of flutter3d_pointer_lock: a GDK seat grab with a blank cursor.
# X11 reads the motion as distance from the window's centre; Wayland uses
# zwp_relative_pointer_v1 because the compositor forbids warping the pointer.
cmake_minimum_required(VERSION 3.10)

set(PROJECT_NAME "flutter3d_pointer_lock")
# The vendored wayland protocol binding is generated C, so this project needs
# the C language enabled alongside C++.
project(${PROJECT_NAME} LANGUAGES C CXX)

set(PLUGIN_NAME "${PROJECT_NAME}_plugin")

pkg_check_modules(WAYLAND_CLIENT REQUIRED IMPORTED_TARGET wayland-client)

add_library(${PLUGIN_NAME} SHARED
  "flutter3d_pointer_lock_plugin.cc"
  "protocol/relative-pointer-unstable-v1-protocol.c"
)

apply_standard_settings(${PLUGIN_NAME})
set_target_properties(${PLUGIN_NAME} PROPERTIES CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter)
target_link_libraries(${PLUGIN_NAME} PRIVATE PkgConfig::GTK)
target_link_libraries(${PLUGIN_NAME} PRIVATE PkgConfig::WAYLAND_CLIENT)

set(flutter3d_pointer_lock_bundled_libraries "" PARENT_SCOPE)
