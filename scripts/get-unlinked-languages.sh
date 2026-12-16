#!/bin/bash
source "scripts/common/paths.sh"

function getCk2Cultures() {
    local GAME_ID="${1}" && shift
    local CULTURES_DIR="${*}"

    for CULTURE_ID in $(grep -Pa '^\s[a-z_]* = {' "${CULTURES_DIR}/"*.txt | \
                        grep -va "\(alternate_start\|graphical_cultures\|hip_culture\|mercenary_names\)" | \
                        awk -F":" '{print $2}' | \
                        sed 's/^\s*//g' | \
                        awk -F" " '{print $1}' | \
                        sort | uniq); do
        if ! grep -q "<GameId game=\"${GAME_ID}\">${CULTURE_ID}</GameId>" "${LANGUAGES_FILE}"; then
            echo "  ${CULTURE_ID}"
        fi
    done | sort | uniq
}

function getCk3Cultures() {
    local GAME_ID="${1}" && shift

    for CULTURES_DIR in "${@}"; do
        for CULTURE_ID in $(grep -P '^\s*name_list\s*=' "${CULTURES_DIR}/"*.txt | \
                            awk -F"=" '{print $2}' | \
                            sed 's/\s//g' | \
                            sed 's/#.*//g' | \
                            sed 's/^name_list_//g' | \
                            sort | uniq); do
            if grep -q '<GameId game="'${GAME_ID}'">'${CULTURE_ID}'</GameId>' "${LANGUAGES_FILE}"; then
                continue
            fi

            if $(echo 'color dlc_tradition ethnicities parents placeholder traditions' | grep -q "${CULTURE_ID}"); then
                continue
            fi

            [[ ${CULTURE_ID} =~ _gfx$ ]] && continue

            echo "  ${CULTURE_ID}"
        done
    done | sort | uniq
}

function getHoi4CountryName() {
    local TAG="${1}"
    local LOCALISATIONS_DIR="${2}"
    local COUNTRY_NAME=""

    [ ! -d "${LOCALISATIONS_DIR}" ] && return

    COUNTRY_NAME=$(grep "^\s*${TAG}:[0-9]*" "${LOCALISATIONS_DIR}/"*_english.yml | awk -F"\"" '{print $2}' | sed 's/^\([^\"]*\).*/\1/g' | head -n 1)

    for TYPE in "DEF" "democratic" "neutrality" "fascism" "communism"; do
        [ -n "${COUNTRY_NAME}" ] && break
        COUNTRY_NAME=$(grep "^\s*${TAG}_${TYPE}:[0-9]*" "${LOCALISATIONS_DIR}/"*_english.yml | awk -F"\"" '{print $2}' | sed 's/^\([^\"]*\).*/\1/g' | head -n 1)
    done

    if [ -z "${COUNTRY_NAME}" ] && [ "${LOCALISATIONS_DIR}" != "${HOI4_LOCALISATIONS_DIR}" ]; then
        COUNTRY_NAME=$(grep "^\s*${TAG}:[0-9]*" "${HOI4_LOCALISATIONS_DIR}/"*_english.yml | awk -F"\"" '{print $2}' | sed 's/^\([^\"]*\).*/\1/g' | head -n 1)
    fi

    echo "${COUNTRY_NAME}"
}

function getHoi4Countries() {
    local GAME_ID="${1}"
    local TAGS_DIR="${2}"
    local LOCALISATIONS_DIR="${3}"
    local COUNTRY_NAME=""

    for TAG in $(cat "${TAGS_DIR}/"*.txt | awk -F"=" '{print $1}' | sed 's/\s*//g' | sort | uniq | grep -v "^#"); do
        COUNTRY_NAME=$(getHoi4CountryName "${TAG}" "${LOCALISATIONS_DIR}")

        [ -z "${COUNTRY_NAME}" ] && COUNTRY_NAME=$(getHoi4CountryName "${TAG}" "${LOCALISATIONS_DIR}/replace")

        if ! grep -q '<GameId game="'${GAME_ID}'">'${TAG}'</GameId>' "${LANGUAGES_FILE}"; then
            if [ -n "${COUNTRY_NAME}" ]; then
                if grep -qi 'Id>.*\b'"${COUNTRY_NAME}" "${LANGUAGES_FILE}"; then
                    echo "    > ${GAME_ID}: Language with GameId ${TAG} is missing but it could potentially be linked to an existing one"
                elif grep -qi 'Id>.*\b'"${COUNTRY_NAME}" "${UNUSED_LANGUAGES_FILE}"; then
                    echo "    > ${GAME_ID}: Language with GameId ${TAG} is missing but it could potentially be linked to an existing unused one"
                fi
            fi

            printf "      <GameId game=\"${GAME_ID}\">${TAG}</GameId>"
            [ -n "${COUNTRY_NAME}" ] && printf " <!-- ${COUNTRY_NAME} -->"
            printf "\n"
        fi

    done
}

function getIrCultures() {
    local GAME_ID="${1}" && shift
    local CULTURES_DIR="${*}"
    local CULTURE_FILE_JSON=""
    local CULTURE_GROUP_ID=""

    for CULTURE_FILE_NAME in "${CULTURES_DIR}/"*.txt; do
    #for CULTURE_FILE_NAME in $(find "${CULTURES_DIR}" -name "*.txt"); do
        [ $(wc -l "${CULTURE_FILE_NAME}" | awk '{print $1}') -le 2 ] && continue

        CULTURE_FILE_JSON=$(sed 's/\r*//g' "${CULTURE_FILE_NAME}" | \
            sed '1s/^\xEF\xBB\xBF//' | \
            sed 's/#.*$//g' | \
            sed 's/\([a-zA-Z_0-9-]*\)\s*=/\"\1\"=/g' | \
            sed 's/=\s*\([a-zA-Z0-9][^}]*\)/=\"\1\"/g' | \
            sed 's/\s*=\s*/:/g' | \
            sed 's/\"\s*$/\",/g' | \
            grep -v "hsv\s*{" | \
            grep -v "^[^{}\:]*$" | \
            sed 's/}/},/g' | \
            sed 's/\t/    /g' | \
            sed '1 i {' | \
            sed -e '$a}' | \
            perl -p0e 's/\n/%NL%/g' | \
            sed 's/\"rgb\s*{\s*\([0-9][0-9]*\s\s*[0-9][0-9]*\s\s*[0-9][0-9]*\)\s*\"}/\"rgb {\1}\"/g' | \
            sed 's/{\s*[^\"}]*}/{}/g' | \
            sed 's/\([}\"]\),\s*%NL%\(\s*\)}/\1%NL%\2}/g' | \
            sed 's/\([}\"]\),\s*%NL%\(\s*\)}/\1%NL%\2}/g' | \
            sed 's/}\s*%NL%\(\s*\)\"/},%NL%\1\"/g' | \
            sed 's/%NL%/ /g' | \
            sed 's/},\s*$/}/g' | \
            sed 's/\s\s*/ /g' |
            jq)

        for CULTURE_GROUP_ID in $(jq -r 'keys' <<< "${CULTURE_FILE_JSON}" | \
                                    grep "\"" | \
                                    sed \
                                        -e 's/^\s*//' \
                                        -e 's/[,\"]//g'); do
            for CULTURE_ID in $(echo "${CULTURE_FILE_JSON}" | \
                                    jq ".${CULTURE_GROUP_ID}"'.culture' | \
                                    jq 'keys' | \
                                    grep "^\s*\"" | \
                                    sed 's/^\s*\"\([^\"]*\).*/\1/g'); do
                if ! grep -q '<GameId game="'${GAME_ID}'">'${CULTURE_ID}'</GameId>' "${LANGUAGES_FILE}"; then
                    if grep -qi 'Id>.*\b'"${CULTURE_ID}" "${LANGUAGES_FILE}"; then
                        echo "    > ${GAME_ID}: Language with GameId ${CULTURE_ID} is missing but it could potentially be linked to an existing one"
                    elif grep -qi 'Id>.*\b'"${CULTURE_ID}" "${UNUSED_LANGUAGES_FILE}"; then
                        echo "    > ${GAME_ID}: Language with GameId ${CULTURE_ID} is missing but it could potentially be linked to an existing unused one"
                    fi

                    echo "      <GameId game=\"${GAME_ID}\">${CULTURE_ID}</GameId>"
                fi
            done
        done
    done
}

function getVic3Cultures() {
    local GAME_ID="${1}" && shift
    local CULTURES_DIR="${*}"

    for CULTURE_FILE_NAME in "${CULTURES_DIR}/"*.txt; do
        [ $(wc -l "${CULTURE_FILE_NAME}" | awk '{print $1}') -le 2 ] && continue

        for CULTURE_ID in $(cat "${CULTURE_FILE_NAME}" | grep "^[a-z]" | sed 's/\([A-Za-z0-9_-]*\)\s*=.*/\1/g' | sort | uniq); do
            if ! grep -q '<GameId game="'${GAME_ID}'">'${CULTURE_ID}'</GameId>' "${LANGUAGES_FILE}"; then
                if grep -qi '>.*\b'"${CULTURE_ID}"'\b</GameId>' "${LANGUAGES_FILE}"; then
                    echo "    > ${GAME_ID}: Language with GameId ${CULTURE_ID} is missing but it could potentially be linked to an existing one with the same linked GameId"
                elif grep -qi 'Id>.*\b'"${CULTURE_ID}"'\b' "${LANGUAGES_FILE}"; then
                    echo "    > ${GAME_ID}: Language with GameId ${CULTURE_ID} is missing but it could potentially be linked to an existing one"
                elif grep -qi 'Id>.*\b'"${CULTURE_ID}"'\b' "${UNUSED_LANGUAGES_FILE}"; then
                    echo "    > ${GAME_ID}: Language with GameId ${CULTURE_ID} is missing but it could potentially be linked to an existing unused one"
                fi

                echo "      <GameId game=\"${GAME_ID}\">${CULTURE_ID}</GameId>"
            fi
        done
    done
}

function getCiv5Civilizations() {
    local GAME_ID="${1}"
    local CIVILIZATIONS_DIR="${VANILLA_FILES_DIR}/Civ5"
    local CIVILIZATIONS_FILE=''
    local CIVILIZATION_ID=''
    local CIVILIZATION_SCENARIO=''
    local SCENARIO_SEARCH_PATTERN=''
    local SCENARIO_OUTPUT=''

    [[ -d "${CIVILIZATIONS_DIR}" ]] || return

    for CIVILIZATIONS_FILE in "${CIVILIZATIONS_DIR}/vanilla/civilisations.txt" \
        "${CIVILIZATIONS_DIR}"/*/civilisations.txt; do
        [ -f "${CIVILIZATIONS_FILE}" ] || continue
        CIVILIZATION_SCENARIO=''
        if [[ ${CIVILIZATIONS_FILE} != */vanilla/civilisations.txt ]]; then
            CIVILIZATION_SCENARIO=$(basename "$(dirname "${CIVILIZATIONS_FILE}")")
        fi

        while IFS= read -r CIVILIZATION_ID; do
            [ -n "${CIVILIZATION_ID}" ] || continue

            if [ -z "${CIVILIZATION_SCENARIO}" ]; then
                SCENARIO_SEARCH_PATTERN='( scenario="vanilla")?'
                SCENARIO_OUTPUT=' scenario="vanilla"'
            else
                SCENARIO_SEARCH_PATTERN=" scenario=\"${CIVILIZATION_SCENARIO}\""
                SCENARIO_OUTPUT=" scenario=\"${CIVILIZATION_SCENARIO}\""
            fi

            grep -qE "<GameId game=\"${GAME_ID}\"${SCENARIO_SEARCH_PATTERN}>${CIVILIZATION_ID}</GameId>" "${LANGUAGES_FILE}" || \
                echo "      <GameId game=\"${GAME_ID}\"${SCENARIO_OUTPUT}>${CIVILIZATION_ID}</GameId>"
        done < "${CIVILIZATIONS_FILE}"
    done
}

function getEu5Languages() {
    local GAME_ID="${1}" && shift
    local LANGUAGES_DIR="${EU5_LANGUAGES_DIR}"
    local LINKED_GAME_IDS=''
    local UNUSED_LINKED_GAME_IDS=''
    local LANGUAGE_ID_WORDS=''
    local UNUSED_LANGUAGE_ID_WORDS=''
    local LANGUAGE_ID=''

    LINKED_GAME_IDS=$(grep "GameId game=\"${GAME_ID}\"" "${LANGUAGES_FILE}" | \
                        sed 's/.*>\([^<]*\)<\/GameId>.*/\1/g' | \
                        sort -u)
    UNUSED_LINKED_GAME_IDS=$(grep "GameId game=\"${GAME_ID}\"" "${UNUSED_LANGUAGES_FILE}" | \
                        sed 's/.*>\([^<]*\)<\/GameId>.*/\1/g' | \
                        sort -u)
    LANGUAGE_ID_WORDS=$(grep "<Id>" "${LANGUAGES_FILE}" | \
                        sed 's/^\s*<Id>\(.*\)<\/Id>.*/\1/g' | \
                        grep -oE '[A-Za-z0-9_]+' | \
                        sort -u)
    UNUSED_LANGUAGE_ID_WORDS=$(grep "<Id>" "${UNUSED_LANGUAGES_FILE}" | \
                        sed 's/^\s*<Id>\(.*\)<\/Id>.*/\1/g' | \
                        grep -oE '[A-Za-z0-9_]+' | \
                        sort -u)

    # EU5 keys its location names by language and dialect, never by culture, so
    # only those two block types are offered as link candidates.
    for LANGUAGE_ID in $(grep -h -oP '^[\x{FEFF}]?[ \t]*[a-z_0-9]+_(language|dialect)[ \t]*= \{' "${LANGUAGES_DIR}"/*.txt | \
                        sed -e 's/^\xEF\xBB\xBF//' \
                            -e 's/^[ \t]*//' \
                            -e 's/[ \t]*= {.*//' | \
                        sort -u); do
        grep -Fxq "${LANGUAGE_ID}" <<< "${LINKED_GAME_IDS}" && continue

        if grep -Fxq "${LANGUAGE_ID}" <<< "${LANGUAGE_ID_WORDS}"; then
            echo "    > ${GAME_ID}: Language with GameId ${LANGUAGE_ID} is missing but it could potentially be linked to an existing one"
        elif grep -Fxq "${LANGUAGE_ID}" <<< "${UNUSED_LANGUAGE_ID_WORDS}"; then
            echo "    > ${GAME_ID}: Language with GameId ${LANGUAGE_ID} is missing but it could potentially be linked to an existing unused one"
        fi

        echo "      <GameId game=\"${GAME_ID}\">${LANGUAGE_ID}</GameId>"
    done
}

echo "Civilization 5:"          && getCiv5Civilizations "Civ5"
echo "Crusader Kings 2:"        && getCk2Cultures       "CK2"       "${CK2_CULTURES_DIR}"
echo "Crusader Kings 2 HIP:"    && getCk2Cultures       "CK2HIP"    "${CK2HIP_CULTURES_DIR}"
echo "Crusader Kings 2 ROI:"    && getCk2Cultures       "CK2RoI"    "${CK2RoI_CULTURES_DIR}" && getCk2Cultures "CK2RoI" "${CK2_CULTURES_DIR}"
echo "Crusader Kings 2 TWK:"    && getCk2Cultures       "CK2TWK"    "${CK2TWK_CULTURES_DIR}"
echo "Crusader Kings 3:"        && getCk3Cultures       "CK3"       "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 AEP:"    && getCk3Cultures       "CK3AEP"    "${CK3AEP_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 ATHA:"   && getCk3Cultures       "CK3ATHA"   "${CK3ATHA_CULTURES_DIR}"
echo "Crusader Kings 3 CE:"     && getCk3Cultures       "CK3CE"     "${CK3CE_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 CMH:"    && getCk3Cultures       "CK3CMH"    "${CK3CE_CULTURES_DIR}" "${CK3IBL_CULTURES_DIR}" "${CK3RICE_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 IBL:"    && getCk3Cultures       "CK3IBL"    "${CK3IBL_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 MBP:"    && getCk3Cultures       "CK3MBP"    "${CK3MBP_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 SoW:"    && getCk3Cultures       "CK3SoW"    "${CK3SoW_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Crusader Kings 3 TBA:"    && getCk3Cultures       "CK3TBA"    "${CK3TBA_CULTURES_DIR}"
echo "Crusader Kings 3 TFE:"    && getCk3Cultures       "CK3TFE"    "${CK3TFE_CULTURES_DIR}" "${CK3_CULTURES_DIR}"
echo "Europa Universalis 5:"    && getEu5Languages      "EU5"
echo "Hearts of Iron 4:"        && getHoi4Countries     "HOI4"      "${HOI4_TAGS_DIR}" "${HOI4_LOCALISATIONS_DIR}"
echo "Hearts of Iron 4 MDM:"    && getHoi4Countries     "HOI4MDM"   "${HOI4MDM_TAGS_DIR}" "${HOI4MDM_LOCALISATIONS_DIR}"
echo "Hearts of Iron 4 RT56:"   && getHoi4Countries     "HOI4RT56"  "${HOI4RT56_TAGS_DIR}" "${HOI4RT56_LOCALISATIONS_DIR}"
echo "Hearts of Iron 4 TGW:"    && getHoi4Countries     "HOI4TGW"   "${HOI4TGW_TAGS_DIR}" "${HOI4TGW_LOCALISATIONS_DIR}"
echo "Imperator Rome:"          && getIrCultures        "IR"        "${IR_CULTURES_DIR}"
echo "Imperator Rome ABW:"      && getIrCultures        "IR_ABW"    "${IR_ABW_CULTURES_DIR}"
echo "Imperator Rome AoE:"      && getIrCultures        "IR_AoE"    "${IR_AoE_CULTURES_DIR}"
echo "Imperator Rome INV:"      && getIrCultures        "IR_INV"    "${IR_INV_CULTURES_DIR}"
echo "Imperator Rome TBA:"      && getIrCultures        "IR_TBA"    "${IR_TBA_CULTURES_DIR}"
echo "Imperator Rome TI:"       && getIrCultures        "IR_TI"     "${IR_TI_CULTURES_DIR}"
echo "Victoria 3:"              && getVic3Cultures      "Vic3"      "${Vic3_CULTURES_DIR}"
