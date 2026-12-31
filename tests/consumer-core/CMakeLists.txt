# A daemon-style consumer: pulls HX-UI-Qt in with FetchContent, core-only, having found only Qt6::Core.
# CI configures and builds it to catch anything that only works when HX-UI-Qt is the top-level project.
cmake_minimum_required(VERSION 3.21)
project(HxUiConsumerCore LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.8 REQUIRED COMPONENTS Core)

include(FetchContent)
set(HXUI_UPDATE_CORE_ONLY ON CACHE BOOL "" FORCE)
FetchContent_Declare(HxUiQt SOURCE_DIR ${CMAKE_CURRENT_LIST_DIR}/../..)
FetchContent_MakeAvailable(HxUiQt)

add_executable(consumer-core main.cpp)
target_link_libraries(consumer-core PRIVATE Qt6::Core HxUi::UpdateCore)
