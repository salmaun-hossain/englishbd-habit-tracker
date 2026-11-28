import subprocess,time,pathlib,sys
adb='/tmp/wht-toolchain-501/android-build/platform-tools/adb'; device=['-s','emulator-5564']; pkg='com.englishbd.habittracker'; root=pathlib.Path('.')
def run(*args): return subprocess.run([adb,*device,*args],capture_output=True,check=True)
def capture(screen,concept,path,dark=False):
 run('shell','am','force-stop',pkg)
 run('shell','am','start','-n',pkg+'/.MainActivity','--es','screen',screen,'--es','concept',concept,'--ez','dark',str(dark).lower())
 time.sleep(5.5)
 data=run('exec-out','screencap','-p').stdout
 if not data.startswith(b'\x89PNG'): raise RuntimeError('invalid screenshot '+str(path))
 path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(data);print(str(path),flush=True)
review=[('01-home-light','home',False),('02-home-dark','home',True),('03-create-habit','create',False),('04-habit-templates','templates',False),('05-habit-details','details',False),('06-daily-check-in','checkin',False),('07-weekly-calendar','weekly',False),('08-monthly-calendar','monthly',False),('09-progress-dashboard','progress',False),('10-streak-heatmap','heatmap',False),('11-reminder-settings','reminders',False),('12-home-screen-widget','widget',False),('13-premium-paywall','premium',False),('14-settings','settings',False),('15-empty-state','empty',False),('16-error-state','error',False)]
for name,screen,dark in review: capture(screen,'b',root/'design/review/v1'/f'{name}.png',dark)
if '--all-concepts' in sys.argv:
 for concept in 'abc':
  for name,screen in [('01-home','home'),('02-create','create'),('03-calendar','monthly'),('04-details','details'),('05-progress','progress'),('06-premium','premium')]:
   capture(screen,concept,root/f'design/concepts/concept-{concept}'/f'{name}.png')
