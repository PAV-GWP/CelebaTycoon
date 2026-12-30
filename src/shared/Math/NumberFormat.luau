--!strict
local M=require(script.Parent.EconomyMath)
return table.freeze({format=M.formatNumber,cash=function(n:number):string return "$"..M.formatNumber(n) end})
