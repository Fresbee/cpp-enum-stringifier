# cpp-enum-stringifier

This is an importable CMake module that generates human-readable enum string values for ease of debugging.
This allows you to output human-readable values to stdout or log files without having
to painstakingly match integer values to the enum header.

## Use Case

A common problem in C++ is retrieving the string name of an enumerated type element without getting its integer
value instead. Example: The `ConnectionState` enum has the element `Comm::CONNECTION_SECURED = 8`, but we would like
to output `"CONNECTION_SECURED"`. Some 3rd-party frameworks such as Qt and Boost do provide introspection support, but adding these is not always viable for a project. Frameworks like this can greatly increase the dependencies and complexity of a project.

## Limitations With Other Lightweight Approaches

### Preprocessor Substitution

C++ does support using the `#` preprocessor to turn a value into a double-quoted c-string. However, this will not work
when an enum is passed as a function parameter. Below is an example of using a preprocessor define:

```c++
#include <iostream>
#define as_string( s ) # s

void PrintAnEnum(Comm::ConnectionState connectionStateId)
{
	std::cout << as_string(connectionStateId) << std::endl;
}
```

This preprocessor does literal substitution of what is passed in the argument. It would turn `connectionStateId` into `"connectionStateId"`,
not the underlying enum element passed into `PrintAnEnum(CONNECTION_SECURED)`.

### Refactor Standard Enumerated Types Into std::map

Another possible solution is to refactor various enumerated types into a C++ `std::map`. This would natively
track the enumerations with their string representations. A map is a possible solution, but can be a large change if a codebase relies on enumerations as they are.

## A Lightweight Solution: Compiler Generated Source Files

It is possible to write a linter script to parse a C++ header file and extract enums as key-value pairs.
This can work, but there are many edge cases that must be considered. One way to avoid such edge cases is leveraging your C++ compiler. C++ compilers have thousands of hours
of run-time and are designed to separate text files into string tokens. From there, compilers generate fully-realized
object files. This object file output contains the enumerated types, each enum element, and the integer value of each
corresponding enum element.

### How the EnumStringifer Package Works

The following steps can be used to generate the desired C++ .h output files from requested
input C++ header files. CMake targets are one way to chain these steps together. It is important to ensure
these headers are generated at compile-time **before** they are needed for any libraries or binaries:

1. Parse the desired C++ header files. It will create a few outputs used in the next steps:
    1. A simple .cpp file. This will merely include each of the supplied header files and create a variable of each type of enum we want to process.
    1. A text file mapping each enum to the namespace it's defined in.
1. Compile a shared library using this generated ".cpp" file and the included header files.
1. Dump the symbol information for the generated .cpp file to a text file.
1. Read the dumped symbol text file into memory
1. Using regular expressions, parse out any information relating to namespaces or enumerated types
1. Save the final output files in the desired formats (C++ .h)

The symbol format is decoded into the DWARF format. This is a common cross-platform format defining source code
debugging information. At the time of writing, this functionality uses DWARF version 5. Documentation for the DWARF
version 5 format can be found [here](https://dwarfstd.org/doc/DWARF5.pdf).

---

Here is a diagram that shows the process for how this CMake package generates
a companion stringified enum header from a target .h file with an enum.

```mermaid
---
title: Process of EnumStringifier CMake Package
---
stateDiagram-v2
    state "C++ Header Files (e.g., ConnectionState.h)" as Headers
    [*] --> Headers : Invoke generate-str-headers (CMake target)

    state BuildFork <<fork>>
    Headers --> BuildFork : Create Enum Caller & metadata (generate-enum-caller.py)

    %% ---- Branch 1: Compile to object with symbol info ----
    state "EnumCaller.cpp" as EnumCallerCpp
    EnumCallerCpp : Dummy Program used to generate the Object file.\nAchieves this by creating a variable of each enum type.

    state "EnumCaller.cpp.o" as ObjectFile
    ObjectFile : Contains all of the necessary symbol information\nto create the Str header files. Some important\ninformation used includes enum names and integer\nvalues.

    BuildFork --> EnumCallerCpp
    EnumCallerCpp --> ObjectFile : Create object file (enum-symbol-dump target)

    %% ---- Branch 2: Generate enum metadata JSON ----
    state "enum-metadata.json" as JsonMeta
    JsonMeta : JSON dictionary\n* keys = The fully qualified enum name with the namespace\n* values = The original C++ header filename

    BuildFork --> JsonMeta

    %% ---- Join branches ----
    state BuildJoin <<join>>
    ObjectFile --> BuildJoin
    JsonMeta --> BuildJoin

    state "Generated Str Header Files (e.g., ConnectionStateStr.h)" as Output
    BuildJoin --> Output : Create Str headers (generate-str-headers.py)

    Output --> [*]
```

## Dependencies

The following dependencies must be installed:
* cmake 3.20 or higher
* gcc
* g++
* make
* python 3.9 or higher

## CMake Package Installation

Run the following steps to install the EnumStringifier CMake package on your system:

```bash
mkdir build
cd build
cmake ..
DESTDIR=TARGET_INSTALLATION_DIR make install
```

## Generating String Header Files in Consumer Projects

Here is a sample CMakeLists.txt snippet for a project consuming this package. After modifying your consumer project's
CMakeLists.txt file(s), run your cmake and make commands as usual. Make sure that you point the
project's `CMAKE_PREFIX_PATH` to the install directory where the `EnumStringifier` package lives. 

```cmake
cmake_minimum_required( VERSION 3.20 )
project(demo-cpp-headers)

set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_CXX_STANDARD 17)

# Set the list of desired header files that you would like to generate stringifier headers for
set(FILES_TO_STRINGIFY ${CMAKE_SOURCE_DIR}/inc/ConnectionState.h)
set(GENERATED_HEADER_DIR ${CMAKE_SOURCE_DIR}/inc)

find_package(EnumStringifier)

enumstringifier_generate(
  HEADERS ${FILES_TO_STRINGIFY}
  OUT_DIR "${GENERATED_HEADER_DIR}"
  OUT_VAR GENERATED_ENUM_HEADERS
)

# Add a dependency to your executable or library target, so the headers
# get generated before compiling the target itself.
add_executable(demo-cpp-headers main.cpp)
add_dependencies(demo-cpp-headers generate-str-headers)

target_include_directories(demo-cpp-headers PRIVATE ${CMAKE_SOURCE_DIR}/inc)
```

## Example Usage

In your consuming C++ project, here is an example of how to reference the stringified enum value.

```cpp
#include <iostream>
#include "ConnectionStateStr.h"

using namespace std;

void MyFunction()
{
    cout << "Current connection state enum value: " << EnumLookup::ConnectionStateStr::LookupName(Comm::CONNECTION_SECURED) << endl;
}
```
