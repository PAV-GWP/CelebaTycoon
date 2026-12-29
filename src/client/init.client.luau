--!strict

local UIController = require(script.Controllers.UIController)

require(script.Controllers.CityTraffic).start()
UIController.Init()
print("[CelebaTycoon] P1 client initialized")
