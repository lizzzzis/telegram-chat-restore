from pathlib import Path
import subprocess, shutil, sys
from tempfile import TemporaryDirectory
base = Path.cwd()
if len(sys.argv) != 2:
    raise SystemExit("Run python3 Checks/Sync.py /path/to/clean/Telegram-iOS from the ChatRestore directory.")
ref = Path(sys.argv[1]).resolve(strict=True)
pinned = "4334a025cfdfcbf10ed5d98d5f07914797e7c19f"
if subprocess.check_output(["git","rev-parse","HEAD"], cwd=ref, text=True).strip() != pinned:
    raise SystemExit("Use the pinned Telegram-iOS revision from SOURCES.md.")
if subprocess.check_output(["git","status","--porcelain","--","submodules/ChatListUI"], cwd=ref, text=True).strip():
    raise SystemExit("ChatListUI has changes. Supply a separate clean checkout.")
scratch = TemporaryDirectory()
root = Path(scratch.name)
client = root / "client"
sub = Path("submodules/ChatListUI")
build = sub / "BUILD"
controller = sub / "Sources/ChatListController.swift"
files = [build, controller]
(client/controller).parent.mkdir(exist_ok=True,parents=True)
text = (ref/build).read_text().replace("swift_library(", '''config_setting(
    name = "chat_restore_debug",
    values = {"compilation_mode": "dbg"},
)

swift_library(''', 1).replace('''        "-warnings-as-errors",
    ],''','''        "-warnings-as-errors",
    ] + select({
        ":chat_restore_debug": ["-DCHAT_RESTORE_DEMO"],
        "//conditions:default": [],
    }),
    data = select({
        ":chat_restore_debug": glob(["ChatRestoreArt.xcassets/**", "ChatRestoreMetal/*.metal"]),
        "//conditions:default": [],
    }),''',1)
(client/build).write_text(text)
text = (ref/controller).read_text()
needle = '''            var items: [ContextMenuItem] = []
            if let id = id {
                items.append(.action(ContextMenuActionItem(text: self.presentationData.strings.ChatList_EditFolder'''
assert text.count(needle) == 1
entry = '''            var items: [ContextMenuItem] = []
            #if CHAT_RESTORE_DEMO && targetEnvironment(simulator)
            if #available(iOS 17.0, *) {
                items.append(.action(ContextMenuActionItem(text: "Chat Restore Demo", icon: { theme in
                    return UIImage(systemName: "clock.arrow.circlepath")?.withTintColor(theme.contextMenu.primaryColor, renderingMode: .alwaysOriginal)
                }, action: { [weak self] c, _ in
                    c?.dismiss(completion: { [weak self] in
                        guard let self else { return }
                        MainActor.assumeIsolated {
                            let host = makeChatRestoreController(dark: self.presentationData.theme.overallDarkAppearance, cancel: self.presentationData.strings.Common_Cancel)
                            self.context.sharedContext.applicationBindings.presentNativeController(host)
                        }
                    })
                })))
            }
            #endif
'''
text = text.replace(needle, entry + needle.split("\n",1)[1])
(client/controller).write_text(text)
for p in list((base/'ChatRestoreDemo/App').glob('*.swift'))+[base/'Checks/Presenter.swift']:
    if p.name=='ChatRestoreDemoApp.swift': continue
    rel = sub / "Sources/ChatRestore" / ('CR'+p.name)
    files.append(rel)
    path=client/rel
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text('#if CHAT_RESTORE_DEMO && targetEnvironment(simulator)\n' + p.read_text().rstrip() + '\n#endif\n')
metal=sub/'ChatRestoreMetal/ChatRestoreDust.metal'
(client/metal).parent.mkdir(exist_ok=True,parents=True)
shutil.copyfile(base/'ChatRestoreDemo/App/ChatRestoreDust.metal',client/metal)
files.append(metal)
catalog=base/'ChatRestoreDemo/App/Art.xcassets'
for asset in sorted(catalog.rglob('*')):
    if not asset.is_file() or asset.name.startswith('.'): continue
    rel=sub/'ChatRestoreArt.xcassets'/asset.relative_to(catalog)
    files.append(rel)
    (client/rel).parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(asset,client/rel)
with TemporaryDirectory(dir=root) as tmp:
    for rel in files:
        for folder,src in [('a',ref),('b',client)]:
            if folder == 'a' and rel not in [build,controller]: continue
            dst=Path(tmp)/folder/rel
            dst.parent.mkdir(exist_ok=True,parents=True)
            shutil.copyfile(src/rel,dst)
    diff = subprocess.run(['git','diff','--binary','--no-index','--no-prefix','--','a','b'],cwd=tmp,capture_output=True,text=True)
    assert diff.returncode == 1, diff.stderr
    patch=root/'telegram-ios.patch'
    patch.write_text(diff.stdout.replace("diff --git b/submodules/", "diff --git a/submodules/"))
    subprocess.run(['git','apply','--check','--whitespace=error',str(patch)],cwd=ref,check=True)
    shutil.copyfile(patch,base/"telegram-ios.patch")
    print("Patch verified on",subprocess.check_output(['git','rev-parse','HEAD'],cwd=ref,text=True).strip())
scratch.cleanup()
