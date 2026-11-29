# SPDX-License-Identifier: GPL-3.0-only
# Audacity-CLA-applies
#
# Audacity
# A Digital Audio Editor
#
# Copyright (C) 2025 Audacity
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

file(GLOB TS_FILES CONFIGURE_DEPENDS ${CMAKE_CURRENT_LIST_DIR}/audacity_*.ts)

if (AU_RUN_LRELEASE)
    add_custom_target(translations ALL
        COMMENT "Generating .qm files" VERBATIM
    )

    # The upstream catalogs still contain text for the removed storefront.
    # Strip those messages before lrelease while retaining the other translations.
    set(AUDAX_TS_FILES)
    foreach(ts_file IN LISTS TS_FILES)
        file(READ "${ts_file}" catalog)
        string(TOLOWER "${catalog}" folded)
        if(NOT folded MATCHES "muse ?hub")
            list(APPEND AUDAX_TS_FILES "${ts_file}")
            continue()
        endif()

        while(folded MATCHES "muse ?hub")
            string(FIND "${folded}" "${CMAKE_MATCH_0}" match_at)
            string(SUBSTRING "${catalog}" 0 ${match_at} before)
            string(SUBSTRING "${catalog}" ${match_at} -1 after)
            string(FIND "${before}" "<message" message_start REVERSE)
            string(FIND "${after}" "</message>" message_end)
            if(message_start EQUAL -1 OR message_end EQUAL -1)
                message(FATAL_ERROR "Storefront string outside translation message in ${ts_file}")
            endif()

            math(EXPR after_message "${message_end} + 10")
            string(SUBSTRING "${before}" 0 ${message_start} kept_before)
            string(SUBSTRING "${after}" ${after_message} -1 kept_after)
            set(catalog "${kept_before}${kept_after}")
            string(TOLOWER "${catalog}" folded)
        endwhile()

        set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${ts_file}")
        get_filename_component(catalog_name "${ts_file}" NAME)
        set(filtered_file "${CMAKE_CURRENT_BINARY_DIR}/audax/${catalog_name}")
        file(GENERATE OUTPUT "${filtered_file}" CONTENT "${catalog}")
        list(APPEND AUDAX_TS_FILES "${filtered_file}")
    endforeach()

    qt_add_lrelease(translations TS_FILES ${AUDAX_TS_FILES} NO_GLOBAL_TARGET QM_FILES_OUTPUT_VARIABLE QM_FILES)
endif()

install(FILES
    ${CMAKE_CURRENT_LIST_DIR}/languages.json
    ${QM_FILES}
    DESTINATION ${AU4_SHARE_NAME}${AU4_INSTALL_NAME}locale
)

install(DIRECTORY ${QT_INSTALL_PREFIX}/translations/
    DESTINATION ${AU4_SHARE_NAME}${AU4_INSTALL_NAME}locale
    FILES_MATCHING
    REGEX "qt_.*\\.qm"
    REGEX "qt_help_.*\\.qm" EXCLUDE
    REGEX "qtbase_.*\\.qm"
    REGEX "qt*_en\\.qm" EXCLUDE)
