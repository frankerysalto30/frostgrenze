import sys
import numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
from scipy.io import wavfile
SR=32000; rng=np.random.default_rng(7); O=sys.argv[1]+"/assets/sfx/"
def n(t): return rng.standard_normal(int(SR*t))
def f(x,k,c,o=2): return sosfilt(butter(o,c,k,fs=SR,output='sos'),x)
def bp(x,a,b,o=2): return f(x,'band',[a,b],o)
def T(t): return np.arange(int(SR*t))/SR
def ex(t,tau): return np.exp(-T(t)/tau)
# Obergrenze der Hoehen je Geraeusch (Hz) und sanftes Einschwingen, damit nichts schrill oder stechend klingt
CUT=dict(shot=3200,bolt=2600,reload=2600,empty=2200,swing=1100,hit=900,treefall=1800,crank=1500,breaker=1500,alarm=1100,power=1200,pickup=1300,build=1300,shiver=1500,fire=2600,wind=900,storm=1100,scream=1500,hurt=1200,die=1300,door=900,radio=1500,engine=500)
def save(name,x,peak=.8):
    c=CUT.get(name) or CUT.get(name.rstrip("0123456789")) or {"snow":1100,"chop":900,"wood":700,"growl":1400}.get(name.rstrip("0123456789"),2000)
    x=sosfilt(butter(3,c,'low',fs=SR,output='sos'),np.asarray(x,float))
    if name not in("slide","wind","storm","fire"): k=int(SR*.004); x[:k]*=np.linspace(0,1,k)
    x=np.asarray(x,float); x=x/np.abs(x).max()*peak; wavfile.write(O+name+".wav",SR,(x*32767).astype(np.int16))
def loop(x,fade=1.0):
    k=int(SR*fade); a=x[:-k].copy(); w=np.linspace(0,1,k); a[:k]=x[:k]*np.sqrt(w)+x[-k:]*np.sqrt(1-w); return a
def slow(t,rate,lo,hi):
    k=int(t*rate)+4; p=rng.uniform(lo,hi,k); return np.interp(T(t)*rate,np.arange(k),p)
def verb(x,t=1.2,wet=.3,lp=3000):
    ir=f(n(t),'low',lp)*ex(t,t/5); ir/=np.sqrt((ir**2).sum()); y=fftconvolve(np.r_[x,np.zeros(int(SR*t))],ir)[:len(x)+int(SR*t)]; return np.r_[x,np.zeros(int(SR*t))]+wet*y
def wind(t,g,howl):
    x=f(n(t),'low',420)*slow(t,.6,.4,1)*2+bp(n(t),500,1600)*slow(t,.9,.05,.5)*g
    for fr in(310,470,690):
        fm=fr*(1+.12*(slow(t,.4,-1,1))); ph=np.cumsum(fm)/SR*2*np.pi; x+=howl*np.sin(ph+.4*f(n(t),'low',30)*3)*slow(t,.5,0,1)**3*.25
    return loop(x,1.5)
save("wind",wind(13.5,.5,.35),.5); save("storm",wind(13.5,1.6,.9)+0,.8)
c=f(n(6),'low',300)*.25+bp(n(6),800,3000)*.05
for _ in range(110):
    p=rng.integers(0,len(c)-3000); a=rng.uniform(.1,1)**2; L=rng.integers(200,1800); c[p:p+L]+=a*bp(n(.1),900,rng.uniform(3000,9000))[:L]*np.exp(-np.arange(L)/(L/5))
save("fire",loop(c),.6)
s=f(n(.9),'low',6500)*ex(.9,.035)*1.6+f(n(.9),'low',700)*ex(.9,.12)*2.2+np.sin(2*np.pi*(55*T(.9)+40*.04*(1-np.exp(-T(.9)/.04))))*ex(.9,.09)*1.5
save("shot",np.tanh(verb(s,2.4,.55,2200)*1.6),.95)
def click(fr,t=.06,tau=.012): return sum(np.sin(2*np.pi*k*T(t))*ex(t,tau*r) for k,r in fr)+f(n(t),'high',2500)*ex(t,.004)*1.5
def seq(t,ev):
    x=np.zeros(int(SR*t))
    for at,y,g in ev: i=int(at*SR); y=y[:len(x)-i]; x[i:i+len(y)]+=y*g
    return x
c1=click([(2100,1),(3300,.7),(5100,.4)]); c2=click([(1500,1),(2700,.8)]); sl=bp(n(.12),1500,6000)*np.hanning(int(SR*.12))*.5
save("bolt",seq(.75,[(.02,c1,1),(.10,sl,1),(.24,c2,1.2),(.42,sl,1),(.55,c2,1),(.62,c1,1.2)]),.3)
save("reload",seq(2.0,[(.1,c1,1),(.2,sl,1),(.5,c2,.7),(.8,c2,.8),(1.1,c2,.7),(1.4,c2,.8),(1.7,sl,1),(1.85,c1,1.3)]),.3)
save("empty",click([(2600,1),(4100,.6)]),.25)
save("swing",bp(n(.32),500,2200)*np.hanning(int(SR*.32))**2,.35)
for i in range(3):
    save(f"chop{i}",np.tanh((bp(n(.35),250,1800)*ex(.35,.03)*2+np.sin(2*np.pi*(170+20*i)*T(.35))*ex(.35,.05)*1.5+f(n(.35),'high',3000)*ex(.35,.01))),.7)
save("hit",f(n(.3),'low',900)*ex(.3,.04)*2+np.sin(2*np.pi*80*T(.3))*ex(.3,.06),.8)
cr=seq(3,[(t,f(n(.08),'band',[400,4500])*ex(.08,.015),g) for t,g in zip(np.sort(rng.uniform(0,1.4,40)),rng.uniform(.2,1,40))]); cr+=seq(3,[(1.6,f(n(1.2),'low',500)*ex(1.2,.18),3.5),(1.6,bp(n(1.2),500,4000)*ex(1.2,.25),.8)])
save("treefall",cr,.8)
# Schritt im Schnee: weiches, dumpfes Eindruecken mit feinem Knirschen darunter
for i in range(4):
    t=T(.38); press=np.interp(t,[0,.05,.14,.24,.38],[0,1,.55,.35,0])**1.5; g=np.repeat(rng.uniform(.35,1,len(t)//180+1),180)[:len(t)]; g=f(g,'low',90)
    save(f"snow{i}",bp(n(.38),160,520)*press*1.0+bp(n(.38),450,1000)*press*g*.55,.35)
for i in range(3): save(f"wood{i}",f(n(.25),'low',500+80*i)*ex(.25,.03)*2+np.sin(2*np.pi*(95+12*i)*T(.25))*ex(.25,.05)+click([(700,.2)],.25,.01)*.1,.5)
def growl(t,f0,sh):
    env=np.interp(T(t),[0,t*.15,t*.6,t],[0,1,.7,0]); fr=f0*(1+sh*np.sin(2*np.pi*T(t)/t*1.3))*(1+.05*slow(t,18,-1,1)); ph=np.cumsum(fr)/SR
    src=(2*(ph%1)-1)*(1+.7*slow(t,30,-1,1))+n(t)*.35; y=bp(src,280,620)*1.2+bp(src,850,1300)*.7+bp(src,2200,2900)*.25; return verb(np.tanh(y*env*2.5),.6,.25)
for i,(t,h,s) in enumerate([(1.6,62,.2),(2.2,54,-.2),(1.1,78,.35)]): save(f"growl{i}",growl(t,h,s),.7)
save("scream",growl(1.5,170,.4),.85); save("die",growl(1.8,90,-.45),.75)
g=sum(np.sin(2*np.pi*np.cumsum(k*(1+.03*slow(3,3,-1,1)))/SR)*slow(3,5,.1,1)*a for k,a in((74,1),(149,.7),(223,.5),(391,.35),(612,.25)))+bp(n(3),200,1500)*slow(3,9,.05,.6)
save("door",verb(g*np.interp(T(3),[0,.2,2.6,3],[0,1,.8,0]),1.5,.4),.75)
save("crank",seq(.5,[(k*.12,click([(900,1),(1700,.7)]),.8) for k in range(4)]),.35)
save("breaker",verb(seq(.3,[(0,click([(420,1.5),(1300,1),(2300,.5)],.12,.03),1)]),.7,.25),.6)
t=T(2.4); save("alarm",verb(np.sign(np.sin(2*np.pi*np.cumsum(np.where((t%.8)<.4,520,390))/SR))*.5+0*t,.8,.3),.5)
t=T(4); save("power",verb(np.sin(2*np.pi*np.cumsum(np.interp(t,[0,3,4],[18,100,100]))/SR)*np.interp(t,[0,1,4],[0,1,.6])+.5*np.sin(2*np.pi*np.cumsum(np.interp(t,[0,3,4],[36,200,200]))/SR),1,.3),.6)
save("pickup",seq(.35,[(0,bp(n(.2),600,3500)*np.hanning(int(SR*.2)),1),(.16,click([(900,.5)]),.3)]),.4)
save("build",seq(.9,[(k,bp(n(.2),300,2500)*ex(.2,.018)*2+np.sin(2*np.pi*230*T(.2))*ex(.2,.03),g) for k,g in((0,1),(.28,.9),(.55,1.1))]),.65)
save("heart",seq(1,[(.0,np.sin(2*np.pi*48*T(.3))*ex(.3,.06),1),(.24,np.sin(2*np.pi*42*T(.3))*ex(.3,.07),.7)]),.8)
sh=bp(n(1.6),1000,3800)*(np.interp(T(1.6),[0,.5,.7,1.6],[0,1,.1,0])+np.interp(T(1.6),[0,.7,1.1,1.6],[0,0,.7,0]))*(1+.8*np.sin(2*np.pi*9*T(1.6))); save("shiver",sh,.35)
save("hurt",growl(.5,130,-.3),.6)

# Funkrauschen, ganz leise anschwellend, und Dieselmotor im Leerlauf
save("radio",bp(n(1.1),350,1400)*slow(1.1,14,.3,1)*np.hanning(int(SR*1.1))**.5*.6+np.sin(2*np.pi*620*T(1.1))*np.interp(T(1.1),[0,.05,.12,.16,1.1],[0,.3,.3,0,0]),.4)
t=T(4.5); k=np.sin(2*np.pi*13*t); save("engine",loop(np.tanh((np.sin(2*np.pi*39*t)+.7*np.sin(2*np.pi*78*t+.4)+.4*np.sin(2*np.pi*26*t))*(1+.35*k)+f(n(4.5),'low',240)*(.6+.5*np.maximum(k,0))),.5),.6)
# Lawine: tiefes Grollen. Schiffshorn: tief und weich, zwei Toene
save("rumble",loop(np.tanh((f(n(6),'low',90,3)*6*slow(6,4,.5,1)+f(n(6),'low',420)*slow(6,9,.1,.5)))),.8)
t=T(3.6); e=np.interp(t,[0,.35,2.6,3.6],[0,1,.9,0]); save("horn",verb(e*(np.sin(2*np.pi*87*t)+.6*np.sin(2*np.pi*110*t)+.35*np.sin(2*np.pi*174*t)+.15*np.sin(2*np.pi*261*t)),2.2,.35),.7)
# Lockboje: ein einziger tiefer Ton, der langsam schwebt. Ganze Schwingungen, damit die Schleife nahtlos ist
t=T(6); save("lure",(np.sin(2*np.pi*98*t)+.5*np.sin(2*np.pi*98.5*t)+.35*np.sin(2*np.pi*147*t)+.12*np.sin(2*np.pi*196*t))*(.65+.35*np.sin(2*np.pi*t/3)),.5)
# Hund: zweimal kurz und dunkel bellen, dazu ein leises Winseln
def bark(f0): t=T(.22); p=np.cumsum(np.interp(t,[0,.04,.22],[f0*.8,f0*1.25,f0*.7]))/SR*2*np.pi; return f(np.tanh(1.6*(np.sin(p)+.55*np.sin(2*p)+.3*np.sin(3*p)+.5*bp(n(.22),300,1400))),'low',1500)*np.interp(t,[0,.012,.08,.22],[0,1,.6,0])
save("bark",verb(seq(.75,[(0,bark(235),1),(.30,bark(215),.85)]),.5,.18),.55)
t=T(1.0); save("whine",np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.3,1],[430,560,390]))/SR)*np.interp(t,[0,.15,.6,1],[0,1,.5,0])*(1+.25*np.sin(2*np.pi*17*t)),.25)
# Klangstein: ein weicher, runder Ton (Tonhoehe kommt ueber das Abspieltempo)
t=T(2.2); save("tone",verb((np.sin(2*np.pi*220*t)+.35*np.sin(2*np.pi*440.6*t)*np.exp(-t/.5)+.12*np.sin(2*np.pi*1188*t)*np.exp(-t/.12))*np.exp(-t/.7)*np.interp(t,[0,.02,2.2],[0,1,1]),1.6,.35),.5)
save("slide",loop(f(n(5),"low",420)*slow(5,3,.7,1)+bp(n(5),300,900)*.35*slow(5,5,.5,1),1.0),.45)
