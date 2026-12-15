"""Run actual MenuRules, MenuService and MenuView Lua; export native GUI layout previews.
Offline mocks check rules/layout/callback wiring, not Roblox rendering or avatar physics.
"""
from pathlib import Path
import sys, json, math
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools/.runtime'))
from lupa.lua54 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute((ROOT/'tools/menu_test_runtime.lua').read_text(encoding='utf-8-sig'))
g=lua.globals(); cache={}; overrides={}
for path in (ROOT/'src').rglob('*.lua'):
    parts=path.relative_to(ROOT/'src').as_posix()[:-4]
    g.Node(parts)
def require(node):
    path=node['_path']
    if path in overrides:return overrides[path]
    if path in cache:return cache[path]
    env=lua.table();env['script']=node
    lua.eval('function(e) return setmetatable(e,{__index=_G}) end')(env)
    code=(ROOT/'src'/f'{path}.lua').read_text(encoding='utf-8-sig')
    result=lua.eval('function(s,n,e) return assert(load(s,n,"t",e))() end')(code,path,env)
    cache[path]=result;return result
g.require=require
base='ReplicatedStorage/Shared/'
overrides[base+'Config/BallerAssets']=lua.eval('{CastKeyById={},CastLook={},Resolve=function()return nil end}')
config=require(g.Node(base+'Config/MenuConfig'))
rules=require(g.Node(base+'MenuRules'));g.Rules=rules
lua.execute('''
local d={cash=500,makes=9,slotsUnlocked=1,inventory={{id='105'},{id='105'}}}
assert(Rules.Progress(d).discovered==1)
assert(Rules.Owns(d,'105') and not Rules.Owns(d,'106'))
assert(Rules.Claim(d,'makes_10')==nil)
d.makes=10;assert(Rules.Claim(d,'makes_10')==150)
assert(Rules.Claim(d,'makes_10')==nil and Rules.Claim(d,'forged')==nil)
assert(Rules.Redeem(d,'  welcome ')==100)
assert(Rules.Redeem(d,'WELCOME')==nil and Rules.Redeem(d,'FORGED')==nil)
assert(Rules.Redeem(d,string.rep('A',41))==nil)
assert(Rules.PurchaseBall(d,{Id='Ice',Price=2500})==nil)
assert(not d.menu.balls.Ice)
assert(Rules.PurchaseBall(d,{Id='Street',Price=500})==-500)
assert(Rules.PurchaseBall(d,{Id='Street',Price=500})==nil)
assert(Rules.PurchaseBall(d,{Id='Exploit',Price=-100})==nil)
assert(Rules.EquipBall(d,'Ice')==nil)
assert(Rules.EquipBall(d,'Classic')==0 and d.menu.activeBall=='Classic')
local loaded={menu=d.menu,inventory={}};assert(Rules.Progress(loaded).discovered==1)
assert(Rules.Redeem(loaded,'WELCOME')==nil and Rules.Claim(loaded,'makes_10')==nil)
assert(Rules.Ensure({menu='bad',inventory={}}).activeBall=='Classic')
''')
print('PASS actual Lua rules: ownership, migration, discovery, repeat claims/codes, affordability, forged IDs')
# Keep external gameplay/skin services mocked while exercising actual snapshot and dispatcher.
overrides[base+'BallerR15']=lua.eval('{Has=function()return true end}')
services='ServerScriptService/Services/'
g.TEST_DATA=lua.eval("{loaded=true,cash=12500,makes=126,npcShots=310,slotsUnlocked=3,hoopTier=2,inventory={{uid='u1',id='105'},{uid='u2',id='104'},{uid='u3',id='102'},{uid='u4',id='001'},{uid='u5',id='103'}},equipped={['1']='u1',['2']='u2'}}")
overrides[services+'PlayerData']=lua.eval("{GetData=function()return TEST_DATA end,WaitForData=function()return TEST_DATA end,Add=function(_,key,n)assert(key=='Cash');TEST_DATA.cash=TEST_DATA.cash+n end}")
overrides[services+'PlotService']=lua.eval("{GetPlot=function()return TEST_PLOT end,OnClaimed=function(fn)PLOT_CALLBACK=fn end}")
overrides[services+'AvatarSkinService']=lua.eval("{Apply=function(_,r)APPLIED_ID=r.id;return true end,Clear=function()APPLIED_ID=nil end}")
g.TEST_PLOT=g.Instance.new('Model');g.TEST_PLAYER=g.Instance.new('Player');g.TEST_PLAYER.DisplayName='Court Captain';g.TEST_PLAYER.Name='HustlePlayer';g.TEST_PLAYER.UserId=123456
g.Services.Players= g.Instance.new('Players')
lua.execute('function Services.Players:GetPlayers()return {TEST_PLAYER}end')
service=require(g.Node(services+'MenuService'));g.MenuService=service
lua.execute('''
assert(not MenuService.Action(TEST_PLAYER,'EquipSkin','106').ok)
assert(not MenuService.Action(TEST_PLAYER,'EquipSkin','001').ok)
assert(MenuService.Action(TEST_PLAYER,'EquipSkin','105').ok and APPLIED_ID=='105')
assert(MenuService.Action(TEST_PLAYER,'UnequipSkin').ok and APPLIED_ID==nil)
assert(MenuService.Action(TEST_PLAYER,'BuyBall','Ice').ok and TEST_DATA.cash==10000)
assert(TEST_PLOT:GetAttribute('Ball')=='Ice')
assert(not MenuService.Action(TEST_PLAYER,'BuyBall','Ice').ok and TEST_DATA.cash==10000)
assert(not MenuService.Action(TEST_PLAYER,'BuyBall','forged').ok)
assert(not MenuService.Action(TEST_PLAYER,{},{}).ok)
assert(MenuService.Action(TEST_PLAYER,'ClaimAchievement','makes_10').ok and TEST_DATA.cash==10150)
assert(not MenuService.Action(TEST_PLAYER,'ClaimAchievement','makes_10').ok)
assert(MenuService.Action(TEST_PLAYER,'RedeemCode','HUSTLE').ok and TEST_DATA.cash==10400)
assert(not MenuService.Action(TEST_PLAYER,'RedeemCode','HUSTLE').ok)
local snap=MenuService.Snapshot(TEST_PLAYER)
assert(#snap.index==148 and #snap.items==5 and #snap.balls==8 and #snap.skins==6)
assert(snap.equippedCount==2 and snap.discovered==5 and snap.income>0)
MenuService.Init()
assert(Services.ReplicatedStorage.Remotes.MenuAction.OnServerInvoke(TEST_PLAYER,'EquipBall','Classic').ok)
assert(Services.ReplicatedStorage.Remotes.MenuAction.OnServerInvoke(TEST_PLAYER,'EquipBall','Classic').reason=='too_fast')
assert(Services.ReplicatedStorage.Remotes.GetMenuData.OnServerInvoke(TEST_PLAYER))
assert(Services.ReplicatedStorage.Remotes.GetMenuData.OnServerInvoke(TEST_PLAYER)==nil)
''')
print('PASS actual Lua service: snapshots, wallet mutations, ball attributes, skin authorization, RPC rate limits')
view=require(g.Node(base+'MenuView'))
snap=service.Snapshot(g.TEST_PLAYER)
# Add no artificial records: previews use real catalog + snapshot after the service tests.
state=lua.table_from({'cash':snap['cash'],'data':snap,'search':'','code':'','busy':False})
callbacks=lua.eval("{open=function()end,close=function()end,refresh=function()end,search=function()end,select=function()end,action=function()end,code=function()end}")
OUT=ROOT/'docs/ui/menu-v2';OUT.mkdir(parents=True,exist_ok=True)
def convert(v):
    if hasattr(v,'items'):return {k:convert(x) for k,x in v.items() if not str(k).startswith('_')}
    return v

def tree(node):
    p={}
    for k in ('ClassName','Name','Text','TextSize','TextColor3','Font','TextXAlignment','TextTruncate','Position','Size','AnchorPoint','Rotation','BackgroundColor3','BackgroundTransparency','BorderSizePixel','CornerRadius','CanvasSize'):
        if node[k] is not None:p[k]=convert(node[k])
    p['children']=[tree(c) for c in node.GetChildren(node).values()]
    return p
for file in ['MenuRules.lua','MenuView.lua','MenuIcons.lua','Config/MenuConfig.lua']:
    lua.eval('function(s)assert(load(s))end')((ROOT/'src/ReplicatedStorage/Shared'/file).read_text(encoding='utf-8-sig'))
for path in [ROOT/'src/ServerScriptService/Services/MenuService.lua',ROOT/'src/ServerScriptService/Services/AvatarSkinService.lua',ROOT/'src/StarterPlayer/StarterPlayerScripts/HUD.client.lua']:
    lua.eval('function(s)assert(load(s))end')(path.read_text(encoding='utf-8-sig'))
layouts=[]
for width,height,device in [(1600,900,'desktop'),(390,844,'phone'),(844,390,'landscape')]:
    for tab in ['Shop','Inventory','Index','Achievements','Profile','Codes','Skins']:
        state.tab=tab;state.selected=None
        parent=g.Instance.new('Frame')
        rendered=view.Render(parent,width,height,state,callbacks)
        panel=rendered.panel
        assert panel.Position.X.Offset>=0 and panel.Position.Y.Offset>=0
        assert panel.Position.X.Offset+panel.Size.X.Offset<=width
        assert panel.Position.Y.Offset+panel.Size.Y.Offset<=height
        # Every main action has a click handler, except explicitly disabled buttons.
        for obj in rendered.root.GetDescendants(rendered.root).values():
            if obj.ClassName=='TextButton' and obj.AutoButtonColor:
                assert len(obj.Activated.listeners)>0, obj.Text
        record={'width':width,'height':height,'device':device,'tab':tab,'tree':tree(rendered.root)}
        layouts.append(record)
        (OUT/f'{device}-{tab.lower()}.json').write_text(json.dumps(record,ensure_ascii=False),encoding='utf-8')
        rendered.root.Destroy(rendered.root)
    state.tab='Skins';state.selected=snap.skins[5]
    rendered=view.Render(g.Instance.new('Frame'),width,height,state,callbacks)
    assert rendered.preview.id=='105'
print('PASS native Lua view: 21 responsive page layouts, panel bounds, action wiring, three preview layouts')
(OUT/'layouts.json').write_text(json.dumps(layouts,ensure_ascii=False),encoding='utf-8')
print('MENU_TESTS_OK')
