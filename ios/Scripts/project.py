from pathlib import Path
import plistlib,os
os.chdir(Path(__file__).resolve().parents[1])
objects={}
def uid(i): return f'{i:024X}'
def obj(i,isa,**kw):
    objects[uid(i)]=dict(isa=isa,**kw)
    return uid(i)
def configs(i,settings):
    ids=[]
    for j,name in enumerate(['Debug','Release']):
        opts=dict(settings)
        if not j: opts.update(ENABLE_TESTABILITY='YES',SWIFT_OPTIMIZATION_LEVEL='-Onone')
        ids.append(obj(i+j,'XCBuildConfiguration',name=name,buildSettings=opts))
    return obj(i+2,'XCConfigurationList',buildConfigurations=ids,defaultConfigurationName='Release',defaultConfigurationIsVisible='0')
groups=[]
products=[]
targets=[]
for n,(name,folder,sources,ext,kind) in enumerate([
 ('MusicDLStudio','MusicDLStudio',['App.swift','Studio.swift','Shared.swift','Transfers.swift','PythonCatalog.swift','Core.c','SiteSearch.swift'],'app','application'),
 ('StudioTests','Tests',['LyricsTests.swift'],'xctest','bundle.unit-test'),
 ('StudioUI','UITests',['Launch.swift'],'xctest','bundle.ui-testing')]):
    i=100+n*100
    refs=[obj(i+10+j,'PBXFileReference',path=f,sourceTree='<group>',lastKnownFileType='sourcecode.c.c' if f.endswith('.c') else 'sourcecode.swift') for j,f in enumerate(sources)]
    groups.append(obj(i+1,'PBXGroup',path=folder,children=refs,sourceTree='<group>'))
    files=[obj(i+20+j,'PBXBuildFile',fileRef=f) for j,f in enumerate(refs)]
    phase=obj(i+2,'PBXSourcesBuildPhase',files=files,buildActionMask='2147483647',runOnlyForDeploymentPostprocessing='0')
    product=obj(i+3,'PBXFileReference',path=name+'.'+ext,sourceTree='BUILT_PRODUCTS_DIR',explicitFileType='wrapper.cfbundle' if n else 'wrapper.application')
    products.append(product)
    settings=dict(PRODUCT_NAME=name,PRODUCT_BUNDLE_IDENTIFIER='com.arslanpioneer.'+name,GENERATE_INFOPLIST_FILE='YES',MARKETING_VERSION='0.6.0',CURRENT_PROJECT_VERSION='62',CODE_SIGN_STYLE='Automatic')
    deps=[]
    if n:
        proxy=obj(i+4,'PBXContainerItemProxy',containerPortal=uid(1),proxyType='1',remoteGlobalIDString=uid(100),remoteInfo='MusicDLStudio')
        deps=[obj(i+5,'PBXTargetDependency',target=uid(100),targetProxy=proxy)]
        if n==1: settings.update(TEST_HOST='$(BUILT_PRODUCTS_DIR)/MusicDLStudio.app/MusicDLStudio',BUNDLE_LOADER='$(TEST_HOST)')
        else: settings.update(TEST_TARGET_NAME='MusicDLStudio')
    else: settings.update(INFOPLIST_FILE='Resources/Info.plist',INFOPLIST_KEY_UIApplicationSceneManifest_Generation='YES',INFOPLIST_KEY_UILaunchScreen_Generation='YES')
    phases=[phase]
    if not n:
        settings.update(SWIFT_OBJC_BRIDGING_HEADER='MusicDLStudio/Core.h',ENABLE_USER_SCRIPT_SANDBOXING='NO',LD_RUNPATH_SEARCH_PATHS='$(inherited) @executable_path/Frameworks',ONLY_ACTIVE_ARCH='YES')
        lib=obj(400,'PBXFileReference',path='Python.xcframework',lastKnownFileType='wrapper.xcframework',sourceTree='<group>')
        groups.append(lib)
        common=dict(buildActionMask='2147483647',runOnlyForDeploymentPostprocessing='0')
        phases.append(obj(401,'PBXFrameworksBuildPhase',files=[obj(402,'PBXBuildFile',fileRef=lib)],**common))
        phases.append(obj(403,'PBXShellScriptBuildPhase',files=[],inputPaths=[],outputPaths=[],shellPath='/bin/bash',shellScript='bash "$PROJECT_DIR/Scripts/embed.sh"',name='Prepare Python libraries',alwaysOutOfDate='1',**common))
        phases.append(obj(404,'PBXCopyFilesBuildPhase',dstPath='',dstSubfolderSpec='10',name='Embed Frameworks',files=[obj(405,'PBXBuildFile',fileRef=lib,settings=dict(ATTRIBUTES=['CodeSignOnCopy','RemoveHeadersOnCopy']))],**common))
    targets.append(obj(i,'PBXNativeTarget',name=name,productName=name,productType='com.apple.product-type.'+kind,productReference=product,buildConfigurationList=configs(i+30,settings),buildPhases=phases,dependencies=deps,buildRules=[]))
prod=obj(3,'PBXGroup',children=products,name='Products',sourceTree='<group>')
main=obj(2,'PBXGroup',children=groups+[prod],sourceTree='<group>')
obj(1,'PBXProject',mainGroup=main,productRefGroup=prod,targets=targets,compatibilityVersion='Xcode 14.0',developmentRegion='en',knownRegions=['en','Base'],projectDirPath='',projectRoot='',buildConfigurationList=configs(10,dict(ONLY_ACTIVE_ARCH='YES',SWIFT_VERSION='5.0',SDKROOT='iphoneos',IPHONEOS_DEPLOYMENT_TARGET='17.0',TARGETED_DEVICE_FAMILY='1,2',CLANG_ENABLE_MODULES='YES')))
path=Path('MusicDLStudio.xcodeproj')
(path/'project.pbxproj').write_bytes(plistlib.dumps(dict(archiveVersion='1',objectVersion='56',classes={},objects=objects,rootObject=uid(1))))
Path('Resources/Info.plist').write_bytes(plistlib.dumps(dict(CFBundleDisplayName='MusicDL Studio',UIBackgroundModes=['audio'],UIFileSharingEnabled=True,LSSupportsOpeningDocumentsInPlace=True,UISupportedInterfaceOrientations=['UIInterfaceOrientation'+x for x in ['Portrait','PortraitUpsideDown','LandscapeLeft','LandscapeRight']])))
def ref(i):
    t=objects[targets[i]]
    return f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{targets[i]}" BuildableName="{objects[products[i]]["path"]}" BlueprintName="{t["name"]}" ReferencedContainer="container:MusicDLStudio.xcodeproj"/>'
tests=''.join(f'<TestableReference skipped="NO">{ref(i)}</TestableReference>' for i in (1,2))
schemes=path/'xcshareddata/xcschemes'
schemes.mkdir(parents=True,exist_ok=True)
(schemes/'MusicDLStudio.xcscheme').write_text(f'''<Scheme version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
<BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref(0)}</BuildActionEntry>
</BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"><Testables>{tests}</Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"><BuildableProductRunnable runnableDebuggingMode="0">{ref(0)}</BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release"><BuildableProductRunnable runnableDebuggingMode="0">{ref(0)}</BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release"/></Scheme>''')
