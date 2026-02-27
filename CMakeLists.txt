cmake_minimum_required(VERSION 3.20)
project(
  EnumStringifier
  VERSION 0.1.0
  LANGUAGES CXX
  DESCRIPTION "Auto-generate companion headers with stringification for enums"
)

add_library(EnumStringifier INTERFACE)
add_library(EnumStringifier::EnumStringifier ALIAS EnumStringifier)

# Expose cmake functions to build-tree consumers
target_include_directories(EnumStringifier INTERFACE
  $<BUILD_INTERFACE:${CMAKE_CURRENT_LIST_DIR}/cmake>
)

include(GNUInstallDirs)

# Install CMake API and scripts for install-tree consumers
install(DIRECTORY cmake/   DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/EnumStringifier)
install(DIRECTORY scripts/ DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/EnumStringifier/scripts)

# Export your interface target (not strictly needed for functionality, but good practice)
install(TARGETS EnumStringifier EXPORT EnumStringifierTargets)
install(EXPORT EnumStringifierTargets
  NAMESPACE EnumStringifier::
  DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/EnumStringifier
)

include(CMakePackageConfigHelpers)

# Generate the version file automatically
write_basic_package_version_file(
  "${CMAKE_CURRENT_BINARY_DIR}/EnumStringifierConfigVersion.cmake"
  VERSION ${PROJECT_VERSION}
  COMPATIBILITY SameMajorVersion
)

# Generate the config file from a template
configure_package_config_file(
  "${CMAKE_CURRENT_LIST_DIR}/package/EnumStringifierConfig.cmake.in"
  "${CMAKE_CURRENT_BINARY_DIR}/EnumStringifierConfig.cmake"
  INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/EnumStringifier
)

# Install the config & version files
install(FILES
  "${CMAKE_CURRENT_BINARY_DIR}/EnumStringifierConfig.cmake"
  "${CMAKE_CURRENT_BINARY_DIR}/EnumStringifierConfigVersion.cmake"
  DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/EnumStringifier
)
