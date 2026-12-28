#!/bin/sh
###############################################################################
# Installation Script for ioquake3 (Quake 3) on Ford SYNC 3
###############################################################################

APP_ID="com.bigunclemax.ioquake3"
APP_AUTHOR="bigunclemax"
APP_NAME="Quake 3"
APP_FOLDER="ioquake3"
APP_FILE="ioquake3.qml"
APP_HIDETITLE="true"
APP_VERSION="1.0"
AUTHOR="bigunclemax"

PATH=/fs/rwdata/dev:/fs/mp/usr/bin:/fs/mp/bin:$PATH
export PATH

APIM_APPS_PATH=/fs/mp/fordhmi/qml/hmicustomapps/apps
APIM_JSON_PATH=/fs/mp/fordhmi/qml/hmicustomapps/apps.json

SCRIPT_DIR="${0%/*}"
[ "$SCRIPT_DIR" = "$0" ] && SCRIPT_DIR=.
LOCAL_APP_PATH="$SCRIPT_DIR/app/"

DISPLAY=/fs/tmpfs/status
POPUP=/tmp/popup.txt

MODTOOLS="FMODS_TOOLS"
MIN_MODTOOLS_VERSION="3.5"
DEPENDENCY="CUSTOM_APPS_LOADER"

FILES_DIR="${SCRIPT_DIR}/files/"
ENGINE_ARCHIVE="${FILES_DIR}/engine/engine.tar.gz"
GAME_DATA_DIR="${FILES_DIR}/game_data/ioquake3"
BUNDLED_Q3="${GAME_DATA_DIR}/baseq3"

USB0_MP="/fs/usb0"
LOG_DIR="/tmp"
if [ -d "${USB0_MP}" ]; then
    LOG_DIR="${USB0_MP}"
fi
LOG_FILE="/tmp/install_status.txt"

FMODS_DATA_DIR=/fs/images/fmods_apps_data
INSTALLATION_DIR=${FMODS_DATA_DIR}/ioquake3/

VERSION="${APP_VERSION}"
if [ -f "${APIM_JSON_PATH}" ] && grep -q "${APP_ID}" "${APIM_JSON_PATH}"; then
    PREV_VERSION=$(jq -r --arg APP_ID "$APP_ID" \
        '.apps[] | select(.appId==$APP_ID).appVersion' "${APIM_JSON_PATH}")
elif [ -f "${APIM_APPS_PATH}/${APP_AUTHOR}/${APP_FOLDER}/version.txt" ]; then
    PREV_VERSION=$(cat "${APIM_APPS_PATH}/${APP_AUTHOR}/${APP_FOLDER}/version.txt")
else
    PREV_VERSION=""
fi

###############################################################################
# Functions
###############################################################################

output() {
    echo "${1}" > "$DISPLAY"
    echo "${1}" >> "$LOG_FILE"
    sleep "${2}" 2> /dev/null
}

progress() {
    echo "PROGRESS ${1}" > "$DISPLAY"
}

dump_logs() {
    cp "${LOG_FILE}" "${LOG_DIR}/install_status.txt" 2>/dev/null
    sync
}

displayMessage() {
    dump_logs
    echo "${1}" >> "$POPUP"
    utserviceutility popup "$POPUP"
    exit 0
}

installationTerminated() {
    dump_logs
    while [ -e "${USB0_MP}" ]; do
        sleep 1
    done
    output "REBOOT" 3
    exit 0
}

has_pak() {
    [ -d "$1" ] || return 1
    ls "$1" 2>/dev/null | grep -qi "^$2\$"
}

copy_baseq3() {
    src="$1"
    dst="$2"
    [ -d "$src" ] || return 0
    mkdir -p "$dst"
    for entry in "$src"/*; do
        [ -e "$entry" ] || continue
        name="${entry##*/}"
        case "$name" in
            .gitkeep|q3key) continue ;;
        esac
        cp -R "$entry" "$dst/" || return 1
    done
    return 0
}

echo "Starting installation of ${APP_NAME} v${VERSION}..." > "$LOG_FILE"

###############################################################################
# Check prerequisites
###############################################################################

if ! grep -q "${MODTOOLS}" /fs/rwdata/dev/mods_tools.txt 2>/dev/null; then
    displayMessage "FMods Tools not found. Installation aborted."
fi

LINE=$(grep "${MODTOOLS}" /fs/rwdata/dev/mods_tools.txt | head -1)
MODS_TOOLS_VERSION=$(echo "$LINE" | awk -F'_' '{print $NF}')
if ! awk 'BEGIN {exit !('"${MODS_TOOLS_VERSION}"' >= '"${MIN_MODTOOLS_VERSION}"') }'; then
    displayMessage "FMods Tools ${MIN_MODTOOLS_VERSION} or higher not found. Installation aborted."
fi

sleep 1
instutility &
sleep 2
output "DEV ${APP_NAME} v${VERSION} - Developed by ${AUTHOR}" 2

progress 5
output "Checking if Custom Apps Loader is installed..." 2
if ! grep -q "${DEPENDENCY}" /fs/mp/etc/installed_mods.txt 2>/dev/null; then
    output "ERROR Custom Apps Loader not installed. Please install it." 1
    installationTerminated
fi

if [ ! -f "${ENGINE_ARCHIVE}" ]; then
    output "ERROR Package is missing files/engine/engine.tar.gz" 3
    installationTerminated
fi
if [ ! -f "${LOCAL_APP_PATH}/${APP_FILE}" ]; then
    output "ERROR Package is missing ${APP_FILE}" 3
    installationTerminated
fi
if ! command -v tar >/dev/null 2>&1 || ! command -v gzip >/dev/null 2>&1; then
    output "ERROR tar/gzip not found on the device" 3
    installationTerminated
fi

###############################################################################
# Locate user-supplied Quake 3 data
###############################################################################

EXISTING_DATA=0
if has_pak "${INSTALLATION_DIR}/baseq3" "pak0.pk3"; then
    EXISTING_DATA=1
fi

BASEQ3_SRC=""
for cand in \
    "${GAME_DATA_DIR}/baseq3" \
    "${GAME_DATA_DIR}" \
    "${GAME_DATA_DIR}/Quake III Arena/baseq3" \
    "${GAME_DATA_DIR}/Quake 3 Arena/baseq3"
do
    if has_pak "${cand}" "pak0.pk3"; then
        BASEQ3_SRC="${cand}"
        break
    fi
done

if [ -z "${BASEQ3_SRC}" ] && [ "${EXISTING_DATA}" -eq 0 ]; then
    output "ERROR Quake 3 game data not found. Copy your baseq3/pak*.pk3 files into SyncMyMod/files/game_data/ioquake3/baseq3/ and reinstall." 4
    installationTerminated
fi

if [ -n "${BASEQ3_SRC}" ]; then
    MISSING_PAKS=""
    for i in 0 1 2 3 4 5 6; do
        if ! has_pak "${BASEQ3_SRC}" "pak${i}.pk3"; then
            MISSING_PAKS="${MISSING_PAKS} pak${i}.pk3"
        fi
    done
    if [ -n "${MISSING_PAKS}" ]; then
        output "ERROR Quake 3 game data incomplete: missing${MISSING_PAKS} in baseq3. Copy pak0.pk3..pak6.pk3 from your Quake 3 copy; pak7.pk3 and pak8.pk3 are included with the mod." 4
        installationTerminated
    fi
fi

MISSIONPACK_SRC=""
for cand in \
    "${GAME_DATA_DIR}/missionpack" \
    "${GAME_DATA_DIR}/Quake III Arena/missionpack"
do
    if [ -d "${cand}" ]; then
        MISSIONPACK_SRC="${cand}"
        break
    fi
done
if [ -z "${MISSIONPACK_SRC}" ] && [ -n "${BASEQ3_SRC}" ]; then
    cand="$(dirname "${BASEQ3_SRC}")/missionpack"
    if [ -d "${cand}" ]; then
        MISSIONPACK_SRC="${cand}"
    fi
fi

###############################################################################
# Remount FS as RW
###############################################################################

progress 7
output "Setting RW permissions to FS..." 1
remount_rw.sh
sleep 1

###############################################################################
# App entry and previous installation detection
###############################################################################

output "Detecting previous ${APP_NAME} installation..." 1
progress 10
sleep 1

if ! grep -q "${APP_ID}" "${APIM_JSON_PATH}"; then
    progress 25
    output "Previous installation not detected. Adding JSON entry for Apps Launcher..." 2
    mkdir -p "${APIM_APPS_PATH}/${APP_AUTHOR}/${APP_FOLDER}"

    jq --arg appId "${APP_ID}" \
       --arg appName "${APP_NAME}" \
       --arg appAuthor "${APP_AUTHOR}" \
       --arg appFolder "${APP_FOLDER}" \
       --arg appFile "${APP_FILE}" \
       --arg appIcon "${APP_AUTHOR}/${APP_FOLDER}/Icon" \
       --arg appVersion "${APP_VERSION}" \
       --argjson appHideTitle "${APP_HIDETITLE}" \
       '.apps += [{"appId": $appId, "appName": $appName, "appFile": "\($appAuthor)/\($appFolder)/\($appFile)", "appIcon": $appIcon, "appVersion": $appVersion, "appHideTitle": $appHideTitle}]' \
       "$APIM_JSON_PATH" > /tmp/tmp.json
    mv /tmp/tmp.json "$APIM_JSON_PATH"
else
    progress 35
    output "Previous ${APP_NAME} version ${PREV_VERSION} detected. Updating to version ${APP_VERSION}..." 2
    jq --arg appId "${APP_ID}" \
       --arg appName "${APP_NAME}" \
       --arg appVersion "${APP_VERSION}" \
       '(.apps[] | select(.appId == $appId)) |= (.appName = $appName | .appVersion = $appVersion)' \
       "${APIM_JSON_PATH}" > /tmp/tmp.json
    mv /tmp/tmp.json "$APIM_JSON_PATH"
    sleep 1
fi

progress 45
output "Installing ${APP_NAME} launcher files..." 1
mkdir -p "${APIM_APPS_PATH}/${APP_AUTHOR}/${APP_FOLDER}"
cp -R "${LOCAL_APP_PATH}"* "${APIM_APPS_PATH}/${APP_AUTHOR}/${APP_FOLDER}/"
chmod +x "${APIM_APPS_PATH}/${APP_AUTHOR}/${APP_FOLDER}/uninstall.sh"
sleep 1

###############################################################################
# Engine extraction / update (preserve home/ configs, saves and demos)
###############################################################################

progress 55
output "Extracting ${APP_NAME} engine..." 1
mkdir -p "${INSTALLATION_DIR}/baseq3" "${INSTALLATION_DIR}/missionpack" "${INSTALLATION_DIR}/home/baseq3"

if ! gzip -dc "${ENGINE_ARCHIVE}" | tar -xf - -C "${INSTALLATION_DIR}"; then
    output "ERROR Failed to extract engine.tar.gz" 3
    installationTerminated
fi

for f in ioquake3 Bin/libSDL2-2.0.so.0 Bin/libs3input.so.1 run_ioquake3.sh start_hid.sh BUILD_INFO.txt; do
    if [ ! -f "${INSTALLATION_DIR}/${f}" ]; then
        output "ERROR Extraction failed: missing ${f}" 3
        installationTerminated
    fi
done

# Install default config only on a clean install; keep existing configs/saves.
if [ ! -f "${INSTALLATION_DIR}/home/baseq3/q3config.cfg" ]; then
    cp -f "${INSTALLATION_DIR}/defaults/q3config.cfg" "${INSTALLATION_DIR}/home/baseq3/q3config.cfg"
fi

###############################################################################
# Copy user game data
###############################################################################

if [ -n "${BASEQ3_SRC}" ]; then
    progress 65
    output "Copying ${APP_NAME} game data..." 1
    if ! copy_baseq3 "${BASEQ3_SRC}" "${INSTALLATION_DIR}/baseq3"; then
        output "ERROR Failed to copy baseq3 game data" 3
        installationTerminated
    fi
fi

if [ -n "${MISSIONPACK_SRC}" ]; then
    if ! copy_baseq3 "${MISSIONPACK_SRC}" "${INSTALLATION_DIR}/missionpack"; then
        output "ERROR Failed to copy missionpack game data" 3
        installationTerminated
    fi
fi

# Point-release pak7/pak8 are bundled with the mod; add them if missing.
for name in pak7.pk3 pak8.pk3; do
    if [ -f "${BUNDLED_Q3}/${name}" ] && ! has_pak "${INSTALLATION_DIR}/baseq3" "${name}"; then
        if ! cp -f "${BUNDLED_Q3}/${name}" "${INSTALLATION_DIR}/baseq3/"; then
            output "ERROR Failed to copy bundled ${name}" 3
            installationTerminated
        fi
    fi
done

if [ -f "${LOCAL_APP_PATH}/version.txt" ]; then
    cp -f "${LOCAL_APP_PATH}/version.txt" "${INSTALLATION_DIR}/version.txt"
fi

progress 85
output "Configuring file permissions..." 1
chmod +x "${INSTALLATION_DIR}/ioquake3"
chmod +x "${INSTALLATION_DIR}/run_ioquake3.sh"
chmod +x "${INSTALLATION_DIR}/start_hid.sh"
sleep 1

###############################################################################
# Remount FS as RO
###############################################################################

progress 95
output "Setting RO permissions to FS..." 1
remount_ro.sh
sync
sync
sync

progress 100
output "Installation completed. Please remove the USB stick to reboot." 1
installationTerminated
