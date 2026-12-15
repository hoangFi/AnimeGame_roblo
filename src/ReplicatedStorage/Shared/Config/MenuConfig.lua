-- All prices/rewards are server-owned. Add production codes here, never in client UI.
return {
 Tabs={
  {id='Shop',label='Shop',icon='shop',subtitle='Build your signature game.'},
  {id='Inventory',label='Inventory',icon='inventory',subtitle='Your roster. Your starting lineup.'},
  {id='Index',label='Index',icon='index',subtitle='Discover every Baller in the collection.'},
  {id='Achievements',label='Achievements',icon='trophy',subtitle='Milestones worth chasing.'},
  {id='Profile',label='Profile',icon='profile',subtitle='Your journey on the court.'},
  {id='Codes',label='Codes',icon='code',subtitle='A little boost for your next big play.'},
  {id='Skins',label='Skins',icon='skin',subtitle='Wear the anime Ballers you have collected.'},
 },
 Codes={WELCOME={cash=100},HUSTLE={cash=250}},
 Achievements={
  {id='makes_10',name='First buckets',description='Make 10 baskets with your team.',stat='makes',goal=10,reward=150},
  {id='collect_5',name='A growing roster',description='Discover 5 different Ballers.',stat='discovered',goal=5,reward=300},
  {id='slots_3',name='Team builder',description='Unlock 3 court slots.',stat='slots',goal=3,reward=500},
  {id='makes_100',name='Finding your rhythm',description='Make 100 baskets with your team.',stat='makes',goal=100,reward=1500},
  {id='collect_15',name='Talent scout',description='Discover 15 different Ballers.',stat='discovered',goal=15,reward=2500},
  {id='slots_6',name='Full rotation',description='Unlock 6 court slots.',stat='slots',goal=6,reward=4000},
  {id='makes_500',name='Built for buckets',description='Make 500 baskets with your team.',stat='makes',goal=500,reward=7500},
  {id='collect_50',name='Collector mindset',description='Discover 50 different Ballers.',stat='discovered',goal=50,reward=12000},
 },
 SkinIds={'101','102','103','104','105','106'},
}
