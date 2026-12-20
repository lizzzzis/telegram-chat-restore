#!/usr/bin/env python3
"""Pair two independent Chat Restore simulator UI tests. Fixture events only."""
import os, pathlib, plistlib, subprocess, sys, re, time, signal
P = pathlib.Path
out, products, jane, alice = sys.argv[1:]
out = P(out).resolve()
out.mkdir(parents=True,exist_ok=False)
products = P(products).resolve()
devices = {"Jane":jane, "Alice":alice}
assert jane != alice
base = max(products.glob('ChatRestoreDemo_*.xctestrun'), key=lambda p:p.stat().st_mtime)
test = plistlib.loads(base.read_bytes())
ui = test['ChatRestoreUITests']
ui['EnvironmentVariables']['CR_PAIR'] = '1'
ui['PreferredScreenCaptureFormat'] = 'screenshots'
ui['SystemAttachmentLifetime'] = 'keepNever'
run = products / 'RestorePair.xctestrun'
run.write_bytes(plistlib.dumps(test))
players, recorders, exchanges, routes, delivered = {}, {}, {}, {}, set()
begin = time.time()
def read(p):
    try: return p.read_text()
    except FileNotFoundError: return ''
def relay(role,name):
    if (role,name) in delivered: return
    p=routes[role]
    tmp=p.with_suffix('.next')
    tmp.write_text(read(p)+name+'\n')
    os.replace(tmp,p)
    delivered.add((role,name))
    print('%8.3f %s %s'%(time.time()-begin,role,name),flush=True)
def stop():
    for proc in recorders.values():
        if proc.poll() is None: proc.send_signal(signal.SIGINT)
    for proc in recorders.values(): proc.wait(timeout=30)
def check():
    for name,p in players.items():
        log = read(out/(name+'.log'))
        if p.poll() is not None or ' error: -[' in log or 'skipped (' in log:
            raise RuntimeError(name+': '+log[-620:])
    assert time.time()-begin < 156,'Pair timed out'
    time.sleep(.045)
for role,udid in devices.items():
    subprocess.run(['xcrun','simctl','status_bar',udid,'override','--time','09:41','--dataNetwork','wifi','--wifiBars','3','--cellularMode','active','--cellularBars','4','--batteryState','charged','--batteryLevel','100'],check=True)
    arg=['xcodebuild','test-without-building','-xctestrun',str(run),'-destination','platform=iOS Simulator,id='+udid,
         '-parallel-testing-enabled','NO','-only-testing:ChatRestoreUITests/ChatRestoreUITests/testTwoPhones'+role,
         '-resultBundlePath',str(out/(role+'.xcresult'))]
    players[role]=subprocess.Popen(arg,env=dict(os.environ,TEST_RUNNER_CR_PAIR='1'),stdout=(out/(role+'.log')).open('wb'),stderr=subprocess.STDOUT)
try:
    while len(routes)!=2:
        for role,udid in devices.items():
            if role in routes or 'Test Case' not in read(out/(role+'.log')): continue
            path=subprocess.run(['xcrun','simctl','get_app_container',udid,'design.local.ChatRestoreDemo','data'],text=True,capture_output=True)
            if path.returncode: continue
            log=P(path.stdout.strip())/'Library/Caches/restore-timing.txt'
            match=re.search(r' pair-([0-9A-F-]{36})',read(log))
            if not match or log.stat().st_mtime < begin: continue
            exchanges[role]=log
            routes[role]=log.with_name('restore-in-'+match[1])
            print(role+' ready',flush=True)
        check()
        if len(routes)!=2: time.sleep(.24)
    time.sleep(1.05)
    for role,udid in devices.items():
        recorders[role]=subprocess.Popen(['xcrun','simctl','io',udid,'recordVideo','--codec=h264',str(out/(role+'.mp4'))],
              stdout=(out/(role+'.record')).open('wb'),stderr=subprocess.STDOUT)
    while any('Recording started' not in read(out/(name+'.record')) for name in devices): check()
    time.sleep(.46)
    for name in devices: relay(name,'begin')
    while True:
        j,a = (set(x.split(' ')[-1] for x in read(exchanges[name]).splitlines()) for name in ('Jane','Alice'))
        if 'sent-reply' in j: relay('Alice','reply')
        if 'sent-reply' in j and 'blur' in j: relay('Alice','prepare')
        if 'created' in a: relay('Jane','request')
        if 'declined' in j: relay('Alice','declined')
        if 'confirmed' in j and 'receipt' in j: relay('Alice','confirmed')
        if 'sent-thanks' in a and 'blur' in a:
            if not hasattr(relay,'resumeAt'): relay.resumeAt=time.monotonic()+1.72
            if time.monotonic()>=relay.resumeAt: relay('Jane','thanks')
        if 'end' in j: break
        if 'fixture-failed' in j|a: raise RuntimeError('Fixture rejected the event')
        check()
finally:
    stop()
    for name in routes:
        (out/(name+'.txt')).write_text(read(exchanges[name]))
        relay(name,'stop')
    for proc in players.values():
        try: proc.wait(timeout=13)
        except subprocess.TimeoutExpired: proc.terminate()
assert all(proc.returncode==0 for proc in players.values())
for name in devices:
    assert 'testTwoPhones'+name+"]' passed" in read(out/(name+'.log'))
    assert (out/(name+'.mp4')).stat().st_size>10000
print('Pair passed')
