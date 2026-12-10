#!/bin/bash
source 'scripts/common/paths.sh'
source "${SCRIPTS_COMMON_DIR}/utils.sh"
source "${SCRIPTS_COMMON_DIR}/name_normalisation.sh"
source "${SCRIPTS_COMMON_DIR}/parser.sh"
source "${SCRIPTS_COMMON_GAMES_DIR}/civ5.sh"
source "${SCRIPTS_COMMON_GAMES_DIR}/eu5.sh"
source "${SCRIPTS_COMMON_GAMES_DIR}/hoi4.sh"
source "${SCRIPTS_COMMON_GAMES_DIR}/ir.sh"
source "${SCRIPTS_COMMON_GAMES_DIR}/vic3.sh"

LANGUAGE_IDS=$(xmlstarlet sel -t -m "//Language" -v "Id" -n "${LANGUAGES_FILE}" | sort -u)
UNLINKED_LANGUAGE_IDS=$(xmlstarlet sel -t -m "//Language[not(GameIds/GameId)]" -v "Id" -n "${LANGUAGES_FILE}" | sort -u)
REFERENCED_LANGUAGE_IDS=$(xmlstarlet sel -t -m "//Name" -v "@language" -n "${LOCATIONS_FILE}" | sort -u)
FALLBACK_LANGUAGE_IDS=$(xmlstarlet sel -t -m "//Language/FallbackLanguages/LanguageId" -v "." -n "${LANGUAGES_FILE}" | sort -u)

LOCATION_IDS=$(xmlstarlet sel -t -m "//LocationEntity" -v "Id" -n "${LOCATIONS_FILE}" | sort -u)
UNLINKED_LOCATION_IDS=$(xmlstarlet sel -t -m "//LocationEntity[not(GameIds/GameId)]" -v "Id" -n "${LOCATIONS_FILE}" | sort -u)
UNUSED_LOCATION_IDS=$(xmlstarlet sel -t -m "//LocationEntity" -v "Id" -n "${UNUSED_LOCATIONS_FILE}" | sort -u)
FALLBACK_LOCATION_IDS=$(xmlstarlet sel -t -m "//FallbackLocations/LocationId" -v "." -n "${LOCATIONS_FILE}" | sort -u)

LANGUAGES_FILE_CONTENT=$(cat "${LANGUAGES_FILE}")

GAME_IDS_CK="$(xmlstarlet sel -t -m "//GameId[starts-with(@game, 'CK')]" -v "." -n "${LOCATIONS_FILE}" | sort -u)"
NAME_VALUES="$(xmlstarlet sel -t -m "//Name" -v "@value" -n "${LOCATIONS_FILE}" | sort -u)"
DEFAULT_NAME_VALUES="$(grep "<GameId game=" "${LOCATIONS_FILE}" | sed 's/.*<\!-- \(.*\) -->$/\1/g' | sort -u)"

# ---------------------------------------------------------------------------
# O(1) lookup maps — built ONCE, single pipeline per map (no per-line subshells).
# Keys are lowercased with separators stripped, mirroring the original sed/grep
# normalisation exactly so results are bit-for-bit identical.
# ---------------------------------------------------------------------------
declare -A LOC_MAP=()              # normalised Id  -> 1   (locations.xml)
declare -A UNUSED_LOC_MAP=()       # normalised Id  -> 1   (unused-data/locations.xml)
declare -A CK_ID_MAP=()            # normalised GameId -> 1   (CK games in locations.xml)
declare -A VAL_NAME_MAP=()         # localisation value -> 1  (locations.xml @value)
declare -A DEF_NAME_MAP=()         # default-name comment -> 1   (GameId comments)

while IFS= read -r ID; do
    ID="${ID//[_-]/}"
    ID="${ID,,}"
    [ -n "${ID}" ] && LOC_MAP["${ID}"]=1
done < <(printf '%s\n' "${LOCATION_IDS}")
while IFS= read -r ID; do
    ID="${ID//[_-]/}"
    ID="${ID,,}"
    [ -n "${ID}" ] && UNUSED_LOC_MAP["${ID}"]=1
done < <(printf '%s\n' "${UNUSED_LOCATION_IDS}")
while IFS= read -r ID; do
    ID="${ID:2}"
    ID="${ID//[_-]/}"
    ID="${ID,,}"
    [ -n "${ID}" ] && CK_ID_MAP["${ID}"]=1
done < <(printf '%s\n' "${GAME_IDS_CK}")
while IFS= read -r V; do
    [ -n "${V}" ] && VAL_NAME_MAP["${V}"]=1
done < <(printf '%s\n' "${NAME_VALUES}")
while IFS= read -r V; do
    [ -n "${V}" ] && DEF_NAME_MAP["${V}"]=1
done < <(printf '%s\n' "${DEFAULT_NAME_VALUES}")

function getGameIds() {
    local GAME="${1}"

    grep "GameId game=\"${GAME}\"" "${LOCATIONS_FILE}" | \
        sed 's/[^>]*>\([^<]*\).*/\1/g' | \
        sort
}

EXCLUDED_LANDED_TITLE_PREFIXES=(
    'd_laamp_'
    'd_cd_'
    'd_et_'
    'k_minister_'
    'k_mm_'
    'd_siro_map_'
    'd_map_'
    'c_nf_'
    'd_nf_'
)

function isExcludedLandedTitle() {
    local LANDED_TITLE_ID="${1}"

    for PREFIX in "${EXCLUDED_LANDED_TITLE_PREFIXES[@]}"; do
        [[ ${LANDED_TITLE_ID} == ${PREFIX}* ]] && return 0
    done

    return 1
}

function checkForSurplusCk3LanguageLinks() {
    local GAME="${1}" && shift

    for CULTURE_ID in $(diff \
                        <( \
                            grep "GameId game=\"${GAME}\"" "${LANGUAGES_FILE}" | \
                            sed 's/[^>]*>\([^<]*\).*/\1/g' | \
                            sort -u \
                        ) <( \
                            find "${@}" -maxdepth 1 -name "*.txt" -exec cat {} + | \
                            grep -P '^\s*name_list\s*=' | \
                            awk -F"=" '{print $2}' | \
                            sed 's/\s//g' | \
                            sed 's/#.*//g' | \
                            sed 's/^name_list_//g' | \
                            sort -u \
                        ) | \
                        grep "^<" | sed 's/^< //g'); do
        echo "    > ${GAME}: ${CULTURE_ID} culture is defined but it does not exist"
    done
}

function checkForMismatchingCkLanguageLinks() {
    local GAME="${1}" && shift
    local NO_DIRECTORY_EXISTS=true

    for CULTURES_DIR in "${@}"; do
        [ -f "${CULTURES_DIR}" ] && NO_DIRECTORY_EXISTS=false
        break
    done

    ${NO_DIRECTORY_EXISTS} && return

    [ -n "${3}" ] && INHERITS_FROM_VANILLA=${3}

    if [[ ${GAME} == CK3* ]]; then
        checkForSurplusCk3LanguageLinks "${GAME}" "${@}"
    fi
}

function checkForMissingCkLocationLinks() {
    local GAME_ID="${1}" && shift
    local VANILLA_LANDED_TITLES="${1}" && shift

    # Replicate `tac "${@}" | grep "^ *ID:" | head -n 1 | sed ...` with an exact,
    # globally-last-match associative map built in ONE pass over all localisation
    # files (titles are inserted in file order; a later definition overwrites a
    # previous one, matching `tac ... | head -n 1`).
    local -A NAME_MAP=()
    local LINE
    if [ "${#@}" -gt 0 ]; then
        while IFS= read -r LINE; do
            if [[ ${LINE} =~ ^[[:space:]]*([^:]+):[0-9]+[[:space:]]*\"([^\"]*)\" ]]; then
                NAME_MAP["${BASH_REMATCH[1]}"]="${BASH_REMATCH[2]}"
            fi
        done < <(cat "${@}")
    fi

    for LANDED_TITLE_ID in $(diff \
                    <(getGameIds "${GAME_ID}") \
                    <( \
                        cat "${VANILLA_LANDED_TITLES}" | \
                        if file "${VANILLA_LANDED_TITLES}" | grep -q 'Non-ISO\|ISO-8859'; then
                            iconv -f WINDOWS-1252 -t UTF-8 2> /dev/null
                        else
                            cat
                        fi | \
                        grep -i "^\s*[hekdcb]_.*=" | \
                        awk -F"=" '{print $1}' | \
                        sed 's/[^a-zA-Z0-9_\-]//g' | \
                        sort -u \
                    ) | \
                    grep "^>" | sed 's/^> //g'); do

        [[ ${LANDED_TITLE_ID} =~ _color$ ]] && continue
        isExcludedLandedTitle "${LANDED_TITLE_ID}" && continue

        LOCATION_ID_FOR_SEARCH=$(locationIdToSearcheableId "${LANDED_TITLE_ID}" | tr '[:upper:]' '[:lower:]')
        LOCATION_DEFAULT_NAME=${NAME_MAP[${LANDED_TITLE_ID}]:-}

        if [[ -n "${LOC_MAP[${LOCATION_ID_FOR_SEARCH}]+x}" ]]; then
            echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but location \"${LOCATION_ID_FOR_SEARCH}\" exists)"
        elif [[ -n "${UNUSED_LOC_MAP[${LOCATION_ID_FOR_SEARCH}]+x}" ]]; then
            echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but unused location \"${LOCATION_ID_FOR_SEARCH}\" exists)"
        elif [[ -n "${CK_ID_MAP[${LOCATION_ID_FOR_SEARCH}]+x}" ]]; then
            echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but location \"${LOCATION_ID_FOR_SEARCH}\" exists)"
        elif [ -n "${LOCATION_DEFAULT_NAME}" ]; then
            LOCATION_ID=$(nameToLocationId "${LOCATION_DEFAULT_NAME}")
            LOCATION_ID_FOR_SEARCH=$(locationIdToSearcheableId "${LOCATION_ID}" | tr '[:upper:]' '[:lower:]')

            if [[ -n "${LOC_MAP[${LOCATION_ID_FOR_SEARCH}]+x}" ]]; then
                echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but location \"${LOCATION_ID_FOR_SEARCH}\" exists)"
            elif [[ -n "${UNUSED_LOC_MAP[${LOCATION_ID_FOR_SEARCH}]+x}" ]]; then
                echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but unused location \"${LOCATION_ID_FOR_SEARCH}\" exists)"
            elif [[ -n "${CK_ID_MAP[${LOCATION_ID_FOR_SEARCH}]+x}" ]]; then
                echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but location \"${LOCATION_ID_FOR_SEARCH}\" exists)"
            elif [[ -n "${VAL_NAME_MAP[${LOCATION_DEFAULT_NAME}]+x}" ]]; then
                echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but a location with the \"${LOCATION_DEFAULT_NAME}\" name exists)"
            elif [[ -n "${DEF_NAME_MAP[${LOCATION_DEFAULT_NAME}]+x}" ]]; then
                echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing (but a location with the \"${LOCATION_DEFAULT_NAME}\" default name exists)"
            else
                echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} (${LOCATION_DEFAULT_NAME}) is missing"
            fi
        else
            echo "    > 2 ${GAME_ID}: ${LANDED_TITLE_ID} is missing"
        fi
    done
}

function checkForSurplusCkLocationLinks() {
    local GAME_ID="${1}"
    local VANILLA_LANDED_TITLES="${2}"

    for LANDED_TITLE_ID in $(diff \
                        <( \
                            grep "GameId game=\"${GAME_ID}\"" "${LOCATIONS_FILE}" | \
                            sed 's/[^>]*>\([^<]*\).*/\1/g' | \
                            sort -u \
                        ) <( \
                            cat "${VANILLA_LANDED_TITLES}" | \
                            if file "${VANILLA_LANDED_TITLES}" | grep -q 'Non-ISO\|ISO-8859'; then
                                iconv -f WINDOWS-1252 -t UTF-8 2> /dev/null
                            else
                                cat
                            fi | \
                            grep -i "^\s*[hekdcb]_.*=" | \
                            awk -F"=" '{print $1}' | \
                            sed 's/[^a-zA-Z0-9_\-]//g' | \
                            sort -u \
                        ) | \
                        grep "^<" | sed 's/^< //g'); do
        echo "    > ${GAME_ID}: ${LANDED_TITLE_ID} is defined but it does not exist. Find it with ${GAME_ID}\"[^>]*>${LANDED_TITLE_ID}<"
    done
}

function checkForMissingVic3LanguageLinks() {
    local GAME_ID="${1}"
    local VIC3_CULTURES_DIR="${Vic3_CULTURES_DIR}"

    [ ! -d "${VIC3_CULTURES_DIR}" ] && return

    for CULTURE_ID in $(diff \
                        <( \
                            grep "GameId game=\"${GAME_ID}\"" "${LANGUAGES_FILE}" |
                            sed 's/.*>\([^<]*\)<\/GameId.*/\1/g' |
                            sort -u \
                        ) <( \
                            grep -h -oP '^[a-z_]+\s*=\s*\{\s*$' "${VIC3_CULTURES_DIR}"/*.txt | \
                            sed 's/\s*=\s*{//' | \
                            sort -u \
                        ) | \
                        grep "^>" | sed 's/^> //g'); do
        if grep -q "<!-- ${CULTURE_ID} -->" "${LANGUAGES_FILE}"; then
            echo "    > ${GAME_ID}: Language ${CULTURE_ID} is missing (but another GameId \"${CULTURE_ID}\" exists)"
            echo "      <GameId game=\"${GAME_ID}\">${CULTURE_ID}</GameId>"
        else
            echo "    > ${GAME_ID}: Language ${CULTURE_ID} is missing"
            echo "      <GameId game=\"${GAME_ID}\">${CULTURE_ID}</GameId>"
        fi
    done
}

function checkForMismatchingLanguageLinks() {
    local GAME_ID="${1}" && shift

    if [[ ${GAME_ID} == CK3* ]]; then
        checkForMismatchingCkLanguageLinks "${GAME_ID}" "${@}"
    elif [[ ${GAME_ID} == Vic3* ]]; then
        checkForMissingVic3LanguageLinks "${GAME_ID}"
    fi
}
function checkForMismatchingLocationLinks() {
    local GAME_ID="${1}" && shift
    local VANILLA_FILE="${1}" && shift

    [[ ${GAME_ID} != HOI4* ]] && [[ ${GAME_ID} != Vic3* ]] && [ ! -f "${VANILLA_FILE}" ] && return

    if [[ ${GAME_ID} == CK* ]]; then
        if [[ "${GAME_ID}" != 'CK3CE' ]]; then
            checkForMissingCkLocationLinks "${GAME_ID}" "${VANILLA_FILE}" "${@}"
        fi

        checkForSurplusCkLocationLinks "${GAME_ID}" "${VANILLA_FILE}"
    elif [[ ${GAME_ID} == IR* ]]; then
        #checkForMissingIrLocationLinks "${GAME_ID}" "${VANILLA_FILE}"
        checkForSurplusIrLocationLinks "${GAME_ID}" "${VANILLA_FILE}"
    fi
}

function validate_links() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR=$(get_variable "${GAME_ID}_LOCALISATIONS_DIR")

    if [[ ${GAME_ID} == Civ5* ]]; then
        list_missing_civ5_cities "${GAME_ID}"
        list_surplus_civ5_cities "${GAME_ID}"
        list_missing_civ5_civilizations "${GAME_ID}"
        list_surplus_civ5_civilizations "${GAME_ID}"
        checkDefaultCiv5LocationLocalisations "${GAME_ID}"
        checkDefaultCiv5LanguageLocalisations "${GAME_ID}"
    elif [[ ${GAME_ID} == EU5* ]]; then
        #list_missing_eu5_locations "${GAME_ID}"
        #list_missing_eu5_provinces "${GAME_ID}"
        list_surplus_eu5_locations "${GAME_ID}"
        list_surplus_eu5_provinces "${GAME_ID}"
        list_surplus_eu5_languages "${GAME_ID}"
        #list_missing_eu5_languages "${GAME_ID}"
        list_mismatching_eu5_localisations "${GAME_ID}"
    elif [[ ${GAME_ID} == HOI4* ]]; then
        #checkForMissingHoi4LocationLinks "${GAME_ID}"
        checkForSurplusHoi4LocationLinks "${GAME_ID}"
        validateHoi4Parentage "${GAME_ID}"
        checkDefaultHoi4Localisations "${GAME_ID}" "${LOCALISATIONS_DIR}"
    elif [[ ${GAME_ID} == IR* ]]; then
        #list_missing_ir_provinces "${GAME_ID}"
        list_surplus_ir_provinces "${GAME_ID}"
        list_mismatching_ir_localisations "${GAME_ID}"
    elif [[ ${GAME_ID} == Vic3* ]]; then
        #list_missing_vic3_hubs "${GAME_ID}"
        #list_missing_vic3_states "${GAME_ID}"
        list_surplus_vic3_hubs "${GAME_ID}"
        list_surplus_vic3_states "${GAME_ID}"
        list_mismatching_vic3_cultures "${GAME_ID}"
        checkDefaultVic3Localisations "${GAME_ID}" "${LOCALISATIONS_DIR}"
    fi
}

function checkDefaultCk2Localisations() {
    local GAME_ID="${1}" && shift

    [ ! -f "${1}" ] && return

    for GAMEID_DEFINITION in $(diff \
                        <( \
                            grep "GameId game=\"${GAME_ID}\"" "${LOCATIONS_FILE}" | \
                            sed 's/ defaultLanguage=\"[^\"]*\"//g' | \
                            sed 's/^ *//g' |
                            sort
                        ) <( \
                            awk -F= 'NR==FNR{a[$0]; next} $1 in a' \
                                <(getGameIds "${GAME_ID}") \
                                <( \
                                    tac "${@}" | \
                                    grep -a "^[ekdb]_" | \
                                    grep -a -v ".*_adj_.*" | \
                                    awk -F";" '!seen[$1]++' | \
                                    awk -F";" '{print $1"="$2}' | \
                                    sed -e 's/\s*=\s*/=/g' -e 's/ *$//g' | \
                                    iconv -f WINDOWS-1252 -t UTF-8 2> /dev/null
                                ) | \
                            awk -F"=" '{print "<GameId game=\"'${GAME_ID}'\">"$1"</GameId> <!-- "$2" -->"}' | \
                            sort -u \
                        ) | \
                        grep "^>" | sed 's/^> //g' | sed 's/ /@/g'); do
        GAMEID_TITLE_ID=$(sed 's/.*>\([^<]*\)<\/GameId>.*/\1/g' <<< "${GAMEID_DEFINITION}")
        isExcludedLandedTitle "${GAMEID_TITLE_ID}" && continue

        echo "Wrong default localisation! Correct one is: ${GAMEID_DEFINITION}" | sed 's/@/ /g'
    done
}

function checkDefaultCk3Localisations() {
    local GAME_ID="${1}" && shift

    [ ! -f "${1}" ] && return

    for GAMEID_DEFINITION in $(diff \
                        <( \
                            grep "GameId game=\"${GAME_ID}\"" "${LOCATIONS_FILE}" | \
                            sed 's/ defaultLanguage=\"[^\"]*\"//g' | \
                            sed 's/^ *//g' |
                            sort
                        ) <( \
                            awk -F= 'NR==FNR{a[$0]; next} $1 in a' \
                                <(getGameIds "${GAME_ID}") \
                                <( \
                                    tac "${@}" | \
                                    grep -a "^ *[hekdcb]_" | \
                                    grep -v "_adj:" | \
                                    sed 's/^ *\([^:]*\):[0-9]* *\"\([^\"]*\).*/\1=\2/g' | \
                                    awk -F"=" '!seen[$1]++' | \
                                    sed -e 's/= */=/g' -e 's/ *$//g'
                                ) | \
                            awk -F"=" '{print "<GameId game=\"'${GAME_ID}'\">"$1"</GameId> <!-- "$2" -->"}' | \
                            sort -u \
                        ) | \
                        grep "^>" | sed 's/^> //g' | sed 's/ /@/g'); do
        GAMEID_TITLE_ID=$(sed 's/.*>\([^<]*\)<\/GameId>.*/\1/g' <<< "${GAMEID_DEFINITION}")
        isExcludedLandedTitle "${GAMEID_TITLE_ID}" && continue

        echo "Wrong default localisation! Correct one is: ${GAMEID_DEFINITION}" | sed 's/@/ /g'
    done
}

# ---------------------------------------------------------------------------
# HOI4 localisation name caches — built ONCE per localisation directory.
# Mirrors getHoi4CityName / getHoi4StateName exactly: searches every *.yml in
# ${DIR}, then falls back to the vanilla English state_names / victory_points
# files if the entry is missing from the mod directory. The cache holds a single
# directory at a time and reloads when it changes, so one game's values never
# leak into another game's while still avoiding repeated scans of shared dirs.
# ---------------------------------------------------------------------------
declare -A HOI4_STATE_NAME=()
declare -A HOI4_CITY_NAME=()
HOI4_MAPS_DIR=""

function load_hoi4_maps() {
    local DIR="${1}"

    # Cache holds exactly one directory at a time; reload when it changes.
    # Mirrors getHoi4CityName / getHoi4StateName, which recompute per call, so
    # one game's values never leak into another game's.
    [ "${HOI4_MAPS_DIR}" = "${DIR}" ] && return
    HOI4_MAPS_DIR="${DIR}"

    HOI4_STATE_NAME=()
    HOI4_CITY_NAME=()

    [ ! -d "${DIR}" ] && return

    # Single awk pass over every *.yml in ${DIR} extracting both STATE_ and
    # VICTORY_POINTS_ entries (first definition wins, matching the per-key
    # `${arr[key]+x}` guard the loop used). Values keep everything up to the
    # first `"` or literal backslash, exactly like the original sed [^\"].
    while IFS=$'\t' read -r KIND KEY VALUE; do
        if [ "${KIND}" = S ]; then
            [ -z "${HOI4_STATE_NAME[${KEY}]+x}" ] && HOI4_STATE_NAME[${KEY}]="${VALUE}"
        else
            [ -z "${HOI4_CITY_NAME[${KEY}]+x}" ] && HOI4_CITY_NAME[${KEY}]="${VALUE}"
        fi
    done < <(find "${DIR}" -name '*.yml' -exec cat {} + 2>/dev/null | \
        awk '
            match($0, /^[ \t]*STATE_([0-9]+):[0-9]*[ \t]*"([^"\\]*)/, m) {
                print "S\tSTATE_" m[1] "\t" m[2]
            }
            match($0, /^[ \t]*VICTORY_POINTS_([0-9]+):[0-9]*[ \t]*"([^"\\]*)/, m) {
                print "C\t" m[1] "\t" m[2]
            }')

    # Fall back to the vanilla English directory for missing entries
    if [ "${DIR}" != "${HOI4_LOCALISATIONS_DIR}" ] && [ -d "${HOI4_LOCALISATIONS_DIR}" ]; then
        while IFS=$'\t' read -r KIND KEY VALUE; do
            if [ "${KIND}" = S ]; then
                [ -z "${HOI4_STATE_NAME[${KEY}]+x}" ] && HOI4_STATE_NAME[${KEY}]="${VALUE}"
            else
                [ -z "${HOI4_CITY_NAME[${KEY}]+x}" ] && HOI4_CITY_NAME[${KEY}]="${VALUE}"
            fi
        done < <(find "${HOI4_LOCALISATIONS_DIR}" -name '*.yml' -exec cat {} + 2>/dev/null | \
            awk '
                match($0, /^[ \t]*STATE_([0-9]+):[0-9]*[ \t]*"([^"\\]*)/, m) {
                    print "S\tSTATE_" m[1] "\t" m[2]
                }
                match($0, /^[ \t]*VICTORY_POINTS_([0-9]+):[0-9]*[ \t]*"([^"\\]*)/, m) {
                    print "C\t" m[1] "\t" m[2]
                }')
    fi
}

function checkDefaultHoi4Localisations() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR="${2}"

    [ ! -d "${LOCALISATIONS_DIR}" ] && return

    # Replicate getHoi4CityName / getHoi4StateName: the directory must end in
    # /english for the mod scan; missing entries then fall back to the vanilla
    # HOI4 localisation files.
    local DIR="${LOCALISATIONS_DIR}"
    [[ ${DIR} != */english ]] && DIR="${DIR%/}/english"

    load_hoi4_maps "${DIR}"

    while IFS= read -r CITY_LINE; do
        [[ ${CITY_LINE} =~ ^.*\>([0-9]+)\</GameId\>.*$ ]] && CITY_ID="${BASH_REMATCH[1]}"

        local CITY_NAME_EXPECTED="${HOI4_CITY_NAME[${CITY_ID}]:-}"

        if [ -n "${CITY_NAME_EXPECTED}" ]; then
            local CITY_NAME_ACTUAL=""
            [[ ${CITY_LINE} =~ ^.*\<\!--\ (.*)\ --\>.*$ ]] && CITY_NAME_ACTUAL="${BASH_REMATCH[1]}"

            if [ "${CITY_NAME_ACTUAL}" != "${CITY_NAME_EXPECTED}" ]; then
                echo "Wrong default localisation for ${GAME_ID} city ${CITY_ID} ! Correct one is: ${CITY_NAME_EXPECTED} | Find it with ${GAME_ID}[^A-Z].*City.*>${CITY_ID}<"
            fi
        fi
    done < <(grep "${GAME_ID}\" type=\"City" "${LOCATIONS_FILE}")

    while IFS= read -r STATE_LINE; do
        [[ ${STATE_LINE} =~ ^.*\>([0-9]+)\</GameId\>.*$ ]] && STATE_ID="${BASH_REMATCH[1]}"

        local STATE_NAME_EXPECTED="${HOI4_STATE_NAME[STATE_${STATE_ID}]:-}"

        if [ -n "${STATE_NAME_EXPECTED}" ]; then
            local STATE_NAME_ACTUAL=""
            [[ ${STATE_LINE} =~ ^.*\<\!--\ (.*)\ --\>.*$ ]] && STATE_NAME_ACTUAL="${BASH_REMATCH[1]}"

            if [ "${STATE_NAME_ACTUAL}" != "${STATE_NAME_EXPECTED}" ]; then
                echo "Wrong default localisation for ${GAME_ID} state ${STATE_ID} ! Correct one is: ${STATE_NAME_EXPECTED} | Find it with ${GAME_ID}[^A-Z].*State.*>${STATE_ID}<"
            fi
        fi
    done < <(grep "${GAME_ID}\" type=\"State" "${LOCATIONS_FILE}")
}

function checkDefaultVic3Localisations() {
    local GAME_ID="${1}"
    local LOCALISATIONS_DIR="${2}"

    [ ! -d "${LOCALISATIONS_DIR}" ] && return

    # For the vanilla Vic3 directory getVanillaVic3HubName returns entries from
    # the cached VIC3_VANILLA_HUB_NAMES map, so load it once and read it
    # directly instead of forking a subshell per hub. Any other directory keeps
    # the original per-hub lookup path.
    local USE_CACHED_HUBS=false
    if [ "${LOCALISATIONS_DIR}" = "${Vic3_LOCALISATIONS_DIR}" ]; then
        loadVanillaVic3HubNames
        USE_CACHED_HUBS=true
    fi

    while IFS= read -r HUB_LINE; do
        [[ ${HUB_LINE} =~ ^.*\>(STATE_[A-Z][A-Z_]*_[a-z][a-z]*)\</GameId\>.*$ ]] && HUB_ID="${BASH_REMATCH[1]}"

        local HUB_NAME_EXPECTED=""
        if ${USE_CACHED_HUBS}; then
            HUB_NAME_EXPECTED="${VIC3_VANILLA_HUB_NAMES[${HUB_ID}]:-}"
        else
            HUB_NAME_EXPECTED=$(getVanillaVic3HubName "${HUB_ID}" "${LOCALISATIONS_DIR}")
        fi

        if [ -n "${HUB_NAME_EXPECTED}" ]; then
            local HUB_NAME_ACTUAL=""
            [[ ${HUB_LINE} =~ ^.*\<\!--\ (.*)\ --\>.*$ ]] && HUB_NAME_ACTUAL="${BASH_REMATCH[1]}"

            if [ "${HUB_NAME_ACTUAL}" != "${HUB_NAME_EXPECTED}" ]; then
                echo "Wrong default localisation for ${GAME_ID} hub ${HUB_ID} (${HUB_NAME_ACTUAL}) ! Correct one is: ${HUB_NAME_EXPECTED}"
            fi
        fi
    done < <(grep "${GAME_ID}\" type=\"Hub" "${LOCATIONS_FILE}")
}

function validateHoi4Parentage() {
    local GAME_ID="${1}"
    local VANILLA_FILE=$(get_variable "${GAME_ID}_VANILLA_PARENTAGE_FILE")
    local LOCALISATIONS_DIR=$(get_variable "${GAME_ID}_LOCALISATIONS_DIR")

    load_hoi4_maps "${LOCALISATIONS_DIR}"

    # Build vanilla city -> state parent map once
    local -A PARENT_MAP=()
    while IFS='=' read -r ID PARENT; do
        [ -n "${ID}" ] && PARENT_MAP[${ID}]="${PARENT}"
    done < "${VANILLA_FILE}"

    while IFS= read -r CITY_LINE; do
        [[ ${CITY_LINE} =~ ^.*\>([0-9]+)\</GameId\>.*$ ]] && CITY_ID="${BASH_REMATCH[1]}"
        [[ ${CITY_LINE} =~ parent=\"([^\"]*)\" ]] && ACTUAL_STATE_ID="${BASH_REMATCH[1]}"
        EXPECTED_STATE_ID=${PARENT_MAP[${CITY_ID}]:-}

        if [ "${ACTUAL_STATE_ID}" != "${EXPECTED_STATE_ID}" ]; then
            local CITY_NAME="${HOI4_CITY_NAME[${CITY_ID}]:-}"
            local STATE_NAME="${HOI4_STATE_NAME[STATE_${EXPECTED_STATE_ID}]:-}"

            echo "${GAME_ID}: City ${CITY_ID} (${CITY_NAME}) is not linked to the correct state. Correct parent: ${EXPECTED_STATE_ID} (${STATE_NAME}) | Find it with ${GAME_ID}[^A-Z].*City.*>${CITY_ID}<"
        fi
    done < <(grep "${GAME_ID}\" type=\"City" "${LOCATIONS_FILE}")
}

function findRedundantNames() {
    local PRIMARY_LANGUAGE_ID="${1}" && shift
    return # TODO: Rethink this because of fallbacks and time periods

    for SECONDARY_LANGUAGE_ID in "${@}"; do
        for LOCATION_ID in $(xmlstarlet \
                                    sel -t -m \
                                    "//LocationEntity[
                                        Names/Name[@language='${PRIMARY_LANGUAGE_ID}']/@value = Names/Name[@language='${SECONDARY_LANGUAGE_ID}']/@value
                                        and (not(Names/Name[@language='${PRIMARY_LANGUAGE_ID}']/@comment) and not(Names/Name[@language='${SECONDARY_LANGUAGE_ID}']/@comment))
                                        or (Names/Name[@language='${PRIMARY_LANGUAGE_ID}']/@comment = Names/Name[@language='${SECONDARY_LANGUAGE_ID}']/@comment)
                                    ]" \
                                    -v "Id" -n "${LOCATIONS_FILE}"); do
            echo "Redundant name for location '${LOCATION_ID}': ${SECONDARY_LANGUAGE_ID}"
        done
    done
}

function validateThatTheLanguagesAreOrdered() {
    local LANGUAGES_FILE_TO_CHECK="${1}"
    local ACTUAL_LANGUAGES_LIST=""
    local EXPECTED_LANGUAGES_LIST=""

    ACTUAL_LANGUAGES_LIST=$(xmlstarlet sel -t -m "//Id" -v "." -n "${LANGUAGES_FILE_TO_CHECK}" | \
                            grep -v '_\(Ancient\|Archaic\|Before\|Classical\|Early\|Late\|Medieval\|Middle\|Old\|Paleo\|Proto\)')
    EXPECTED_LANGUAGES_LIST=$(sort <<< ${ACTUAL_LANGUAGES_LIST})

    diff --context=1 --color --suppress-common-lines <(echo "${ACTUAL_LANGUAGES_LIST}" | sed 's/%NL%/\n/g') <(echo "${EXPECTED_LANGUAGES_LIST}" | sed 's/%NL%/\n/g')
}

function validateThatTheLocationsAreOrdered() {
    local LOCATIONS_FILE_TO_CHECK="${1}"
    local ACTUAL_LOCATIONS_LIST=""
    local EXPECTED_LOCATIONS_LIST=""

    ACTUAL_LOCATIONS_LIST=$(head "${LOCATIONS_FILE_TO_CHECK}" -n "${WELL_COVERED_SECTION_END_LINE_NR}" | \
                            grep -a "<Id>" && \
                            tail -n +"${WELL_COVERED_SECTION_END_LINE_NR}" "${LOCATIONS_FILE_TO_CHECK}" | grep "Id>$" | \
                            grep -Pzo "\n\s*<Id>[^<]*</Id>*\n\s*<(GeoNamesId|Pleiades|Wikidata)" | \
                            grep -av "^\s*$" | \
                            grep -a "<Id>")
    ACTUAL_LOCATIONS_LIST=$(grep -a "<Id>" <<< "${ACTUAL_LOCATIONS_LIST}" | \
                            sed 's/^\s*<Id>\([^<]*\).*/\1/g' | \
                            sed -r '/^\s*$/d' | \
                            perl -p0e 's/\r*\n/%NL%/g')
    EXPECTED_LOCATIONS_LIST=$(echo "${ACTUAL_LOCATIONS_LIST}" | \
                                sed 's/%NL%/\n/g' | \
                                sort | \
                                sed -r '/^\s*$/d' | \
                                perl -p0e 's/\r*\n/%NL%/g')

    diff --context=1 --color --suppress-common-lines <(echo "${ACTUAL_LOCATIONS_LIST}" | sed 's/%NL%/\n/g') <(echo "${EXPECTED_LOCATIONS_LIST}" | sed 's/%NL%/\n/g')
}

### Make sure locations are sorted alphabetically

OLD_LC_COLLATE=${LC_COLLATE}
export LC_COLLATE=C
WELL_COVERED_SECTION_END_LINE_NR=$(grep -n "@@@@ BELOW TITLES NEED REVIEW" "${LOCATIONS_FILE}" | awk -F":" '{print $1}')

validateThatTheLocationsAreOrdered "${LOCATIONS_FILE}"
validateThatTheLocationsAreOrdered "${UNUSED_LOCATIONS_FILE}"

validateThatTheLanguagesAreOrdered "${LANGUAGES_FILE}"
validateThatTheLanguagesAreOrdered "${UNUSED_LANGUAGES_FILE}"

diff --context=1 --color --suppress-common-lines <(echo "${ACTUAL_LANGUAGES_LIST}" | sed 's/%NL%/\n/g') <(echo "${EXPECTED_LANGUAGES_LIST}" | sed 's/%NL%/\n/g')
export LC_COLLATE=${OLD_LC_COLLATE}

for LANGUAGE_ID in $(comm -23 <(echo "${UNLINKED_LANGUAGE_IDS}") <(echo "${REFERENCED_LANGUAGE_IDS}") | grep -vf <(echo "${FALLBACK_LANGUAGE_IDS}")); do
    echo "Unused language: ${LANGUAGE_ID} -> Delete or move it to '${UNUSED_LANGUAGES_FILE}'"
done

for LOCATION_ID in $(comm -23 <(echo "${UNLINKED_LOCATION_IDS}" | tr ' ' '\n' | sort) <(echo "${FALLBACK_LOCATION_IDS}" | tr ' ' '\n' | sort) | tr '\n' ' '); do
    echo "Unused location: ${LOCATION_ID} -> Delete or move it to '${UNUSED_LOCATIONS_FILE}'"
done

# Find missing / on node ending on the same line
grep "^\s*<[^>]*>[^<]*<[^/!]" *.xml

function checkForDuplicateEntries() {
    local XML_FILE="${1}"
    local ENTITY_FIELD="${2}"

    for DUPLICATE_ENTRY in $(xmlstarlet sel -t -m '//*['"${ENTITY_FIELD}"']' -v "${ENTITY_FIELD}" -n "${XML_FILE}" | sort | uniq -d); do
        echo "Duplicated ${ENTITY_FIELD} in '${XML_FILE}': ${DUPLICATE_ENTRY}"
    done
}

for LANGUAGES_XML in "${LANGUAGES_FILE}" "${UNUSED_LANGUAGES_FILE}"; do
    checkForDuplicateEntries "${LANGUAGES_XML}" 'Id'
done

for LOCATIONS_XML in "${LOCATIONS_FILE}" "${UNUSED_LOCATIONS_FILE}"; do
    checkForDuplicateEntries "${LOCATIONS_XML}" 'Id'
    checkForDuplicateEntries "${LOCATIONS_XML}" 'GeoNamesId'
    checkForDuplicateEntries "${LOCATIONS_XML}" 'PleiadesId'
    checkForDuplicateEntries "${LOCATIONS_XML}" 'WikidataId'
done

# Find duplicate used-unused IDs
cat "${LANGUAGES_FILE}" "${UNUSED_LANGUAGES_FILE}" | \
    grep "<Id>" | \
    sed 's/^\s*<Id>\(.*\)<\/Id>.*/\1/g' | \
    sort | uniq -c | \
    grep "^\s*[2-9]"
cat "${LOCATIONS_FILE}" "${UNUSED_LOCATIONS_FILE}" | \
    grep "<Id>" | \
    sed 's/^\s*<Id>\(.*\)<\/Id>.*/\1/g' | \
    sort | uniq -c | \
    grep "^\s*[2-9]"

# Find duplicated game IDs (same game + scenario + type + id = duplicate)
grep "<GameId game=" *.xml | \
    sed -e 's/[ \t]*<!--.*-->.*//g' -e 's/^[ \t]*//g' | \
    awk '
        {
            game = ""
            scenario = ""
            type = ""
            id = $0

            if (match($0, /game="[^"]*"/)) {
                game = substr($0, RSTART + 6, RLENGTH - 7)
            }

            if (match($0, /scenario="[^"]*"/)) {
                scenario = substr($0, RSTART + 10, RLENGTH - 11)
            }

            if (match($0, /type="[^"]*"/)) {
                type = substr($0, RSTART + 6, RLENGTH - 7)
            }

            if (match($0, />[^<]*<\/GameId/)) {
                id = substr($0, RSTART + 1, RLENGTH - 9)
            }

            print game "|" scenario "|" type "|" id
        }' | \
    sort | uniq -c | \
    grep "^ *[2-9]"

# Find duplicated names
grep -Pzo "\n *<Name language=\"([^\"]*)\" value=\"([^\"]*)\" />((\n *<Name l.*)*)\n *<Name language=\"\1\" value=\"\2\" />.*\n" *.xml

# Find empty definitions
grep "><" "${LOCATIONS_FILE}" "${LANGUAGES_FILE}"

# Find duplicated language codes
for I in {1..3}; do
    grep "iso-639-" "${LANGUAGES_FILE}" | \
        sed -e 's/^ *<Code \(.*\) \/>.*/\1/g' \
            -e 's/ /\n/g' \
            -e 's/\"//g' | \
        grep "iso-639-${I}" | \
        awk -F"=" '{print $2}' | \
        sort | uniq -c | grep "^ *[2-9]"
done

# Validate XML structure
grep -Pzo "\n *<[a-zA-Z]*Entity>\n *<Id>.*\n *</[a-zA-Z]*Entity>.*\n" *.xml
grep -Pzo "\n *</Names.*\n *<*(Names|GameId|Location).*\n" *.xml
grep -Pzo "\n *</Names.*\n *</*(Names|GameId).*\n" *.xml
grep -Pzo "\n *<Names>\n *<[^N].*\n" *.xml
grep -Pzo "\n *<Name .*\n *</L.*\n" *.xml
grep -Pzo "\n *</GameIds>\n *<(GameId|Name ).*\n" *.xml
grep -Pzo "\n *<GameId .*\n *<Name.*\n" *.xml
grep -Pzo "\n *<(/*)GameIds.*\n *<\1GameIds.*\n" *.xml
grep -Pzo "\n *<GameIds>\n *<[^G].*\n" *.xml
grep -Pzo "\n\s*<Language>\n\s*<[^I][^d].*\n" *.xml # Missing Id (right after definition)
grep -n "^\s*</[^>]*>\s*[a-zA-Z0-9\s]" *.xml # Text after ending tags
grep -Pzo "\n\s*<(/[^>]*)>.*\n\s*<\1>\n" *.xml # Double tags
grep -Pzo "\n\s*<([^>]*)>\s*\n\s*</\1>\n" *.xml # Empty tags
grep -Pzo "\n\s*<Name .*\n\s*</GameId.*\n" *.xml # </GameId.* after <Name>
grep -Pzo "\n\s*.*</[^<]*\n\s*<Name .*\n" *.xml # <Name> after closing tags
grep -Pzo "</[a-zA-Z]*>\n\s*<Id>.*\n" *.xml # <Id> after a closing tag
grep -Pzo "<Fallback(Languages|Locations)>.*\n\s*<GameId.*\n" *.xml # <GameId.* after <FallbackLanguages> or <FallbackLocations>
grep -Pzo "<Name>.*\n\s*<GameId.*\n" *.xml # <GameId.* after <Name>
grep -Pzo "</(Id|GeoNamesId|PleiadesId|WikidataId)>.*\n\s*<GameId .*\n" *.xml # <GameId .* after </Id> or </GeoNamesId> or </PleiadesId> or </WikidataId>
grep -Pzo "</(Id|GeoNamesId|PleiadesId|WikidataId)>.*\n\s*</GameId.*\n" *.xml # </GameId.* after </Id> or </GeoNamesId> or </PleiadesId> or </WikidataId>
grep -Pzo "\s*([^=\s]*)\s*=\s*\"[^\"]*\"\s*\1\s*=\"[^\"]*\".*\n" *.xml # Double attributes
grep -Pzo "\n.*=\s*\"\s*\".*\n" *.xml # Empty attributes
grep -n "^\s*<\([^> ]*\).*</.*" *.xml | grep -v "^[a-z0-9:.]*\s*<\([^> ]*\).*</\1>.*" # Mismatching start/end tag on same line
grep -Pzo "\n *</(Fallback).*\n *<(Language|Location|Title).*\n" *.xml
grep -Pzo "\n *</(Language|Location|Title)>.*\n *<Fallback.*\n" *.xml
grep -Pzo "\n *</(GameIds)>.*\n *<LanguageId.*\n" *.xml
grep -Pzo "\n *</[A-Za-z]*Entity.*\n *<(Id|Name).*\n" *.xml
grep -n "\(adjective\|value\)=\"\([^\"]*\)\"\s*>" *.xml
grep -n "<<\|>>" *.xml
grep -n "[^=]\"[a-zA-Z]*=" *.xml
grep -n "==\"" *.xml
grep --color -n "[a-zA-Z0-9]\"[^ <>/?]" *.xml
grep --color -n "/>\s*[a-z]" *.xml

grep -n "\(iso-639-[0-9]\)=\"[a-z]*\" \1" "${LANGUAGES_FILE}"
grep -Pzo "\n *<Code.*\n *<Language>.*\n" "${LANGUAGES_FILE}"

grep -Pzo "\n *<LocationEntity.*\n *<[^I].*\n" "${LOCATIONS_FILE}"

for LANGUAGE_ID in $(comm -13 <(echo "${LANGUAGE_IDS}") <(echo "${FALLBACK_LANGUAGE_IDS}")); do
    echo "Inexistent fallback language: ${LANGUAGE_ID}"
done

for LOCATION_ID in $(comm -13 <(echo "${LOCATION_IDS}") <(echo "${FALLBACK_LOCATION_IDS}")); do
    echo "Inexistent fallback location: ${LOCATION_ID}"
done

for LANGUAGE_ID in $(comm -13 <(echo "${LANGUAGE_IDS}") <(echo "${REFERENCED_LANGUAGE_IDS}")); do
    echo "Inexistent name language: ${LANGUAGE_ID}"
done

# Find multiple name definitions for the same language
grep -Pzo "\n.* language=\"([^\"]*)\".*\n.*language=\"\1\".*\n" *.xml

validate_links 'HOI4'
validate_links 'HOI4MDM'
validate_links 'HOI4RT56'
validate_links 'HOI4TGW'
validate_links 'IR'
validate_links 'IR_ABW'
validate_links 'IR_AoE'
validate_links 'IR_INV'
validate_links 'IR_TBA'
validate_links 'IR_TI'
validate_links 'Vic3'
validate_links 'EU5'
validate_links 'Civ5'

# Make sure all locations are defined and exist in the game
checkForMismatchingLocationLinks "CK2"      "${CK2_VANILLA_LANDED_TITLES_FILE}"     "${CK2_LOCALISATIONS_DIR}"/*.csv
checkForMismatchingLocationLinks "CK2HIP"   "${CK2HIP_VANILLA_LANDED_TITLES_FILE}"  "${CK2HIP_LOCALISATIONS_DIR}"/*.csv
checkForMismatchingLocationLinks "CK2RoI"   "${CK2RoI_VANILLA_LANDED_TITLES_FILE}"  "${CK2RoI_LOCALISATIONS_DIR}"/*.csv
checkForMismatchingLocationLinks "CK2TWK"   "${CK2TWK_VANILLA_LANDED_TITLES_FILE}"  "${CK2TWK_LOCALISATIONS_DIR}"/*.csv
checkForMismatchingLocationLinks "CK3"      "${CK3_VANILLA_LANDED_TITLES_FILE}"     "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3AEP"   "${CK3AEP_VANILLA_LANDED_TITLES_FILE}"  "${CK3AEP_LOCALISATIONS_DIR}/AEP_titles_l_english.yml" "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3ATHA"  "${CK3ATHA_VANILLA_LANDED_TITLES_FILE}" "${CK3ATHA_LOCALISATIONS_DIR}"/ATHA_titles_*_l_english.yml
checkForMismatchingLocationLinks "CK3CE"    "${CK3CE_VANILLA_LANDED_TITLES_FILE}"   "${CK3CE_LOCALISATIONS_DIR}"/*_titles_l_english.yml "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3CMH"   "${CK3CMH_VANILLA_LANDED_TITLES_FILE}"  "${CK3CE_VANILLA_LOCALISATION_FILE}" "${CK3Counterfactuals_VANILLA_LOCALISATION_FILE}" "${CK3IBL_VANILLA_LOCALISATION_FILE}" "${CK3SuccExp_VANILLA_LOCALISATION_FILE}" "${CK3Trinity_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3IBL"   "${CK3IBL_VANILLA_LANDED_TITLES_FILE}"  "${CK3IBL_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3MBP"   "${CK3MBP_VANILLA_LANDED_TITLES_FILE}"  "${CK3MBP_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3SoW"   "${CK3SoW_VANILLA_LANDED_TITLES_FILE}"  "${CK3SoW_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3TBA"   "${CK3TBA_VANILLA_LANDED_TITLES_FILE}"  "${CK3TBA_VANILLA_LOCALISATION_FILE}"
checkForMismatchingLocationLinks "CK3TFE"   "${CK3TFE_VANILLA_LANDED_TITLES_FILE}"  "${CK3TFE_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"

# Validate default localisations
checkDefaultCk2Localisations "CK2"      "${CK2_LOCALISATIONS_DIR}"/*.csv
checkDefaultCk2Localisations "CK2HIP"   "${CK2HIP_LOCALISATIONS_DIR}"/*.csv
checkDefaultCk2Localisations "CK2RoI"   "${CK2RoI_LOCALISATIONS_DIR}"/*.csv
checkDefaultCk2Localisations "CK2TWK"   "${CK2TWK_LOCALISATIONS_DIR}"/*.csv
checkDefaultCk3Localisations "CK3"      "${CK3_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3AEP"   "${CK3AEP_LOCALISATIONS_DIR}"/AEP_titles_l_english.yml "${CK3_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3ATHA"  "${CK3ATHA_LOCALISATIONS_DIR}"/ATHA_titles_*_l_english.yml
checkDefaultCk3Localisations "CK3CE"    "${CK3CE_LOCALISATIONS_DIR}"/*_titles_l_english.yml "${CK3_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3CMH"   "${CK3CE_VANILLA_LOCALISATION_FILE}" "${CK3Counterfactuals_VANILLA_LOCALISATION_FILE}" "${CK3IBL_VANILLA_LOCALISATION_FILE}" "${CK3SuccExp_VANILLA_LOCALISATION_FILE}" "${CK3Trinity_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3IBL"   "${CK3IBL_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
#checkDefaultCk3Localisations "CK3MBP"   "${CK3MBP_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3SoW"   "${CK3SoW_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3TBA"   "${CK3TBA_VANILLA_LOCALISATION_FILE}"
checkDefaultCk3Localisations "CK3TFE"   "${CK3TFE_VANILLA_LOCALISATION_FILE}" "${CK3_VANILLA_LOCALISATION_FILE}"

# Find redundant names
#findRedundantNames "Hungarian" "Hungarian_Old"
findRedundantNames "Albanian" "Albanian_Medieval"
findRedundantNames "Alemannic" "Alemannic_Medieval"
findRedundantNames "Arabic" "Arabic_Classical" "Arabic_Egyptian" "Arabic_Maghrebi"
findRedundantNames "Armenian" "Armenian_Middle"
findRedundantNames "Bavarian" "Bavarian_Medieval"
findRedundantNames "Breton" "Breton_Middle"
findRedundantNames "Bulgarian" "Bulgarian_Old"
findRedundantNames "Catalan" "Catalan_Old"
findRedundantNames "Czech" "Czech_Medieval"
findRedundantNames "Dalmatian" "Dalmatian_Medieval"
findRedundantNames "Danish" "Danish_Middle"
findRedundantNames "Dutch" "Dutch_Middle"
findRedundantNames "English" "English_Middle"
findRedundantNames "French_Middle" "French_Old"
findRedundantNames "French" "French_Old"
findRedundantNames "Galician" "Galician_Medieval"
findRedundantNames "Genoese" "Genoese_Medieval"
findRedundantNames "German" "German_Middle_High"
findRedundantNames "Greek_Ancient" "Greek_Medieval"
findRedundantNames "Greek" "Greek_Medieval" "Greek_Ancient"
findRedundantNames "Icelandic" "Icelandic_Old"
findRedundantNames "Irish" "Irish_Middle"
findRedundantNames "Italian" "Dalmatian_Medieval" "Dalmatian" "Langobardic" "Ligurian_Medieval" "Lombard_Medieval" "Neapolitan_Medieval" "Sicilian_Medieval" "Tuscan_Medieval"
findRedundantNames "Kyrgyz" "Kyrgyz_Medieval"
findRedundantNames "Latin_Old" "Latin_Classical"
findRedundantNames "Latvian" "Latvian_Medieval"
findRedundantNames "Ligurian" "Ligurian_Medieval"
findRedundantNames "Lithuanian" "Lithuanian_Medieval"
findRedundantNames "Livonian" "Livonian_Medieval"
findRedundantNames "Lombard" "Lombard_Medieval"
findRedundantNames "Neapolitan" "Neapolitan_Medieval"
findRedundantNames "Norse" "Danish_Middle" "Danish_Old" "English_Old_Norse" "Gothic" "Icelandic_Old" "Irish_Middle_Norse" "Norwegian_Old" "Swedish_Old"
findRedundantNames "Norwegian" "Norwegian_Nynorsk"
findRedundantNames "Norwegian" "Norwegian_Old"
findRedundantNames "Occitan" "Occitan_Old"
findRedundantNames "Polish" "Polish_Old"
findRedundantNames "Portuguese" "Portuguese_Old"
findRedundantNames "Sami" "Sami_Medieval"
findRedundantNames "Scottish_Gaelic" "Scottish_Gaelic_Medieval"
findRedundantNames "SerboCroatian" "SerboCroatian_Medieval" "Slovene_Medieval"
findRedundantNames "SerboCroatian_Medieval" "Slovene_Medieval"
findRedundantNames "Sicilian" "Sicilian_Medieval"
findRedundantNames "Slovak" "Slovak_Medieval"
findRedundantNames "Slovene" "Slovene_Medieval"
findRedundantNames "Spanish" "Castilian_Old"
findRedundantNames "Turkish" "Turkish_Old"
findRedundantNames "Tuscan_Medieval" "Corsican" "Dalmatian_Medieval" "Dalmatian" "Langobardic" "Ligurian_Medieval" "Ligurian" "Lombard_Medieval" "Lombard" "Neapolitan_Medieval" "Sardinian" "Sicilian_Medieval" "Sicilian"
findRedundantNames "Vepsian" "Vepsian_Medieval"
findRedundantNames "Welsh_Middle" "Welsh_Old"
findRedundantNames "Welsh" "Welsh_Middle"
wait
