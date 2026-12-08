# Compiles area512-zero-app around libmruby.a and links it for the browser.
# The Dockerfile has already built libmruby.a with build_config/area512_zero_wasm.rb.
#
# area512-zero-app's src/ is compiled unchanged, but for main.c and key_input.c,
# which port/ replaces. port/include puts its Panel_sdl.hpp in front of M5GFX's.

SOURCE_PATH := $(AREA512_SOURCE_PATH)
ZERO_APP_PATH := $(AREA512_ZERO_APP_PATH)
EMULATOR_PATH := $(AREA512_EMULATOR_PATH)
OUTPUT_PATH := $(AREA512_EMULATOR_OUTPUT_PATH)

AREA512_HAL_PATH := $(SOURCE_PATH)/components/area512_hal
M5GFX_PATH := $(SOURCE_PATH)/components/m5gfx/src
PICORUBY_PATH := $(SOURCE_PATH)/R2P2-ESP32/components/picoruby-esp32/picoruby
PICORUBY_GEMS_PATH := $(PICORUBY_PATH)/mrbgems
PICORUBY_BUILD_PATH := $(PICORUBY_PATH)/build/wasm-area512-zero-app
PORT_PATH := $(EMULATOR_PATH)/port
OBJECT_PATH := $(OUTPUT_PATH)/objects
WEB_PATH := $(OUTPUT_PATH)/web

# PICORUBY_DEFINES of area512-zero-app's own Makefile: the defines libmruby.a
# is compiled with.
PICORUBY_DEFINES := -DPICORB_PLATFORM_POSIX -DPICORB_INT64 -DMRBC_INT64 \
  -DMRBC_TICK_UNIT=4 -DMRBC_TIMESLICE_TICK_COUNT=3 -DNDEBUG -DMRBC_SUPPORT_OP_EXT \
  -DPICORB_VM_MRUBYC -DMRBC_SCHEDULER_EXIT=1 -DMRBC_NO_STDIO -DMRBC_ALLOC_LIBC \
  -DDISABLE_MRUBY -DMRBC_USE_MATH=1 -DMAX_SYMBOLS_COUNT=1000 -DMAX_VM_COUNT=255 \
  -DMAX_REGS_SIZE=255 -DPRISM_BUILD_MINIMAL

# SDL2's headers, for M5GFX's SDL platform, which the CardputerZero uses too.
COMPILE_FLAGS := -O2 -pthread -sUSE_SDL=2

INCLUDE_FLAGS := -I$(PORT_PATH)/include \
  -I$(ZERO_APP_PATH)/src \
  -I$(AREA512_HAL_PATH)/include \
  -I$(PICORUBY_PATH)/include -I$(PICORUBY_PATH)/include/picoruby \
  -I$(PICORUBY_GEMS_PATH)/picoruby-mrubyc/lib/mrubyc/src \
  -I$(PICORUBY_GEMS_PATH)/picoruby-machine/include \
  -I$(PICORUBY_GEMS_PATH)/mruby-compiler2/include \
  -I$(PICORUBY_GEMS_PATH)/mruby-compiler2/lib/prism/include \
  -I$(M5GFX_PATH)

ZERO_APP_SOURCES := \
  $(ZERO_APP_PATH)/src/app_compile.c \
  $(ZERO_APP_PATH)/src/app_data_directory.c \
  $(ZERO_APP_PATH)/src/app_payload.c \
  $(ZERO_APP_PATH)/src/app_run.c \
  $(ZERO_APP_PATH)/src/compositor_theme.c \
  $(ZERO_APP_PATH)/src/display_port.cpp

AREA512_HAL_SOURCES := $(AREA512_HAL_PATH)/sd/area512_manifest.c

# M5GFX_SOURCES of area512-zero-app's own Makefile, without Panel_sdl.cpp.
M5GFX_SOURCES := \
  $(M5GFX_PATH)/lgfx/v1/LGFXBase.cpp \
  $(M5GFX_PATH)/lgfx/v1/LGFX_Sprite.cpp \
  $(M5GFX_PATH)/lgfx/v1/lgfx_fonts.cpp \
  $(M5GFX_PATH)/lgfx/v1/misc/SpriteBuffer.cpp \
  $(M5GFX_PATH)/lgfx/v1/misc/common_function.cpp \
  $(M5GFX_PATH)/lgfx/v1/misc/pixelcopy.cpp \
  $(M5GFX_PATH)/lgfx/v1/panel/Panel_Device.cpp \
  $(M5GFX_PATH)/lgfx/v1/panel/Panel_FrameBufferBase.cpp \
  $(M5GFX_PATH)/lgfx/v1/platforms/sdl/common.cpp \
  $(M5GFX_PATH)/lgfx/Fonts/efont/lgfx_efont_ja.c

PORT_SOURCES := $(wildcard $(PORT_PATH)/*.c) $(wildcard $(PORT_PATH)/*.cpp)

SOURCES := $(ZERO_APP_SOURCES) $(AREA512_HAL_SOURCES) $(M5GFX_SOURCES) $(PORT_SOURCES)

# Each source's full path under $(OBJECT_PATH) keeps same-named files apart.
OBJECT_FILES := $(patsubst %,$(OBJECT_PATH)%.o,$(SOURCES))

# The VM's memory comes from malloc, as on the CardputerZero, so the app has
# INITIAL_MEMORY less what the runtime takes. The CardputerZero has about
# 353 MB for everything it runs.
LINK_FLAGS := -O2 -pthread -sUSE_SDL=2 -sPROXY_TO_PTHREAD -sPTHREAD_POOL_SIZE=4 \
  -sINITIAL_MEMORY=256MB -sSTACK_SIZE=8MB -sDEFAULT_PTHREAD_STACK_SIZE=2MB \
  -sEXIT_RUNTIME=0 -sFORCE_FILESYSTEM=1 \
  -sEXPORTED_RUNTIME_METHODS=FS,HEAPU8,HEAPU32,addRunDependency,removeRunDependency,ccall \
  -sEXPORTED_FUNCTIONS=_main,_area512_emulator_framebuffer,_area512_emulator_drawing_count,_area512_zero_emulator_push_key_bytes,_area512_zero_emulator_store_is_key_pressed,_area512_zero_emulator_read_app_state \
  -sENVIRONMENT=web,worker

all: $(WEB_PATH)/area512.js

$(WEB_PATH)/area512.js: $(OBJECT_FILES) $(PICORUBY_BUILD_PATH)/lib/libmruby.a
	@mkdir -p $(@D)
	emcc $(LINK_FLAGS) -o $@ $(OBJECT_FILES) $(PICORUBY_BUILD_PATH)/lib/libmruby.a

$(OBJECT_PATH)/%.c.o: /%.c
	@mkdir -p $(@D)
	emcc -std=gnu17 $(COMPILE_FLAGS) $(PICORUBY_DEFINES) $(INCLUDE_FLAGS) -c $< -o $@

$(OBJECT_PATH)/%.cpp.o: /%.cpp
	@mkdir -p $(@D)
	emcc -std=gnu++17 $(COMPILE_FLAGS) $(PICORUBY_DEFINES) $(INCLUDE_FLAGS) -c $< -o $@
