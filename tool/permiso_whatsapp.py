# Agrega <queries> al AndroidManifest para abrir WhatsApp en Android 11+
import sys

f = sys.argv[1]
t = open(f, encoding="utf-8").read()
if 'android:scheme="https"' not in t:
    q = ('<queries>\n        <intent>\n            <action android:name="android.intent.action.VIEW" />\n'
         '            <data android:scheme="https" />\n        </intent>\n    </queries>\n    <application')
    t = t.replace("<application", q, 1)
    open(f, "w", encoding="utf-8").write(t)
print("Permiso de WhatsApp OK")
