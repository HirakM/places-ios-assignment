#!/usr/bin/env python3
"""Creates Places.xcodeproj from the sources in this folder."""

from __future__ import annotations

import os
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PROJECT = ROOT / "Places.xcodeproj"


def xid() -> str:
    return uuid.uuid4().hex[:24].upper()


APP_FILES = [
    "Places/PlacesApp.swift",
    "Places/Models/Coordinate.swift",
    "Places/Models/PlaceLocation.swift",
    "Places/Models/LocationDTO.swift",
    "Places/Utilities/CoordinateValidator.swift",
    "Places/Utilities/WikipediaPlacesDeepLink.swift",
    "Places/Utilities/AccessibilityID.swift",
    "Places/Services/HTTPClient.swift",
    "Places/Services/LocationsFetching.swift",
    "Places/Services/WikipediaOpening.swift",
    "Places/ViewModels/PlacesListViewModel.swift",
    "Places/Views/PlacesListView.swift",
    "Places/Views/PlaceRowView.swift",
    "Places/Views/CustomLocationView.swift",
]

TEST_FILES = [
    "PlacesTests/PlacesTests.swift",
]

ASSET = "Places/Assets.xcassets"
INFOPLIST = "Places/Info.plist"


def main() -> None:
    ids = {name: xid() for name in [
        "project", "root_group", "products", "places_group", "tests_group",
        "app_target", "test_target", "app_product", "test_product",
        "sources_app", "sources_test", "resources_app", "frameworks_app",
        "frameworks_test", "dep_test", "config_list_project",
        "config_list_app", "config_list_test",
        "debug_project", "release_project",
        "debug_app", "release_app", "debug_test", "release_test",
        "assets_ref", "info_ref",
    ]}
    file_ids = {path: xid() for path in APP_FILES + TEST_FILES}
    build_ids = {path: xid() for path in APP_FILES + TEST_FILES}
    assets_build = xid()

    # Group hierarchy helpers
    subgroup_ids = {
        "Models": xid(),
        "Utilities": xid(),
        "Services": xid(),
        "ViewModels": xid(),
        "Views": xid(),
    }

    def file_ref(path: str) -> str:
        name = Path(path).name
        return f'\t\t{file_ids[path]} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {name}; sourceTree = "<group>"; }};'

    file_refs = "\n".join(file_ref(p) for p in APP_FILES + TEST_FILES)
    file_refs += f"""
\t\t{ids['assets_ref']} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; }};
\t\t{ids['info_ref']} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};
\t\t{ids['app_product']} /* Places.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = Places.app; sourceTree = BUILT_PRODUCTS_DIR; }};
\t\t{ids['test_product']} /* PlacesTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = PlacesTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};
"""

    def build_file(path: str) -> str:
        name = Path(path).name
        return f'\t\t{build_ids[path]} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ids[path]} /* {name} */; }};'

    build_files = "\n".join(build_file(p) for p in APP_FILES + TEST_FILES)
    build_files += f"\n\t\t{assets_build} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {ids['assets_ref']} /* Assets.xcassets */; }};"

    def children_for(folder: str) -> str:
        paths = [p for p in APP_FILES if f"/{folder}/" in p or p.startswith(f"Places/{folder}/")]
        # APP paths look like Places/Models/...
        paths = [p for p in APP_FILES if f"Places/{folder}/" in p]
        return "\n".join(f"\t\t\t\t{file_ids[p]} /* {Path(p).name} */," for p in paths)

    root_swift = [p for p in APP_FILES if p.count("/") == 1]
    root_swift_children = "\n".join(f"\t\t\t\t{file_ids[p]} /* {Path(p).name} */," for p in root_swift)

    places_group = f"""
\t\t{ids['places_group']} /* Places */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{root_swift_children}
\t\t\t\t{subgroup_ids['Models']} /* Models */,
\t\t\t\t{subgroup_ids['Utilities']} /* Utilities */,
\t\t\t\t{subgroup_ids['Services']} /* Services */,
\t\t\t\t{subgroup_ids['ViewModels']} /* ViewModels */,
\t\t\t\t{subgroup_ids['Views']} /* Views */,
\t\t\t\t{ids['assets_ref']} /* Assets.xcassets */,
\t\t\t\t{ids['info_ref']} /* Info.plist */,
\t\t\t);
\t\t\tpath = Places;
\t\t\tsourceTree = "<group>";
\t\t}};
"""
    for folder, gid in subgroup_ids.items():
        places_group += f"""
\t\t{gid} /* {folder} */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{children_for(folder)}
\t\t\t);
\t\t\tpath = {folder};
\t\t\tsourceTree = "<group>";
\t\t}};
"""

    test_children = "\n".join(f"\t\t\t\t{file_ids[p]} /* {Path(p).name} */," for p in TEST_FILES)
    tests_group = f"""
\t\t{ids['tests_group']} /* PlacesTests */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{test_children}
\t\t\t);
\t\t\tpath = PlacesTests;
\t\t\tsourceTree = "<group>";
\t\t}};
"""

    app_sources = "\n".join(f"\t\t\t\t{build_ids[p]} /* {Path(p).name} in Sources */," for p in APP_FILES)
    test_sources = "\n".join(f"\t\t\t\t{build_ids[p]} /* {Path(p).name} in Sources */," for p in TEST_FILES)

    pbx = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{build_files}
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
{file_refs}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{ids['frameworks_app']} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{ids['frameworks_test']} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{ids['root_group']} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{ids['places_group']} /* Places */,
\t\t\t\t{ids['tests_group']} /* PlacesTests */,
\t\t\t\t{ids['products']} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{ids['products']} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{ids['app_product']} /* Places.app */,
\t\t\t\t{ids['test_product']} /* PlacesTests.xctest */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
{places_group}
{tests_group}
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{ids['app_target']} /* Places */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {ids['config_list_app']} /* Build configuration list for PBXNativeTarget "Places" */;
\t\t\tbuildPhases = (
\t\t\t\t{ids['sources_app']} /* Sources */,
\t\t\t\t{ids['frameworks_app']} /* Frameworks */,
\t\t\t\t{ids['resources_app']} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = Places;
\t\t\tproductName = Places;
\t\t\tproductReference = {ids['app_product']} /* Places.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
\t\t{ids['test_target']} /* PlacesTests */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {ids['config_list_test']} /* Build configuration list for PBXNativeTarget "PlacesTests" */;
\t\t\tbuildPhases = (
\t\t\t\t{ids['sources_test']} /* Sources */,
\t\t\t\t{ids['frameworks_test']} /* Frameworks */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{ids['dep_test']} /* PBXTargetDependency */,
\t\t\t);
\t\t\tname = PlacesTests;
\t\t\tproductName = PlacesTests;
\t\t\tproductReference = {ids['test_product']} /* PlacesTests.xctest */;
\t\t\tproductType = "com.apple.product-type.bundle.unit-test";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{ids['project']} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1600;
\t\t\t\tLastUpgradeCheck = 1600;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{ids['app_target']} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t}};
\t\t\t\t\t{ids['test_target']} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t\tTestTargetID = {ids['app_target']};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {ids['config_list_project']} /* Build configuration list for PBXProject "Places" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {ids['root_group']};
\t\t\tproductRefGroup = {ids['products']} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{ids['app_target']} /* Places */,
\t\t\t\t{ids['test_target']} /* PlacesTests */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{ids['resources_app']} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{assets_build} /* Assets.xcassets in Resources */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{ids['sources_app']} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{app_sources}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{ids['sources_test']} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{test_sources}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
\t\t{ids['dep_test']} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {ids['app_target']} /* Places */;
\t\t\ttargetProxy = {xid()} /* PBXContainerItemProxy */;
\t\t}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
\t\t{ids['debug_project']} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{ids['release_project']} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{ids['debug_app']} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_FILE = Places/Info.plist;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = Places;
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.abnamro.assignment.Places;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_STRICT_CONCURRENCY = complete;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{ids['release_app']} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_FILE = Places/Info.plist;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = Places;
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.abnamro.assignment.Places;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_STRICT_CONCURRENCY = complete;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{ids['debug_test']} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tBUNDLE_LOADER = "$(TEST_HOST)";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.abnamro.assignment.PlacesTests;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t\tTEST_HOST = "$(BUILT_PRODUCTS_DIR)/Places.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Places";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{ids['release_test']} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tBUNDLE_LOADER = "$(TEST_HOST)";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.abnamro.assignment.PlacesTests;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t\tTEST_HOST = "$(BUILT_PRODUCTS_DIR)/Places.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Places";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{ids['config_list_project']} /* Build configuration list for PBXProject "Places" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ids['debug_project']} /* Debug */,
\t\t\t\t{ids['release_project']} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{ids['config_list_app']} /* Build configuration list for PBXNativeTarget "Places" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ids['debug_app']} /* Debug */,
\t\t\t\t{ids['release_app']} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{ids['config_list_test']} /* Build configuration list for PBXNativeTarget "PlacesTests" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ids['debug_test']} /* Debug */,
\t\t\t\t{ids['release_test']} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */
\t}};
\trootObject = {ids['project']} /* Project object */;
}}
"""

    # Fix PBXContainerItemProxy - need a proper proxy object
    proxy_id = xid()
    pbx = pbx.replace(
        f"targetProxy = {pbx.split('targetProxy = ')[1].split(' /*')[0]} /* PBXContainerItemProxy */;",
        f"targetProxy = {proxy_id} /* PBXContainerItemProxy */;",
        1,
    )
    # Insert container item proxy section before PBXTargetDependency end... easier to regenerate dependency block
    container = f"""
/* Begin PBXContainerItemProxy section */
\t\t{proxy_id} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {ids['project']} /* Project object */;
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {ids['app_target']};
\t\t\tremoteInfo = Places;
\t\t}};
/* End PBXContainerItemProxy section */
"""
    pbx = pbx.replace("/* Begin PBXTargetDependency section */", container + "\n/* Begin PBXTargetDependency section */")

    PROJECT.mkdir(exist_ok=True)
    (PROJECT / "project.pbxproj").write_text(pbx)

    scheme_dir = PROJECT / "xcshareddata" / "xcschemes"
    scheme_dir.mkdir(parents=True, exist_ok=True)
    scheme = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{ids['app_target']}"
               BuildableName = "Places.app"
               BlueprintName = "Places"
               ReferencedContainer = "container:Places.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES"
      shouldAutocreateTestPlan = "YES">
      <Testables>
         <TestableReference
            skipped = "NO"
            parallelizable = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{ids['test_target']}"
               BuildableName = "PlacesTests.xctest"
               BlueprintName = "PlacesTests"
               ReferencedContainer = "container:Places.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{ids['app_target']}"
            BuildableName = "Places.app"
            BlueprintName = "Places"
            ReferencedContainer = "container:Places.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{ids['app_target']}"
            BuildableName = "Places.app"
            BlueprintName = "Places"
            ReferencedContainer = "container:Places.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    (scheme_dir / "Places.xcscheme").write_text(scheme)
    print(f"Wrote {PROJECT}")
    print(f"App target: {ids['app_target']}")
    print(f"Test target: {ids['test_target']}")


if __name__ == "__main__":
    main()
