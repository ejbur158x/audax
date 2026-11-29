cmake_minimum_required(VERSION 3.25)

file(STRINGS "${CMAKE_BINARY_DIR}/build.release/PREFIX.txt" install_dir)
get_filename_component(repo_root "${CMAKE_CURRENT_LIST_DIR}/../../.." ABSOLUTE)
set(LOCAL_ROOT_PATH "${CMAKE_BINARY_DIR}/build.release/_deps")

include("${repo_root}/muse_deps/buildtools/manifest.cmake")
require_tool(appimagetool)
require_tool(linuxdeploy)
require_tool(linuxdeploy-plugin-qt)

set(package_name "AUDAX-linux-x64.AppImage")
execute_process(
    COMMAND bash "${CMAKE_CURRENT_LIST_DIR}/make_appimage.sh" "${install_dir}"
            "${package_name}" x86_64 "$ENV{HOME}/build_tools/environment.sh"
    COMMAND_ERROR_IS_FATAL ANY
)

file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/build.artifacts")
get_filename_component(package_dir "${install_dir}" DIRECTORY)
file(RENAME "${package_dir}/${package_name}" "${CMAKE_BINARY_DIR}/build.artifacts/${package_name}")
