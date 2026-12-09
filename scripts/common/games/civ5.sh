#!/bin/bash
source 'scripts/common/paths.sh'
source "${SCRIPTS_COMMON_DIR}/name_normalisation.sh"

declare -A CIV5_CITY_NAMES=()
declare -A CIV5_CITY_OWNERS=()
declare -A CIV5_CIVILIZATION_NAMES=()
declare -A CIV5_CIVILIZATIONS=()
declare -A CIV5_LINKED_CITY_KEYS=()
declare -A CIV5_LINKED_CIVILIZATIONS=()
declare -A CIV5_SCOPED_LINKED_CITY_KEYS=()
declare -A CIV5_SCOPED_LINKED_CIVILIZATIONS=()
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
    local CITY_SCENARIO=''

    [ ! -f "${CIV5_VANILLA_CITY_OWNERS_FILE}" ] && return

    while IFS='=' read -r CITY_KEY CITY_OWNER CITY_SCENARIO; do
        [ -n "${CITY_KEY}" ] && CIV5_CITY_OWNERS["${CITY_KEY}=${CITY_SCENARIO}"]="${CITY_OWNER}"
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
    local SCENARIO=''
    local SCENARIO_KEY=''

    # Links without a scenario attribute belong to the standard game; links with
    # one are recorded under their own scenario key.
    while IFS= read -r CITY_KEY; do
        [ -n "${CITY_KEY}" ] && CIV5_LINKED_CITY_KEYS["${CITY_KEY}"]=1
    done < <(grep "GameId game=\"${GAME_ID}\"" "${LOCATIONS_FILE}" | \
                grep -v 'scenario=' | \
                sed 's/.*>\([^<]*\)<\/GameId>.*/\1/')

    while IFS='=' read -r CITY_KEY SCENARIO; do
        SCENARIO_KEY=$(getCiv5ScenarioKey "${SCENARIO}")
        [ -z "${CITY_KEY}" ] && continue

        if [ -z "${SCENARIO_KEY}" ]; then
            CIV5_LINKED_CITY_KEYS["${CITY_KEY}"]=1
        else
            CIV5_SCOPED_LINKED_CITY_KEYS["${CITY_KEY}=${SCENARIO_KEY}"]=1
        fi
    done < <(grep "GameId game=\"${GAME_ID}\".*scenario=\"" "${LOCATIONS_FILE}" | \
                sed -n 's/.*scenario="\([^"]*\)">\([^<]*\)<\/GameId>.*/\2=\1/p')
}

function loadCiv5LinkedCivilizations() {
    [ -n "${CIV5_LINKED_CIVILIZATIONS_LOADED}" ] && return
    CIV5_LINKED_CIVILIZATIONS_LOADED=true

    local GAME_ID="${1}"
    local CIVILIZATION_ID=''
    local SCENARIO=''
    local SCENARIO_KEY=''

    # Links without a scenario attribute belong to the standard game; links with
    # one are recorded under their own scenario key.
    while IFS= read -r CIVILIZATION_ID; do
        [ -n "${CIVILIZATION_ID}" ] && CIV5_LINKED_CIVILIZATIONS["${CIVILIZATION_ID}"]=1
    done < <(grep "GameId game=\"${GAME_ID}\"" "${LANGUAGES_FILE}" | \
                grep -v 'scenario=' | \
                sed 's/.*>\([^<]*\)<\/GameId>.*/\1/')

    while IFS='=' read -r CIVILIZATION_ID SCENARIO; do
        SCENARIO_KEY=$(getCiv5ScenarioKey "${SCENARIO}")
        [ -z "${CIVILIZATION_ID}" ] && continue

        if [ -z "${SCENARIO_KEY}" ]; then
            CIV5_LINKED_CIVILIZATIONS["${CIVILIZATION_ID}"]=1
        else
            CIV5_SCOPED_LINKED_CIVILIZATIONS["${CIVILIZATION_ID}=${SCENARIO_KEY}"]=1
        fi
    done < <(grep "GameId game=\"${GAME_ID}\".*scenario=\"" "${LANGUAGES_FILE}" | \
                sed -n 's/.*scenario="\([^"]*\)">\([^<]*\)<\/GameId>.*/\2=\1/p')
}

# Normalises a scenario value to the key used in the scoped maps: the standard
# game is the empty scenario, and scenario names are case sensitive.
function getCiv5ScenarioKey() {
    local SCENARIO="${1}"

    if [ -z "${SCENARIO}" ] || [ "${SCENARIO}" = 'vanilla' ]; then
        echo ''
        return
    fi

    echo "${SCENARIO}"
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
    local SCENARIO="${5}"
    local CLASSIFICATION=''
    local CITY_OWNER_ID="${CIV5_CITY_OWNERS[${CITY_KEY}=${SCENARIO}]:-}"
    local CITY_OWNER='City State'
    local FIND_HINT
    FIND_HINT=$(getCiv5FindHint "${GAME_ID}" "${CITY_KEY}" "${REASON}")
    local REASON_SUFFIX='.'
    local REASON_TAIL="${REASON: -1}"

    if [ -n "${CITY_OWNER_ID}" ]; then
        CITY_OWNER="${CIV5_CIVILIZATION_NAMES[${CITY_OWNER_ID}]:-${CITY_OWNER_ID}}"
        CLASSIFICATION=" (${CITY_OWNER})"
        if [ -n "${SCENARIO}" ]; then
            CLASSIFICATION=" (${CITY_OWNER}, scenario: ${SCENARIO})"
        fi
    elif [ -n "${SCENARIO}" ]; then
        CLASSIFICATION=" (scenario: ${SCENARIO})"
    fi

    [[ ${REASON_TAIL} == '>' ]] && REASON_SUFFIX=' .'

    echo "    > ${GAME_ID}: City ${CITY_KEY} (${CITY_NAME})${CLASSIFICATION} could potentially be linked with ${REASON}${REASON_SUFFIX} Find it with: ${FIND_HINT}"
    echo '    <GameIds>'
    if [ -n "${SCENARIO}" ]; then
        echo "      <GameId game=\"${GAME_ID}\" scenario=\"${SCENARIO}\">${CITY_KEY}</GameId> <!-- ${CITY_NAME} -->"
    else
        echo "      <GameId game=\"${GAME_ID}\">${CITY_KEY}</GameId> <!-- ${CITY_NAME} -->"
    fi
    echo '    </GameIds>'
    echo ''
}

function list_missing_civ5_cities() {
    local GAME_ID="${1}"
    local CITY_KEY=''
    local CITY_SCENARIO_KEY=''
    local SCENARIO=''
    local LOCATION_NAME=''
    local LOCATION_ID=''

    loadCiv5CityNames
    loadCiv5CityOwners
    loadCiv5CivilizationNames
    loadCiv5LocationSets
    loadCiv5LinkedCityKeys "${GAME_ID}"

    for CITY_KEY in "${!CIV5_CITY_OWNERS[@]}"; do
        CITY_SCENARIO_KEY="${CITY_KEY#*=}"
        CITY_KEY="${CITY_KEY%%=*}"
        SCENARIO=''

        case ${CITY_SCENARIO_KEY} in
            '') ;;
            *) SCENARIO="${CITY_SCENARIO_KEY}" ;;
        esac

        if [ -z "${SCENARIO}" ]; then
            [ -n "${CIV5_LINKED_CITY_KEYS[${CITY_KEY}]+x}" ] && continue
        else
            [ -n "${CIV5_SCOPED_LINKED_CITY_KEYS[${CITY_KEY}=${CITY_SCENARIO_KEY}]+x}" ] && continue
        fi

        LOCATION_NAME="${CIV5_CITY_NAMES[${CITY_KEY}]:-}"
        LOCATION_ID=''

        [ -z "${LOCATION_NAME}" ] && continue

        LOCATION_ID=$(nameToLocationId "${LOCATION_NAME}")

        if [ -n "${LOCATION_ID}" ] && [ -n "${CIV5_LOCATION_IDS[${LOCATION_ID}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "location <Id>${LOCATION_ID}</Id>" "${SCENARIO}"
        elif [ -n "${LOCATION_ID}" ] && [ -n "${CIV5_UNUSED_LOCATION_IDS[${LOCATION_ID}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "unused location <Id>${LOCATION_ID}</Id>" "${SCENARIO}"
        elif [ -n "${CIV5_LOCATION_GAMEID_COMMENTS[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "a location with a link with the same default name (${LOCATION_NAME})" "${SCENARIO}"
        elif [ -n "${CIV5_UNUSED_LOCATION_GAMEID_COMMENTS[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "an unused location with a link with the same default name (${LOCATION_NAME})" "${SCENARIO}"
        elif [ -n "${CIV5_LOCATION_NAME_VALUES[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "a location with a localisation with the same name (CIV5)" "${SCENARIO}"
        elif [ -n "${CIV5_UNUSED_LOCATION_NAME_VALUES[${LOCATION_NAME}]+x}" ]; then
            log_missing_civ5_city "${GAME_ID}" "${CITY_KEY}" "${LOCATION_NAME}" "an unused location with a localisation with the same name (CIV5)" "${SCENARIO}"
        fi
    done
}

function list_surplus_civ5_cities() {
    local GAME_ID="${1}"
    local CITY_KEY=''
    local CITY_SCENARIO=''

    loadCiv5CityNames
    loadCiv5LinkedCityKeys "${GAME_ID}"

    for CITY_KEY in "${!CIV5_LINKED_CITY_KEYS[@]}"; do
        [ -n "${CIV5_CITY_NAMES[${CITY_KEY}]+x}" ] || \
            echo "    > ${GAME_ID}: City ${CITY_KEY} is defined but it does not exist. Find it with: ${GAME_ID}[^A-Z].*City.*>${CITY_KEY}<"
    done

    for CITY_KEY in "${!CIV5_SCOPED_LINKED_CITY_KEYS[@]}"; do
        CITY_SCENARIO="${CITY_KEY#*=}"
        CITY_KEY="${CITY_KEY%%=*}"

        [ -n "${CIV5_CITY_OWNERS[${CITY_KEY}=${CITY_SCENARIO}]+x}" ] || \
            echo "    > ${GAME_ID}: City ${CITY_KEY} is defined but it does not exist in scenario ${CITY_SCENARIO:-the standard game}. Find it with: ${GAME_ID}[^A-Z].*City.*>${CITY_KEY}<"
    done
}

function list_surplus_civ5_civilizations() {
    local GAME_ID="${1}"
    local CIVILIZATION_ID=''
    local CIVILIZATION_SCENARIO=''

    loadCiv5Civilizations
    loadCiv5LinkedCivilizations "${GAME_ID}"

    for CIVILIZATION_ID in "${!CIV5_LINKED_CIVILIZATIONS[@]}"; do
        [ -n "${CIV5_CIVILIZATIONS[${CIVILIZATION_ID}=]+x}" ] || \
            echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} is defined but it does not exist. Find it with: ${GAME_ID}[^A-Z].*${CIVILIZATION_ID}<"
    done

    for CIVILIZATION_ID in "${!CIV5_SCOPED_LINKED_CIVILIZATIONS[@]}"; do
        CIVILIZATION_SCENARIO="${CIVILIZATION_ID#*=}"
        CIVILIZATION_ID="${CIVILIZATION_ID%%=*}"

        [ -n "${CIV5_CIVILIZATIONS[${CIVILIZATION_ID}=${CIVILIZATION_SCENARIO}]+x}" ] || \
            echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} is defined but it does not exist in scenario ${CIVILIZATION_SCENARIO:-the standard game}. Find it with: ${GAME_ID}[^A-Z].*${CIVILIZATION_ID}<"
    done
}

function log_missing_civ5_civilization() {
    local GAME_ID="${1}"
    local CIVILIZATION_ID="${2}"
    local REASON="${3}"
    local SCENARIO="${4}"

    local FIND_HINT="${GAME_ID}[^A-Z].*${CIVILIZATION_ID}<"

    if [ -n "${SCENARIO}" ]; then
        if [ -n "${REASON}" ]; then
            echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} in scenario ${SCENARIO} is missing but it could potentially be linked to ${REASON}. Find it with: ${FIND_HINT}"
        else
            echo "    > ${GAME_ID}: Civilization ${CIVILIZATION_ID} in scenario ${SCENARIO} is missing. Find it with: ${FIND_HINT}"
        fi

        echo "      <GameId game=\"${GAME_ID}\" scenario=\"${SCENARIO}\">${CIVILIZATION_ID}</GameId>"
        return
    fi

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
    local CIVILIZATION_SCENARIO=''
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
        CIVILIZATION_SCENARIO="${CIVILIZATION_ID#*=}"
        CIVILIZATION_ID="${CIVILIZATION_ID%%=*}"

        if [ -z "${CIVILIZATION_SCENARIO}" ]; then
            [ -n "${CIV5_LINKED_CIVILIZATIONS[${CIVILIZATION_ID}]+x}" ] && continue
        else
            [ -n "${CIV5_SCOPED_LINKED_CIVILIZATIONS[${CIVILIZATION_ID}=${CIVILIZATION_SCENARIO}]+x}" ] && continue
        fi

        CIVILIZATION_NAME=$(echo "${CIVILIZATION_ID#CIVILIZATION_}" | tr '[:upper:]' '[:lower:]')

        if grep -qx "${CIVILIZATION_NAME}" <<< "${LANGUAGE_ID_WORDS}"; then
            log_missing_civ5_civilization "${GAME_ID}" "${CIVILIZATION_ID}" "an existing language with the same name (${CIVILIZATION_NAME})" "${CIVILIZATION_SCENARIO}"
        elif grep -qx "${CIVILIZATION_NAME}" <<< "${UNUSED_LANGUAGE_ID_WORDS}"; then
            log_missing_civ5_civilization "${GAME_ID}" "${CIVILIZATION_ID}" "an existing unused language with the same name (${CIVILIZATION_NAME})" "${CIVILIZATION_SCENARIO}"
        else
            log_missing_civ5_civilization "${GAME_ID}" "${CIVILIZATION_ID}" '' "${CIVILIZATION_SCENARIO}"
        fi
    done
}
