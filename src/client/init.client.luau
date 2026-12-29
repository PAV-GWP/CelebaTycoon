--!strict

local UIController = require(script.Controllers.UIController)

require(script.Controllers.CityTraffic).start()
task.spawn(require(script.Controllers.NeighborCrowds).start)
UIController.Init()
print("[CelebaTycoon] P1 client initialized")
