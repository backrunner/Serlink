cmake_minimum_required(VERSION 3.10)

set(PROJECT_NAME "serlink_argon2")
project(${PROJECT_NAME} LANGUAGES C)

add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../src" "${CMAKE_CURRENT_BINARY_DIR}/shared")

set(serlink_argon2_bundled_libraries
  $<TARGET_FILE:serlink_argon2>
  PARENT_SCOPE
)
