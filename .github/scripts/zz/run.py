# TEST: sanal telefonda device_main'i çalıştırır; ekran görüntüsü, zorla kapatma ve sonuç toplama.
import subprocess, time, os, threading, queue, sys
PKG = "com.arrowtile.puzzle"
os.makedirs("zz-out", exist_ok=True)
def sh(*a): return subprocess.run(["adb", *a], capture_output=True)
def launch(): sh("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1")
print(sh("install", "-r", "zz.apk").stdout.decode()[-200:])
sh("shell", "settings", "put", "global", "hide_error_dialogs", "1"); sh("shell", "am", "broadcast", "-a", "android.intent.action.CLOSE_SYSTEM_DIALOGS"); time.sleep(20)
sh("logcat", "-c")
q = queue.Queue()
full = open("zz-out/logcat.txt", "w")
p = subprocess.Popen(["adb", "logcat", "-v", "raw", "flutter:V", "AndroidRuntime:E", "*:S"], stdout=subprocess.PIPE, text=True, errors="replace")
def rd():
    for l in p.stdout: full.write(l); full.flush(); q.put(l.rstrip())
threading.Thread(target=rd, daemon=True).start()
launch()
end = time.time() + 30 * 60
done = 0; bad = False
res = open("zz-out/sonuc.txt", "w")
while time.time() < end and done < 1:
    try: l = q.get(timeout=5)
    except queue.Empty: continue
    if "FATAL EXCEPTION" in l: bad = True; print("ÇÖKME", l)
    if "ZZ|" not in l: continue
    l = l[l.index("ZZ|") + 3:]
    print(l, flush=True); res.write(l + "\n"); res.flush()
    k, _, v = l.partition("|")
    if k == "HATA": bad = True
    if k == "SHOT":
        time.sleep(0.5)
        open(f"zz-out/{v}.png", "wb").write(sh("exec-out", "screencap", "-p").stdout)
    if k == "KILL":
        sh("shell", "am", "force-stop", PKG); time.sleep(3); launch()
    if k == "BITTI": done += 1
if not done: print("SÜRE DOLDU"); open("zz-out/son.png", "wb").write(sh("exec-out", "screencap", "-p").stdout)
p.kill()
sys.exit(1 if bad or not done else 0)
