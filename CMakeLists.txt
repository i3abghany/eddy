cmake_minimum_required(VERSION 3.20)
project(eddy)

# Set C++ standard
set(CMAKE_CXX_STANDARD 26)

add_executable(eddy src/main.cpp)

include(FetchContent)
FetchContent_Declare(googletest
  URL https://github.com/google/googletest/archive/refs/tags/v1.15.2.tar.gz  # pin a tag you have checked
  DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
set(gtest_force_shared_crt ON CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(googletest)
enable_testing()
include(GoogleTest)
# add_executable(unit_tests ...) ; target_link_libraries(unit_tests PRIVATE GTest::gtest_main ...)
# gtest_discover_tests(unit_tests)
