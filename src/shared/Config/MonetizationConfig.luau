--!strict
-- Configure numeric Creator Hub IDs here only. Do not reuse product IDs.
-- Price is the reference price in Studio. In live games use MarketplaceService.
local config:any = {
 EnableRealPurchases=false, GroupId=0,
 GamePassOrder={"DoubleCash","VIP","AutoCollect","AutoShow","AutoBeat","AutoStudio","DoubleXP","AutoUpgrade","Turbo","Luck","MegaArena","Legend","Skateboard","MagicCarpet"},
 GamePasses={
  DoubleCash={Id=0,GiftId=0,Price=199,Name="×2 Деньги навсегда"},
  VIP={Id=0,GiftId=0,Price=129,Name="VIP-Менеджер"},
  AutoCollect={Id=0,GiftId=0,Price=49,Name="Авто-сбор кассы"},
  AutoShow={Id=0,Price=149,Name="Авто-старт концерта"},
  AutoBeat={Id=0,Price=199,Name="Авто-пианино (ИИ-Бит)"},
  AutoStudio={Id=0,Price=99,Name="Авто-студия и релизы"},
  DoubleXP={Id=0,Price=119,Name="×2 Опыт навсегда"},
  AutoUpgrade={Id=0,GiftId=0,Price=149,Name="Авто-апгрейд площадки"},
  Turbo={Id=0,Price=99,Name="Турбо-Студия и Спотикайф"},
  Luck={Id=0,Price=89,Name="Удача Кодекса"},
  Legend={Id=0,Price=299,Name="Статус Легенды"},
  Skateboard={Id=0,Price=129,Name="Скейтборд"},
  MagicCarpet={Id=0,Price=299,Name="Ковёр-самолёт"},
  MegaArena={Id=0,GiftId=0,Price=699,Name="Мега-Арена Магната"},
 },
 DevProductOrder={"Starter","Giant","ServerHype","CashBoost","FinishTrack","Guest","OfflineDouble","XP1","XP3","Cash1","Cash2","Cash3","Cash4","WheelSpin1","WheelSpin5"},
 Products={
  CaseBasic={Id=0,Price=29,Name="Кейс артиста"},
  CaseNeon={Id=0,Price=49,Name="Неоновый VIP-кейс"},
  CaseLegend={Id=0,Price=99,Name="Легендарный кейс"},
  Starter={Id=0,Price=49,Name="Первая Сцена"},
  Giant={Id=0,Price=199,Name="Звезда неба",DurationSec=600},
  ServerHype={Id=0,Price=59,Name="Серверный Хайп",DurationSec=900},
  CashBoost={Id=0,Price=39,Name="Личный ×2 Кэш",DurationSec=1800},
  FinishTrack={Id=0,Price=19,Name="Завершить запись"},
  Guest={Id=0,Price=49,Name="Легендарный гость"},
  OfflineDouble={Id=0,Price=25,Name="×2 Офлайн-выручка"},
  XP1={Id=0,Price=29,Name="Пакет XP +1 уровень",Levels=1},
  XP3={Id=0,Price=69,Name="Мега-буст XP +3 уровня",Levels=3},
  WheelSpin1={Id=0,Price=19,Name="Колесо Фортуны • 1 прокрут",Spins=1},
  WheelSpin5={Id=0,Price=79,Name="Колесо Фортуны • 5 прокрутов",Spins=5},
  Cash1={Id=0,Price=29,Name="Стартовая пачка",GoalFraction=.35,MinCash=12500},
  Cash2={Id=0,Price=79,Name="Кейс продюсера",GoalFraction=1.2,MinCash=45000},
  Cash3={Id=0,Price=199,Name="Сейф лейбла",GoalFraction=3.5,MinCash=180000},
  Cash4={Id=0,Price=499,Name="Банк Магната",GoalFraction=10,MinCash=650000},
 },
 Badges={FirstConcert=0,FirstArtist=0,AllArtists=0,Level5=0,Level10=0,MegaStage=0},
}
for _,group in {config.GamePasses,config.Products} do
 for key,row in group do row.Key=key;row.FallbackRobux=row.Price;table.freeze(row) end
 table.freeze(group)
end
config.DevProducts=config.Products
return table.freeze(config)