#!/bin/bash
# Finder에서 더블클릭하여 실행하는 Mojave 배경화면 변환기입니다.
# 이 파일 하나에 실행에 필요한 Swift 코드가 모두 들어 있습니다.

set -u
export PATH="/usr/bin:/bin:/usr/sbin:/sbin"
temporary_directory=""

finish() {
    local result=$?
    trap - EXIT
    if [[ -n "$temporary_directory" && -d "$temporary_directory" ]]; then
        /bin/rm -rf -- "$temporary_directory"
    fi
    if [[ -t 0 ]]; then
        printf '\n종료하려면 Return(↵) 키를 누르세요. '
        IFS= read -r answer || true
    fi
    exit "$result"
}

fail() {
    printf '\n오류: %s\n' "$1" >&2
    exit 1
}

trap finish EXIT
trap 'printf "\n사용자가 변환을 중단했습니다.\n" >&2; exit 130' INT
trap 'printf "\n변환이 중단되었습니다.\n" >&2; exit 143' TERM

printf '\nMojave 다이내믹 배경화면 변환기\n\n'

[[ "$(/usr/bin/uname -s)" == "Darwin" ]] || fail "이 파일은 macOS에서만 실행할 수 있습니다."

input="$HOME/Library/Application Support/com.apple.mobileAssetDesktop/Mojave.heic"
output="$HOME/Pictures/Mojave-Tahoe-Dynamic.heic"
printf '원본: %s\n출력: %s\n\n' "$input" "$output"

if [[ ! -f "$input" ]]; then
    printf 'Finder에서 이동 → 폴더로 이동(⇧⌘G)을 선택하고 아래 경로를 입력하세요.\n'
    printf '%s\n' '~/Library/Application Support/com.apple.mobileAssetDesktop/'
    printf '해당 폴더에 원본 파일을 Mojave.heic이라는 이름으로 복사한 뒤 다시 실행하세요.\n'
    fail "지정된 위치에서 Mojave.heic을 찾을 수 없습니다."
fi
[[ -r "$input" ]] || fail "Mojave.heic을 읽을 권한이 없습니다. Finder에서 파일의 접근 권한을 확인하세요."

if ! /usr/bin/xcode-select -p >/dev/null 2>&1 || ! /usr/bin/xcrun --find swift >/dev/null 2>&1; then
    printf 'Terminal에서 다음 명령을 실행하고 설치가 끝나면 이 파일을 다시 더블클릭하세요.\n\n'
    printf '  xcode-select --install\n'
    fail "Swift 실행에 필요한 Apple 명령어 도구를 찾을 수 없습니다."
fi

if [[ -e "$output" || -L "$output" ]]; then
    printf '같은 이름의 출력 파일이 있습니다. 새 파일의 저장과 검증이 끝나면 교체합니다.\n\n'
fi

temporary_directory=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/mojave-dynamic.XXXXXX") || fail "임시 작업 폴더를 만들 수 없습니다. 저장 공간과 폴더 권한을 확인하세요."

if ! /bin/cat > "$temporary_directory/rebuild-mojave.swift" <<'SWIFT'
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Darwin

struct ConversionError: Error {
    let message: String
}

func rebuild() throws {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser
    let input = home
        .appendingPathComponent("Library")
        .appendingPathComponent("Application Support")
        .appendingPathComponent("com.apple.mobileAssetDesktop")
        .appendingPathComponent("Mojave.heic")
    let output = home
        .appendingPathComponent("Pictures")
        .appendingPathComponent("Mojave-Tahoe-Dynamic.heic")

    guard let source = CGImageSourceCreateWithURL(input as CFURL, nil) else {
        throw ConversionError(message: "Mojave.heic을 열 수 없습니다. 파일이 손상되지 않았는지 확인하세요.\n원본: \(input.path)")
    }
    let count = CGImageSourceGetCount(source)
    guard count == 16 else {
        throw ConversionError(message: "원본은 16프레임이어야 합니다. 현재 파일에는 \(count)개 프레임이 있습니다.")
    }
    print("[1/3] 원본의 16개 프레임을 확인했습니다.")

    // 사용자가 제공한 Mojave 원본의 태양 고도(a), 방위각(z), 프레임 번호(i).
    let solar: [[String: Any]] = [
        ["a": -0.34293897337389534, "z": 270.9335726142445,  "i": 0],
        ["a": -10.239533359185998, "z": 81.7760622301883,   "i": 1],
        ["a": -4.24750738479075,   "z": 86.33562024653418,  "i": 2],
        ["a": 1.3892919153460956,  "z": 90.81283900641841,  "i": 3],
        ["a": 7.1673918960737275,  "z": 95.30758065752053,  "i": 4],
        ["a": 13.086416721109808,  "z": 99.92080704167716,  "i": 5],
        ["a": 40.415814935346006,  "z": 129.18681159417304, "i": 6],
        ["a": 53.433464184021446,  "z": 182.23356561823599, "i": 7],
        ["a": 38.79294767322197,   "z": 233.55186665297836, "i": 8],
        ["a": 11.08920282367486,   "z": 261.87176360765403, "i": 9],
        ["a": 5.184357137920458,   "z": 266.44344179949627, "i": 10],
        ["a": -6.248532117899824,  "z": 275.4422146409933,  "i": 11],
        ["a": -12.207927518408935, "z": 280.07049146493375, "i": 12],
        ["a": -39.4895116503885,   "z": 309.4188591343152,  "i": 13],
        ["a": -52.753172382225095, "z": 2.1755754989210345, "i": 14],
        ["a": -38.04725026362508,  "z": 53.50936411505717,  "i": 15]
    ]

    // 라이트/다크 모드에서 사용할 대체 프레임도 제공된 값 그대로 유지합니다.
    let appearance: [String: Int] = ["l": 0, "d": 15]
    let plistData = try PropertyListSerialization.data(
        fromPropertyList: ["ap": appearance, "si": solar],
        format: .binary,
        options: 0
    )
    let solarBase64 = plistData.base64EncodedString()

    let metadata = CGImageMetadataCreateMutable()
    // Markdown 링크나 이스케이프가 없는 실제 네임스페이스와 태그 이름입니다.
    let namespace = "http://ns.apple.com/namespace/1.0/" as CFString
    let prefix = "apple_desktop" as CFString
    let tagPath = "apple_desktop:solar" as CFString

    guard CGImageMetadataRegisterNamespaceForPrefix(metadata, namespace, prefix, nil) else {
        throw ConversionError(message: "태양 위치 메타데이터의 네임스페이스를 등록할 수 없습니다.")
    }
    guard let tag = CGImageMetadataTagCreate(
        namespace, prefix, "solar" as CFString, .string, solarBase64 as CFString
    ), CGImageMetadataSetTagWithPath(metadata, nil, tagPath, tag) else {
        throw ConversionError(message: "태양 위치 메타데이터를 생성하거나 기록할 수 없습니다.")
    }

    let outputDirectory = output.deletingLastPathComponent()
    do {
        try fm.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
    } catch {
        throw ConversionError(message: "출력 폴더를 준비할 수 없습니다. 저장 공간과 폴더 권한을 확인하세요.\n폴더: \(outputDirectory.path)")
    }

    // 검증이 끝나기 전까지 기존 출력 파일을 보존합니다.
    let temporaryOutput = outputDirectory.appendingPathComponent(".Mojave-Tahoe-\(UUID().uuidString).heic")
    defer { try? fm.removeItem(at: temporaryOutput) }

    guard let destination = CGImageDestinationCreateWithURL(
        temporaryOutput as CFURL, UTType.heic.identifier as CFString, count, nil
    ) else {
        throw ConversionError(message: "새 HEIC 파일을 만들 수 없습니다. 저장 공간과 출력 폴더 권한을 확인하세요.")
    }

    print("[2/3] 16개 프레임을 변환합니다. 완료될 때까지 이 창을 열어 두세요.")
    for i in 0..<count {
        // 프레임을 한 장씩 처리해 동시에 메모리에 보관하는 이미지 수를 줄입니다.
        try autoreleasepool {
            guard let image = CGImageSourceCreateImageAtIndex(source, i, nil) else {
                throw ConversionError(message: "\(i + 1)번째 프레임을 읽을 수 없습니다. 원본 파일을 확인하세요.")
            }
            if i == 0 {
                CGImageDestinationAddImageAndMetadata(destination, image, metadata, nil)
            } else {
                CGImageDestinationAddImage(destination, image, nil)
            }
            print("  프레임 처리: \(i + 1)/\(count)")
        }
    }

    guard CGImageDestinationFinalize(destination) else {
        throw ConversionError(message: "HEIC 저장에 실패했습니다. 저장 공간을 확인한 뒤 다시 실행하세요.")
    }

    print("[3/3] 저장된 프레임 수와 태양 위치 메타데이터를 검증합니다.")
    guard let checkSource = CGImageSourceCreateWithURL(temporaryOutput as CFURL, nil),
          CGImageSourceGetCount(checkSource) == count,
          let checkMetadata = CGImageSourceCopyMetadataAtIndex(checkSource, 0, nil),
          let savedSolar = CGImageMetadataCopyStringValueWithPath(checkMetadata, nil, tagPath),
          (savedSolar as String) == solarBase64 else {
        throw ConversionError(message: "저장된 파일의 16개 프레임 또는 태양 위치 메타데이터 검증에 실패했습니다. 기존 출력 파일은 교체하지 않았습니다.")
    }

    // 같은 폴더 안에서 검증된 파일로 교체합니다. 교체에 실패하면 기존 파일은 유지됩니다.
    let result = temporaryOutput.path.withCString { sourcePath in
        output.path.withCString { destinationPath in
            Darwin.rename(sourcePath, destinationPath)
        }
    }
    guard result == 0 else {
        throw ConversionError(message: "완성된 파일을 최종 경로에 저장할 수 없습니다. 출력 경로와 폴더 권한을 확인하세요. (시스템 오류 번호: \(errno))")
    }

    print("\n변환이 완료되었습니다!")
    print("16개 프레임과 태양 위치 메타데이터를 확인했습니다.")
    print("저장 위치: \(output.path)")
}

setbuf(stdout, nil)
do {
    try rebuild()
} catch let error as ConversionError {
    FileHandle.standardError.write(Data("\n오류: \(error.message)\n".utf8))
    exit(1)
} catch {
    let code = (error as NSError).code
    FileHandle.standardError.write(Data("\n오류: 변환 중 데이터를 처리하지 못했습니다. (시스템 오류 번호: \(code))\n".utf8))
    exit(1)
}
SWIFT
then
    fail "임시 Swift 파일을 저장할 수 없습니다. 저장 공간을 확인하세요."
fi

printf 'Swift를 준비하고 변환을 시작합니다. 처음 실행할 때는 시간이 걸릴 수 있습니다.\n\n'
if ! /usr/bin/xcrun swift -module-cache-path "$temporary_directory/ModuleCache" "$temporary_directory/rebuild-mojave.swift"; then
    fail "변환을 완료하지 못했습니다. 위 오류 내용을 확인한 뒤 다시 실행하세요."
fi

printf '\n다음 단계: 시스템 설정 → 배경화면에서 생성된 HEIC 파일을 선택하고,\n'
printf '다이내믹(Dynamic) 옵션이 표시되는지 확인하세요.\n'
printf '별도 배경화면 등록 명령과 실행 권한 안내는 함께 제공된 사용방법.txt에 있습니다.\n'
