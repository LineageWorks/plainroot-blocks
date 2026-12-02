cmake_minimum_required(VERSION 3.21)
project(plainroot_blocks_godot LANGUAGES CXX)

set(PLAINROOT_GODOT_DIR "" CACHE PATH "Plainroot shared Godot extension")
add_subdirectory("${PLAINROOT_GODOT_DIR}" plainroot-godot)

add_library(plainroot_blocks_godot SHARED blocks_extension.cpp ../../src/board.cpp)
target_include_directories(plainroot_blocks_godot PRIVATE ../../src)
target_compile_features(plainroot_blocks_godot PRIVATE cxx_std_23)
target_link_libraries(plainroot_blocks_godot PRIVATE godot::cpp)
set_target_properties(plainroot_blocks_godot PROPERTIES
    CXX_VISIBILITY_PRESET hidden
    VISIBILITY_INLINES_HIDDEN ON
)
install(TARGETS plainroot_blocks_godot LIBRARY DESTINATION bin)
