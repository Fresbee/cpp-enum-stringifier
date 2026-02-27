import argparse
import json
import os
import re
import sys

COMMENT_ONLY_REGEX = re.compile(r'(///?.*\n)')
NAMESPACE_NAME_REGEX = re.compile(r'namespace (\w{1,})')
ENUM_NAME_REGEX = re.compile(r'enum (\w{1,})')
NAMELESS_ENUM_REGEX = re.compile(r'enum { (\w{1,})')


def generate_code_preamble(outfile, name_of_script):
    """
    Generates source code prior to preprocessor includes and function
    """

    if outfile.closed:
        print("Error: file handle is not open to write data")
        return

    outfile.write("// Created by " + name_of_script + " - do not edit\n")
    outfile.write("// List all enums to export with string representations\n")
    outfile.write("\n")


def generate_preprocessor_includes(outfile, list_of_files):
    """
    Generate the include header statements based on input files
    """

    if outfile.closed:
        print("Error: file handle is not open to write data")
        return

    for input_file in list_of_files:
        basename = os.path.basename(input_file)
        outfile.write("#include \"{}\"\n".format(basename))

    outfile.write("\n")


def generate_enum_variable_list(outfile, file_list):
    """
    Write a variable for every namespace-resolved enum type to the generated "EnumCaller.cpp" file.
    That way, the compiler will guarantee that the enum will appear in the generated symbols for this
    object file. Example of a variable of an enum type with a similar name of the dummy
    variable: Comm::ConnectionState commConnectionState;

    Also create a Python dictionary that gets returned by the helper function. This dictionary maps each
    enum type to the original C++ .h header it is defined in. This will get written to enum-metadata.json,
    which gets used when creating the final .h or .py files for string representation lookups.
    Example of a dictionary key/value pair of enumName: originalHeader.h: 'ConnectionState': 'ConnectionState.h'

    :return a dictionary of enum types mapped to the C++ input header file it originates from (e.g. 'ConnectionState': 'ConnectionState.h')
    """

    if outfile.closed:
        print("Error: file handle is not open to write data")
        return

    outfile.write("void DummyFunction()\n")
    outfile.write("{\n")

    # Search for all enum types present in each input header file
    file_to_enum_type_dict = {}
    for input_file in file_list:
        basename_input_file_name = os.path.basename(input_file)

        with open(input_file, "r") as input_file_handle:
            data = input_file_handle.read()

            # Remove all comment-only lines from read data. This avoids accidentally
            # adding namespace and enum keywords in later regex searches.
            comment_lines = COMMENT_ONLY_REGEX.findall(data)
            for comment in comment_lines:
                data = data.replace(comment, "")

            # Find namespace(s) if any exist. Handle nested namespaces too.
            namespace_results = NAMESPACE_NAME_REGEX.findall(data)
            namespace = ""
            for namespace_match in namespace_results:
                namespace += namespace_match + "::"

            # Remove trailing scope resolution operator (::)
            namespace = namespace.rstrip(':')

            # Retrieve all enum types in each header file.
            # Exclude code comments containing "enum" in the header files.
            enum_matches = ENUM_NAME_REGEX.findall(data)
            for enum_type in enum_matches:
                variable_name = enum_type[0].lower() + enum_type[1:] + namespace.replace("::", "")
                outfile.write("    {}::{} {};\n".format(namespace, enum_type, variable_name))

                fully_qualified_enum_name = namespace + "::" + enum_type
                file_to_enum_type_dict[fully_qualified_enum_name] = basename_input_file_name

            # retrieve all nameless enum elements in each header file
            nameless_enums = NAMELESS_ENUM_REGEX.findall(data)
            for enum_element_name in nameless_enums:
                # use first enum element for enum title 
                enum_title_case = enum_element_name.title()
                enum_name = enum_title_case.replace("_", "")

                # add to dictionary
                base_name, suffix = os.path.splitext(basename_input_file_name)
                basename_path = base_name + "_" + enum_name + suffix 

                fully_qualified_enum_name = namespace + "::" + enum_name
                file_to_enum_type_dict[fully_qualified_enum_name] = basename_path 

    outfile.write("}\n")

    return file_to_enum_type_dict


if __name__ == "__main__":
    description = \
        """
        Determine which enums to export as string representations from C++ header files
        """

    arg_parser = argparse.ArgumentParser(description=description, formatter_class=argparse.RawTextHelpFormatter)
    arg_parser.add_argument("input_files", help="delimited list of C++ header files containing enums to extract")
    arg_parser.add_argument("output_dir", help="a directory to place a C++ .cpp file used for dumping enum information")

    param_args = arg_parser.parse_args()
    script_name = os.path.basename(__file__)

    if not os.path.exists(param_args.output_dir):
        print("Output directory does not exist at {}".format(param_args.output_dir))
        sys.exit(1)

    outfile_name = os.path.join(param_args.output_dir, "EnumCaller.cpp")
    enum_metadata_file_name = os.path.join(param_args.output_dir, "enum-metadata.json")

    # Split the input files into a list
    file_list = param_args.input_files.split(";")

    try:
        with open(outfile_name, "w") as output_file:
            print(f"  - {script_name} | Creating {outfile_name}")
            generate_code_preamble(output_file, script_name)
            generate_preprocessor_includes(output_file, file_list)
            enum_type_to_file_dict = generate_enum_variable_list(output_file, file_list)

        # Create metadata file with a map of input file names to each enum found
        enum_to_file_json_object = json.dumps(enum_type_to_file_dict, indent=4)
        with open(enum_metadata_file_name, "w") as enum_metadata_file:
            print(f"  - {script_name} | Creating {enum_metadata_file_name}")
            enum_metadata_file.write(enum_to_file_json_object)
    except Exception as err:
        print("Error: " + str(err))
        sys.exit(1)
