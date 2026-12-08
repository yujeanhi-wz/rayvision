#!/usr/bin/env python3
"""Generate RayVision.xcodeproj for the RayVision iOS app.

No third-party dependencies. Run with: python3 generate_xcodeproj.py
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent
PROJ = ROOT / "RayVision.xcodeproj"

SOURCES = [
    "RayVisionApp.swift",
    "App/AppState.swift",
    "Glasses/GlassesController.swift",
    "AI/AISettings.swift",
    "AI/AIClient.swift",
    "Speech/SpeechOutput.swift",
    "Storage/HistoryStore.swift",
    "Models/RecognitionRecord.swift",
    "UI/RootView.swift",
    "UI/HomeView.swift",
    "UI/HistoryView.swift",
    "UI/SettingsView.swift",
]

# Stable object IDs (24 hex characters each).
PROJECT = "AA0000000000000000000001"
MAIN_GROUP = "AA0000000000000000000002"
PRODUCTS_GROUP = "AA0000000000000000000003"
PRODUCT_REF = "AA0000000000000000000004"
TARGET = "AA0000000000000000000005"
SOURCES_PHASE = "AA0000000000000000000006"
FRAMEWORKS_PHASE = "AA0000000000000000000007"
RESOURCES_PHASE = "AA0000000000000000000008"
PROJ_CFG_LIST = "AA0000000000000000000009"
TARGET_CFG_LIST = "AA000000000000000000000A"
PROJ_DEBUG = "AA000000000000000000000B"
PROJ_RELEASE = "AA000000000000000000000C"
TARGET_DEBUG = "AA000000000000000000000D"
TARGET_RELEASE = "AA000000000000000000000E"
SPM_REF = "AA000000000000000000000F"
PROD_CORE = "AA0000000000000000000010"
PROD_CAMERA = "AA0000000000000000000011"
TARGETDEP_CORE = "AA0000000000000000000012"
TARGETDEP_CAMERA = "AA0000000000000000000013"
BUILD_CORE = "AA0000000000000000000014"
BUILD_CAMERA = "AA0000000000000000000015"
PLIST_REF = "AA0000000000000000000016"
ENTITLEMENTS_REF = "AA0000000000000000000017"
APP_GROUP = "AA0000000000000000000018"
PROD_INPUTS = "AA0000000000000000000019"
TARGETDEP_INPUTS = "AA000000000000000000001A"
BUILD_INPUTS = "AA000000000000000000001B"


def hid(prefix, index):
    return f"{prefix}{index:022X}"


def main():
    (PROJ).mkdir(parents=True, exist_ok=True)

    file_refs = []
    build_files = []
    group_children = []
    for i, rel in enumerate(SOURCES, start=1):
        if not (ROOT / "RayVision" / rel).exists():
            raise SystemExit(f"Missing source file: {rel}")
        fid = hid("BB", i)
        bid = hid("CC", i)
        name = Path(rel).name
        file_refs.append(
            f'\t\t{fid} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; '
            f'path = {rel}; sourceTree = "<group>"; }};'
        )
        build_files.append(
            f"\t\t{bid} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fid} /* {name} */; }};"
        )
        group_children.append(f"\t\t\t\t{fid} /* {name} */,")

    out = []
    w = out.append
    w("// !$*UTF8*$!")
    w("{")
    w("\tarchiveVersion = 1;")
    w("\tclasses = {")
    w("\t};")
    w("\tobjectVersion = 56;")
    w("\tobjects = {")
    w("")

    w("/* Begin PBXBuildFile section */")
    for line in build_files:
        w(line)
    w(f"\t{BUILD_CORE} /* MWDATCore in Frameworks */ = {{isa = PBXBuildFile; productRef = {PROD_CORE} /* MWDATCore */; }};")
    w(f"\t{BUILD_CAMERA} /* MWDATCamera in Frameworks */ = {{isa = PBXBuildFile; productRef = {PROD_CAMERA} /* MWDATCamera */; }};")
    w(f"\t{BUILD_INPUTS} /* MWDATInputs in Frameworks */ = {{isa = PBXBuildFile; productRef = {PROD_INPUTS} /* MWDATInputs */; }};")
    w("/* End PBXBuildFile section */")
    w("")

    w("/* Begin PBXFileReference section */")
    for line in file_refs:
        w(line)
    w(f"\t{PLIST_REF} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};")
    w(f"\t{ENTITLEMENTS_REF} /* RayVision.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = RayVision.entitlements; sourceTree = \"<group>\"; }};")
    w(f"\t{PRODUCT_REF} /* RayVision.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = RayVision.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
    w("/* End PBXFileReference section */")
    w("")

    w("/* Begin PBXFrameworksBuildPhase section */")
    w(f"\t{FRAMEWORKS_PHASE} /* Frameworks */ = {{")
    w("\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\tbuildActionMask = 2147483647;")
    w("\t\tfiles = (")
    w(f"\t\t\t{BUILD_CORE} /* MWDATCore in Frameworks */,")
    w(f"\t\t\t{BUILD_CAMERA} /* MWDATCamera in Frameworks */,")
    w(f"\t\t\t{BUILD_INPUTS} /* MWDATInputs in Frameworks */,")
    w("\t\t);")
    w("\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t};")
    w("/* End PBXFrameworksBuildPhase section */")
    w("")

    w("/* Begin PBXGroup section */")
    w(f"\t{MAIN_GROUP} = {{")
    w("\t\tisa = PBXGroup;")
    w("\t\tchildren = (")
    w(f"\t\t\t{APP_GROUP} /* RayVision */,")
    w(f"\t\t\t{PRODUCTS_GROUP} /* Products */,")
    w(f"\t\t\t{PLIST_REF} /* Info.plist */,")
    w(f"\t\t\t{ENTITLEMENTS_REF} /* RayVision.entitlements */,")
    w("\t\t);")
    w("\t\tsourceTree = \"<group>\";")
    w("\t};")
    w(f"\t{APP_GROUP} /* RayVision */ = {{")
    w("\t\tisa = PBXGroup;")
    w("\t\tchildren = (")
    for line in group_children:
        w(line)
    w("\t\t);")
    w("\t\tpath = RayVision;")
    w('\t\tsourceTree = "<group>";')
    w("\t};")
    w(f"\t{PRODUCTS_GROUP} /* Products */ = {{")
    w("\t\tisa = PBXGroup;")
    w("\t\tchildren = (")
    w(f"\t\t\t{PRODUCT_REF} /* RayVision.app */,")
    w("\t\t);")
    w('\t\tname = Products;')
    w('\t\tsourceTree = "<group>";')
    w("\t};")
    w("/* End PBXGroup section */")
    w("")

    w("/* Begin PBXNativeTarget section */")
    w(f"\t{TARGET} /* RayVision */ = {{")
    w("\t\tisa = PBXNativeTarget;")
    w(f"\t\tbuildConfigurationList = {TARGET_CFG_LIST} /* Build configuration list for PBXNativeTarget \"RayVision\" */;")
    w(f"\t\tbuildPhases = (")
    w(f"\t\t\t{SOURCES_PHASE} /* Sources */,")
    w(f"\t\t\t{FRAMEWORKS_PHASE} /* Frameworks */,")
    w(f"\t\t\t{RESOURCES_PHASE} /* Resources */,")
    w("\t\t);")
    w("\t\tbuildRules = (")
    w("\t\t);")
    w("\t\tdependencies = (")
    w(f"\t\t\t{TARGETDEP_CORE} /* MWDATCore */,")
    w(f"\t\t\t{TARGETDEP_CAMERA} /* MWDATCamera */,")
    w(f"\t\t\t{TARGETDEP_INPUTS} /* MWDATInputs */,")
    w("\t\t);")
    w("\t\tname = RayVision;")
    w("\t\tpackageProductDependencies = (")
    w(f"\t\t\t{PROD_CORE} /* MWDATCore */,")
    w(f"\t\t\t{PROD_CAMERA} /* MWDATCamera */,")
    w(f"\t\t\t{PROD_INPUTS} /* MWDATInputs */,")
    w("\t\t);")
    w("\t\tproductName = RayVision;")
    w(f"\t\tproductReference = {PRODUCT_REF} /* RayVision.app */;")
    w('\t\tproductType = "com.apple.product-type.application";')
    w("\t};")
    w("/* End PBXNativeTarget section */")
    w("")

    w("/* Begin PBXProject section */")
    w(f"\t{PROJECT} /* Project object */ = {{")
    w("\t\tisa = PBXProject;")
    w("\t\tattributes = {")
    w("\t\t\tBuildIndependentTargetsInParallel = 1;")
    w("\t\t\tLastSwiftUpdateCheck = 2640;")
    w("\t\t\tLastUpgradeCheck = 2640;")
    w("\t\t\tTargetAttributes = {")
    w(f"\t\t\t\t{TARGET} = {{")
    w("\t\t\t\t\tCreatedOnToolsVersion = 26.4;")
    w("\t\t\t\t};")
    w("\t\t\t};")
    w("\t\t};")
    w(f"\t\tbuildConfigurationList = {PROJ_CFG_LIST} /* Build configuration list for PBXProject \"RayVision\" */;")
    w('\t\tcompatibilityVersion = "Xcode 14.0";')
    w("\t\tdevelopmentRegion = en;")
    w("\t\thasScannedForEncodings = 0;")
    w("\t\tknownRegions = (")
    w("\t\t\ten,")
    w("\t\t\tBase,")
    w("\t\t);")
    w(f"\t\tmainGroup = {MAIN_GROUP};")
    w("\t\tpackageReferences = (")
    w(f"\t\t\t{SPM_REF} /* XCRemoteSwiftPackageReference \"meta-wearables-dat-ios\" */,")
    w("\t\t);")
    w(f"\t\tproductRefGroup = {PRODUCTS_GROUP} /* Products */;")
    w('\t\tprojectDirPath = "";')
    w('\t\tprojectRoot = "";')
    w("\t\ttargets = (")
    w(f"\t\t\t{TARGET} /* RayVision */,")
    w("\t\t);")
    w("\t};")
    w("/* End PBXProject section */")
    w("")

    w("/* Begin PBXResourcesBuildPhase section */")
    w(f"\t{RESOURCES_PHASE} /* Resources */ = {{")
    w("\t\tisa = PBXResourcesBuildPhase;")
    w("\t\tbuildActionMask = 2147483647;")
    w("\t\tfiles = (")
    w("\t\t);")
    w("\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t};")
    w("/* End PBXResourcesBuildPhase section */")
    w("")

    w("/* Begin PBXSourcesBuildPhase section */")
    w(f"\t{SOURCES_PHASE} /* Sources */ = {{")
    w("\t\tisa = PBXSourcesBuildPhase;")
    w("\t\tbuildActionMask = 2147483647;")
    w("\t\tfiles = (")
    for i, _ in enumerate(SOURCES, start=1):
        bid = hid("CC", i)
        name = Path(SOURCES[i - 1]).name
        w(f"\t\t\t{bid} /* {name} in Sources */,")
    w("\t\t);")
    w("\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t};")
    w("/* End PBXSourcesBuildPhase section */")
    w("")

    w("/* Begin PBXTargetDependency section */")
    for oid, prod, label in [
        (TARGETDEP_CORE, PROD_CORE, "MWDATCore"),
        (TARGETDEP_CAMERA, PROD_CAMERA, "MWDATCamera"),
        (TARGETDEP_INPUTS, PROD_INPUTS, "MWDATInputs"),
    ]:
        w(f"\t{oid} /* {label} */ = {{isa = PBXTargetDependency; productRef = {prod} /* {label} */; }};")
    w("/* End PBXTargetDependency section */")
    w("")

    w("/* Begin XCBuildConfiguration section */")
    common_project = [
        "\t\t\tALWAYS_SEARCH_USER_PATHS = NO;",
        "\t\t\tCLANG_ENABLE_MODULES = YES;",
        "\t\t\tCLANG_ENABLE_OBJC_ARC = YES;",
        "\t\t\tCOPY_PHASE_STRIP = NO;",
        "\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;",
        "\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;",
        "\t\t\tGCC_NO_COMMON_BLOCKS = YES;",
        "\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.2;",
        "\t\t\tSDKROOT = iphoneos;",
    ]
    w(f"\t{PROJ_DEBUG} /* Debug */ = {{")
    w("\t\tisa = XCBuildConfiguration;")
    w("\t\tbuildSettings = {")
    for line in common_project:
        w(line)
    w("\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;")
    w("\t\t\tENABLE_TESTABILITY = YES;")
    w("\t\t\tGCC_OPTIMIZATION_LEVEL = 0;")
    w('\t\t\tGCC_PREPROCESSOR_DEFINITIONS = ("DEBUG=1", "$(inherited)");')
    w("\t\t\tONLY_ACTIVE_ARCH = YES;")
    w('\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";')
    w('\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";')
    w("\t\t};")
    w("\t\tname = Debug;")
    w("\t};")
    w(f"\t{PROJ_RELEASE} /* Release */ = {{")
    w("\t\tisa = XCBuildConfiguration;")
    w("\t\tbuildSettings = {")
    for line in common_project:
        w(line)
    w("\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";")
    w("\t\t\tENABLE_NS_ASSERTIONS = NO;")
    w("\t\t\tGCC_OPTIMIZATION_LEVEL = s;")
    w('\t\t\tSWIFT_COMPILATION_MODE = wholemodule;')
    w("\t\t};")
    w("\t\tname = Release;")
    w("\t};")

    target_common = [
        "\t\t\tCODE_SIGN_ENTITLEMENTS = RayVision/RayVision.entitlements;",
        "\t\t\tCODE_SIGN_STYLE = Automatic;",
        "\t\t\tCURRENT_PROJECT_VERSION = 1;",
        "\t\t\tGENERATE_INFOPLIST_FILE = NO;",
        "\t\t\tINFOPLIST_FILE = RayVision/Info.plist;",
        "\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.2;",
        "\t\t\tMARKETING_VERSION = 1.0.0;",
        '\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.rayvision.app;',
        '\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";',
        "\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;",
        "\t\t\tSWIFT_VERSION = 5.0;",
        '\t\t\tTARGETED_DEVICE_FAMILY = "1,2";',
    ]
    w(f"\t{TARGET_DEBUG} /* Debug */ = {{")
    w("\t\tisa = XCBuildConfiguration;")
    w("\t\tbuildSettings = {")
    for line in target_common:
        w(line)
    w("\t\t};")
    w("\t\tname = Debug;")
    w("\t};")
    w(f"\t{TARGET_RELEASE} /* Release */ = {{")
    w("\t\tisa = XCBuildConfiguration;")
    w("\t\tbuildSettings = {")
    for line in target_common:
        w(line)
    w("\t\t};")
    w("\t\tname = Release;")
    w("\t};")
    w("/* End XCBuildConfiguration section */")
    w("")

    w("/* Begin XCConfigurationList section */")
    for oid, label, configs in [
        (PROJ_CFG_LIST, 'PBXProject "RayVision"', [PROJ_DEBUG, PROJ_RELEASE]),
        (TARGET_CFG_LIST, 'PBXNativeTarget "RayVision"', [TARGET_DEBUG, TARGET_RELEASE]),
    ]:
        w(f"\t{oid} /* Build configuration list for {label} */ = {{")
        w("\t\tisa = XCConfigurationList;")
        w("\t\tbuildConfigurations = (")
        for c in configs:
            w(f"\t\t\t{c},")
        w("\t\t);")
        w("\t\tdefaultConfigurationIsVisible = 0;")
        w("\t\tdefaultConfigurationName = Release;")
        w("\t};")
    w("/* End XCConfigurationList section */")
    w("")

    w('/* Begin XCRemoteSwiftPackageReference section */')
    w(f'\t{SPM_REF} /* XCRemoteSwiftPackageReference "meta-wearables-dat-ios" */ = {{')
    w("\t\tisa = XCRemoteSwiftPackageReference;")
    w('\t\trepositoryURL = "https://github.com/facebook/meta-wearables-dat-ios";')
    w("\t\trequirement = {")
    w("\t\t\tkind = exactVersion;")
    w("\t\t\tversion = 1.1.0;")
    w("\t\t};")
    w("\t};")
    w("/* End XCRemoteSwiftPackageReference section */")
    w("")

    w("/* Begin XCSwiftPackageProductDependency section */")
    for oid, label in [(PROD_CORE, "MWDATCore"), (PROD_CAMERA, "MWDATCamera"), (PROD_INPUTS, "MWDATInputs")]:
        w(f"\t{oid} /* {label} */ = {{")
        w("\t\tisa = XCSwiftPackageProductDependency;")
        w(f'\t\tpackage = {SPM_REF} /* XCRemoteSwiftPackageReference "meta-wearables-dat-ios" */;')
        w(f"\t\tproductName = {label};")
        w("\t};")
    w("/* End XCSwiftPackageProductDependency section */")
    w("")

    w("\t};")
    w(f"\trootObject = {PROJECT} /* Project object */;")
    w("}")

    (PROJ / "project.pbxproj").write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"Generated {PROJ / 'project.pbxproj'}")


if __name__ == "__main__":
    main()
