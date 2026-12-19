import sys, re, pathlib
app = sys.argv[1]
a = pathlib.Path(app) / 'android'

def edit(p, f):
    t = p.read_text()
    n = f(t)
    if n == t:
        sys.exit(f'PATCH FAILED (no change): {p}')
    p.write_text(n)

settings = a / 'settings.gradle.kts'
edit(settings, lambda t: re.sub(
    r'(id\("com\.android\.application"\)[^\n]*\n)',
    r'\1    id("com.google.gms.google-services") version "4.4.2" apply false\n', t, count=1))

SC = '''    signingConfigs {
        create("release") {
            storeFile = file(System.getenv("KEYSTORE_PATH") ?: "")
            storePassword = "nemakours123"
            keyAlias = "nema"
            keyPassword = "nemakours123"
        }
    }
    buildTypes {'''

def fb(t):
    t = t.replace('id("dev.flutter.flutter-gradle-plugin")',
                  'id("dev.flutter.flutter-gradle-plugin")\n    id("com.google.gms.google-services")', 1)
    t = t.replace('minSdk = flutter.minSdkVersion', 'minSdk = 23')
    t = t.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
    return t.replace('    buildTypes {', SC, 1)
edit(a / 'app' / 'build.gradle.kts', fb)

edit(a / 'app' / 'src' / 'main' / 'AndroidManifest.xml', lambda t: t.replace(
    '<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1))
print('patched', app)
