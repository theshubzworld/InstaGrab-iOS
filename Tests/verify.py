"""Local iOS project and IPA checks. No dependencies outside Python's standard library."""
import json
import plistlib
import re
import struct
import sys
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
GROUP = 'com.apple.security.application-groups'
SUPPORT = ROOT / 'Support'
TARGETS = {'InstaGrabApp': 'App', 'InstaGrabShare': 'Share'}


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def info(target):
    return plistlib.loads((SUPPORT / (TARGETS[target] + '.plist')).read_bytes())


def check_sources():
    project = (ROOT / 'xtool.yml').read_text(encoding='utf8')
    group = plistlib.loads((SUPPORT / 'Shared.entitlements').read_bytes())[GROUP][0]
    check(project.count('entitlementsPath: Support/Shared.entitlements') == 2, 'Missing shared entitlements')
    check('iconPath: Support/AppIcon.png' in project, 'No icon configured')
    icon = (SUPPORT / 'AppIcon.png').read_bytes()
    check(icon[:8] == b'\x89PNG\r\n\x1a\n' and struct.unpack('>IIBB', icon[16:26]) ==
          (1024, 1024, 8, 2), 'Icon must be an opaque 1024px RGB PNG')
    manifest = (ROOT / 'Package.swift').read_text(encoding='utf8')
    for name, kind in TARGETS.items():
        check(name in manifest and 'product: ' + name in project, 'Target missing ' + name)
        check(f'infoPath: Support/{kind}.plist' in project, 'Wrong plist ' + name)
        data = info(name)
        check(data['NSPhotoLibraryAddUsageDescription'], 'Missing permission')
        check(data['CFBundleShortVersionString'] == '1.0.1' and data['CFBundleVersion'] == '3', 'Version mismatch')
        check('NSLocalNetworkUsageDescription' not in data and 'NSAppTransportSecurity' not in data,
              'Unexpected local networking or transport exception')
    ext = info('InstaGrabShare')['NSExtension']
    check(ext['NSExtensionPointIdentifier'] == 'com.apple.share-services', 'Wrong extension type')
    rules = ext['NSExtensionAttributes']['NSExtensionActivationRule']
    check(rules['NSExtensionActivationSupportsText'] and rules['NSExtensionActivationSupportsWebURLWithMaxCount'] == 1,
          'Share extension needs both text and URL support')
    source = '\n'.join(p.read_text(encoding='utf8') for p in (ROOT / 'Sources').rglob('*.swift'))
    check('@objc(' + ext['NSExtensionPrincipalClass'] + ')' in source, 'Unwired share controller')
    check('"' + group + '"' in source, 'App Group not recognized')
    check('sharedContainerIdentifier = Shared.group' in source, 'Missing background container')
    check('handleEventsForBackgroundURLSession' in source, 'Missing background delegate')
    check('kSecAttrAccessibleWhenUnlockedThisDeviceOnly' in source, 'Keychain storage missing')
    check(not re.search(r'\b(?:RAPID_API_KEY|X-RapidAPI-Key)\s*[:=]\s*"[^"]{10,}"', source), 'Hardcoded token')
    for stale in ('Shared.mode', 'Shared.address', 'localhost', 'http://', '/api/', 'post.server',
                  'api/health', 'api/download', 'api/profile', 'api/post', 'Test server'):
        check(stale not in source, 'Unexpected local networking or proxy code: ' + stale)
    api = (ROOT/'Sources/GrabCore/RapidAPI.swift').read_text(encoding='utf8')
    check('parts.scheme = "https"' in api and 'parts.host = host' in api and
          'let host = "instagram-scraper-api2.p.rapidapi.com"' in api, 'Missing HTTPS API origin')
    check('URLRequest(url: slide.source)' in source and source.count('X-RapidAPI-Key') == 1
          and 'X-RapidAPI-Key' in api, 'Check CDN request or API key isolation')
    for route in ('v1/post_info', 'v1.1/posts', 'v1.1/reels'):
        check('"' + route + '"' in api, 'Missing API route ' + route)
    print('PASS direct API routes, key placement, direct CDN requests and network permissions')
    app = ROOT / 'Sources/InstaGrabApp'
    ui = {p.stem: p.read_text(encoding='utf8') for p in app.glob('*.swift')}
    for screen in ('Library', 'Gallery', 'Home', 'Settings'):
        check('BackButton' in ui[screen], 'Missing Back control in ' + screen)
    check(ui['Home'].count('BackButton') == 3, 'Home, Explore and post preview need Back controls')
    check('TabHistory()' in ui['InstaGrabApp'] and 'TabHistory.swift' in
          (ROOT / 'Build-InstaGrab.ps1').read_text(), 'Tab history is missing from the app or tests')
    for marker in ('AVAssetImageGenerator', 'CGImageSourceCreateThumbnailAtIndex', 'url.isFileURL', 'cache.totalCostLimit'):
        check(marker in ui['LibraryArt'], 'Missing local preview component ' + marker)
    for marker in ('ShareLink', 'downloads.export', 'favourites', 'VideoPlayer', 'player?.pause()', 'SavedPhoto'):
        check(marker in ui['Gallery'], 'Missing viewer action ' + marker)
    check('LazyVGrid' in ui['Library'] and 'GallerySelection' in ui['Library'], 'Missing gallery entry point')
    print('PASS gallery and navigation source wiring')
    # Exercise the actual link expression on Windows before WSL compilation.
    short, expression = [json.loads(v) for v in re.findall(r'let pattern = (".*")', source)]
    check(re.search(short, 'https://instagram.com/share/reel/Abc_xyz/?igsh=123').group(1)
          == 'share/reel/Abc_xyz', 'Share token parsing')
    check(not re.search(short, 'https://badinstagram.com/share/reel/Abc_xyz/'), 'Share token host')
    for link, expected in [
        ('Watch https://www.instagram.com/reel/Abc_123-/?igsh=discard', 'Abc_123-'),
        ('instagram.com/theshubzworld/p/Code12/', 'Code12'),
        ('https://m.instagram.com/tv/videO9', 'videO9'),
        ('https://instagram.com/share/reel/short/', None),
        ('https://instagram.com.ex.net/reel/Abc/', None),
        ('https://bad.test/instagram.com/reel/Abc/', None),
        ('https://evilinstagram.com/reel/Abc/', None),
        ('https://instagram.com/creator/', None)]:
        result = re.search(expression, link)
        check((result.group(1) if result else None) == expected, 'Link mismatch: ' + link)
    print('PASS project, icon, entitlements, extension wiring and ten link checks')


def check_archive(path):
    recognized = (ROOT / 'Sources/GrabCore/Connection.swift').read_text(encoding='utf8')
    groups = []
    with ZipFile(path) as z:
        app = 'Payload/InstaGrabApp.app/'
        check(z.read(app + 'AppIcon.png') == (SUPPORT / 'AppIcon.png').read_bytes(), 'Stale app icon')
        for target, folder in zip(TARGETS, [app, app + 'PlugIns/InstaGrabShare.appex/']):
            packaged = plistlib.loads(z.read(folder + 'Info.plist'))
            check('NSLocalNetworkUsageDescription' not in packaged and 'NSAppTransportSecurity' not in packaged,
                  'Stale IPA with network exceptions. Rebuild InstaGrab.')
            for key in ('CFBundleVersion', 'CFBundleShortVersionString', 'CFBundleDisplayName'):
                check(packaged[key] == info(target)[key], 'Stale package ' + target)
            check(packaged['CFBundleExecutable'] == target, 'Unexpected executable')
            if target == 'InstaGrabShare':
                check(packaged['NSExtension'] == info(target)['NSExtension'], 'Unexpected extension settings')
            binary = z.read(folder + target)
            entries = [plistlib.loads(m) for m in re.findall(b'<plist[^>]*>.*?</plist>', binary, re.S)
                       if GROUP.encode() in m]
            actual = {g for entry in entries for g in entry.get(GROUP, [])}
            profile = folder + 'embedded.mobileprovision'
            if profile in z.namelist():
                xml = re.search(b'<plist[^>]*>.*?</plist>', z.read(profile), re.S)
                check(xml, 'Cannot read provisioning profile')
                actual &= set(plistlib.loads(xml.group())['Entitlements'].get(GROUP, []))
            groups.append(actual)
    common = groups[0] & groups[1]
    check(any('"' + g + '"' in recognized for g in common), 'No shared recognized group. Check xtool signing.')
    print('PASS archive structure and common App Group. Confirm device signing and sharing on the iPhone.')


if __name__ == '__main__':
    check_sources()
    if len(sys.argv) > 1:
        check_archive(Path(sys.argv[1]))
