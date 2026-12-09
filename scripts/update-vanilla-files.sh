#!/bin/bash
source "scripts/common/paths.sh"
source "${SCRIPTS_COMMON_DIR}/utils.sh"
source "${SCRIPTS_COMMON_GAMES_DIR}/hoi4.sh"

function get_civ5_assets_dir() {
    # The Windows and Proton builds ship the assets under Assets, while the
    # native Aspyr Linux build ships them under steamassets/assets.
    local CANDIDATE_DIR=''

    for CANDIDATE_DIR in "${CIV5_DIR}/Assets" "${CIV5_DIR}/steamassets/assets"; do
        if [[ -d "${CANDIDATE_DIR}" ]]; then
            echo "${CANDIDATE_DIR}"
            return
        fi
    done
}

# Scenario city rosters, as "<scenario id>|<path relative to the assets directory>".
# The ids match the scenario values used in the data store, so a vanilla file
# carries the same scenario as the links that reference it. A scenario reuses the
# base-game engine civilisation slots, so its rows keep the reused slot id.
CIV5_SCENARIO_ROSTERS=(
    '1066|DLC/DLC_04/Scenarios/1066Scenario/NewMajorCivCities.xml'
    'conquestDeluxe|DLC/DLC_07/Scenarios/Conquest of the New World Deluxe/DatabaseUpdates/NewMajorCivCities.xml'
    'fallOfRome|DLC/Expansion/Scenarios/FallOfRomeScenario/NewMajorCivCities.xml'
    'korea|DLC/DLC_05/Scenarios/KoreaScenario/NewMajorCivCities.xml'
    'mongol|DLC/DLC_01/Scenarios/Mongol Scenario/NewMajorCivCities.xml'
    'newWorld|DLC/DLC_02/Scenarios/NewWorldScenario/NewMajorCivCities.xml'
    'polynesia|DLC/DLC_03/Scenarios/PolynesiaScenario/NewMajorCivCities.xml'
    'steampunk|DLC/Expansion/Scenarios/SteampunkScenario/NewMajorCivCities.xml'
    'wonder|DLC/DLC_06/Scenarios/WonderScenario/NewMajorCivCities.xml'
)

# Emits "<city key>=<civilisation type>" rows for one civilization city roster.
# The city-states and the Iroquois, Siamese and Songhai civilisations use their
# own key family, and the roster tables hold them as ordinary rows.
function get_civ5_roster_rows() {
    local ROSTER_FILE="${1}"

    [ ! -f "${ROSTER_FILE}" ] && return

    xmlstarlet sel -t \
        -m '//Civilization_CityNames/Row[not(starts-with(CityName, "TXT_KEY_CITYSTATE_"))]' \
        -v 'CityName' -o '=' -v 'CivilizationType' -n < "${ROSTER_FILE}"
}

function update_civ5_city_names_file() {
    local TARGET_FILE="${1}"
    local ASSETS_DIR
    ASSETS_DIR=$(get_civ5_assets_dir)

    [[ -z "${ASSETS_DIR}" ]] && return

    # Only the English localisations are read, so the names are never taken
    # from another language that happens to be read first.
    local CITY_TEXT_FILES=()
    local CITY_TEXT_FILE
    while IFS= read -r CITY_TEXT_FILE; do
        CITY_TEXT_FILES+=("${CITY_TEXT_FILE}")
    done < <(find "${ASSETS_DIR}" -ipath '*/en_us/*' -iname '*gametext*cit*.xml' | sort)

    [[ ${#CITY_TEXT_FILES[@]} -eq 0 ]] && return

    # City names are keyed by four families only; the city-states and the
    # Iroquois, Siamese and Songhai civilisations deviate from the default one.
    # The _ADJ keys hold city adjectives rather than names, so they are dropped.
    grep -h -oP '<Row Tag="\K(TXT_KEY_(CITY_NAME_|IROQ_CITY_NAME_|SIAM_CITY_NAME_|SONG_CITY_NAME_|CITYSTATE_)[^"]*)' \
        "${CITY_TEXT_FILES[@]}" | \
        grep -v '_ADJ$' | \
        sort -u > "${TARGET_FILE}.keys"

    local CITY_KEY=''
    local CITY_NAME=''
    while IFS= read -r CITY_KEY; do
        CITY_NAME=$(grep -h -A1 "Tag=\"${CITY_KEY}\"" "${CITY_TEXT_FILES[@]}" | \
                        sed -n 's/.*<Text>\([^<]*\)<\/Text>.*/\1/p' | head -n 1)
        CITY_NAME="${CITY_NAME%"${CITY_NAME##*[![:space:]]}"}"
        echo "${CITY_KEY}=${CITY_NAME}"
    done < "${TARGET_FILE}.keys" > "${TARGET_FILE}"

    rm "${TARGET_FILE}.keys"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
    sed -i 's/\r$//' "${TARGET_FILE}"
}

function update_civ5_city_owners_file() {
    local TARGET_FILE="${1}"
    local ASSETS_DIR
    ASSETS_DIR=$(get_civ5_assets_dir)

    [[ -z "${ASSETS_DIR}" ]] && return

    # Find all Civilization_CityNames rosters: base-game rosters plus every
    # scenario roster declared in CIV5_SCENARIO_ROSTERS.
    local CIVILIZATION_FILES=()
    local CIVILIZATION_FILE
    while IFS= read -r CIVILIZATION_FILE; do
        CIVILIZATION_FILES+=("${CIVILIZATION_FILE}")
    done < <(find "${ASSETS_DIR}" -iname '*.xml' | sort)

    [[ ${#CIVILIZATION_FILES[@]} -eq 0 ]] && return

    # Base-game rosters belong to the standard game (empty scenario); scenes
    # rows carry their own scenario id.
    local CIVILIZATION_ID=''
    local CIVILIZATION_ID_FILES=()
    for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        CIVILIZATION_ID_FILES+=("|${CIVILIZATION_FILE}")
    done

    # Scenario rosters carry their own scenario id.
    local ENTRY=''
    local SCENARIO_ID=''
    local SCENARIO_FILE=''
    for ENTRY in "${CIV5_SCENARIO_ROSTERS[@]}"; do
        SCENARIO_ID="${ENTRY%%|*}"
        SCENARIO_FILE="${ASSETS_DIR}/${ENTRY#*|}"
        [[ -f "${SCENARIO_FILE}" ]] && CIVILIZATION_ID_FILES+=("${SCENARIO_ID}|${SCENARIO_FILE}")
    done

    local ROWS=()
    for ENTRY in "${CIVILIZATION_ID_FILES[@]}"; do
        SCENARIO_ID="${ENTRY%%|*}"
        CIVILIZATION_FILE="${ENTRY#*|}"
        while IFS='=' read -r CITY_KEY CIVILIZATION_ID; do
            [ -z "${CITY_KEY}" ] && continue

            if [ -z "${SCENARIO_ID}" ]; then
                ROWS+=("${CITY_KEY}=${CIVILIZATION_ID}")
            else
                ROWS+=("${CITY_KEY}=${CIVILIZATION_ID}=${SCENARIO_ID}")
            fi
        done < <(get_civ5_roster_rows "${CIVILIZATION_FILE}")
    done

    printf '%s\n' "${ROWS[@]}" | sort -u > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
    sed -i 's/\r$//' "${TARGET_FILE}"
}

function update_civ5_civilization_names_file() {
    local TARGET_FILE="${1}"
    local ASSETS_DIR
    ASSETS_DIR=$(get_civ5_assets_dir)

    [[ -z "${ASSETS_DIR}" ]] && return

    local CIVILIZATION_FILES=()
    local CIVILIZATION_FILE
    while IFS= read -r CIVILIZATION_FILE; do
        CIVILIZATION_FILES+=("${CIVILIZATION_FILE}")
    done < <(find "${ASSETS_DIR}" -iname '*.xml' | sort)

    [[ ${#CIVILIZATION_FILES[@]} -eq 0 ]] && return

    declare -A CIVILIZATION_DESCRIPTIONS=()
    declare -A CIVILIZATION_NAMES=()
    local CIVILIZATION_ID=''
    local DESCRIPTION_KEY=''
    local DISPLAY_NAME=''

    while IFS='=' read -r CIVILIZATION_ID DESCRIPTION_KEY; do
        [ -n "${CIVILIZATION_ID}" ] && CIVILIZATION_DESCRIPTIONS["${CIVILIZATION_ID}"]="${DESCRIPTION_KEY}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        xmlstarlet sel -t -m '//Civilizations/Row' \
            -v 'Type' -o '=' -v 'Description' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    while IFS='=' read -r DESCRIPTION_KEY DISPLAY_NAME; do
        [ -n "${DESCRIPTION_KEY}" ] && CIVILIZATION_NAMES["${DESCRIPTION_KEY}"]="${DISPLAY_NAME}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        [[ ${CIVILIZATION_FILE,,} == *'/en_us/'* ]] || continue
        xmlstarlet sel -t -m '//Row[starts-with(@Tag, "TXT_KEY_CIV_")]' \
            -v '@Tag' -o '=' -v 'Text' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    for CIVILIZATION_ID in "${!CIVILIZATION_DESCRIPTIONS[@]}"; do
        DESCRIPTION_KEY="${CIVILIZATION_DESCRIPTIONS[${CIVILIZATION_ID}]}"
        DISPLAY_NAME="${CIVILIZATION_NAMES[${DESCRIPTION_KEY}]:-${CIVILIZATION_ID}}"
        echo "${CIVILIZATION_ID}=${DISPLAY_NAME}"
    done | sort -u > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
    sed -i 's/\r$//' "${TARGET_FILE}"
}

function update_civ5_civilizations_file() {
    local TARGET_FILE="${1}"
    local ASSETS_DIR
    ASSETS_DIR=$(get_civ5_assets_dir)

    [[ -z "${ASSETS_DIR}" ]] && return

    # Emits "<CIVILIZATION>=<scenario>" rows: base-game civilisations under the
    # standard game (empty scenario) and scenario civilisations under their own
    # id, so the same engine slot stays distinct per scenario.
    local CIVILIZATION_FILES=()
    local CIVILIZATION_FILE
    while IFS= read -r CIVILIZATION_FILE; do
        CIVILIZATION_FILES+=("${CIVILIZATION_FILE}")
    done < <(find "${ASSETS_DIR}" -iname 'civ5civilization*.xml' | sort)

    [[ ${#CIVILIZATION_FILES[@]} -eq 0 ]] && return

    local SCOPED_CIVILIZATIONS=()
    for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        while IFS= read -r CIVILIZATION_ID; do
            [[ ${CIVILIZATION_ID} == CIVILIZATION_BARBARIAN ]] && continue
            [[ ${CIVILIZATION_ID} == CIVILIZATION_MINOR ]] && continue
            SCOPED_CIVILIZATIONS+=("${CIVILIZATION_ID}=")
        done < <(xmlstarlet sel -t -m '//Civilizations/Row' -v 'Type' -n < "${CIVILIZATION_FILE}" | grep -E '^CIVILIZATION_[A-Z_0-9]+$')
    done

    local ENTRY=''
    local SCENARIO_ID=''
    local SCENARIO_FILE=''
    local CIVILIZATION_ID=''

    # Scenario civilisations are derived from the scenario roster files, where
    # the CivilizationType column carries the reused engine slot id.
    local CITY_KEY=''
    for ENTRY in "${CIV5_SCENARIO_ROSTERS[@]}"; do
        SCENARIO_ID="${ENTRY%%|*}"
        SCENARIO_FILE="${ASSETS_DIR}/${ENTRY#*|}"

        [ ! -f "${SCENARIO_FILE}" ] && continue

        while IFS='=' read -r CITY_KEY CIVILIZATION_ID; do
            [ -n "${CIVILIZATION_ID}" ] && SCOPED_CIVILIZATIONS+=("${CIVILIZATION_ID}=${SCENARIO_ID}")
        done < <(get_civ5_roster_rows "${SCENARIO_FILE}")
    done

    printf '%s\n' "${SCOPED_CIVILIZATIONS[@]}" | sort -u > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
    sed -i 's/\r$//' "${TARGET_FILE}"
}

function update_civ5_files() {
    update_civ5_city_names_file "${CIV5_VANILLA_CITY_NAMES_FILE}"
    update_civ5_city_owners_file "${CIV5_VANILLA_CITY_OWNERS_FILE}"
    update_civ5_civilization_names_file "${CIV5_VANILLA_CIVILIZATION_NAMES_FILE}"
    update_civ5_civilizations_file "${CIV5_VANILLA_CIVILIZATIONS_FILE}"
}

function update-vanilla-file() {
    local SOURCE_FILE="${1}"
    local TARGET_FILE="${2}"
    local SOURCE_URL="${3}"

    if compgen -G "${SOURCE_FILE}" > /dev/null; then
        cat "${SOURCE_FILE}" > "${TARGET_FILE}"
    elif [ -n "${SOURCE_URL}" ]; then
        wget -qc --no-check-certificate "${SOURCE_URL}" -O "${TARGET_FILE}" 2>/dev/null
    fi

    if [ -f "${TARGET_FILE}" ]; then
        chmod 755 "${TARGET_FILE}"
        chown "${USER}:${USER}" "${TARGET_FILE}"
        sed -i 's/\r$//' "${TARGET_FILE}"
    fi
}

function update-vanilla-files() {
    local TARGET_FILE="${1}" && shift

    cat "${@}" > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
    sed -i 's/\r$//' "${TARGET_FILE}"
    sed -i 's/﻿/\n/g' "${TARGET_FILE}"
}

function update_hoi4_parentage_file() {
    local GAME_ID="${1}"
    local TARGET_FILE="${2}"
    local STATES_DIR=$(get_variable "${GAME_ID}_STATES_DIR")
    local LOCALISATIONS_DIR=$(get_variable "${GAME_ID}_LOCALISATIONS_DIR")

    if ! find "${LOCALISATIONS_DIR}" -name '*.yml' -exec cat {} + 2>/dev/null | grep -q 'VICTORY_POINTS'; then
        LOCALISATIONS_DIR="${HOI4_LOCALISATIONS_DIR}"
    fi

    if [ -f "${TARGET_FILE}" ]; then
        rm "${TARGET_FILE}"
        touch "${TARGET_FILE}"
    fi

    LOCALISED_CITY_IDS=$(find "${LOCALISATIONS_DIR}" -name '*.yml' -exec cat {} + | \
                            grep "^\s*VICTORY_POINTS_[1-9][0-9]*:" | \
                            sed 's/^\s*VICTORY_POINTS_\([1-9][0-9]*\)\s*:.*/\1/g')

    for FILE in "${STATES_DIR}"/*.txt ; do
        local STATE_ID=$(basename "${FILE}" | sed 's/^\([0-9]*\)\s*-\s*.*/\1/g')
        echo "${STATE_ID}" | grep -q '[^0-9]' && continue

        CITY_IDS=$(cat "${FILE}" | \
            sed 's/\r//g' | \
            tr '\n' ' ' | \
            sed 's/\s\s*/ /g' | \
            sed 's/.*provinces\s*=\s*{\([^}]*\).*/\1/g' | \
            sed 's/\(^\s*\|\s*$\)//g')

        [[ -z "${CITY_IDS// }" ]] && continue

        for CITY_ID in ${CITY_IDS}; do
            echo "${CITY_ID}" | grep -q '[^0-9]' && continue

            if [ "${GAME_ID}" != "HOI4TGW" ] && ! echo "${LOCALISED_CITY_IDS}" | grep -qw "${CITY_ID}"; then
                continue
            fi

            echo "${CITY_ID}=${STATE_ID}" >> "${TARGET_FILE}"
        done
    done
}

function update-vic3-countries() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR="${2}"
    local COUNTRIES_DIR="${3}"
    local TARGET_FILE="${VANILLA_FILES_DIR}/${GAME_ID}_countries.txt"

    if [ -f "${TARGET_FILE}" ]; then
        rm "${TARGET_FILE}"
        touch "${TARGET_FILE}"
    fi

    local COUNTRY_IDS=$(grep "^[A-Z][A-Z][A-Z]\s*=\s*{" "${COUNTRIES_DIR}"/*.txt | \
                    sed 's/^[^:]*://g' |
                    sed 's/^\([A-Z][A-Z][A-Z]\).*/\1/g' | \
                    sort | uniq)
    local COUNTRY_NAME=""

    for COUNTRY_ID in ${COUNTRY_IDS} ; do
        COUNTRY_NAME=$(grep "^ ${COUNTRY_ID}:[0-9]*\s*" "${LOCALISATIONS_DIR}"/*.yml | \
                                sed 's/^[^\"]*\"\([^\"]*\)\".*/\1/g' | \
                                tail -n 1)
        echo "${COUNTRY_ID}=${COUNTRY_NAME}" >> "${TARGET_FILE}"
    done
}

function update-vic3-states() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR="${2}"
    local STATES_DIR="${3}"
    local TARGET_FILE="${VANILLA_FILES_DIR}/${GAME_ID}_states.txt"

    if [ -f "${TARGET_FILE}" ]; then
        rm "${TARGET_FILE}"
        touch "${TARGET_FILE}"
    fi

    local STATE_IDS=$(grep "^\s*s:[^ ]*\s*=\s*{" "${STATES_DIR}"/*.txt | \
                    sed 's/^\s*s:\([^ ]*\).*/\1/g' |
                    sort | uniq)
    local STATE_NAME=""

    for STATE_ID in ${STATE_IDS} ; do
        STATE_NAME=$(grep "^ ${STATE_ID}:[0-9]*\s*" "${LOCALISATIONS_DIR}/map"/*.yml | \
                                sed 's/^[^\"]*\"\([^\"]*\)\".*/\1/g' | \
                                tail -n 1)
        echo "${STATE_ID}=${STATE_NAME}" >> "${TARGET_FILE}"
    done
}

function update-vic3-hubs() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR="${2}"
    local TARGET_FILE="${VANILLA_FILES_DIR}/${GAME_ID}_hubs.txt"

    if [ -f "${TARGET_FILE}" ]; then
        rm "${TARGET_FILE}"
        touch "${TARGET_FILE}"
    fi

    local HUB_NAME=""
    local HUB_IDS=$(grep "^\s*HUB_NAME_" "${LOCALISATIONS_DIR}"/*.yml | \
                    sed 's/^[^:]*:\s*HUB_NAME_\([^:]*\).*/\1/g' |
                    sort | uniq)

    for HUB_ID in ${HUB_IDS} ; do
        HUB_NAME=$(grep "^ HUB_NAME_${HUB_ID}:[0-9]*\s*" "${LOCALISATIONS_DIR}"/*.yml | \
                    sed 's/^[^\"]*\"\([^\"]*\)\".*/\1/g' | \
                    tail -n 1)
        echo "${HUB_ID}=${HUB_NAME}" >> "${TARGET_FILE}"
    done
}

function update-vic3-cultures-file() {
    local GAME_ID="${1}"
    local CULTURES_DIR="${2}"
    local TARGET_FILE="${VANILLA_FILES_DIR}/${GAME_ID}_cultures.txt"

    [ ! -d "${CULTURES_DIR}" ] && return

    if [ -f "${TARGET_FILE}" ]; then
        rm "${TARGET_FILE}"
        touch "${TARGET_FILE}"
    fi

    # Culture blocks sit at column zero as <id>= { ... }, where the brace may be
    # followed by a comment (e.g. "british= { # \"English\" in localization").
    # Nested keys are indented, so requiring column zero excludes them, and the
    # UTF-8 BOM is stripped because it precedes the first culture name.
    local LINE
    while IFS= read -r LINE; do
        LINE="${LINE#$'\xEF\xBB\xBF'}"
        [[ ${LINE} =~ ^([a-z_0-9]+)[[:space:]]*=[[:space:]]*\{([[:space:]]*#.*)?$ ]] || continue
        echo "${BASH_REMATCH[1]}" >> "${TARGET_FILE}"
    done < <(cat "${CULTURES_DIR}"/*.txt | sort)

    [ -f "${TARGET_FILE}" ] && sort -u -o "${TARGET_FILE}" "${TARGET_FILE}"
}

function update-vic3-files() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR="${2}"
    local COUNTRIES_DIR="${3}"
    local STATES_DIR="${4}"
    local CULTURES_DIR="${5}"

    update-vic3-countries "${GAME_ID}" "${LOCALISATIONS_DIR}" "${COUNTRIES_DIR}"
    update-vic3-states "${GAME_ID}" "${LOCALISATIONS_DIR}" "${STATES_DIR}"
    update-vic3-hubs "${GAME_ID}" "${LOCALISATIONS_DIR}"
    update-vic3-cultures-file "${GAME_ID}" "${CULTURES_DIR}"
}

function update_eu5_locations_file() {
    local TARGET_FILE="${1}"
    local SOURCE_FILE="${EU5_LOCATION_NAMES_DIR}/location_names_l_english.yml"

    [ ! -f "${SOURCE_FILE}" ] && return

    grep -E '^ [a-z_0-9]+:\s*"' "${SOURCE_FILE}" | \
        sed 's/^ \([a-z_0-9]*\):\s*"\([^"]*\)".*/\1=\2/g' | \
        grep -v '^dummy=' | \
        sort | uniq > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
}

function update_eu5_provinces_file() {
    local TARGET_FILE="${1}"
    local SOURCE_FILE="${EU5_LOCALISATIONS_DIR}/province_names_l_english.yml"

    [ ! -f "${SOURCE_FILE}" ] && return

    grep -E '^ [a-z_0-9]+:\s*"' "${SOURCE_FILE}" | \
        sed 's/^ \([a-z_0-9_]*\):\s*"\([^"]*\)".*/\1=\2/g' | \
        sort | uniq > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
}

function update_eu5_parentage_file() {
    local TARGET_FILE="${1}"
    local SOURCE_FILE="${EU5_MAP_DATA_DIR}/definitions.txt"

    [ ! -f "${SOURCE_FILE}" ] && return

    awk '
        function trim(token) { gsub(/^[ \t]+/, "", token); gsub(/[ \t]+$/, "", token); return token }
        function emit(token,   value) {
            value = trim(token)
            if (value == "" || value !~ /^[a-z0-9_]+$/) return
            if (depth == 5 && levelName[5] != "") print value "=" levelName[5]
        }
        BEGIN { depth = 0 }
        {
            line = $0
            sub(/#.*/, "", line)
            gsub(/[A-Za-z0-9_]+[ \t]*=[ \t]*[A-Za-z0-9_]+/, "", line)
            gsub(/[ \t]*=[ \t]*\{/, "{", line)
            lineLength = length(line)
            buffer = ""
            for (position = 1; position <= lineLength; position++) {
                character = substr(line, position, 1)
                if (character == "{") {
                    name = trim(buffer)
                    buffer = ""
                    if (depth == 4 && name != "" && levelName[4] != "") print name "=" levelName[4]
                    depth++
                    levelName[depth] = name
                }
                else if (character == "}") { emit(buffer); buffer = ""; levelName[depth] = ""; depth-- }
                else if (character == " " || character == "\t") { emit(buffer); buffer = "" }
                else { buffer = buffer character }
            }
            emit(buffer)
        }
    ' "${SOURCE_FILE}" | sort | uniq > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
}

function update_eu5_areas_file() {
    local TARGET_FILE="${1}"
    local SOURCE_FILE="${EU5_LOCALISATIONS_DIR}/area_l_english.yml"

    [ ! -f "${SOURCE_FILE}" ] && return

    grep -E '^ [a-z_0-9]+_area:\s*"' "${SOURCE_FILE}" | \
        sed 's/^ \([a-z_0-9_]*\):\s*"\([^"]*\)".*/\1=\2/g' | \
        sort | uniq > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
}

function update_eu5_languages_file() {
    local TARGET_FILE="${1}"
    local SOURCE_DIR="${EU5_LANGUAGES_DIR}"

    [ ! -d "${SOURCE_DIR}" ] && return

    # Each file starts with a UTF-8 BOM and dialects are nested one level deeper
    # than languages, so both the BOM and the indentation have to be tolerated.
    grep -h -oP '^[\x{FEFF}]?[ \t]*[a-z_0-9]+_(language|dialect)[ \t]*= \{' "${SOURCE_DIR}"/*.txt | \
        sed -e 's/^\xEF\xBB\xBF//' \
            -e 's/^[ \t]*//' \
            -e 's/[ \t]*= {.*//' | \
        sort -u > "${TARGET_FILE}"

    chmod 755 "${TARGET_FILE}"
    chown "${USER}:${USER}" "${TARGET_FILE}"
}

function update_eu5_files() {
    update_eu5_locations_file "${EU5_VANILLA_LOCATIONS_FILE}"
    update_eu5_provinces_file "${EU5_VANILLA_PROVINCES_FILE}"
    update_eu5_areas_file "${EU5_VANILLA_AREAS_FILE}"
    update_eu5_parentage_file "${EU5_VANILLA_PARENTAGE_FILE}"
    update_eu5_languages_file "${EU5_VANILLA_LANGUAGES_FILE}"
}

update-vanilla-file \
    "${CK2_LANDED_TITLES_DIR}/landed_titles.txt" \
    "${CK2_VANILLA_LANDED_TITLES_FILE}"
update-vanilla-files \
    "${CK2HIP_VANILLA_LANDED_TITLES_FILE}" \
    "${CK2HIP_LANDED_TITLES_DIR}"/*.txt
update-vanilla-file \
    "${CK2RoI_LANDED_TITLES_DIR}/landed_titles.txt"\
    "${CK2RoI_VANILLA_LANDED_TITLES_FILE}"
update-vanilla-files \
    "${CK2TWK_VANILLA_LANDED_TITLES_FILE}" \
    "${CK2TWK_LANDED_TITLES_DIR}"/*.txt
    #"https://raw.githubusercontent.com/DC123456789/Britannia---The-Winter-King/master/Britannia/common/landed_titles/landed_titles.txt"
update-vanilla-file \
    "${CK3_LANDED_TITLES_DIR}/00_landed_titles.txt" \
    "${CK3_VANILLA_LANDED_TITLES_FILE}"
update-vanilla-files \
    "${CK3AEP_VANILLA_LANDED_TITLES_FILE}" \
    "${CK3AEP_LANDED_TITLES_DIR}"/*.txt
update-vanilla-files \
    "${CK3ATHA_VANILLA_LANDED_TITLES_FILE}" \
    "${CK3ATHA_LANDED_TITLES_DIR}"/*.txt
update-vanilla-files \
    "${CK3CE_VANILLA_LANDED_TITLES_FILE}" \
    "${CK3CE_LANDED_TITLES_DIR}"/*.txt \
    "${CK3_LANDED_TITLES_DIR}"/*.txt
update-vanilla-files \
    "${CK3CMH_VANILLA_LANDED_TITLES_FILE}" \
    "${CK3IBL_LANDED_TITLES_DIR}"/*.txt \
    "${CK3CE_LANDED_TITLES_DIR}"/*.txt \
    "${CK3RICE_LANDED_TITLES_DIR}"/*.txt \
    "${CK3SuccExp_LANDED_TITLES_DIR}"/*.txt
update-vanilla-file \
    "${CK3IBL_LANDED_TITLES_DIR}/00_landed_titles.txt" \
    "${CK3IBL_VANILLA_LANDED_TITLES_FILE}"
update-vanilla-files \
    "${CK3MBP_VANILLA_LANDED_TITLES_FILE}" \
    "${CK3MBP_LANDED_TITLES_DIR}"/*.txt
    #"https://raw.githubusercontent.com/Leviathonlx/MoreBookmarks-Plus/main/common/landed_titles/00_landed_titles.txt"
update-vanilla-file \
    "${CK3SoW_LANDED_TITLES_DIR}/00_landed_titles.txt" \
    "${CK3SoW_VANILLA_LANDED_TITLES_FILE}" \
    "https://gitlab.com/Vertimnus/sinews-of-war/-/raw/main/common/landed_titles/00_landed_titles.txt"
update-vanilla-files \
    "${CK3TBA_VANILLA_LANDED_TITLES_FILE}" \
    "${CK3TBA_LANDED_TITLES_DIR}/"/*.txt
update-vanilla-file \
    "${CK3TFE_LANDED_TITLES_DIR}/00_landed_titles.txt" \
    "${CK3TFE_VANILLA_LANDED_TITLES_FILE}"
update_hoi4_parentage_file \
    'HOI4' \
    "${HOI4_VANILLA_PARENTAGE_FILE}"
update_hoi4_parentage_file \
    'HOI4MDM' \
    "${HOI4MDM_VANILLA_PARENTAGE_FILE}"
update_hoi4_parentage_file \
    'HOI4RT56' \
    "${HOI4RT56_VANILLA_PARENTAGE_FILE}"
update_hoi4_parentage_file \
    'HOI4TGW' \
    "${HOI4TGW_VANILLA_PARENTAGE_FILE}"
update-vanilla-file \
    "${IR_LOCALISATIONS_DIR}/provincenames_l_english.yml" \
    "${IR_VANILLA_FILE}"
update-vanilla-files \
    "${IR_ABW_VANILLA_FILE}" \
    "${IR_ABW_LOCALISATIONS_DIR}/provincenames_l_english.yml"
update-vanilla-files \
    "${IR_AoE_VANILLA_FILE}" \
    "${IR_LOCALISATIONS_DIR}/provincenames_l_english.yml" \
    "${IR_AoE_LOCALISATIONS_DIR}/replace/aoe_provincenames_l_english.yml"
update-vanilla-files \
    "${IR_INV_VANILLA_FILE}" \
    "${IR_INV_LOCALISATIONS_DIR}/provincenames_l_english.yml"
update-vanilla-files \
    "${IR_TI_VANILLA_FILE}" \
    "${IR_TI_LOCALISATIONS_DIR}/provincenames_l_english.yml"
update-vanilla-files \
    "${IR_TBA_VANILLA_FILE}" \
    "${IR_TBA_LOCALISATIONS_DIR}/provincenames_l_english.yml"
update-vic3-files 'Vic3' \
    "${Vic3_LOCALISATIONS_DIR}" \
    "${Vic3_COUNTRIES_DIR}" \
    "${Vic3_STATES_DIR}" \
    "${Vic3_CULTURES_DIR}"
update_eu5_files
update_civ5_files
