include_guard(GLOBAL)

function(enumstringifier_generate)
    # Public signature:
    #   enumstringifier_generate(
    #     HEADERS <list-of-headers>      # required: List of header files which need their enum elements to output string representations
    #     OUT_DIR <output-directory>     # required: Output directory for stringified header files
    #     [OUT_VAR <varname>]            # optional: return list of generated headers
    #   )

    # Parse function arguments
    set(oneValueArgs OUT_DIR OUT_VAR)
    set(multiValueArgs HEADERS)
    cmake_parse_arguments(ES "${booleanArgs}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if(NOT ES_HEADERS)
        message(FATAL_ERROR "enumstringifier_generate: HEADERS is required")
    endif()
    if(NOT ES_OUT_DIR)
        message(FATAL_ERROR "enumstringifier_generate: OUT_DIR is required")
    endif()

    # Create output directory
    file(MAKE_DIRECTORY "${ES_OUT_DIR}")

    # Find Python on demand (only when this function is used)
    if(NOT Python3_Interpreter_FOUND)
        find_package(Python3 COMPONENTS Interpreter REQUIRED)
    endif()
    
    # Locate scripts in install-tree: EnumStringifier_SCRIPTS_DIR is set by Config.cmake
    if(DEFINED EnumStringifier_SCRIPTS_DIR AND EXISTS "${EnumStringifier_SCRIPTS_DIR}")
        set(_scripts_dir "${EnumStringifier_SCRIPTS_DIR}")
    else()
        message(FATAL_ERROR "Cannot locate EnumStringifier scripts directory")
    endif()

    # Validate that Python helper scripts exist
    set(GENERATE_ENUM_CALLER_CPP_SCRIPT ${_scripts_dir}/generate-enum-caller.py)
    set(GENERATE_STR_HEADERS_SCRIPT "${_scripts_dir}/generate-str-headers.py")
    foreach(_s IN ITEMS "${GENERATE_ENUM_CALLER_CPP_SCRIPT}" "${GENERATE_STR_HEADERS_SCRIPT}")
        if(NOT EXISTS "${_s}")
            message(FATAL_ERROR "EnumStringifier: required script not found: ${_s}")
        endif()
    endforeach()

    # Validate that all input headers exist and store the paths to be used as target includes for the enum-symbol-dump target.
    set(HEADER_DIRS)
    foreach(_hdr IN LISTS ES_HEADERS)
        # Normalize and check input header
        get_filename_component(_abs_hdr "${_hdr}" ABSOLUTE BASE_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
        if(NOT EXISTS "${_abs_hdr}")
            message(FATAL_ERROR "EnumStringifier: header not found: ${_hdr}")
        endif()

        get_filename_component(current_hdr_dir "${_abs_hdr}" DIRECTORY)
        list(APPEND HEADER_DIRS "${current_hdr_dir}")
    endforeach()

    # ================= PART 1/3: Creating the Enum Caller  =================
    #
    # Create EnumCaller.cpp and metadata file from the list of header files supplied above.
    #    - EnumCaller.cpp = Contains a dummy function with instances of each enum type.
    #    - metadata file  = JSON dictionary in the format { fully qualified enum : original filename }.

    # Creating output directory for generate-enum-caller.
    set(GENERATE_ENUM_CALLER_OUTPUT_DIR generate-enum-caller-output)
    file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_OUTPUT_DIR})

    # Output variables for generate-enum-caller. Keeping them generic with a
    # relative path, so that they can be reused in other directories.
    set(GENERATE_ENUM_CALLER_CPP_FILE ${GENERATE_ENUM_CALLER_OUTPUT_DIR}/EnumCaller.cpp)
    set(GENERATE_ENUM_CALLER_METADATA_FILE ${GENERATE_ENUM_CALLER_OUTPUT_DIR}/enum-metadata.json)

    add_custom_command(OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_CPP_FILE}
                            ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_METADATA_FILE}
                    COMMENT "Generating EnumCaller.cpp to help create Str header files"
                    COMMAND ${Python3_EXECUTABLE} ${GENERATE_ENUM_CALLER_CPP_SCRIPT}
                            "${FILES_TO_STRINGIFY}" ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_OUTPUT_DIR}
                    DEPENDS ${FILES_TO_STRINGIFY} ${GENERATE_ENUM_CALLER_CPP_SCRIPT}
                    VERBATIM)
    add_custom_target(generate-enum-caller
                    DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_CPP_FILE}
                            ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_METADATA_FILE})

    # ================= PART 2/3: Creating the Symbol Dump Object  =================
    #
    # Create a separate target, that makes it easy to parse the
    # object file (.o extension) for the resolved enum names and values.

    add_library(enum-symbol-dump SHARED)

    # Always build debug build type for this target, otherwise necessary symbol info
    # will not appear in the enum-symbol-dump object.
    set_target_properties(enum-symbol-dump PROPERTIES CMAKE_BUILD_TYPE Debug)
    set_target_properties(enum-symbol-dump PROPERTIES LINKER_LANGUAGE CXX)
    set_target_properties(enum-symbol-dump PROPERTIES COMPILE_FLAGS -Wno-unused-variable)
    target_compile_options(enum-symbol-dump PRIVATE "-Werror"
                                            PRIVATE "-Wall"
                                            PRIVATE "-Wextra"
                                            PRIVATE "-ggdb"
                                            PRIVATE "-g"
                                            PRIVATE "-O0")

    target_include_directories(enum-symbol-dump PUBLIC ${HEADER_DIRS})
    target_sources(enum-symbol-dump PUBLIC ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_CPP_FILE})

    # Ensure that the auto-generated .cpp file gets created before compiling it and creating the object file.
    add_dependencies(enum-symbol-dump generate-enum-caller)

    # ================= PART 3/3: Generating Str Header Files =================
    #
    # Dump the object file's resolved enum names to integer values and create C++ string helper files.
    # Handle various extensions of object files, depending on OS (.o, .obj, etc.).
    # Use the metadata file to construct the output filenames for each Str header file.

    # Creating a list of the expected output Str header files.
    set(GENERATED_STR_HEADERS ${FILES_TO_STRINGIFY})
    list(TRANSFORM GENERATED_STR_HEADERS REPLACE ".*/([a-zA-Z0-9]+.h)" "${GENERATED_HEADER_DIR}/\\1")
    list(TRANSFORM GENERATED_STR_HEADERS REPLACE "\\.h" "Str.h")

    add_custom_command(OUTPUT ${GENERATED_STR_HEADERS}
                    COMMENT "Generating Str header files"
                    COMMAND ${Python3_EXECUTABLE} ${GENERATE_STR_HEADERS_SCRIPT} $<TARGET_OBJECTS:enum-symbol-dump>
                            ${CMAKE_CURRENT_BINARY_DIR}/${GENERATE_ENUM_CALLER_METADATA_FILE} ${GENERATED_HEADER_DIR} --cpp
                    DEPENDS enum-symbol-dump ${GENERATE_STR_HEADERS_SCRIPT}
                    VERBATIM)
    add_custom_target(generate-str-headers DEPENDS ${GENERATED_STR_HEADERS})

    message("EnumStringifier: Generated Str headers: ${GENERATED_STR_HEADERS}")

    # If OUT_VAR is provided, return list of generated files
    if(ES_OUT_VAR)
        set(${ES_OUT_VAR} "${GENERATED_STR_HEADERS}" PARENT_SCOPE)
    endif()
endfunction()
