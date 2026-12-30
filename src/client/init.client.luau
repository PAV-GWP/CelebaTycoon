--!strict

local UIController = require(script.Controllers.UIController)

require(script.Controllers.CityTraffic).start()
require(script.Controllers.SurfaceReadability).Start()

UIController.Init()
require(script.Controllers.JuiceController).Start()
task.spawn(require(script.Controllers.HubController).Init)
print("[CelebaTycoon] P1 client initialized")

task.spawn(require(script.Controllers.FortuneController).Init)
task.spawn(require(script.Controllers.MobilityController).Init)

task.spawn(require(script.Controllers.ObbyController).Init)
