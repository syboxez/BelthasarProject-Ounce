# The Nintendo Switch 2 build of the playable host (docs/SWITCH2.md), included by the root CMakeLists.txt when devkitPro's
# Switch 2 toolchain ($DEVKITPRO/libounce/cmake/Switch2.cmake) sets NINTENDO_SWITCH2. It makes Belthasar.nro for the homebrew menu.
#
#   source $DEVKITPRO/switch2vars.sh
#   cmake -B build-switch2 -G Ninja -DCMAKE_TOOLCHAIN_FILE=$DEVKITPRO/libounce/cmake/Switch2.cmake -DCMAKE_BUILD_TYPE=Release
#   cmake --build build-switch2
#
# What it needs: ounce-devkit from https://github.com/ouncebrew/ounce-devkit
# Dear ImGui (the F1 overlay) from tools/get_imgui.py.
#
# DATA-FREE, always, as the Android app (android/CMakeLists.cmake): no generated table is compiled in -- src/datapack.c
# fills them at startup from the tables inside the player's ct_assets.dat -- so a .nro built from the shapes
# (tools/gen/shapes.py install) holds no byte of the game.
foreach(gen src/data/title_intro.h)
  if(NOT EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/${gen})
    message(FATAL_ERROR "${gen} is missing: python tools/gen/shapes.py install (or tools/setup.py with your ROM)")
  endif()
endforeach()

find_package(PkgConfig REQUIRED)
pkg_check_modules(SDL2 REQUIRED sdl2)

# Exclude libnx SDL2 libs
list(FILTER SDL2_INCLUDE_DIRS EXCLUDE REGEX "/libnx/include/?$")
list(FILTER SDL2_STATIC_LDFLAGS EXCLUDE REGEX "^-L.*/libnx/lib/?$")

set(CT_NX_VERSION "dev" CACHE STRING "The version the homebrew menu shows (as the Android build's ctVersionName)")
#option(CT_NX_NXLINK "Send stdout/stderr to nxlink -s instead of latest.log (a debug build)" OFF)

# The desktop's crash report (src/crash_report.c) needs POSIX signals the Switch lacks: a stand-in with no-ops.
set(CT_NX_SRC ${CT_FIELD_SRC})
list(REMOVE_ITEM CT_NX_SRC src/crash_report.c)
add_executable(Belthasar ${CT_NX_SRC} src/crash_report_nx.c src/ounce.c src/datapack.c src/tables/tables_storage.c)
target_include_directories(Belthasar PRIVATE src ${SDL2_INCLUDE_DIRS} snes)
target_compile_definitions(Belthasar PRIVATE CT_DATAFREE)
target_compile_definitions(Belthasar PRIVATE CT_XLAT_NO_GWARP)        # the gate warp is native (src/seq_gwarp.c)
target_compile_definitions(Belthasar PRIVATE CT_AUDIO_SPC_DEFAULT=1)  # the sound machine in C, as the desktop's
#if(CT_NX_NXLINK)
#  target_compile_definitions(Belthasar PRIVATE CT_NX_NXLINK)
#endif()
# -O2 even in a Debug configuration: The LakeSnes core and the generated
# files warn a great deal and none of it is the port's: quiet, as the Android build is.
target_compile_options(Belthasar PRIVATE -O2 -w)
# No OpenMP: devkitA64 ships no libgomp. The `omp parallel for` loops (CT_OMP_SRC) then run on one core.

if(EXISTS ${IMGUI_DIR}/imgui.h)   # IMGUI_DIR and CT_IMGUI_SRC: the root CMakeLists.txt
  enable_language(CXX)
  add_library(ct_imgui STATIC ${CT_IMGUI_SRC})
  target_include_directories(ct_imgui PUBLIC ${IMGUI_DIR} ${SDL2_INCLUDE_DIRS})
  # The OpenGL backend is compiled but never used (the Switch always presents through SDL_Renderer): on OpenGL ES 3,
  # from switch-mesa, so it needs no loader of its own.
  target_compile_definitions(ct_imgui PUBLIC IMGUI_IMPL_OPENGL_ES3 IMGUI_DISABLE_DEFAULT_SHELL_FUNCTIONS)
  target_compile_options(ct_imgui PRIVATE -O2 -w)
  target_sources(Belthasar PRIVATE src/overlay.cpp)
  target_compile_definitions(Belthasar PRIVATE CT_HAVE_IMGUI)
  target_include_directories(Belthasar PRIVATE ${IMGUI_DIR})
  target_link_libraries(Belthasar ct_imgui GLESv2)
else()
  # Without the overlay there is no options screen; the game still runs.
  message(WARNING "Dear ImGui is not in third_party/imgui (python3 tools/get_imgui.py): no F1 options overlay")
  target_sources(Belthasar PRIVATE src/overlay_stub.c)
endif()
# SDL2 and what it links statically on the Switch 2 (EGL, glapi, drm_nouveau, libounce's libnx).
target_link_libraries(Belthasar ${SDL2_STATIC_LDFLAGS} EGL glapi drm_nouveau nx m)

nx_generate_nacp(Belthasar.nacp NAME "Belthasar" AUTHOR "BelthasarProject" VERSION "${CT_NX_VERSION}")
set(CT_NX_ICON ${CMAKE_CURRENT_SOURCE_DIR}/switch2/icon.jpg)
if(EXISTS ${CT_NX_ICON})
  nx_create_nro(Belthasar NACP Belthasar.nacp ICON ${CT_NX_ICON})
else()
  nx_create_nro(Belthasar NACP Belthasar.nacp)   # libounce's default icon
endif()
