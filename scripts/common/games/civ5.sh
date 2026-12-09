#!/bin/bash
source 'scripts/common/paths.sh'
source "${SCRIPTS_COMMON_DIR}/name_normalisation.sh"

declare -A CIV5_CITY_NAMES=()
declare -A CIV5_CITY_OWNERS=()
declare -A CIV5_CIVILIZATION_NAMES=()
declare -A CIV5_CIVILIZATIONS=()
declare -A CIV5_LINKED_CITY_KEYS=()
declare -A CIV5_LINKED_CIVILIZATIONS=()
declare -A CIV5_LOCATION_IDS=()
declare -A CIV5_UNUSED_LOCATION_IDS=()
declare -A CIV5_LOCATION_GAMEID_COMMENTS=()
declare -A CIV5_UNUSED_LOCATION_GAMEID_COMMENTS=()
declare -A CIV5_LOCATION_NAME_VALUES=()
declare -A CIV5_UNUSED_LOCATION_NAME_VALUES=()
CIV5_CITY_NAMES_LOADED=''
CIV5_CITY_OWNERS_LOADED=''
CIV5_CIVILIZATION_NAMES_LOADED=''
CIV5_CIVILIZATIONS_LOADED=''
CIV5_LOCATION_SETS_LOADED=''
CIV5_LINKED_CITY_KEYS_LOADED=''
CIV5_LINKED_CIVILIZATIONS_LOADED=''

function addLinesToCiv5Set() {
    local -n TARGET_SET="${1}"
    local LINE

    while IFS= read -r LINE; do
        [ -n "${LINE}" ] && TARGET_SET["${LINE}"]=1
    done
}

function loadCiv5CityNames() {
    [ -n "${CIV5_CITY_NAMES_LOADED}" ] && return
    CIV5_CITY_NAMES_LOADED=true

    local CITY_KEY=''
    local CITY_NAME=''

    [ ! -f "${CIV5_VANILLA_CITY_NAMES_FILE}" ] && return

    while IFS='=' read -r CITY_KEY CITY_NAME; do
        [ -n "${CITY_KEY}" ] && CIV5_CITY_NAMES["${CITY_KEY}"]="${CITY_NAME}"
    done < "${CIV5_VANILLA_CITY_NAMES_FILE}"
}

function loadCiv5CityOwners() {
    [ -n "${CIV5_CITY_OWNERS_LOADED}" ] && return
    CIV5_CITY_OWNERS_LOADED=true

    local CITY_KEY=''
    local CITY_OWNER=''

    [ ! -f "${CIV5_VANILLA_CITY_OWNERS_FILE}" ] && return

    while IFS='=' read -r CITY_KEY CITY_OWNER; do
        [ -n "${CITY_KEY}" ] && CIV5_CITY_OWNERS["${CITY_KEY}"]="${CITY_OWNER}"
    done < "${CIV5_VANILLA_CITY_OWNERS_FILE}"
}

function loadCiv5CivilizationNames() {
    [ -n "${CIV5_CIVILIZATION_NAMES_LOADED}" ] && return
    CIV5_CIVILIZATION_NAMES_LOADED=true

    local CIVILIZATION_ID=''
    local CIVILIZATION_NAME=''

    [ ! -f "${CIV5_VANILLA_CIVILIZATION_NAMES_FILE}" ] && return

    while IFS='=' read -r CIVILIZATION_ID CIVILIZATION_NAME; do
        [ -n "${CIVILIZATION_ID}" ] && CIV5_CIVILIZATION_NAMES["${CIVILIZATION_ID}"]="${CIVILIZATION_NAME}"
    done < "${CIV5_VANILLA_CIVILIZATION_NAMES_FILE}"
}

function loadCiv5Civilizations() {
    [ -n "${CIV5_CIVILIZATIONS_LOADED}" ] && return
    CIV5_CIVILIZATIONS_LOADED=true

    [ ! -f "${CIV5_VANILLA_CIVILIZATIONS_FILE}" ] && return

    addLinesToCiv5Set CIV5_CIVILIZATIONS < "${CIV5_VANILLA_CIVILIZATIONS_FILE}"
}

function loadCiv5LocationSets() {
    [ -n "${CIV5_LOCATION_SETS_LOADED}" ] && return
    CIV5_LOCATION_SETS_LOADED=true

    addLinesToCiv5Set CIV5_LOCATION_IDS < \
        <(grep "<Id>" "${LOCATIONS_FILE}" | sed -n 's/^\s*<Id>\(.*\)<\/Id>.*/\1/p')
    addLinesToCiv5Set CIV5_UNUSED_LOCATION_IDS < \
        <(grep "<Id>" "${UNUSED_LOCATIONS_FILE}" | sed -n 's/^\s*<Id>\(.*\)<\/Id>.*/\1/p')
    addLinesToCiv5Set CIV5_LOCATION_GAMEID_COMMENTS < \
        <(grep "<GameId " "${LOCATIONS_FILE}" | sed -n 's/.*<!-- \(.*\) -->.*/\1/p')
    addLinesToCiv5Set CIV5_UNUSED_LOCATION_GAMEID_COMMENTS < \
        <(grep "<GameId " "${UNUSED_LOCATIONS_FILE}" | sed -n 's/.*<!-- \(.*\) -->.*/\1/p')
    addLinesToCiv5Set CIV5_LOCATION_NAME_VALUES < \
        <(grep "<Name language=" "${LOCATIONS_FILE}" | sed -n 's/.*value="\([^"]*\)".*/\1/p')
    addLinesToCiv5Set CIV5_UNUSED_LOCATION_NAME_VALUES < \
        <(grep "<Name language=" "${UNUSED_LOCATIONS_FILE}" | sed -n 's/.*value="\([^"]*\)".*/\1/p')
}

function loadCiv5LinkedCityKeys() {
    [ -n "${CIV5_LINKED_CITY_KEYS_LOADED}" ] && return
    CIV5_LINKED_CITY_KEYS_LOADED=true

    local GAME_ID="${1}"
    local CITY_KEY=''

    while IFS= read -r CITY_KEY; do
        [ -n "${CITY_KEY}" ] && CIV5_LINKED_CITY_KEYS["${CITY_KEY}"]=1
    done < <(grep "GameId game=\"${GAME_ID}\"" "${LOCATIONS_FILE}" | \
                sed 's/.*>\([^<]*\)<\/GameId>.*/\1/')
}

function loadCiv5LinkedCivilizations() {
    [ -n "${CIV5_LINKED_CIVILIZATIONS_LOADED}" ] && return
    CIV5_LINKED_CIVILIZATIONS_LOADED=true

    local GAME_ID="${1}"
    local CIVILIZATION_ID=''

    while IFS= read -r CIVILIZATION_ID; do
        [ -n "${CIVILIZATION_ID}" ] && CIV5_LINKED_CIVILIZATIONS["${CIVILIZATION_ID}"]=1
    done < <(grep "GameId game=\"${GAME_ID}\"" "${LANGUAGES_FILE}" | \
                sed 's/.*>\([^<]*\)<\/GameId>.*/\1/')
}

function getCiv5FindHint() {
    local GAME_ID="${1}"
    local CITY_KEY="${2}"
    local REASON="${3}"

    if [[ ${REASON} =~ \<Id\>([^<]*)\</Id\> ]]; then
        echo "<Id>${BASH_REMATCH[1]}</Id>"
    elif [[ ${REASON} == *'default name'* ]] && [[ ${REASON} =~ \(([^\)]*)\)$ ]]; then
        echo "<!-- ${BASH_REMATCH[1]} -->"
    elif [[ ${REASON} =~ \(([^\)]*)\)$ ]]; then
        echo "value=\"${BASH_REMATCH[1]}\""
    else
        echo "${GAME_ID}[^A-Z].*City.*>${CITY_KEY}<"
    fi
}

function log_missing_civ5_city() {
    local GAME_ID="${1}"
    local CITY_KEY="${2}"
    local CITY_NAME="${3}"
    local REASON="${4}"
    local CITY_OWNER_ID="${CIV5_CITY_OWNERS[${CITY_KEY}]:-}"
    local CITY_OWNER='City State'
    local FIND_HINT=$(getCiv5FindHint "${GAME_ID}" "${CITY_KEY}" "${REASON}")
    local REASON_SUFFIX='.'
    local REASON_TAIL="${REASON: -1}"

    [ -n "${CITY_OWNER_ID}" ] && \
        CITY_OWNER="${CIV5_CIVILIZATION_NAMES[${CITY_OWNER_ID}]:-${CITY_OWNER_ID}}"

    [[ ${REASON_TAIL} == '>' ]] && REASON_SUFFIX=' .'

    echo "    > ${GAME_ID}: City ${CITY_KEY} (${CITY_NAME}) (${CITY_OWNER}) could potentially be linked with ${REASON}${REASON_SUFFIX} Find it with: ${FIND_HINT}"
    echo '    <GameIds>'
    echo "      <GameId game=\"${GAME_ID}\">${CITY_KEY}</GameId> <!-- ${CITY_NAME} -->"
    echo '    </GameIds>'
    echo ''
}

function list_missing_civ5_cities() {
    local GAME_ID="${1}"
    local CITY_KEY=''
    local LOCATION_NAME=''
    local LOCATION_ID=''

    loadCiv5CityNames
    loadCiv5CityOwners
    loadCiv5CivilizationNames
    loadCiv5LocationSets
    loadCiv5LinkedCityKeys "${GAME_ID}"

    for CITY_KEY in "${!CIV5_CITY_NAMES[@]}"; do
        [ -n "${CIV5_LINKED_CITY_KEYS[${CITY_KEY}]+x}" ] && continue

        LOCATION_NAME="${CIV5_CITY_NAMES[${CITY_KEY}]}"
        LOCATION_ID=$(nameToLocationId "${LOCATION_NAME}")

        if [ -n "${LOCATION_ID}" ] && [ -n "${CIV5_LOCATION_IDS[${LOCATION_ID}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "location <Id>${LOCATION_ID}</Id>"
        elif [ -n "${LOCATION_ID}" ] && [ -n "${CIV5_UNUSED_LOCATION_IDS[${LOCATION_ID}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "unused location <Id>${LOCATION_ID}</Id>"
        elif [ -n "${CIV5_LOCATION_GAMEID_COMMENTS[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "a location with a link with the same default name (${LOCATION_NAME})"
        elif [ -n "${CIV5_UNUSED_LOCATION_GAMEID_COMMENTS[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "an unused location with a link with the same default name (${LOCATION_NAME})"
        elif [ -n "${CIV5_LOCATION_NAME_VALUES[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "a location with a localisation with the same name (${LOCATION_NAME})"
        elif [ -n "${CIV5_UNUSED_LOCATION_NAME_VALUES[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "an unused location with a localisation with the same name (${LOCATION_NAME})"
        #else
        #    log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" 'a new location'
        fi
    done
}

function list_surplus_civ5_cities() {
    local GAME_ID="${1}"
    local CITY_KEY=''

    loadCiv5CityNames
    loadCiv5LinkedCityKeys "${GAME_ID}"

    for CITY_KEY in "${!CIV5_LINKED_CITY_KEYS[@]}"; do
        [ -n "${CIV5_CITY_NAMES[${CITY_KEY}]+x}" ] || \
            echo "    > ${GAME_ID}: City ${CITY_KEY} is defined but it does not exist. Find it with: ${GAME_ID}[^A-Z].*City.*>${CITY_KEY}<"
    done
}

function list_surplus_civ5_civilizations() {
    local GAME_ID="${1}"
    local CIVILIZATION_ID=''

    loadCiv5Civilizations
    loadCiv5LinkedCivilizations "${GAME_ID}"

    for CIVILIZATION_ID in "${!CIV5_LINKED_CIVILIZATIONS[@]}"; do
        [ -n "${CIV5_CIVILIZATIONS[${CIVILIZATION_ID}]+x}" ] || \
            echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} is defined but it does not exist. Find it with: ${GAME_ID}[^A-Z].*${CIVILIZATION_ID}<"
    done
}

function log_missing_civ5_civilization() {
    local GAME_ID="${1}"
    local CIVILIZATION_ID="${2}"
    local REASON="${3}"

    local FIND_HINT="${GAME_ID}[^A-Z].*${CIVILIZATION_ID}<"

    if [ -n "${REASON}" ]; then
        echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} is missing but it could potentially be linked to ${REASON}. Find it with: ${FIND_HINT}"
    else
        echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} is missing. Find it with: ${FIND_HINT}"
    fi

    echo "      <GameId game=\"${GAME_ID}\">${CIVILIZATION_ID}</GameId>"
}

function list_missing_civ5_civilizations() {
    local GAME_ID="${1}"
    local CIVILIZATION_ID=''
    local CIVILIZATION_NAME=''
    local LANGUAGE_ID_WORDS=''
    local UNUSED_LANGUAGE_ID_WORDS=''

    loadCiv5Civilizations
    loadCiv5LinkedCivilizations "${GAME_ID}"

    LANGUAGE_ID_WORDS=$(grep "<Id>" "${LANGUAGES_FILE}" | \
                            sed 's/^\s*<Id>\(.*\)<\/Id>.*/\1/' | \
                            grep -oE '[A-Za-z0-9_]+' | tr '[:upper:]' '[:lower:]' | sort -u)
    UNUSED_LANGUAGE_ID_WORDS=$(grep "<Id>" "${UNUSED_LANGUAGES_FILE}" | \
                            sed 's/^\s*<Id>\(.*\)<\/Id>.*/\1/' | \
                            grep -oE '[A-Za-z0-9_]+' | tr '[:upper:]' '[:lower:]' | sort -u)

    for CIVILIZATION_ID in "${!CIV5_CIVILIZATIONS[@]}"; do
        [ -n "${CIV5_LINKED_CIVILIZATIONS[${CIVILIZATION_ID}]+x}" ] && continue

        CIVILIZATION_NAME=$(echo "${CIVILIZATION_ID#CIVILIZATION_}" | tr '[:upper:]' '[:lower:]')

        if grep -qx "${CIVILIZATION_NAME}" <<< "${LANGUAGE_ID_WORDS}"; then
            log_missing_civ5_civilization "${GAME_ID}" "${CIVILIZATION_ID}" "an existing language with the same name (${CIVILIZATION_NAME})"
        elif grep -qx "${CIVILIZATION_NAME}" <<< "${UNUSED_LANGUAGE_ID_WORDS}"; then
            log_missing_civ5_civilization "${GAME_ID}" "${CIVILIZATION_ID}" "an existing unused language with the same name (${CIVILIZATION_NAME})"
        else
            log_missing_civ5_civilization "${GAME_ID}" "${CIVILIZATION_ID}" ''
        fi
    done
}
