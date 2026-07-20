cmake_minimum_required(VERSION 3.28)
project(plausible_zero CXX)

set(CMAKE_CXX_STANDARD 26)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# The book's debug build. See 01-methodology/README.md for why each flag.
add_compile_options(-Og -g3 -fno-omit-frame-pointer -Wall -Wextra)

# libstdc++ bounds and null checks. Not automatic at -Og, only at -O0,
# because -Og defines __OPTIMIZE__.
add_compile_definitions(_GLIBCXX_ASSERTIONS)

add_executable(broken broken.cpp)
add_executable(fixed  fixed.cpp)

# The same source under the old rules. The experiment in SOLUTION.md.
add_executable(broken17 broken.cpp)
set_target_properties(broken17 PROPERTIES CXX_STANDARD 17)
