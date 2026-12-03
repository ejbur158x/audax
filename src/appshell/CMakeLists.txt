# SPDX-License-Identifier: GPL-3.0-only
# MuseScore-CLA-applies
#
# MuseScore
# Music Composition & Notation
#
# Copyright (C) 2021 MuseScore BVBA and others
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License version 3 as
# published by the Free Software Foundation.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

muse_create_module(appshell)

target_sources(appshell PRIVATE
    appshellmodule.cpp
    appshellmodule.h
    iappshellconfiguration.h
    iapplicationactioncontroller.h
    istartupscenario.h
    appshelltypes.h
    internal/applicationuiactions.cpp
    internal/applicationuiactions.h
    internal/appshellconfiguration.cpp
    internal/appshellconfiguration.h
    internal/applicationactioncontroller.cpp
    internal/applicationactioncontroller.h
    internal/framelesswindowcontroller.cpp
    internal/framelesswindowcontroller.h
    internal/startupscenario.cpp
    internal/startupscenario.h
    internal/isessionsmanager.h
    internal/sessionsmanager.cpp
    internal/sessionsmanager.h

    internal/splashscreen/splashscreen.cpp
    internal/splashscreen/splashscreen.h
    internal/splashscreen/loadingscreenview.cpp
    internal/splashscreen/loadingscreenview.h
    internal/splashscreen/newinstanceloadingscreenview.cpp
    internal/splashscreen/newinstanceloadingscreenview.h
    internal/splashscreen/startupsound.h
)

if (OS_IS_MAC)
    target_sources(appshell PRIVATE
        internal/platform/macos/macosappmenumodelhook.mm
        internal/platform/macos/macosappmenumodelhook.h
        internal/splashscreen/startupsound.mm
    )

    target_link_libraries(appshell PRIVATE "-framework AppKit")

    set_source_files_properties(
        internal/platform/macos/macosappmenumodelhook.mm
        internal/splashscreen/startupsound.mm
        PROPERTIES
        SKIP_UNITY_BUILD_INCLUSION ON
        SKIP_PRECOMPILE_HEADERS ON
    )
endif(OS_IS_MAC)

# Kept out of unity builds so <windows.h> cannot leak into other sources
target_sources(appshell PRIVATE internal/splashscreen/startupsound.cpp)
set_source_files_properties(internal/splashscreen/startupsound.cpp PROPERTIES SKIP_UNITY_BUILD_INCLUSION ON)

if (OS_IS_WIN)
    target_link_libraries(appshell PRIVATE winmm)

    target_sources(appshell PRIVATE
        internal/platform/win/winframelesswindowcontroller.cpp
        internal/platform/win/winframelesswindowcontroller.h
    )

    set(MODULE_LINK ${MODULE_LINK} dwmapi)
endif(OS_IS_WIN)

qt_add_resources(appshell appshell_resources
    PREFIX
        /
    FILES
        resources/Classic.svg
        resources/Colorful.svg
        resources/AudaxSplash.png
        resources/audax-streak.svg
        resources/audax-blip.wav
        resources/win_opengl_buglist.json
        resources/gpl-30.html
)

target_link_libraries(appshell PRIVATE
    muse::ui
    muse::uicomponents
    muse::dockwindow
    Qt::Quick
    Qt::Svg
    Qt::Widgets
)

add_subdirectory(qml/Audacity/AppShell)

if (AU_BUILD_APPSHELL_TESTS)
    add_subdirectory(tests)
endif()
