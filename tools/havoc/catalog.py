"""Compile the handoff into stable game data. IDs are persistent, row indices are local."""
from pathlib import Path
import json
HERE=Path(__file__).resolve().parent
GAME=HERE.parents[1]/'game'
ART=GAME/'art'/'havoc'
ART.mkdir(exist_ok=True)
def read(key):
    return json.loads((HERE/(key+'.json')).read_text())
castle=read('castle_registry')
holiday=read('roster')
maps=read('maps')['maps']+castle['stages']
# The ground lane always passes beneath the one-way platforms.
platforms={
 0:[(368,224,34)],1:[(110,200,55),(650,200,55)],2:[(298,364,29)],3:[(48,164,60),(748,164,60)],
 4:[(50,142,31),(768,142,31)],5:[(144,184,48),(632,184,48)],6:[(350,220,44)],8:[(86,206,39),(668,206,39)],
 9:[(158,208,64),(592,208,64)],10:[(325,310,41)],12:[(62,208,56),(690,208,56)],14:[(55,220,42),(685,220,42)]}
for i,plats in enumerate([
 [(478,324,36)],[(270,420,50)],[(112,216,42),(628,216,42)],[(95,204,40),(299,198,80),(497,188,40)],[],
 [(290,380,73)],[],[(148,200,33),(348,264,66),(612,200,33)],[],[],
 [(90,269,40)],[(115,240,42),(355,250,81),(605,240,42)],[(200,246,55),(549,232,55)],[],[],
 [],[(243,472,42)],[(138,685,72)],[],[],
 [(70,208,34),(278,210,67),(488,225,97)],[(195,540,46)],[],[(115,315,54),(430,385,54)],[],
 [(75,210,50),(675,210,50)],[],[],[(81,341,62),(549,324,62)],[]]):
    platforms[i+15]=plats
levels=[dict(id=m['id'],name=m['name'],wing=m.get('wing',m.get('season')),ledges=platforms.get(i,[]),boss=m.get('boss_id','') or '') for i,m in enumerate(maps)]
extras=[
 ('Cub Scout','Pip Pine','Acorn Skips','Acorn pouch','ricochet','squirrel'),
 ('Cub Scout','Toby Tumble','Barrel Roll','Bedroll','roll','bear'),
 ('Cub Scout','Kit Redtail','Fox Hop','Signal pennant','leap','fox'),
 ('Cub Scout','Ollie Otter','River Run','Little paddle','slide','otter'),
 ('Boy Scout','Flynn Flint','Flint Flash','Spark lantern','flash','lamp'),
 ('Boy Scout','Ash Bramble','Briar Vault','Bramble staff','leap','vine'),
 ('Boy Scout','Miles Moss','Trail Mark','Map case','mark','map'),
 ('Boy Scout','Reed Swift','Double Whistle','Silver whistle','pair','feather'),
 ('Adult leader','Chief Rowan','Rowan Call','Ram horn','rally','horn'),
 ('Adult leader','Warden Moss','Oak Wall','Oak shield','guard','wall'),
 ('Adult leader','Captain Vale','Valley Echo','Camp gong','wave','gong'),
 ('Adult leader','Ranger Brisk','Cold Front','Frost lantern','slow','snow'),
 ('Eagle Scout','Ember Talon','Talon Dive','Copper glider','dive','wings'),
 ('Eagle Scout','Gale Crest','Sky Split','Cloud staff','fan','crest'),
 ('Eagle Scout','Peregrine','Falcon Feint','Merit pennant','blink','plume'),
 ('Eagle Scout','Northstar','Polar Light','Brass sextant','ray','star'),
 ('Senior Patrol Leader','Cal Knox','Roll Call','Twin pennant','rally','colors'),
 ('Assistant Senior Patrol Leader','Drew Beacon','Double Time','Signal bugle','flash','bugle'),
 ('Assistant Patrol Leader','Jay Birch','Ridge Guard','Birch badge','guard','badge'),
 ('Assistant Patrol Leader','Robin Rush','Switchback','Swallowtail flag','dodge','swallow'),
 ('Scribe','Eli Finch','Red Ink','Field journal','mark','notebook'),
 ('Scribe','Silas Quill','The Final Draft','Royal ledger','ledger','quill')]
moves="""bell fan lunge combo slow leap slide scatter smash sweep chain frost still santa
jab ricochet flash arc bash pair ray guard mark blink eight spin dark turn
speed cone triple sky dodge cork timer mirror rally ghost midnight dive toast clock
slam rally dash echo sweep blink arc guard roll gust
sweep smash rain mirror slow rally snap wave spin parry
bloom guard shove spiral arc flash fold timer barrier field
pounce spark puff bounce magnet drift mark dash glint rally
flutter ray speed orbit barrier blink flash roll eclipse constellation
spiral brace mirror glint roll fold rally beam ring lock
gate throne atlas forge eclipseboss crown""".split()
motifs="""bell holly cane cookie fork vine sled bauble soldier log horns frost moon santa
candle top lamps oil coin stars scroll shield lantern wisp flames king cage dreidel
baton pop hands rocket ribbon bottle clock prism horn phantom midnight fire goblet angel
gate flag spider bell bridge key cage cape shell gargoyle
tray table chandelier cloth apron banner cabinet drum fan crown
ink book shelves bird compass index chart clock seal atlas
hound visor boiler anvil magnet coal forge wheel glass marshal
moth dial comet orrery prism cloud scope meteor eclipse constellation
coins safe mirror keys beetle curtain horn drone obsidian regent
castellan throne tome furnace sunmoon hollow""".split()
actors=[]
def add(id,name,role,weapon,attack,material,move,motif,boss=False):
    melee='bell lunge combo leap slide smash sweep jab bash guard speed triple dodge dash roll snap spin parry shove pounce bounce flutter brace dive ghost drift'.split()
    kind=3 if boss else (1 if move in ['smash','bash','guard','brace','sweep','shove','parry'] else 0 if move in melee else 2)
    actors.append(dict(id=id,name=name,role=role,weapon=weapon,attack=attack,material=material,move=move,motif=motif,kind=kind))
for i,a in enumerate(holiday+castle['enemies']+castle['bosses']):
    n=i+1
    if n<=42:
        mat='adult' if n in [1,2,3,5,6,7,8,11,12,14,29,30,31,32,33,34,37,40,41] else 'spirit' if n in [13,18,24,36,38] else 'metal'
        mat={4:'wood',9:'wood',10:'wood',28:'relic',42:'puzzle'}.get(n,mat)
    else:
        mat={'construct':'metal','adult_humanoid':'adult','spirit':'spirit'}[a.get('target_class','construct')]
        if n-42 in [5,12,17,23,27+0,63] and mat=='metal':mat='wood'
    add(a['id'],a['name'],a.get('style',a['role']),a['weapon'],a.get('attack',['Portcullis','Royal Feast','Star Chart','Steam Lock','Syzygy','False Throne'][i%6]),mat,moves[i],motifs[i],a['role']=='boss' or n>102)
for i,(role,name,attack,prop,move,motif) in enumerate(extras):
    add('blackthorn_%02d'%(i+1),name,role,prop,attack,'adult' if i//4==2 else 'scout',move,motif,boss=move=='ledger')
assert len(actors)==130 and len(set(a['id'] for a in actors))==130
assert len(motifs)==len(moves)==108
weapons=[dict(key='chainsaw',name='Briar Chainsaw',price=15750,bonus=2,reach=100,delay=.18,perk='Hold CUT for a roaring combo',unlock=0)]
for a,(bonus,reach,delay) in zip(castle['weapons'],[(8,107,.48),(4,117,.23),(4,92,.29),(5,142,.37),(2,184,.41),(5,134,.35),(5,169,.39),(2,82,.18),(3,185,.41),(6,141,.37),(10,120,.48),(8,192,.36)]):
    weapons.append(dict(key=a['id'],name=a['name'],bonus=bonus,reach=reach,delay=delay,price=0,perk=a['attack'].capitalize(),unlock=int(a['unlock_stage'][-2:])))
if __name__=='__main__':
    with (GAME/'scripts'/'havoc_data.gd').open('w') as out:
        print('extends RefCounted\n# Generated by tools/havoc/catalog.py. Do not reorder legacy profiles.',file=out)
        for key,rows in [('ACTORS',actors),('LEVELS',levels),('ITEMS',weapons)]:
            print('const '+key+' = [',file=out)
            for r in rows:print('    '+json.dumps(r,ensure_ascii=False)+',',file=out)
            print(']',file=out)
