"""Keep release IDs aligned with the fixed sprite, stage and equipment slots."""
from pathlib import Path
import json
HERE=Path(__file__).resolve().parent
# The original small sprite generators only cover the pre-Forest roster.
# Keep their previews separate from the shipped high-resolution atlases.
PROJECT=HERE.parents[1]
GAME=PROJECT/'build'/'legacy-preview'
ART=GAME/'art'/'havoc'
ART.mkdir(parents=True,exist_ok=True)
(GAME/'audio').mkdir(exist_ok=True)
def read(key):
    return json.loads((HERE/(key+'.json')).read_text(encoding='utf-8'))

def numbered(prefix, count, *, start=1, width=2):
    return [f'{prefix}_{i:0{width}d}' for i in range(start, start + count)]

def ordered(rows, ids, key='id'):
    if any(not isinstance(row, dict) or not isinstance(row.get(key), str) for row in rows):
        raise ValueError(f'Every catalog row needs a string {key}')
    by_id = {row[key]: row for row in rows}
    if len(by_id) != len(rows) or len(set(ids)) != len(ids):
        raise ValueError('Duplicate catalog ID')
    missing = set(ids) - by_id.keys()
    unknown = by_id.keys() - set(ids)
    if missing or unknown:
        raise ValueError(f'Catalog mismatch: missing {sorted(missing)}, unknown {sorted(unknown)}')
    return [by_id[uid] for uid in ids]

# Establish order before assigning position-dependent moves, platforms and stats.
castle=read('castle_registry')
castle['enemies'] = ordered(castle['enemies'], numbered('castle_enemy', 60, width=3))
castle['bosses'] = ordered(castle['bosses'], numbered('castle_boss', 6))
castle['stages'] = ordered(castle['stages'], numbered('castle_stage', 30))
castle['weapons'] = ordered(castle['weapons'], numbered('castle_weapon', 12))
holiday = ordered(read('roster'), numbered('holiday', 42))
map_ids = numbered('xmas', 4) + numbered('hanukkah', 4) + numbered('ny', 4) + numbered('mix', 3)
maps = ordered(read('maps')['maps'], map_ids) + castle['stages']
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
# Retain IDs for saved maps and enemy behavior. The original objects are
# now costumes, family crests, headdresses and handheld festival props.
roles={
 28:"Gingerbread baker",33:"Parade guard",34:"Bonfire porter",37:"Moonlit cantor",
 39:"Candle bearer",40:"Festival dancer",41:"Lantern runner",42:"Fire dancer",
 43:"Mint defender",44:"Night ranger",45:"Festival calligrapher",46:"Shield bearer",
 47:"Lantern watch",48:"Veiled illusionist",49:"Master of lights",50:"Festival king",
 51:"Lantern keeper",52:"Pageant champion",59:"Tower lookout",60:"Prism dancer",
 62:"Masquerade captain",63:"Master of revels",
 67:"Gatehouse guard",69:"Wall runner",71:"Bridge porter",72:"Locksmith",73:"Torch bearer",
 75:"Shield runner",76:"Winged sentry",77:"Banquet server",78:"Royal carver",
 79:"Chandelier acrobat",80:"Veiled courtier",82:"Standard bearer",83:"Pantry raider",
 85:"Court dancer",87:"Ink artist",89:"Book porter",90:"Quill runner",91:"Navigator",
 92:"Library attendant",93:"Folding artist",94:"Keeper of hours",95:"Royal notary",
 97:"Houndskin runner",98:"Copper smith",99:"Forge guard",100:"Blacksmith",
 101:"Lodestone adept",102:"Ash dancer",104:"Chain acrobat",105:"Glass artisan",
 107:"Winged dancer",108:"Stargazer",110:"High astronomer",111:"Prism guard",
 112:"Mist walker",114:"Meteor rider",115:"Eclipse knight",117:"Coin juggler",
 118:"Vault warden",119:"Mirror duelist",121:"Gem runner",122:"Court illusionist",
 124:"Royal herald",125:"Royal sentinel",127:"Captain of the gate",128:"Lord of the feast",
 129:"Royal cartographer",130:"Lord of the forge",131:"High astrologer",132:"Usurper king"}
aliases={41:"Eightfold Lamplighter",52:"Dreidel Masquerader",71:"Drawbridge Giant",78:"Banquet Brute",
 82:"Royal Standard Bearer",89:"Bookstack Bruiser",97:"Copper Hound",100:"Anvil Giant",
 104:"Chainwheel Acrobat",105:"Royal Glassblower",108:"Star Dial Reader",110:"Orrery Sage",
 114:"Meteor Jester",117:"Gilt Juggler",121:"Beetle Rider",124:"Throne Herald"}
props={69:"Split-toe boots",71:"Bridge beam",76:"Carved wing mantle",83:"Cupboard doors",
 89:"Leather-bound folios",97:"Houndskin boots",104:"Chain hoop",114:"Painted stone ball"}
for i,a in enumerate(holiday+castle['enemies']+castle['bosses']):
    uid=i+25
    mat='puzzle' if uid==66 else 'adult'
    role=roles.get(uid,a.get('style',a['role']))
    name=aliases.get(uid,a['name'])
    attack=a.get('attack',['Portcullis','Royal Feast','Star Chart','Steam Lock','Syzygy','False Throne'][i%6])
    add(a['id'],name,role,props.get(uid,a['weapon']),attack,mat,moves[i],motifs[i],a['role']=='boss' or uid>=127)
for i,(role,name,attack,prop,move,motif) in enumerate(extras):
    add('blackthorn_%02d'%(i+1),name,role,prop,attack,'adult' if i//4==2 else 'scout',move,motif,boss=move=='ledger')
# Three ranks share five readable attack silhouettes. IDs 155–169 are
# grouped by rank so that the encounters can ramp without random selection.
ranged=[
    ("Slingshot","Acorn Skip","pebble"),
    ("Trail Bow","Sky Ribbon","bow"),
    ("Crossbow","Twin Pins","cross"),
    ("Spark Rifle","Flash Line","sparkline"),
    ("Thunder Shotgun","Thunder Fan","thunder")]
for rank,names in [
    ("Cub Scout",["Benny Bark","Perry Pine","Nico Knot","Finn Fizz","Teddy Boom"]),
    ("Boy Scout",["Rowan Skip","Archie Reed","Gus Flint","Rory Spark","Sawyer Storm"]),
    ("Eagle Scout",["Clay Kestrel","Ash Arrow","Rook Talon","Phoenix Ray","Thundercrest"])]:
    for name,(weapon,attack,move) in zip(names,ranged):
        add("ranger_%02d"%(len(actors)-129),name,rank,weapon,attack,"scout",move,move)
add("vesper","Vesper, the Bell Thief","Exiled bell ringer","The stolen clapper","Last Toll",
    "adult","vesper","vesper",True)
assert len(actors)==146 and len(set(a['id'] for a in actors))==146
assert all(a["material"] in ("adult","scout","puzzle") for a in actors)
assert len(motifs)==len(moves)==108
weapons=[dict(key='chainsaw',name='Briar Chainsaw',price=15750,bonus=2,reach=100,delay=.18,perk='Hold CUT for a roaring combo',unlock=0)]
for a,(bonus,reach,delay) in zip(castle['weapons'],[(8,107,.48),(4,117,.23),(4,92,.29),(5,142,.37),(2,184,.41),(5,134,.35),(5,169,.39),(2,82,.18),(3,185,.41),(6,141,.37),(10,120,.48),(8,192,.36)]):
    weapons.append(dict(key=a['id'],name=a['name'],bonus=bonus,reach=reach,delay=delay,price=0,perk=a['attack'].capitalize(),unlock=int(a['unlock_stage'][-2:])))
# The first 146 generated profiles keep their slots. Append new IDs only after
# the last shipped slot. The two Forest overrides retain their original slots.
FOREST_ACTORS = (
    [f'river_{crew}_{slot}' for crew in range(1, 6) for slot in range(1, 7)]
    + ['river_piper', 'river_beacon', 'river_eddy', 'river_breaker', 'river_weir']
    + numbered('scout_festival', 18, start=0)
    + numbered('scout_keep', 12, start=0)
    + numbered('scout_trail', 10, start=0)
    + ['relay_tag', 'relay_wake', 'relay_sprout', 'relay_north', 'relay_relay']
)
FOREST_LEVELS = numbered('river', 5) + numbered('relay', 5)
FOREST_ITEMS = ['oar', 'grapnel', 'heliograph', 'weir_key']

def merge(rows, updates, new_ids, *, overrides=(), key='id'):
    base_ids = [row[key] for row in rows]
    if not set(overrides).issubset(base_ids) or set(new_ids).intersection(base_ids):
        raise ValueError('Invalid Forest replacement or overlapping release slots')
    forest = ordered(updates, [*overrides, *new_ids], key)
    replacements = {row[key]: row for row in forest[:len(overrides)]}
    return [replacements.get(row[key], row) for row in rows] + forest[len(overrides):]

if __name__=='__main__':
    forest=read('forest')
    actors = merge(actors, forest['ACTORS'], FOREST_ACTORS, overrides=('holiday_28', 'vesper'))
    levels = merge(levels, forest['LEVELS'], FOREST_LEVELS)
    weapons = merge(weapons, forest['ITEMS'], FOREST_ITEMS, key='key')
    if (len(actors), len(levels), len(weapons)) != (226, 55, 17):
        raise ValueError('Catalog and sprite sheet counts disagree')
    with (PROJECT/'game'/'scripts'/'havoc_data.gd').open('w',encoding='utf-8') as out:
        print('extends RefCounted\n# Generated by tools/havoc/catalog.py. Do not reorder legacy profiles.',file=out)
        for key,rows in [('ACTORS',actors),('LEVELS',levels),('ITEMS',weapons)]:
            print('const '+key+' = [',file=out)
            for r in rows:print('    '+json.dumps(r,ensure_ascii=False)+',',file=out)
            print(']',file=out)
