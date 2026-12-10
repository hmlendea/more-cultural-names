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

# Every file under the assets that defines a Civilization_CityNames table for a
# major civilisation, other than scenario rosters. City-state rosters use the
# separate MinorCivilization_CityNames table and are excluded by file name.
function get_civ5_base_roster_files() {
    local ASSETS_DIR="${1}"

    grep -rIl --include='*.xml' 'Civilization_CityNames' "${ASSETS_DIR}" | \
        grep -vi '/scenarios/' | \
        grep -vi 'minorcivilization\|citystate' | \
        sort
}

# Scenario city rosters, as "<scenario id>|<roster file>" rows. The scenario id
# is derived from the scenario directory name by stripping a trailing "Scenario"
# and lowercasing the first character, matching the ids used in the data store.
function get_civ5_scenario_rosters() {
    local ASSETS_DIR="${1}"
    local ROSTER_FILE
    local SCENARIO_DIR
    local SCENARIO_BASE
    local SCENARIO_ID

    while IFS= read -r ROSTER_FILE; do
        SCENARIO_DIR=$(dirname "${ROSTER_FILE}")
        SCENARIO_BASE=$(basename "${SCENARIO_DIR}")

        # The Conquest Deluxe roster sits in a DatabaseUpdates sub-directory, so
        # descend to the scenario directory that actually carries the modinfo.
        if [[ ${SCENARIO_BASE} == 'DatabaseUpdates' ]]; then
            SCENARIO_DIR=$(dirname "${SCENARIO_DIR}")
            SCENARIO_BASE=$(basename "${SCENARIO_DIR}")
        fi

        SCENARIO_ID=$(printf '%s' "${SCENARIO_BASE%Scenario}" | tr -d ' ')
        SCENARIO_ID=$(printf '%s' "${SCENARIO_ID}" | sed 's/^\(.\)\(.*\)$/\l\1\2/')

        echo "${SCENARIO_ID}|${ROSTER_FILE}"
    done < <(grep -rIl --include='*.xml' 'Civilization_CityNames' "${ASSETS_DIR}" | \
                grep -i '/scenarios/' | \
                grep -i 'newmajorcivcities' | \
                sort)
}

# Scenario leader overrides, as "<scenario id>|<leader id>=<civilopedia tag>"
# rows, taken from the scenario's Leaders/Update blocks.
function get_civ5_scenario_civilizations() {
    local ASSETS_DIR="${1}"
    local CIVILIZATION_FILE
    local SCENARIO_DIR
    local SCENARIO_BASE
    local SCENARIO_ID

    while IFS= read -r CIVILIZATION_FILE; do
        SCENARIO_DIR=$(dirname "${CIVILIZATION_FILE}")
        SCENARIO_BASE=$(basename "${SCENARIO_DIR}")
        SCENARIO_ID=$(printf '%s' "${SCENARIO_BASE%Scenario}" | tr -d ' ' | sed 's/^\(.\)\(.*\)$/\l\1\2/')

        xmlstarlet sel -t -m '//Civilizations/Update[Set/CivilopediaTag]' \
            -v 'Where/@Type' -o '|' -v 'Set/CivilopediaTag' -n < "${CIVILIZATION_FILE}" | \
            sed "s/^/${SCENARIO_ID}|/"
    done < <(find "${ASSETS_DIR}" -ipath '*Scenarios*' -iname 'NewCivilizations.xml' | sort)

    while IFS='|' read -r SCENARIO_ID ROSTER_FILE; do
        while IFS='=' read -r CITY_KEY CIVILIZATION_ID; do
            [ -n "${CIVILIZATION_ID}" ] && echo "${SCENARIO_ID}|${CIVILIZATION_ID}|"
        done < <(get_civ5_roster_rows "${ROSTER_FILE}")
    done < <(get_civ5_scenario_rosters "${ASSETS_DIR}")
}

function get_civ5_scenario_leader_overrides() {
    local ASSETS_DIR="${1}"
    local CIVILIZATION_FILE
    local SCENARIO_DIR
    local SCENARIO_BASE
    local SCENARIO_ID

    while IFS= read -r CIVILIZATION_FILE; do
        SCENARIO_DIR=$(dirname "${CIVILIZATION_FILE}")
        SCENARIO_BASE=$(basename "${SCENARIO_DIR}")
        SCENARIO_ID=$(printf '%s' "${SCENARIO_BASE%Scenario}" | tr -d ' ')
        SCENARIO_ID=$(printf '%s' "${SCENARIO_ID}" | sed 's/^\(.\)\(.*\)$/\l\1\2/')

        xmlstarlet sel -t \
            -m '//Leaders/Update[Set/CivilopediaTag]' \
            -v 'Where/@Type' -o '=' -v 'Set/CivilopediaTag' -n < "${CIVILIZATION_FILE}" | \
            grep -v '=$' | \
            sed "s/^/${SCENARIO_ID}|/"
    done < <(find "${ASSETS_DIR}" -ipath '*Scenarios*' -iname 'NewCivilizations.xml' | sort)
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
    local TARGET_DIR="${1}"
    local ASSETS_DIR
    ASSETS_DIR=$(get_civ5_assets_dir)

    [[ -z "${ASSETS_DIR}" ]] && return

    mkdir -p "${TARGET_DIR}/vanilla"

    local ROSTER_FILE=''
    local CITY_KEY=''
    local CIVILIZATION_ID=''
    local BASE_ROWS=()

    while IFS= read -r ROSTER_FILE; do
        while IFS='=' read -r CITY_KEY CIVILIZATION_ID; do
            [ -n "${CITY_KEY}" ] && BASE_ROWS+=("${CITY_KEY}=${CIVILIZATION_ID}")
        done < <(get_civ5_roster_rows "${ROSTER_FILE}")
    done < <(get_civ5_base_roster_files "${ASSETS_DIR}")

    printf '%s\n' "${BASE_ROWS[@]}" | sort -u > "${TARGET_DIR}/vanilla/city_owners.txt"

    local SCENARIO_ID=''
    local SCENARIO_ROWS=()
    while IFS='|' read -r SCENARIO_ID ROSTER_FILE; do
        [ -z "${SCENARIO_ID}" ] && continue

        SCENARIO_ROWS=()
        while IFS='=' read -r CITY_KEY CIVILIZATION_ID; do
            [ -n "${CITY_KEY}" ] && SCENARIO_ROWS+=("${CITY_KEY}=${CIVILIZATION_ID}")
        done < <(get_civ5_roster_rows "${ROSTER_FILE}")

        mkdir -p "${TARGET_DIR}/${SCENARIO_ID}"
        printf '%s\n' "${SCENARIO_ROWS[@]}" | sort -u > "${TARGET_DIR}/${SCENARIO_ID}/city_owners.txt"
    done < <(get_civ5_scenario_rosters "${ASSETS_DIR}")

    find "${TARGET_DIR}" -type f -name '*.txt' -exec chmod 755 {} +
    find "${TARGET_DIR}" -type f -name '*.txt' -exec chown "${USER}:${USER}" {} +
    find "${TARGET_DIR}" -type f -name '*.txt' -exec sed -i 's/\r$//' {} +
}

function update_civ5_civilization_names_files() {
    local TARGET_DIR="${1}"
    local ASSETS_DIR
    ASSETS_DIR=$(get_civ5_assets_dir)

    [[ -z "${ASSETS_DIR}" ]] && return

    mkdir -p "${TARGET_DIR}/vanilla"

    local CIVILIZATION_FILES=()
    local CIVILIZATION_FILE
    while IFS= read -r CIVILIZATION_FILE; do
        CIVILIZATION_FILES+=("${CIVILIZATION_FILE}")
    done < <(find "${ASSETS_DIR}" -iname '*.xml' | sort)

    declare -A LOCALISED_TEXT=()
    declare -A CIVILIZATION_DESCRIPTIONS=()
    declare -A CIVILIZATION_SHORT_DESCRIPTIONS=()
    declare -A CIVILIZATION_LEADERS=()
    declare -A LEADER_DESCRIPTIONS=()
    local DESCRIPTION_KEY=''
    local DISPLAY_VALUE=''
    local CIVILIZATION_ID=''
    local LEADER_ID=''

    while IFS='=' read -r DESCRIPTION_KEY DISPLAY_VALUE; do
        [ -n "${DESCRIPTION_KEY}" ] && LOCALISED_TEXT["${DESCRIPTION_KEY}"]="${DISPLAY_VALUE}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        [[ ${CIVILIZATION_FILE,,} == *'/en_us/'* ]] || continue
        xmlstarlet sel -t -m '//Row[@Tag]' -v '@Tag' -o '=' -v 'Text' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    while IFS='=' read -r CIVILIZATION_ID DESCRIPTION_KEY; do
        [ -n "${CIVILIZATION_ID}" ] && CIVILIZATION_DESCRIPTIONS["${CIVILIZATION_ID}"]="${DESCRIPTION_KEY}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        xmlstarlet sel -t -m '//Civilizations/Row' \
            -v 'Type' -o '=' -v 'Description' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    while IFS='=' read -r CIVILIZATION_ID DESCRIPTION_KEY; do
        [ -n "${CIVILIZATION_ID}" ] && CIVILIZATION_SHORT_DESCRIPTIONS["${CIVILIZATION_ID}"]="${DESCRIPTION_KEY}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        xmlstarlet sel -t -m '//Civilizations/Row' \
            -v 'Type' -o '=' -v 'ShortDescription' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    while IFS='=' read -r CIVILIZATION_ID LEADER_ID; do
        [ -n "${CIVILIZATION_ID}" ] && CIVILIZATION_LEADERS["${CIVILIZATION_ID}"]="${LEADER_ID}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        xmlstarlet sel -t -m '//Civilization_Leaders/Row' \
            -v 'CivilizationType' -o '=' -v 'LeaderheadType' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    while IFS='=' read -r LEADER_ID DESCRIPTION_KEY; do
        [ -n "${LEADER_ID}" ] && LEADER_DESCRIPTIONS["${LEADER_ID}"]="${DESCRIPTION_KEY}"
    done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
        xmlstarlet sel -t -m '//Leaders/Row' \
            -v 'Type' -o '=' -v 'Description' -n < "${CIVILIZATION_FILE}"
    done | sort -u)

    # Base-game rows are split into separate civilisation and leader files.
    local BASE_CIVILIZATION_ROWS=()
    local BASE_LEADER_ROWS=()
    for CIVILIZATION_ID in "${!CIVILIZATION_DESCRIPTIONS[@]}"; do
        DESCRIPTION_KEY="${CIVILIZATION_DESCRIPTIONS[${CIVILIZATION_ID}]}"
        DISPLAY_VALUE="${LOCALISED_TEXT[${DESCRIPTION_KEY}]:-${CIVILIZATION_ID}}"
        LEADER_ID="${CIVILIZATION_LEADERS[${CIVILIZATION_ID}]:-}"
        BASE_CIVILIZATION_ROWS+=("${CIVILIZATION_ID}=${DISPLAY_VALUE}")
        BASE_LEADER_ROWS+=("${CIVILIZATION_ID}=${LOCALISED_TEXT[${LEADER_DESCRIPTIONS[${LEADER_ID}]:-}]:-}")
    done
    printf '%s\n' "${BASE_CIVILIZATION_ROWS[@]}" | sort -u > "${TARGET_DIR}/vanilla/civilisations.txt"
    printf '%s\n' "${BASE_LEADER_ROWS[@]}" | sort -u > "${TARGET_DIR}/vanilla/leaders.txt"

    # Per-scenario rows: the scenario's leader-overridden civilisations, with the
    # leader resolved from the scenario's CivilopediaTag column.
    local SCENARIO_ID=''
    local OVERRIDE_LINE=''
    local OVERRIDE_PAIR=''
    local OVERRIDE_LEADER=''
    local OVERRIDE_TAG=''
    local OVERRIDE_CIVILIZATION=''
    local OVERRIDE_NAME=''
    local CANDIDATE_KEY=''
    declare -A SCENARIO_ROWS=()

    while IFS= read -r OVERRIDE_LINE; do
        SCENARIO_ID="${OVERRIDE_LINE%%|*}"
        OVERRIDE_PAIR="${OVERRIDE_LINE#*|}"
        OVERRIDE_LEADER="${OVERRIDE_PAIR%%=*}"
        OVERRIDE_TAG="${OVERRIDE_PAIR#*=}"

        [ -z "${SCENARIO_ID}" ] && continue
        [ -z "${OVERRIDE_LEADER}" ] && continue
        [ -z "${OVERRIDE_TAG}" ] && continue

        OVERRIDE_CIVILIZATION=''
        for CANDIDATE_KEY in "${!CIVILIZATION_LEADERS[@]}"; do
            if [ "${CIVILIZATION_LEADERS[${CANDIDATE_KEY}]}" = "${OVERRIDE_LEADER}" ]; then
                OVERRIDE_CIVILIZATION="${CANDIDATE_KEY}"
                break
            fi
        done

        [ -z "${OVERRIDE_CIVILIZATION}" ] && continue

        OVERRIDE_NAME=''
            for CANDIDATE_KEY in "${OVERRIDE_TAG}_SHORT_DESC" "${OVERRIDE_TAG}_NAME" "${OVERRIDE_TAG}" \
                             "${OVERRIDE_TAG}_DESC"; do
            DISPLAY_VALUE="${LOCALISED_TEXT[${CANDIDATE_KEY}]:-}"
            [[ ${#DISPLAY_VALUE} -gt 60 ]] && DISPLAY_VALUE=''
            if [ -n "${DISPLAY_VALUE}" ]; then
                OVERRIDE_NAME="${DISPLAY_VALUE}"
                break
            fi
        done

        [ -z "${OVERRIDE_NAME}" ] && continue

        DESCRIPTION_KEY="${CIVILIZATION_DESCRIPTIONS[${OVERRIDE_CIVILIZATION}]:-}"
        DISPLAY_VALUE="${LOCALISED_TEXT[${DESCRIPTION_KEY}]:-${OVERRIDE_CIVILIZATION}}"

        SCENARIO_ROWS["${SCENARIO_ID}"]+="${OVERRIDE_CIVILIZATION}=${DISPLAY_VALUE}=${OVERRIDE_NAME}"$'\n'
    done < <(get_civ5_scenario_leader_overrides "${ASSETS_DIR}")

    # Write one names file for every discovered scenario, including scenarios
    # whose leaders use the base-game leader name unchanged.
    local SCENARIO_FILE=''
    local SCENARIO_CIVILIZATION_ID=''
    local SCENARIO_ROWS_TEXT=''
    local SCENARIO_LEADER_NAME=''
    local SCENARIO_DISPLAY_NAME=''
    while IFS='|' read -r SCENARIO_ID SCENARIO_FILE; do
        [ -z "${SCENARIO_ID}" ] && continue
        mkdir -p "${TARGET_DIR}/${SCENARIO_ID}"
        : > "${TARGET_DIR}/${SCENARIO_ID}/civilisations.txt"
        : > "${TARGET_DIR}/${SCENARIO_ID}/leaders.txt"

        declare -A SCENARIO_CIVILIZATION_DESCRIPTIONS=()
        local SCENARIO_DIR=''
        local SCENARIO_TEXT_PREFIX=''
        local SCENARIO_TEXT_SQL=''
        local SCENARIO_NEW_CIVILIZATIONS_FILE
        SCENARIO_DIR=$(dirname "${SCENARIO_FILE}")
        SCENARIO_NEW_CIVILIZATIONS_FILE=$(find "${SCENARIO_DIR}" -name 'NewCivilizations.xml' -print -quit)
        if [ -f "${SCENARIO_NEW_CIVILIZATIONS_FILE}" ]; then
            while IFS='=' read -r OVERRIDE_CIVILIZATION OVERRIDE_DESCRIPTION; do
                [ -n "${CIVILIZATION_DESCRIPTIONS[${OVERRIDE_CIVILIZATION}]+x}" ] || continue
                SCENARIO_CIVILIZATION_DESCRIPTIONS["${OVERRIDE_CIVILIZATION}"]="${OVERRIDE_DESCRIPTION}"
            done < <(xmlstarlet sel -t -m '//Update[Set/CivilopediaTag]' \
                -v 'Where/@Type' -o '=' -v 'Set/CivilopediaTag' -n < "${SCENARIO_NEW_CIVILIZATIONS_FILE}")
        fi
        # Scenario text rows are rewritten at runtime by the scenario's
        # ScenarioText.sql, which strips its declared prefix, so a scenario
        # overrides a base-game localisation key by prefixing it. The prefix is
        # read from that SQL file and used to index the scenario's own rows
        # under the resulting key, so a civilisation's ShortDescription can be
        # resolved to its scenario name.
        declare -A SCENARIO_LOCALISED_TEXT=()
        SCENARIO_TEXT_PREFIX=''
        SCENARIO_TEXT_SQL=$(find "${SCENARIO_DIR}" -maxdepth 2 -name 'ScenarioText.sql' -print -quit 2>/dev/null || true)
        if [ -f "${SCENARIO_TEXT_SQL}" ]; then
            SCENARIO_TEXT_PREFIX=$(grep -oP "Replace\(Tag, '\K[^']+" "${SCENARIO_TEXT_SQL}" | head -n 1)
        fi
        if [ -n "${SCENARIO_TEXT_PREFIX}" ]; then
            local SCENARIO_REWRITTEN_TAG=''
            while IFS='=' read -r SCENARIO_TAG SCENARIO_TEXT; do
                [ -n "${SCENARIO_TAG}" ] || continue
                SCENARIO_REWRITTEN_TAG="${SCENARIO_TAG#${SCENARIO_TEXT_PREFIX}}"
                SCENARIO_LOCALISED_TEXT["TXT_KEY_${SCENARIO_REWRITTEN_TAG}"]="${SCENARIO_TEXT}"
            done < <(for CIVILIZATION_FILE in "${CIVILIZATION_FILES[@]}"; do
                [[ ${CIVILIZATION_FILE,,} == *'/en_us/'* || ${CIVILIZATION_FILE,,} == *'/en_us'*/* ]] || continue
                xmlstarlet sel -t -m "//Row[starts-with(@Tag, '${SCENARIO_TEXT_PREFIX}')]" -v '@Tag' -o '=' -v 'Text' -n < "${CIVILIZATION_FILE}"
            done)
        fi

        # Civilisation ids this scenario touches, collecting the CivilopediaTag
        # override where the scenario provides one; the roster-only rows are
        # visited first so a tag-bearing override always wins.
        declare -A SCENARIO_CIVILIZATION_IDS=()
        while IFS='|' read -r SCENARIO_CIVILIZATION_ID_FROM_ROSTER SCENARIO_CIVILIZATION_TAG; do
            [ -n "${SCENARIO_CIVILIZATION_ID_FROM_ROSTER}" ] || continue
            if [ -z "${SCENARIO_CIVILIZATION_IDS[${SCENARIO_CIVILIZATION_ID_FROM_ROSTER}]+x}" ] || [ -n "${SCENARIO_CIVILIZATION_TAG}" ]; then
                SCENARIO_CIVILIZATION_IDS["${SCENARIO_CIVILIZATION_ID_FROM_ROSTER}"]="${SCENARIO_CIVILIZATION_TAG}"
            fi
        done < <(get_civ5_scenario_civilizations "${ASSETS_DIR}" | \
                    awk -F'|' -v SCENARIO="${SCENARIO_ID}" '$1 == SCENARIO { print $2 "|" $3 }' | \
                    sort -t'|' -k1,1 -k2,2)

        for SCENARIO_CIVILIZATION_ID in "${!SCENARIO_CIVILIZATION_IDS[@]}"; do
            SCENARIO_CIVILIZATION_TAG="${SCENARIO_CIVILIZATION_IDS[${SCENARIO_CIVILIZATION_ID}]}"
            DESCRIPTION_KEY="${SCENARIO_CIVILIZATION_DESCRIPTIONS[${SCENARIO_CIVILIZATION_ID}]:-${CIVILIZATION_DESCRIPTIONS[${SCENARIO_CIVILIZATION_ID}]:-}}"
            SCENARIO_DISPLAY_NAME=''
            SCENARIO_CIVILIZATION_SUFFIX="${SCENARIO_CIVILIZATION_ID#CIVILIZATION_}"
            for CANDIDATE_KEY in \
                "${SCENARIO_TEXT_PREFIX}CIV_${SCENARIO_CIVILIZATION_SUFFIX}_SHORT_DESC" \
                "${SCENARIO_TEXT_PREFIX}CIV_${SCENARIO_CIVILIZATION_SUFFIX}_DESC" \
                "${SCENARIO_CIVILIZATION_TAG}_SHORT_DESC" "${SCENARIO_CIVILIZATION_TAG}_DESC" \
                "${SCENARIO_CIVILIZATION_TAG}" "${DESCRIPTION_KEY}_SHORT_DESC" "${DESCRIPTION_KEY}" \
                "${CIVILIZATION_SHORT_DESCRIPTIONS[${SCENARIO_CIVILIZATION_ID}]:-}"; do
                [ -n "${CANDIDATE_KEY}" ] || continue
                SCENARIO_DISPLAY_NAME="${LOCALISED_TEXT[${CANDIDATE_KEY}]:-}"
                [[ ${#SCENARIO_DISPLAY_NAME} -gt 60 ]] && SCENARIO_DISPLAY_NAME=''
                [ -n "${SCENARIO_DISPLAY_NAME}" ] && break
            done

            # A scenario-rewritten ShortDescription wins over the base name.
            SCENARIO_SHORT_DESCRIPTION_KEY="${CIVILIZATION_SHORT_DESCRIPTIONS[${SCENARIO_CIVILIZATION_ID}]:-}"
            if [ -n "${SCENARIO_SHORT_DESCRIPTION_KEY}" ] && [ -n "${SCENARIO_LOCALISED_TEXT[${SCENARIO_SHORT_DESCRIPTION_KEY}]+x}" ]; then
                SCENARIO_DISPLAY_NAME="${SCENARIO_LOCALISED_TEXT[${SCENARIO_SHORT_DESCRIPTION_KEY}]}"
            fi

            [ -n "${SCENARIO_DISPLAY_NAME}" ] || SCENARIO_DISPLAY_NAME="${SCENARIO_CIVILIZATION_ID}"
            LEADER_ID="${CIVILIZATION_LEADERS[${SCENARIO_CIVILIZATION_ID}]:-}"
            SCENARIO_LEADER_NAME="${LOCALISED_TEXT[${LEADER_DESCRIPTIONS[${LEADER_ID}]:-}]:-}"

            SCENARIO_ROWS_TEXT="${SCENARIO_ROWS[${SCENARIO_ID}]:-}"
            while IFS='=' read -r OVERRIDE_CIVILIZATION _ OVERRIDE_LEADER; do
                if [ "${OVERRIDE_CIVILIZATION}" = "${SCENARIO_CIVILIZATION_ID}" ] && [ -n "${OVERRIDE_LEADER}" ]; then
                    SCENARIO_LEADER_NAME="${OVERRIDE_LEADER}"
                fi
            done <<< "${SCENARIO_ROWS_TEXT}"

            echo "${SCENARIO_CIVILIZATION_ID}=${SCENARIO_DISPLAY_NAME}" \
                >> "${TARGET_DIR}/${SCENARIO_ID}/civilisations.txt"
            echo "${SCENARIO_CIVILIZATION_ID}=${SCENARIO_LEADER_NAME}" \
                >> "${TARGET_DIR}/${SCENARIO_ID}/leaders.txt"
        done

        sort -u -o "${TARGET_DIR}/${SCENARIO_ID}/civilisations.txt" \
            "${TARGET_DIR}/${SCENARIO_ID}/civilisations.txt"
        sort -u -o "${TARGET_DIR}/${SCENARIO_ID}/leaders.txt" \
            "${TARGET_DIR}/${SCENARIO_ID}/leaders.txt"
    done < <(get_civ5_scenario_rosters "${ASSETS_DIR}")

    find "${TARGET_DIR}" -type f -name '*.txt' -exec chmod 755 {} +
    find "${TARGET_DIR}" -type f -name '*.txt' -exec chown "${USER}:${USER}" {} +
    find "${TARGET_DIR}" -type f -name '*.txt' -exec sed -i 's/\r$//' {} +
}

function update_civ5_files() {
    local TARGET_DIR="${VANILLA_FILES_DIR}/Civ5"

    mkdir -p "${TARGET_DIR}/vanilla"
    find "${TARGET_DIR}" -maxdepth 1 -type f -name '*.txt' -delete

    update_civ5_city_names_file "${TARGET_DIR}/vanilla/city_names.txt"
    update_civ5_city_owners_file "${TARGET_DIR}"
    update_civ5_civilization_names_files "${TARGET_DIR}"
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

update_civ5_files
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
