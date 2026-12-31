--!strict
--[[
Владельцу Music Concert Tycoon • цены в R$
1. File → Publish to Roblox… для отдельной приватной тестовой игры.
2. Game Settings → Security → Enable Studio Access to API Services → Save
   только для изолированной тестовой игры, если проверяются API. Профиль Studio здесь Mock.
3. create.roblox.com → нужная игра → Monetization. Конфиг не меняет цены на сайте!
4. Passes → Create a Pass → Sales → Item for Sale → цена → Save Changes → Copy Asset ID → Id.
   DoubleCash 129, VIP 149, AutoCollect 49, MagicCarpet 199, MegaArena 499, AutoShow 149,
   AutoBeat 79, AutoStudio 149, AutoUpgrade 79, DoubleXP 129, Turbo 99, Luck 79, Legend 219, Skateboard 119.
5. Developer Products → Create a Developer Product → название и цена → Product ID → Id.
   Starter 49, Giant 119, ServerHype 49, CashBoost 29, Cash1/2/3/4 29/79/199/499,
   WheelSpin1/5 19/79, XP1/3 29/69, CaseBasic/Neon/Legend 29/49/99,
   FinishTrack 19, Guest 49, OfflineDouble 25. Для подарков создайте отдельные
   продукты той же цены → GiftId. У каждого продукта свой ID. Не переиспользуйте ID.
6. Проверьте сводку [Commerce]. Для заполненных позиций EnableRealPurchases=true,
   при необходимости GroupId. Цена и выгода на клиенте учитывают региональную стоимость.
7. В Studio Play проверяйте покупку только при явном уведомлении Roblox о тесте без списания.
   Проверьте выдачу, повтор чека и Output. Сохранение в live проверяется отдельно.
   Не открывайте игру публике до завершения тестов.
]]
-- Configure numeric Creator Hub IDs here only. Do not reuse product IDs.
-- Price is the reference price in Studio. In live games use MarketplaceService.
local config:any = {
 EnableRealPurchases=false, GroupId=0,
 GamePassOrder={"DoubleCash","VIP","AutoCollect","AutoShow","AutoBeat","AutoStudio","DoubleXP","AutoUpgrade","Turbo","Luck","MegaArena","Legend","Skateboard","MagicCarpet"},
 GamePasses={
  DoubleCash={Id=0,GiftId=0,Price=129,Name="×2 Деньги навсегда"},
  VIP={Id=0,GiftId=0,Price=149,Name="VIP-Менеджер"},
  AutoCollect={Id=0,GiftId=0,Price=49,Name="Авто-сбор кассы"},
  AutoShow={Id=0,Price=149,Name="Авто-старт концерта"},
  AutoBeat={Id=0,Price=79,Name="Авто-пианино (ИИ-Бит)"},
  AutoStudio={Id=0,Price=149,Name="Авто-студия и релизы"},
  DoubleXP={Id=0,Price=129,Name="×2 Опыт навсегда"},
  AutoUpgrade={Id=0,GiftId=0,Price=79,Name="Авто-апгрейд площадки"},
  Turbo={Id=0,Price=99,Name="Турбо-Студия и Спотикайф"},
  Luck={Id=0,Price=79,Name="Удача Кодекса"},
  Legend={Id=0,Price=219,Name="Статус Легенды"},
  Skateboard={Id=0,Price=119,Name="Скейтборд"},
  MagicCarpet={Id=0,Price=199,Name="Ковёр-самолёт"},
  MegaArena={Id=0,GiftId=0,Price=499,Name="Мега-Арена Магната"},
 },
 DevProductOrder={"Starter","Giant","ServerHype","CashBoost","FinishTrack","Guest","OfflineDouble","XP1","XP3","Cash1","Cash2","Cash3","Cash4","WheelSpin1","WheelSpin5","CaseBasic","CaseNeon","CaseLegend"},
 Products={
  CaseBasic={Id=0,Price=29,Name="Кейс артиста"},
  CaseNeon={Id=0,Price=49,Name="Неоновый VIP-кейс"},
  CaseLegend={Id=0,Price=99,Name="Легендарный кейс"},
  Starter={Id=0,Price=49,Name="Первая Сцена"},
  Giant={Id=0,Price=119,Name="Звезда неба",DurationSec=600},
  ServerHype={Id=0,Price=49,Name="Серверный Хайп",DurationSec=900},
  CashBoost={Id=0,Price=29,Name="Личный ×2 Кэш",DurationSec=1800},
  FinishTrack={Id=0,Price=19,Name="Завершить запись"},
  Guest={Id=0,Price=49,Name="Легендарный гость"},
  OfflineDouble={Id=0,Price=25,Name="×2 Офлайн-выручка"},
  XP1={Id=0,Price=29,Name="Пакет XP +1 уровень",Levels=1},
  XP3={Id=0,Price=69,Name="Мега-буст XP +3 уровня",Levels=3},
  WheelSpin1={Id=0,Price=19,Name="Колесо Фортуны • 1 прокрут",Spins=1},
  WheelSpin5={Id=0,Price=79,Name="Колесо Фортуны • 5 прокрутов",Spins=5},
  Cash1={Id=0,Price=29,Name="Стартовая пачка",GoalFraction=0.40,MinCash=15000,ValueBadge=""},
  Cash2={Id=0,Price=79,Name="Кейс продюсера",GoalFraction=1.50,MinCash=55000,ValueBadge="+35% ВЫГОДА"},
  Cash3={Id=0,Price=199,Name="Сейф лейбла",GoalFraction=4.50,MinCash=220000,ValueBadge="+65% ВЫГОДА"},
  Cash4={Id=0,Price=499,Name="Банк Магната",GoalFraction=14.0,MinCash=850000,ValueBadge="×2.0 ВЫГОДА • ХИТ!"},
 },
 Badges={FirstConcert=0,FirstArtist=0,AllArtists=0,Level5=0,Level10=0,MegaStage=0},
}
for _,group in {config.GamePasses,config.Products} do
 for key,row in group do row.Key=key;row.FallbackRobux=row.Price;table.freeze(row) end
 table.freeze(group)
end
config.DevProducts=config.Products
return table.freeze(config)