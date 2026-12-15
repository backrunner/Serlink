cmake_minimum_required(VERSION 3.10)

project(serlink_argon2_library VERSION 0.1.0 LANGUAGES C)

add_library(serlink_argon2 SHARED
  "serlink_argon2.c"
)

set_target_properties(serlink_argon2 PROPERTIES
  PUBLIC_HEADER serlink_argon2.h
  OUTPUT_NAME "serlink_argon2"
  C_STANDARD 11
  C_STANDARD_REQUIRED ON
  C_EXTENSIONS OFF
)

if (MSVC)
  # MSVC's Debug runtime checks (/RTC1) are incompatible with /O2.
  target_compile_options(serlink_argon2 PRIVATE /W4 "$<$<NOT:$<CONFIG:Debug>>:/O2>")
else()
  target_compile_options(serlink_argon2 PRIVATE -O3 -Wall -Wextra)
endif()

if (NOT WIN32 AND NOT ANDROID)
  find_package(Threads REQUIRED)
  target_link_libraries(serlink_argon2 PRIVATE Threads::Threads)
endif()

if (ANDROID)
  # Support Android 15 16k page size.
  target_link_options(serlink_argon2 PRIVATE "-Wl,-z,max-page-size=16384")
endif()
