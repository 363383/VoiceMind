#!/usr/bin/env bash

set -euo pipefail

# This script keeps the download inside the project and makes every external
# action visible in terminal output. It normally uses macOS hdiutil. Some
# restricted terminal environments cannot mount a disk image, so the script can
# use a project-local 7-Zip binary as a verified fallback. It installs the
# application bundle only; starting Docker Desktop and accepting its license
# remain explicit user actions.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"

DOCKER_VERSION="4.103.0"
DOCKER_BUILD="249122"
DOCKER_URL="https://desktop.docker.com/mac/main/arm64/${DOCKER_BUILD}/Docker.dmg"
DOCKER_SHA256="2e2c002a2d9c0a673145115f3cdbe07fc2ab2e9166be269eb414f359f9d07f7e"

DOWNLOAD_DIR="${PROJECT_DIR}/.downloads/docker-desktop-${DOCKER_VERSION}-${DOCKER_BUILD}"
IMAGE_PATH="${DOWNLOAD_DIR}/Docker.dmg"
MOUNT_DIR="${DOWNLOAD_DIR}/mounted"
APP_PATH="/Applications/Docker.app"
APP_BUNDLE=""

echo "检查平台：$(uname -s) / $(uname -m)"
if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
    echo "此脚本针对 Apple Silicon macOS 和指定版本的 Docker Desktop。" >&2
    exit 1
fi

mkdir -p "${DOWNLOAD_DIR}"

if [[ -f "${IMAGE_PATH}" ]] && echo "${DOCKER_SHA256}  ${IMAGE_PATH}" | shasum -a 256 --check --status; then
    echo "复用已下载且校验通过的安装包：${IMAGE_PATH}"
else
    if [[ -e "${IMAGE_PATH}" ]]; then
        echo "现有安装包校验失败，将保留为 ${IMAGE_PATH}.invalid"
        mv "${IMAGE_PATH}" "${IMAGE_PATH}.invalid"
    fi

    echo "下载 Docker Desktop ${DOCKER_VERSION} (${DOCKER_BUILD})"
    echo "来源：${DOCKER_URL}"
    curl --fail --location --retry 3 --output "${IMAGE_PATH}.part" "${DOCKER_URL}"
    echo "${DOCKER_SHA256}  ${IMAGE_PATH}.part" | shasum -a 256 --check
    mv "${IMAGE_PATH}.part" "${IMAGE_PATH}"
fi

if [[ -x "${APP_PATH}/Contents/Resources/bin/docker" ]]; then
    INSTALLED_VERSION="$("${APP_PATH}/Contents/Resources/bin/docker" --version 2>/dev/null || true)"
    echo "检测到已安装 Docker：${INSTALLED_VERSION}"
    echo "安装位置：${APP_PATH}"
    exit 0
fi

if [[ -e "${APP_PATH}" ]]; then
    echo "${APP_PATH} 已存在，但不是可用的 Docker 应用。为避免覆盖，脚本停止执行。" >&2
    exit 1
fi

verify_and_install_app() {
    local source_app="$1"

    echo "验证 Docker.app 的代码签名：${source_app}"
    codesign --verify --deep --strict --verbose=2 "${source_app}"

    echo "将已校验的 Docker.app 安装到本机：${APP_PATH}"
    ditto "${source_app}" "${APP_PATH}"

    echo "复查安装副本的代码签名：${APP_PATH}"
    codesign --verify --deep --strict --verbose=2 "${APP_PATH}"

    echo "安装完成：${APP_PATH}"
    echo "Docker 客户端位置：${APP_PATH}/Contents/Resources/bin/docker"
}

cleanup() {
    if mount | grep -Fq " on ${MOUNT_DIR} "; then
        hdiutil detach "${MOUNT_DIR}" >/dev/null
    fi
}
trap cleanup EXIT

echo "尝试用系统工具挂载安装包：${MOUNT_DIR}"
mkdir -p "${MOUNT_DIR}"
if hdiutil attach "${IMAGE_PATH}" -readonly -nobrowse -mountpoint "${MOUNT_DIR}"; then
    verify_and_install_app "${MOUNT_DIR}/Docker.app"
    cleanup
    trap - EXIT
    exit 0
fi

SEVEN_ZIP="${PROJECT_DIR}/.tools/sevenzip/sevenzip/26.06_1/libexec/7zz"
EXTRACT_DIR="${DOWNLOAD_DIR}/extracted"
EXTRACTED_APP="${EXTRACT_DIR}/Docker/Docker.app"

echo "系统挂载不可用，改用项目内的 7-Zip 解包：${SEVEN_ZIP}"
if [[ ! -x "${SEVEN_ZIP}" ]]; then
    echo "缺少 7-Zip。请先按照 docs/setup/downloads.md 将 Homebrew bottle 解到 .tools/sevenzip。" >&2
    exit 1
fi

mkdir -p "${EXTRACT_DIR}"
if [[ ! -d "${EXTRACTED_APP}" ]]; then
    set +e
    "${SEVEN_ZIP}" x -y -o"${EXTRACT_DIR}" "${IMAGE_PATH}"
    SEVEN_ZIP_STATUS=$?
    set -e
    echo "7-Zip 退出码：${SEVEN_ZIP_STATUS}。该版本会拒绝 8 个相对符号链接，下一步会显式还原。"
fi

if [[ ! -d "${EXTRACTED_APP}" ]]; then
    echo "解包后没有找到 Docker.app，停止安装。" >&2
    exit 1
fi

MODEL_LIB_DIR="${EXTRACTED_APP}/Contents/Resources/model-runner/lib"
PLACEHOLDER_DIR="${DOWNLOAD_DIR}/7zip-placeholders"
mkdir -p "${PLACEHOLDER_DIR}"
restore_relative_link() {
    local link_name="$1"
    local target_name="$2"
    local link_path="${MODEL_LIB_DIR}/${link_name}"

    if [[ -L "${link_path}" ]]; then
        return
    fi
    if [[ -f "${link_path}" && ! -s "${link_path}" ]]; then
        mv "${link_path}" "${PLACEHOLDER_DIR}/${link_name}.placeholder"
    elif [[ -e "${link_path}" ]]; then
        echo "无法安全还原链接，目标已存在且不是 7-Zip 生成的占位文件：${link_path}" >&2
        exit 1
    fi
    ln -s "${target_name}" "${link_path}"
    echo "还原相对链接：${link_name} -> ${target_name}"
}

# 7-Zip 26.06 reports "Dangerous link via another link" for these links. The
# DMG entries are relative links to the versioned links listed as target_name.
restore_relative_link "libggml-base.dylib" "libggml-base.1.dylib"
restore_relative_link "libggml-blas.dylib" "libggml-blas.1.dylib"
restore_relative_link "libggml-cpu.dylib" "libggml-cpu.1.dylib"
restore_relative_link "libggml-metal.dylib" "libggml-metal.1.dylib"
restore_relative_link "libggml.dylib" "libggml.1.dylib"
restore_relative_link "libllama-common.dylib" "libllama-common.1.dylib"
restore_relative_link "libllama.dylib" "libllama.1.dylib"
restore_relative_link "libmtmd.dylib" "libmtmd.1.dylib"

verify_and_install_app "${EXTRACTED_APP}"

