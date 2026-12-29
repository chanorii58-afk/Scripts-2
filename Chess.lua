--[[
	CHESS
	Chat: /chess  /manual  /mover  /unchess  /rating checker  /off rating checker
	Move by chat: e2 e4
	Needs the game's Build, Paint, Delete and Shape tools.
]]

local CONFIG = {
	SPEED = 200, -- remotes per second (lower it if you lag or get kicked)
	PARALLEL = 24, -- bricks built at the same time
	LIGHT = Color3.fromRGB(255, 255, 255),
	DARK = Color3.fromRGB(64, 64, 64),
	-- blueprint colour -> black team colour (white team keeps the blueprint colours)
	BLACK = {
		C0C0C0 = Color3.fromRGB(30, 30, 30),
		["808080"] = Color3.fromRGB(125, 20, 20),
		["404040"] = Color3.fromRGB(255, 0, 0),
	},
}

-- Paste your real pawn file between these brackets to replace the stand-in pawn
local PAWN_JSON = [==[]==]

local ROOK_JSON = [==[{"styles":[{"s":[4,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,4],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[3,1,3],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[4,1,3],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[3,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,1],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true}],"buildsaver":1,"name":"Rook","list":[1,86,10.5,-127,1,86,12.5,-127,1,86,14.5,-127,1,86,13.5,-127,1,86,9.5,-127,1,86,11.5,-127,2,82,4.5,-134,2,86,4.5,-134,2,90,4.5,-134,2,90,4.5,-130,2,86,4.5,-130,2,82,4.5,-130,2,82,4.5,-126,2,86,4.5,-126,2,90,4.5,-126,2,86,5.5,-126,3,82.5,5.5,-126.5,3,89.5,5.5,-126.5,2,90,5.5,-130,2,86,5.5,-130,2,82,5.5,-130,3,82.5,5.5,-133.5,3,89.5,5.5,-133.5,2,86,5.5,-134,4,86,6.5,-133.5,5,89,6.5,-133,5,83,6.5,-133,6,82.5,6.5,-130,7,86,6.5,-130,6,89.5,6.5,-130,5,89,6.5,-127,5,83,6.5,-127,4,86,6.5,-126.5,1,86,7.5,-127,8,83,7.5,-130,7,86,7.5,-130,8,89,7.5,-130,1,86,7.5,-133,7,86,8.5,-130,7,86,9.5,-130,7,86,10.5,-130,8,89,8.5,-130,8,89,9.5,-130,1,86,8.5,-133,1,86,9.5,-133,8,89,10.5,-130,8,89,11.5,-130,7,86,11.5,-130,7,86,12.5,-130,7,86,13.5,-130,7,86,14.5,-130,8,89,12.5,-130,8,89,13.5,-130,8,89,14.5,-130,1,86,10.5,-133,1,86,11.5,-133,1,86,12.5,-133,1,86,13.5,-133,1,86,14.5,-133,1,86,8.5,-127,8,83,8.5,-130,8,83,9.5,-130,8,83,10.5,-130,8,83,11.5,-130,8,83,14.5,-130,8,83,12.5,-130,8,83,13.5,-130,9,83.5,7.5,-127.5,9,83.5,7.5,-132.5,9,88.5,7.5,-132.5,9,88.5,7.5,-127.5,9,88.5,14.5,-127.5,9,88.5,14.5,-132.5,9,83.5,14.5,-132.5,9,83.5,14.5,-127.5,10,84.5,11.5,-134.5,10,85.5,11.5,-134.5,10,87.5,11.5,-134.5,10,86.5,11.5,-134.5,9,83.5,11.5,-132.5,10,83.5,11.5,-133.5,10,82.5,11.5,-132.5,10,81.5,11.5,-128.5,10,81.5,11.5,-129.5,10,81.5,11.5,-130.5,10,81.5,11.5,-131.5,10,83.5,11.5,-126.5,9,83.5,11.5,-127.5,10,82.5,11.5,-127.5,10,87.5,11.5,-125.5,10,86.5,11.5,-125.5,10,85.5,11.5,-125.5,10,84.5,11.5,-125.5,10,89.5,11.5,-127.5,9,88.5,11.5,-127.5,10,88.5,11.5,-126.5,10,90.5,11.5,-131.5,10,90.5,11.5,-130.5,10,90.5,11.5,-129.5,10,90.5,11.5,-128.5,10,88.5,11.5,-133.5,9,88.5,11.5,-132.5,10,89.5,11.5,-132.5,9,85.5,15.5,-126.5,9,85.5,16.5,-126.5,9,86.5,15.5,-126.5,9,86.5,16.5,-126.5,9,82.5,15.5,-129.5,9,82.5,15.5,-130.5,9,82.5,16.5,-129.5,9,82.5,16.5,-130.5,9,85.5,15.5,-133.5,9,86.5,15.5,-133.5,9,85.5,16.5,-133.5,9,86.5,16.5,-133.5,9,89.5,15.5,-130.5,9,89.5,15.5,-129.5,9,89.5,16.5,-130.5,9,89.5,16.5,-129.5,9,86.5,17.5,-126.5,9,85.5,17.5,-126.5,9,89.5,17.5,-130.5,9,89.5,17.5,-129.5,9,85.5,17.5,-133.5,9,86.5,17.5,-133.5,9,82.5,17.5,-129.5,9,82.5,17.5,-130.5]}]==]
local KNIGHT_JSON = [==[{"styles":[{"s":[4,1,4],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[3,1,3],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[4,1,3],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[3,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,3],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,1],"col":4210752,"m":"Concrete","c":"Part","c3":[0.251,0.251,0.251],"cc":true},{"s":[2,1,1],"col":16777215,"m":"Concrete","c":"Part","c3":[1,1,1],"cc":true}],"buildsaver":1,"name":"Knight_Horse","list":[1,62,4.5,-50,1,66,4.5,-50,1,70,4.5,-50,1,70,4.5,-46,1,66,4.5,-46,1,62,4.5,-46,1,62,4.5,-42,1,66,4.5,-42,1,70,4.5,-42,1,66,5.5,-42,2,62.5,5.5,-42.5,2,69.5,5.5,-42.5,1,70,5.5,-46,1,66,5.5,-46,1,62,5.5,-46,2,62.5,5.5,-49.5,2,69.5,5.5,-49.5,1,66,5.5,-50,3,66,6.5,-49.5,4,69,6.5,-49,4,63,6.5,-49,5,62.5,6.5,-46,6,66,6.5,-46,5,69.5,6.5,-46,4,69,6.5,-43,4,63,6.5,-43,3,66,6.5,-42.5,7,66,7.5,-43,8,63,7.5,-46,6,66,7.5,-46,8,69,7.5,-46,7,66,7.5,-49,6,66,8.5,-46,6,66,9.5,-46,6,66,10.5,-46,6,66,11.5,-46,6,66,12.5,-46,6,66,13.5,-46,6,66,14.5,-46,3,66,15.5,-46.5,3,66,16.5,-46.5,9,64.5,18.5,-47.5,10,66,16.5,-51.5,3,66,15.5,-49.5,7,66,17.5,-47,11,66,17.5,-49.5,10,66,16.5,-52.5,3,66,15.5,-52.5,3,66,14.5,-49.5,7,66,14.5,-52,9,67.5,18.5,-47.5,9,64.5,19.5,-48.5,9,67.5,19.5,-48.5,9,67.5,16.5,-48.5,12,67.5,16.5,-49.5,9,67.5,16.5,-50.5,9,64.5,16.5,-48.5,12,64.5,16.5,-49.5,9,64.5,16.5,-50.5,10,66,9.5,-48.5,10,66,8.5,-48.5,10,66,10.5,-48.5,10,66,11.5,-48.5,13,66,8.5,-43.5,13,66,9.5,-43.5,13,66,10.5,-43.5,13,66,11.5,-43.5,13,66,12.5,-43.5]}]==]
local BISHOP_JSON = [==[{"styles":[{"s":[37,4,33],"col":3236657,"m":"Grass","c":"Part","c3":[0.1922,0.3882,0.1922],"cc":true},{"s":[4,1,4],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[3,1,3],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[4,1,3],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[3,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[8,1,8],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[6,1,6],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true}],"buildsaver":1,"name":"Bishop","list":[1,92.5,2,-80.5,2,86,4.5,-82,2,90,4.5,-82,2,94,4.5,-82,2,94,4.5,-78,2,90,4.5,-78,2,86,4.5,-78,2,86,4.5,-74,2,90,4.5,-74,2,94,4.5,-74,2,90,5.5,-74,3,86.5,5.5,-74.5,3,93.5,5.5,-74.5,2,94,5.5,-78,2,90,5.5,-78,2,86,5.5,-78,3,86.5,5.5,-81.5,3,93.5,5.5,-81.5,2,90,5.5,-82,4,90,6.5,-81.5,5,93,6.5,-81,5,87,6.5,-81,6,86.5,6.5,-78,7,90,6.5,-78,6,93.5,6.5,-78,5,93,6.5,-75,5,87,6.5,-75,4,90,6.5,-74.5,8,90,7.5,-75,9,87,7.5,-78,7,90,7.5,-78,9,93,7.5,-78,8,90,7.5,-81,7,90,8.5,-78,7,90,9.5,-78,7,90,10.5,-78,7,90,11.5,-78,7,90,12.5,-78,7,90,13.5,-78,7,90,14.5,-78,7,90,15.5,-78,7,90,16.5,-78,7,90,17.5,-78,7,90,18.5,-78,7,90,19.5,-78,7,90,20.5,-78,10,92.5,8.5,-78,11,90,8.5,-75.5,10,87.5,8.5,-78,11,90,8.5,-80.5,10,92.5,9.5,-78,10,92.5,10.5,-78,10,92.5,11.5,-78,10,92.5,12.5,-78,10,92.5,13.5,-78,10,92.5,14.5,-78,10,92.5,15.5,-78,10,92.5,16.5,-78,10,92.5,17.5,-78,10,92.5,18.5,-78,10,92.5,19.5,-78,11,90,9.5,-75.5,11,90,10.5,-75.5,11,90,11.5,-75.5,11,90,12.5,-75.5,11,90,13.5,-75.5,11,90,14.5,-75.5,11,90,15.5,-75.5,11,90,16.5,-75.5,11,90,17.5,-75.5,11,90,18.5,-75.5,10,87.5,9.5,-78,10,87.5,10.5,-78,10,87.5,11.5,-78,10,87.5,12.5,-78,10,87.5,13.5,-78,10,87.5,14.5,-78,10,87.5,15.5,-78,10,87.5,16.5,-78,10,87.5,17.5,-78,10,87.5,18.5,-78,10,87.5,19.5,-78,11,90,9.5,-80.5,11,90,10.5,-80.5,11,90,11.5,-80.5,11,90,12.5,-80.5,11,90,13.5,-80.5,11,90,14.5,-80.5,11,90,15.5,-80.5,11,90,16.5,-80.5,11,90,17.5,-80.5,11,90,18.5,-80.5,11,90,19.5,-80.5,12,90,21.5,-78,13,90,22.5,-78,14,93.5,22.5,-77.5,14,93.5,22.5,-78.5,14,89.5,22.5,-74.5,14,90.5,22.5,-74.5,14,86.5,22.5,-78.5,14,86.5,22.5,-77.5,14,90.5,22.5,-81.5,14,89.5,22.5,-81.5,7,90,23.5,-78,14,90.5,24.5,-77.5,14,90.5,25.5,-77.5,14,90.5,26.5,-77.5,14,90.5,27.5,-77.5,14,90.5,24.5,-78.5,14,90.5,25.5,-78.5,14,90.5,26.5,-78.5,14,90.5,27.5,-78.5,14,89.5,24.5,-77.5,14,89.5,25.5,-77.5,14,89.5,26.5,-77.5,14,89.5,27.5,-77.5,14,89.5,24.5,-78.5,14,89.5,25.5,-78.5,14,89.5,26.5,-78.5,14,89.5,27.5,-78.5]}]==]
local QUEEN_JSON = [==[{"styles":[{"s":[1,1,1],"col":12632256,"m":"Metal","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,1],"col":16777215,"m":"Metal","c":"Part","c3":[1,1,1],"cc":true},{"s":[1,1,1],"col":16108848,"m":"Metal","c":"Part","c3":[0.9608,0.8039,0.1882],"cc":true},{"s":[1,1,1],"col":8421504,"m":"Metal","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[2,1,1],"col":16108848,"m":"Metal","c":"Part","c3":[0.9608,0.8039,0.1882],"cc":true},{"s":[4,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,4],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[3,1,3],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[4,1,3],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[3,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,2],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[4,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[1,1,4],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[8,1,8],"col":8421504,"m":"Concrete","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[1,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[6,1,6],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":12632256,"m":"Metal","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":16777215,"m":"Metal","c":"Part","c3":[1,1,1],"cc":true},{"s":[1,1,2],"col":16777215,"m":"Metal","c":"Part","c3":[1,1,1],"cc":true},{"s":[2,1,1],"col":16777215,"m":"Metal","c":"Part","c3":[1,1,1],"cc":true},{"s":[1,1,2],"col":12632256,"m":"Metal","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,2],"col":8421504,"m":"Metal","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[1,1,2],"col":8421504,"m":"Metal","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[2,1,1],"col":12632256,"m":"Metal","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true},{"s":[2,1,1],"col":8421504,"m":"Metal","c":"Part","c3":[0.502,0.502,0.502],"cc":true},{"s":[2,1,1],"col":12632256,"m":"Concrete","c":"Part","c3":[0.7529,0.7529,0.7529],"cc":true}],"buildsaver":1,"name":"Queen","list":[1,-222.5,24.5,-79.5,1,-227.5,24.5,-74.5,2,-222.5,24.5,-68.5,3,-220.5,30.5,-73.5,1,-227.5,24.5,-73.5,1,-226.5,25.5,-74.5,2,-216.5,24.5,-73.5,1,-221.5,24.5,-79.5,4,-221.5,24.5,-68.5,1,-216.5,24.5,-74.5,3,-223.5,30.5,-74.5,5,-220,29.5,-73.5,5,-220,29.5,-74.5,3,-220.5,30.5,-74.5,6,-222,19.5,-74,7,-218,0.5,-70,7,-222,0.5,-70,7,-226,0.5,-70,7,-226,0.5,-74,7,-222,0.5,-74,7,-218,0.5,-74,7,-218,0.5,-78,7,-222,0.5,-78,7,-226,0.5,-78,7,-222,1.5,-78,8,-218.5,1.5,-77.5,8,-225.5,1.5,-77.5,7,-226,1.5,-74,7,-222,1.5,-74,7,-218,1.5,-74,8,-218.5,1.5,-70.5,8,-225.5,1.5,-70.5,7,-222,1.5,-70,9,-222,2.5,-70.5,10,-225,2.5,-71,10,-219,2.5,-71,11,-218.5,2.5,-74,6,-222,2.5,-74,11,-225.5,2.5,-74,10,-225,2.5,-77,10,-219,2.5,-77,9,-222,2.5,-77.5,12,-222,3.5,-77,13,-219,3.5,-74,6,-222,3.5,-74,13,-225,3.5,-74,12,-222,3.5,-71,14,-222,4.5,-71.5,15,-224.5,4.5,-74,6,-222,4.5,-74,15,-219.5,4.5,-74,14,-222,4.5,-76.5,14,-222,5.5,-76.5,15,-219.5,5.5,-74,6,-222,5.5,-74,15,-224.5,5.5,-74,14,-222,5.5,-71.5,14,-222,6.5,-71.5,15,-224.5,6.5,-74,6,-222,6.5,-74,15,-219.5,6.5,-74,14,-222,6.5,-76.5,14,-222,7.5,-76.5,15,-219.5,7.5,-74,6,-222,7.5,-74,15,-224.5,7.5,-74,14,-222,7.5,-71.5,14,-222,8.5,-71.5,15,-224.5,8.5,-74,6,-222,8.5,-74,15,-219.5,8.5,-74,14,-222,8.5,-76.5,14,-222,9.5,-76.5,15,-219.5,9.5,-74,6,-222,9.5,-74,15,-224.5,9.5,-74,14,-222,9.5,-71.5,14,-222,10.5,-71.5,15,-224.5,10.5,-74,6,-222,10.5,-74,15,-219.5,10.5,-74,14,-222,10.5,-76.5,14,-222,11.5,-76.5,15,-219.5,11.5,-74,6,-222,11.5,-74,15,-224.5,11.5,-74,14,-222,11.5,-71.5,14,-222,12.5,-71.5,15,-224.5,12.5,-74,6,-222,12.5,-74,15,-219.5,12.5,-74,14,-222,12.5,-76.5,14,-222,13.5,-76.5,15,-219.5,13.5,-74,6,-222,13.5,-74,15,-224.5,13.5,-74,14,-222,13.5,-71.5,14,-222,14.5,-71.5,15,-224.5,14.5,-74,6,-222,14.5,-74,15,-219.5,14.5,-74,14,-222,14.5,-76.5,14,-222,15.5,-76.5,15,-219.5,15.5,-74,6,-222,15.5,-74,15,-224.5,15.5,-74,6,-222,16.5,-74,16,-222,17.5,-74,17,-222.5,18.5,-70.5,17,-221.5,18.5,-70.5,17,-218.5,18.5,-73.5,17,-225.5,18.5,-73.5,18,-222,18.5,-74,17,-218.5,18.5,-74.5,17,-225.5,18.5,-74.5,17,-222.5,18.5,-77.5,17,-221.5,18.5,-77.5,10,-222,20.5,-74,10,-222,21.5,-74,10,-222,21.5,-76,10,-224,21.5,-74,19,-224,21.5,-76,19,-224,21.5,-72,10,-222,21.5,-72,19,-220,21.5,-76,10,-220,21.5,-74,20,-220,21.5,-72,21,-218.5,21.5,-74,22,-222,21.5,-70.5,22,-222,21.5,-77.5,23,-225.5,21.5,-74,24,-222,22.5,-74,20,-220,22.5,-74,24,-222,22.5,-76,19,-222,22.5,-72,19,-224,22.5,-74,24,-224,21.5,-70,23,-226.5,21.5,-74,4,-226.5,25.5,-73.5,24,-226,21.5,-76,25,-227.5,21.5,-74,24,-224,21.5,-78,24,-220,21.5,-78,26,-222,21.5,-78.5,27,-222,21.5,-79.5,20,-218,21.5,-76,24,-218,21.5,-72,21,-217.5,21.5,-74,25,-216.5,21.5,-74,24,-220,21.5,-70,22,-222,21.5,-69.5,27,-222,21.5,-68.5,17,-216.5,22.5,-74.5,2,-216.5,22.5,-73.5,1,-216.5,23.5,-74.5,4,-216.5,23.5,-73.5,1,-222.5,22.5,-68.5,4,-221.5,22.5,-68.5,2,-222.5,23.5,-68.5,4,-221.5,23.5,-68.5,1,-227.5,22.5,-73.5,1,-227.5,22.5,-74.5,4,-227.5,23.5,-73.5,1,-227.5,23.5,-74.5,1,-222.5,22.5,-79.5,4,-221.5,22.5,-79.5,1,-222.5,23.5,-79.5,4,-221.5,23.5,-79.5,24,-226,21.5,-72,26,-222,25.5,-78.5,23,-217.5,25.5,-74,26,-222,25.5,-69.5,26,-222,26.5,-70.5,25,-225.5,26.5,-74,26,-222,26.5,-77.5,23,-218.5,26.5,-74,26,-222,26.5,-71.5,26,-222,26.5,-72.5,28,-222,26.5,-73.5,28,-222,26.5,-74.5,26,-222,26.5,-75.5,26,-222,26.5,-76.5,23,-219.5,26.5,-74,23,-220.5,26.5,-74,25,-224.5,26.5,-74,23,-223.5,26.5,-74,5,-222,27.5,-73.5,5,-222,27.5,-74.5,5,-222,28.5,-73.5,5,-222,28.5,-74.5,28,-222,29.5,-73.5,28,-222,29.5,-74.5,28,-222,30.5,-73.5,28,-222,30.5,-74.5,22,-222,31.5,-73.5,22,-222,31.5,-74.5,5,-222,29.5,-75.5,5,-222,30.5,-75.5,5,-222,29.5,-72.5,5,-222,29.5,-76.5,5,-222,29.5,-71.5,5,-222,30.5,-72.5,5,-224,29.5,-73.5,5,-224,29.5,-74.5,3,-223.5,30.5,-73.5]}]==]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.ChessCleanup then
	pcall(env.ChessCleanup)
end
local state = env.ChessState or { pieces = {}, turn = 1, rating = false, rules = true, players = {} }
env.ChessState = state
state.players.white = state.players.white or LP.Name
state.players.black = state.players.black or LP.Name

local connections = {}
local busy, cancelled = false, false
local setStatus, refreshUI, giveMover

local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

local function new(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	o.Parent = props.Parent
	return o
end

local function round(n)
	return math.floor(n + 0.5)
end

local function waitFor(condition, timeout)
	local start = os.clock()
	while not condition() do
		if os.clock() - start > timeout then
			return false
		end
		task.wait()
	end
	return true
end

---------------------------------------------------------------- blueprints

local function fromHex(h)
	return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
end

local MATERIAL_NAMES = { smoothplastic = "smooth", woodplanks = "planks", brick = "bricks" }

-- returns boxes {x, y, z, sx, sy, sz, c = hex, m = material}, centred on the piece's base
local function parseBlueprint(json)
	local data = HttpService:JSONDecode(json)
	local boxes = {}
	for i = 1, #data.list, 4 do
		local style = data.styles[data.list[i]]
		local s = style.s
		if s[1] <= 12 and s[3] <= 12 then -- skips the platform a piece was built on
			local c = style.c3
			local mat = string.lower(style.m)
			table.insert(boxes, {
				data.list[i + 1] - s[1] / 2,
				data.list[i + 2] - s[2] / 2,
				data.list[i + 3] - s[3] / 2,
				s[1], s[2], s[3],
				c = string.format("%02X%02X%02X", round(c[1] * 255), round(c[2] * 255), round(c[3] * 255)),
				m = MATERIAL_NAMES[mat] or mat,
			})
		end
	end
	local minY = math.huge
	for _, b in ipairs(boxes) do
		minY = math.min(minY, b[2])
	end
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, b in ipairs(boxes) do
		if b[2] == minY then
			x0, x1 = math.min(x0, b[1]), math.max(x1, b[1] + b[4])
			z0, z1 = math.min(z0, b[3]), math.max(z1, b[3] + b[6])
		end
	end
	local cx, cz = round((x0 + x1) / 2), round((z0 + z1) / 2)
	for _, b in ipairs(boxes) do
		b[1], b[2], b[3] = b[1] - cx, b[2] - minY, b[3] - cz
	end
	return boxes
end

-- joins same-coloured bricks into bigger ones: same look, far fewer remotes
local function tryMerge(a, b)
	if a.c ~= b.c or a.m ~= b.m then
		return false
	end
	for axis = 1, 3 do
		local same = true
		for other = 1, 3 do
			if other ~= axis and (a[other] ~= b[other] or a[other + 3] ~= b[other + 3]) then
				same = false
			end
		end
		if same and (a[axis] + a[axis + 3] == b[axis] or b[axis] + b[axis + 3] == a[axis]) then
			a[axis] = math.min(a[axis], b[axis])
			a[axis + 3] = a[axis + 3] + b[axis + 3]
			return true
		end
	end
	return false
end

local function merge(boxes)
	local changed = true
	while changed do
		changed = false
		local i = 1
		while i <= #boxes do
			local j = i + 1
			while j <= #boxes do
				if tryMerge(boxes[i], boxes[j]) then
					table.remove(boxes, j)
					changed = true
				else
					j = j + 1
				end
			end
			i = i + 1
		end
	end
	return boxes
end

local function box(c, x, y, z, sx, sy, sz, m)
	return { x, y, z, sx, sy, sz, c = c, m = m or "concrete" }
end

local function makePawn()
	if PAWN_JSON:match("%S") then
		return merge(parseBlueprint(PAWN_JSON))
	end
	return {
		box("808080", -4, 0, -4, 8, 1, 8),
		box("C0C0C0", -3, 1, -3, 6, 1, 6),
		box("C0C0C0", -2, 2, -2, 4, 1, 4),
		box("C0C0C0", -1, 3, -1, 2, 3, 2),
		box("808080", -2, 6, -2, 4, 1, 4),
		box("C0C0C0", -2, 7, -2, 4, 3, 4),
		box("C0C0C0", -1, 10, -1, 2, 1, 2),
	}
end

local function makeKing()
	-- the queen's body with a taller head and a gold cross
	local boxes = {}
	for _, b in ipairs(parseBlueprint(QUEEN_JSON)) do
		if b[2] < 19 then
			table.insert(boxes, b)
		end
	end
	local crown = {
		box("C0C0C0", -2, 19, -2, 4, 3, 4),
		box("808080", -4, 22, -4, 8, 1, 8),
		box("C0C0C0", -3, 23, -3, 6, 2, 6),
		box("F5CD30", -2, 25, -2, 4, 1, 4, "metal"),
		box("F5CD30", -1, 26, -1, 2, 10, 2, "metal"),
		box("F5CD30", -4, 31, -1, 3, 2, 2, "metal"),
		box("F5CD30", 1, 31, -1, 3, 2, 2, "metal"),
	}
	for _, b in ipairs(crown) do
		table.insert(boxes, b)
	end
	return merge(boxes)
end

local BLUEPRINTS = {
	Pawn = makePawn(),
	Rook = merge(parseBlueprint(ROOK_JSON)),
	Knight = merge(parseBlueprint(KNIGHT_JSON)),
	Bishop = merge(parseBlueprint(BISHOP_JSON)),
	Queen = merge(parseBlueprint(QUEEN_JSON)),
	King = makeKing(),
}

---------------------------------------------------------------- chess engine (rules + move ratings)
--@@ENGINE_START
local Engine = {}
do
	local VALUE = { 100, 320, 330, 500, 900, 0 }
	local KNIGHT = { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } }
	local DIAG = { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
	local ORTH = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	local AROUND = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
	local RIGHTS_LOST = { [0] = 2, [4] = 3, [7] = 1, [56] = 8, [60] = 12, [63] = 4 }
	local INF, MATE = 1000000, 100000
	local nodes = 0

	local function at(b, f, r)
		if f < 0 or f > 7 or r < 0 or r > 7 then
			return nil
		end
		return b[r * 8 + f + 1]
	end

	local function slides(b, f, r, dirs, a, c)
		for _, d in ipairs(dirs) do
			local x, y = f + d[1], r + d[2]
			local p = at(b, x, y)
			while p == 0 do
				x, y = x + d[1], y + d[2]
				p = at(b, x, y)
			end
			if p == a or p == c then
				return true
			end
		end
		return false
	end

	local function attacked(b, sq, by)
		local f, r = sq % 8, math.floor(sq / 8)
		if at(b, f - 1, r - by) == by or at(b, f + 1, r - by) == by then
			return true
		end
		for _, d in ipairs(KNIGHT) do
			if at(b, f + d[1], r + d[2]) == 2 * by then
				return true
			end
		end
		for _, d in ipairs(AROUND) do
			if at(b, f + d[1], r + d[2]) == 6 * by then
				return true
			end
		end
		return slides(b, f, r, DIAG, 3 * by, 5 * by) or slides(b, f, r, ORTH, 4 * by, 5 * by)
	end

	local function inCheck(s, color)
		for i = 1, 64 do
			if s.b[i] == 6 * color then
				return attacked(s.b, i - 1, -color)
			end
		end
		return false
	end

	local function pseudo(s, capturesOnly)
		local b, turn, moves = s.b, s.turn, {}
		local function add(from, to, extra)
			local m = extra or {}
			m.from, m.to = from, to
			table.insert(moves, m)
		end
		for sq = 0, 63 do
			local p = b[sq + 1]
			if p * turn > 0 then
				local t = math.abs(p)
				local f, r = sq % 8, math.floor(sq / 8)
				if t == 1 then
					local nr = r + turn
					local promo = (nr == 0 or nr == 7) and 5 or nil
					if at(b, f, nr) == 0 and (promo or not capturesOnly) then
						add(sq, nr * 8 + f, { promo = promo })
						if r == (turn == 1 and 1 or 6) and at(b, f, r + 2 * turn) == 0 then
							add(sq, (r + 2 * turn) * 8 + f, { double = true })
						end
					end
					for df = -1, 1, 2 do
						local target = at(b, f + df, nr)
						if target and target * turn < 0 then
							add(sq, nr * 8 + f + df, { promo = promo })
						elseif target == 0 and s.ep == nr * 8 + f + df then
							add(sq, nr * 8 + f + df, { ep = true })
						end
					end
				elseif t == 2 or t == 6 then
					for _, d in ipairs(t == 2 and KNIGHT or AROUND) do
						local target = at(b, f + d[1], r + d[2])
						if target and target * turn <= 0 and (target ~= 0 or not capturesOnly) then
							add(sq, (r + d[2]) * 8 + f + d[1])
						end
					end
					local home = turn == 1 and 4 or 60
					if t == 6 and sq == home and not capturesOnly and not attacked(b, home, -turn) then
						local short, long = turn == 1 and 1 or 4, turn == 1 and 2 or 8
						if bit32.band(s.cr, short) ~= 0 and b[home + 2] == 0 and b[home + 3] == 0 and b[home + 4] == 4 * turn
							and not attacked(b, home + 1, -turn) then
							add(sq, home + 2, { castle = true })
						end
						if bit32.band(s.cr, long) ~= 0 and b[home] == 0 and b[home - 1] == 0 and b[home - 2] == 0
							and b[home - 3] == 4 * turn and not attacked(b, home - 1, -turn) then
							add(sq, home - 2, { castle = true })
						end
					end
				else
					local dirs = t == 3 and DIAG or t == 4 and ORTH or AROUND
					for _, d in ipairs(dirs) do
						local x, y = f + d[1], r + d[2]
						local target = at(b, x, y)
						while target and target * turn <= 0 do
							if target ~= 0 or not capturesOnly then
								add(sq, y * 8 + x)
							end
							if target ~= 0 then
								break
							end
							x, y = x + d[1], y + d[2]
							target = at(b, x, y)
						end
					end
				end
			end
		end
		return moves
	end

	local function make(s, m)
		local b, turn = s.b, s.turn
		local piece = b[m.from + 1]
		local capSq = m.ep and m.to - 8 * turn or m.to
		local undo = { piece = piece, captured = b[capSq + 1], capSq = capSq, ep = s.ep, cr = s.cr }
		b[capSq + 1] = 0
		b[m.to + 1] = m.promo and m.promo * turn or piece
		b[m.from + 1] = 0
		if m.castle then
			local rookFrom = m.to > m.from and m.from + 3 or m.from - 4
			local rookTo = (m.from + m.to) / 2
			b[rookTo + 1], b[rookFrom + 1] = b[rookFrom + 1], 0
		end
		s.ep = m.double and m.from + 8 * turn or -1
		s.cr = bit32.band(s.cr, bit32.bnot(RIGHTS_LOST[m.from] or 0), bit32.bnot(RIGHTS_LOST[m.to] or 0))
		s.turn = -turn
		return undo
	end

	local function unmake(s, m, u)
		local b = s.b
		s.turn, s.ep, s.cr = -s.turn, u.ep, u.cr
		b[m.to + 1] = 0
		b[m.from + 1] = u.piece
		b[u.capSq + 1] = u.captured
		if m.castle then
			local rookFrom = m.to > m.from and m.from + 3 or m.from - 4
			local rookTo = (m.from + m.to) / 2
			b[rookFrom + 1], b[rookTo + 1] = b[rookTo + 1], 0
		end
	end

	local function legalMoves(s)
		local out, color = {}, s.turn
		for _, m in ipairs(pseudo(s)) do
			local u = make(s, m)
			if not inCheck(s, color) then
				table.insert(out, m)
			end
			unmake(s, m, u)
		end
		return out
	end

	local function evaluate(s)
		local score = 0
		for i = 1, 64 do
			local p = s.b[i]
			if p ~= 0 then
				local color = p > 0 and 1 or -1
				local t = math.abs(p)
				local f, r = (i - 1) % 8, math.floor((i - 1) / 8)
				local rank = color == 1 and r or 7 - r
				local center = 7 - math.abs(f - 3.5) - math.abs(r - 3.5)
				local v = VALUE[t]
				if t == 1 then
					v = v + rank * 5 + ((f == 3 or f == 4) and rank * 5 or 0)
				elseif t == 2 then
					v = v + center * 8
				elseif t == 3 then
					v = v + center * 5
				elseif t == 5 then
					v = v + center
				elseif t == 6 then
					v = v - rank * 10 + ((f == 6 or f == 2) and 25 or 0)
				end
				score = score + v * color
			end
		end
		return score * s.turn
	end

	local function order(s, moves)
		for _, m in ipairs(moves) do
			local victim = math.abs(s.b[m.to + 1])
			m.order = victim > 0 and VALUE[victim] * 10 - VALUE[math.abs(s.b[m.from + 1])] + 1000 or 0
		end
		table.sort(moves, function(a, b)
			return a.order > b.order
		end)
		return moves
	end

	local function breathe()
		nodes = nodes + 1
		if nodes % 1500 == 0 and task then
			task.wait()
		end
	end

	local function quiesce(s, alpha, beta, depth)
		breathe()
		local stand = evaluate(s)
		if stand >= beta or depth <= 0 then
			return stand
		end
		alpha = math.max(alpha, stand)
		local color = s.turn
		for _, m in ipairs(order(s, pseudo(s, true))) do
			local u = make(s, m)
			if not inCheck(s, color) then
				local v = -quiesce(s, -beta, -alpha, depth - 1)
				unmake(s, m, u)
				if v >= beta then
					return v
				end
				alpha = math.max(alpha, v)
			else
				unmake(s, m, u)
			end
		end
		return alpha
	end

	local function search(s, depth, alpha, beta, ply)
		if depth <= 0 then
			if ply >= 6 or not inCheck(s, s.turn) then
				return quiesce(s, alpha, beta, 4)
			end
			depth = 1
		end
		local any, color = false, s.turn
		for _, m in ipairs(order(s, pseudo(s))) do
			local u = make(s, m)
			if not inCheck(s, color) then
				any = true
				local v = -search(s, depth - 1, -beta, -alpha, ply + 1)
				unmake(s, m, u)
				if v >= beta then
					return v
				end
				alpha = math.max(alpha, v)
			else
				unmake(s, m, u)
			end
		end
		if not any then
			return inCheck(s, color) and -MATE + ply or 0
		end
		return alpha
	end

	function Engine.find(s, from, to)
		for _, m in ipairs(legalMoves(s)) do
			if m.from == from and m.to == to then
				return m
			end
		end
		return nil
	end

	-- "checkmate", "stalemate", "check" or nil for the side to move
	function Engine.status(s)
		local check = inCheck(s, s.turn)
		if #legalMoves(s) == 0 then
			return check and "checkmate" or "stalemate"
		end
		return check and "check" or nil
	end

	-- brilliant / great / miss / blunder / mistake / good
	function Engine.rate(s, move, lastTo)
		local moves = legalMoves(s)
		local stand = evaluate(s)
		local best, second, played = -INF, -INF, -INF
		for _, m in ipairs(moves) do
			local u = make(s, m)
			local v = -search(s, 2, -INF, INF, 1)
			unmake(s, m, u)
			if v > best then
				best, second = v, best
			elseif v > second then
				second = v
			end
			if m.from == move.from and m.to == move.to then
				played = v
			end
		end
		local mine = math.abs(s.b[move.from + 1])
		local taken = math.abs(s.b[move.to + 1])
		local u = make(s, move)
		local hanging = false
		if mine > 1 and mine < 6 and VALUE[mine] - (taken > 0 and VALUE[taken] or 0) >= 200 and attacked(s.b, move.to, s.turn) then
			-- can they take it with something cheaper, or is it undefended?
			if not attacked(s.b, move.to, -s.turn) then
				hanging = true
			else
				for _, reply in ipairs(legalMoves(s)) do
					if reply.to == move.to and VALUE[math.abs(s.b[reply.from + 1])] < VALUE[mine] then
						hanging = true
					end
				end
			end
		end
		unmake(s, move, u)
		local loss = best - played
		if hanging and loss <= 40 and played >= -50 then
			return "brilliant"
		elseif loss <= 10 and #moves > 1 and best - second >= 150 and not (taken > 0 and move.to == lastTo) then
			return "great"
		elseif best - stand >= 200 and loss >= 150 and played >= stand - 100 then
			return "miss"
		elseif loss >= 250 then
			return "blunder"
		elseif loss >= 100 then
			return "mistake"
		end
		return "good"
	end

	Engine.legalMoves, Engine.make, Engine.unmake = legalMoves, make, unmake
end
--@@ENGINE_END

---------------------------------------------------------------- game tools

local GAME_TOOLS = { "Build", "Paint", "Delete", "Shape" }
local PAINT_MODE = "both \xF0\x9F\xA4\x9D"

local function findTool(name)
	local character, backpack = LP.Character, LP:FindFirstChildOfClass("Backpack")
	return (character and character:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
end

local function moveTools(toCharacter)
	if not state.equipMode then
		return
	end
	local parent = toCharacter and LP.Character or LP:FindFirstChildOfClass("Backpack")
	for _, name in ipairs(GAME_TOOLS) do
		local tool = findTool(name)
		if tool and parent then
			tool.Parent = parent
		end
	end
end

local nextSlot = 0
local function fire(toolName, ...)
	local now = os.clock()
	nextSlot = math.max(nextSlot, now)
	local delay = nextSlot - now
	nextSlot = nextSlot + 1 / CONFIG.SPEED
	if delay > 0.015 then
		task.wait(delay)
	end
	local tool = findTool(toolName)
	local holder = tool and tool:FindFirstChild("Script")
	local event = holder and holder:FindFirstChild("Event")
	if not event then
		error("Can't find your " .. toolName .. " tool", 0)
	end
	event:FireServer(...)
end

---------------------------------------------------------------- brick tracking

local bricksRoot = workspace:WaitForChild("Bricks", 10)
assert(bricksRoot, "Chess: this game has no workspace.Bricks folder")

local brickOwner = {}
local grid = {}
local waiters = {}
local waiterCount = 0

local function cellKey(x, y, z)
	return x .. "," .. y .. "," .. z
end

local function eachCell(mn, mx, fn)
	for x = mn.X, mx.X - 1 do
		for y = mn.Y, mx.Y - 1 do
			for z = mn.Z, mx.Z - 1 do
				fn(cellKey(x, y, z))
			end
		end
	end
end

local function mark(brick)
	local mn, mx = brick.Position - brick.Size / 2, brick.Position + brick.Size / 2
	eachCell(Vector3.new(round(mn.X), round(mn.Y), round(mn.Z)), Vector3.new(round(mx.X), round(mx.Y), round(mx.Z)), function(k)
		grid[k] = brick
	end)
end

local function addBrick(owner, brick)
	if brickOwner[brick] ~= owner then
		brickOwner[brick] = owner
		table.insert(owner.bricks, brick)
	end
end

connect(bricksRoot.DescendantAdded, function(brick)
	if not brick:IsA("BasePart") or brick.Parent.Name ~= LP.Name then
		return
	end
	local best, bestScore
	for w in pairs(waiters) do
		local d = (brick.Position - w.center).Magnitude
		if d <= w.radius then
			-- unfilled requests first, then the closest, then the newest
			local score = (w.brick and 1000 or 0) + d * 10 - w.id / 1000000
			if not bestScore or score < bestScore then
				best, bestScore = w, score
			end
		end
	end
	if best then
		best.brick = best.brick or brick
		addBrick(best.owner, brick)
	end
end)

local function expect(center, radius, owner)
	waiterCount = waiterCount + 1
	local w = { center = center, radius = radius, owner = owner, id = waiterCount }
	waiters[w] = true
	return w
end

local function forget(w)
	-- keep listening a little so a laggy brick is still tracked (and deletable)
	task.delay(6, function()
		waiters[w] = nil
	end)
end

local AXES = {
	{ key = "X", pos = Enum.NormalId.Right, neg = Enum.NormalId.Left, vec = Vector3.new(1, 0, 0) },
	{ key = "Y", pos = Enum.NormalId.Top, neg = Enum.NormalId.Bottom, vec = Vector3.new(0, 1, 0) },
	{ key = "Z", pos = Enum.NormalId.Back, neg = Enum.NormalId.Front, vec = Vector3.new(0, 0, 1) },
}

local function normalId(n)
	for _, a in ipairs(AXES) do
		if n[a.key] > 0.5 then
			return a.pos
		elseif n[a.key] < -0.5 then
			return a.neg
		end
	end
	return Enum.NormalId.Top
end

local function sameBox(brick, mn, mx)
	local low, high = brick.Position - brick.Size / 2, brick.Position + brick.Size / 2
	return (low - mn).Magnitude < 0.15 and (high - mx).Magnitude < 0.15
end

local function resizeTo(brick, mn, mx)
	local step = state.cal.step
	for _ = 1, 3 do
		if cancelled or not brick.Parent then
			return false
		end
		if sameBox(brick, mn, mx) then
			return true
		end
		local low, high = brick.Position - brick.Size / 2, brick.Position + brick.Size / 2
		local grow, shrink = {}, {}
		local function plan(face, dir, n)
			if n ~= 0 then
				table.insert(n > 0 and grow or shrink, { face = face, dir = dir, n = math.abs(n), mode = n > 0 and "increase" or "decrease" })
			end
		end
		for _, a in ipairs(AXES) do
			plan(a.pos, a.vec, round((mx[a.key] - high[a.key]) / step))
			plan(a.neg, -a.vec, round((low[a.key] - mn[a.key]) / step))
		end
		local total = 0
		for _, list in ipairs({ grow, shrink }) do
			for _, op in ipairs(list) do
				for _ = 1, op.n do
					fire("Shape", brick, op.face, brick.Position + op.dir * (math.abs(brick.Size:Dot(op.dir)) / 2), op.mode)
					total = total + 1
				end
			end
		end
		waitFor(function()
			return sameBox(brick, mn, mx) or not brick.Parent
		end, 1 + total * 0.05)
	end
	return brick.Parent ~= nil and sameBox(brick, mn, mx)
end

local function supportBelow(mn, mx)
	for x = mn.X, mx.X - 1 do
		for z = mn.Z, mx.Z - 1 do
			local b = grid[cellKey(x, mn.Y - 1, z)]
			if b and b.Parent then
				return b, Vector3.new(x, mn.Y, z)
			end
		end
	end
	return nil
end

-- which brick to build against, the face normal, and a 1x1x1 cell inside the target box
local function findSupport(job)
	local mn, mx = job.mn, job.mx
	local below, cell = supportBelow(mn, mx)
	if below then
		return below, Vector3.new(0, 1, 0), cell
	end
	local function look(x, y, z)
		local b = grid[cellKey(x, y, z)]
		return b and b.Parent and b or nil
	end
	for y = mn.Y, mx.Y - 1 do
		for z = mn.Z, mx.Z - 1 do
			local b = look(mn.X - 1, y, z)
			if b then
				return b, Vector3.new(1, 0, 0), Vector3.new(mn.X, y, z)
			end
			b = look(mx.X, y, z)
			if b then
				return b, Vector3.new(-1, 0, 0), Vector3.new(mx.X - 1, y, z)
			end
		end
		for x = mn.X, mx.X - 1 do
			local b = look(x, y, mn.Z - 1)
			if b then
				return b, Vector3.new(0, 0, 1), Vector3.new(x, y, mn.Z)
			end
			b = look(x, y, mx.Z)
			if b then
				return b, Vector3.new(0, 0, -1), Vector3.new(x, y, mx.Z - 1)
			end
		end
	end
	for x = mn.X, mx.X - 1 do
		for z = mn.Z, mx.Z - 1 do
			local b = look(x, mx.Y, z)
			if b then
				return b, Vector3.new(0, -1, 0), Vector3.new(x, mx.Y - 1, z)
			end
		end
	end
	local ground = job.owner.ground
	return (ground and ground.Parent) and ground or workspace.Terrain, Vector3.new(0, 1, 0), mn
end

local function paint(brick, job)
	fire("Paint", brick, Enum.NormalId.Top, brick.Position + Vector3.new(0, brick.Size.Y / 2, 0), PAINT_MODE, job.color, job.material, "")
end

local function buildBrick(job)
	local mn, mx = job.mn, job.mx
	local target, n, cell = findSupport(job)
	local cx, cy, cz = math.ceil(mn.X / 4) * 4, math.ceil(mn.Y / 4) * 4, math.ceil(mn.Z / 4) * 4
	local fits = cy == mn.Y and cx + 4 <= mx.X and cy + 4 <= mx.Y and cz + 4 <= mx.Z
	local brick
	for attempt = 1, 2 do
		if cancelled then
			return false
		end
		local mode, size, low
		if fits and attempt == 1 then
			mode, size, low = "normal", 4, Vector3.new(cx, cy, cz)
		else
			mode, size = "detailed", state.cal.detail
			low = Vector3.new(math.floor(cell.X / size) * size, math.floor(cell.Y / size) * size, math.floor(cell.Z / size) * size)
		end
		local center = low + Vector3.new(size / 2, size / 2, size / 2)
		local w = expect(center, size / 2 + 0.3, job.owner)
		fire("Build", target, normalId(n), center - n * (size / 2) + n * 0.01, mode)
		waitFor(function()
			return w.brick ~= nil
		end, 2.5)
		forget(w)
		brick = w.brick
		if brick then
			break
		end
	end
	if not brick then
		return false
	end
	job.brick = brick
	local ok = sameBox(brick, mn, mx) or resizeTo(brick, mn, mx)
	mark(brick)
	paint(brick, job)
	return ok
end

local function buildAll(jobs, label, isRetry)
	moveTools(true)
	local plan = {}
	for i, job in ipairs(jobs) do
		eachCell(job.mn, job.mx, function(k)
			plan[k] = i
		end)
	end

	-- build order: start from what is supported, then spread to touching bricks
	local order, queued, children, ready = {}, {}, {}, {}
	local function enqueue(i, parent)
		if queued[i] then
			return
		end
		queued[i] = true
		table.insert(order, i)
		if parent then
			children[parent] = children[parent] or {}
			table.insert(children[parent], i)
		else
			table.insert(ready, i)
		end
	end
	for i, job in ipairs(jobs) do
		local plannedBelow = false
		for x = job.mn.X, job.mx.X - 1 do
			for z = job.mn.Z, job.mx.Z - 1 do
				if plan[cellKey(x, job.mn.Y - 1, z)] then
					plannedBelow = true
				end
			end
		end
		if supportBelow(job.mn, job.mx) or (job.mn.Y <= job.owner.baseY and not plannedBelow) then
			enqueue(i)
		end
	end
	local head, loose = 1, 1
	while #order < #jobs or head <= #order do
		if head > #order then
			while queued[loose] do
				loose = loose + 1
			end
			enqueue(loose)
		end
		local i = order[head]
		head = head + 1
		local mn, mx = jobs[i].mn, jobs[i].mx
		local function touch(x, y, z)
			local j = plan[cellKey(x, y, z)]
			if j and j ~= i then
				enqueue(j, i)
			end
		end
		for x = mn.X, mx.X - 1 do
			for z = mn.Z, mx.Z - 1 do
				touch(x, mx.Y, z)
				touch(x, mn.Y - 1, z)
			end
		end
		for y = mn.Y, mx.Y - 1 do
			for z = mn.Z, mx.Z - 1 do
				touch(mn.X - 1, y, z)
				touch(mx.X, y, z)
			end
			for x = mn.X, mx.X - 1 do
				touch(x, y, mn.Z - 1)
				touch(x, y, mx.Z)
			end
		end
		if head % 100 == 0 then
			task.wait()
		end
	end

	local running, done, nextReady, failed, lastError = 0, 0, 1, {}, nil
	while done < #jobs do
		while not cancelled and not lastError and running < CONFIG.PARALLEL and nextReady <= #ready do
			local i = ready[nextReady]
			nextReady = nextReady + 1
			running = running + 1
			task.spawn(function()
				local ok, result = pcall(buildBrick, jobs[i])
				if not ok then
					lastError = result
				end
				if not ok or not result then
					table.insert(failed, jobs[i])
				end
				running = running - 1
				done = done + 1
				for _, child in ipairs(children[i] or {}) do
					table.insert(ready, child)
				end
			end)
		end
		if (cancelled or lastError) and running == 0 then
			break
		end
		setStatus(label .. " " .. done .. "/" .. #jobs)
		task.wait()
	end
	if lastError then
		error(lastError, 0)
	end
	if cancelled then
		setStatus("Stopped")
		return
	end

	if #failed > 0 and not isRetry then
		local again = {}
		for _, job in ipairs(failed) do
			if job.brick and job.brick.Parent then
				if resizeTo(job.brick, job.mn, job.mx) then
					mark(job.brick)
				end
			else
				table.insert(again, job)
			end
		end
		if #again > 0 then
			buildAll(again, "Retrying", true)
		end
	end

	-- repaint anything the server skipped
	for _ = 1, 3 do
		task.wait(0.5)
		local skipped = 0
		for _, job in ipairs(jobs) do
			local brick = job.brick
			if brick and brick.Parent and not cancelled then
				local c = brick.Color
				if math.abs(c.R - job.color.R) + math.abs(c.G - job.color.G) + math.abs(c.B - job.color.B) > 0.05 then
					skipped = skipped + 1
					paint(brick, job)
				end
			end
		end
		if skipped == 0 then
			break
		end
	end

	local missing = 0
	for _, job in ipairs(jobs) do
		if not (job.brick and job.brick.Parent) then
			missing = missing + 1
		end
	end
	if not isRetry then
		setStatus(missing == 0 and "Done!" or (missing .. " bricks failed. Stand near the middle, then press Reset Board"))
	end
end

local function deleteBricks(list)
	moveTools(true)
	local snapshot = table.clone(list)
	local function left()
		local n = 0
		for _, b in ipairs(snapshot) do
			if b.Parent then
				n = n + 1
			end
		end
		return n
	end
	for _ = 1, 3 do
		if left() == 0 then
			break
		end
		for _, b in ipairs(snapshot) do
			if b.Parent then
				fire("Delete", b, b.Position)
			end
		end
		waitFor(function()
			return left() == 0
		end, 1.5)
	end
	for i = #list, 1, -1 do
		if not list[i].Parent then
			brickOwner[list[i]] = nil
			table.remove(list, i)
		end
	end
	if #list > 0 then
		setStatus(#list .. " bricks would not delete. Move closer and try again")
	end
end

-- first run: measure what "detailed" builds and how far one resize goes
local function calibrate(spot, ground)
	if state.cal then
		return
	end
	setStatus("Testing your tools...")
	moveTools(true)
	local scrap = { bricks = {} }
	local brick
	for try = 1, 2 do
		local w = expect(spot + Vector3.new(0.5, 0.5, 0.5), 6, scrap)
		fire("Build", ground, Enum.NormalId.Top, spot + Vector3.new(0.5, 0.01, 0.5), "detailed")
		waitFor(function()
			return w.brick ~= nil
		end, 3)
		forget(w)
		brick = w.brick
		if brick then
			break
		end
		if try == 1 then
			state.equipMode = true
			moveTools(true)
		end
	end
	if not brick then
		moveTools(false)
		state.equipMode = false
		error("Build did nothing. Stand closer and check you have the Build tool", 0)
	end
	local detail, before = brick.Size.X, brick.Size.X
	fire("Shape", brick, Enum.NormalId.Right, brick.Position + Vector3.new(before / 2, 0, 0), "increase")
	waitFor(function()
		return math.abs(brick.Size.X - before) > 0.01
	end, 3)
	local step = brick.Size.X - before
	deleteBricks(scrap.bricks)
	if step <= 0.01 then
		error("The Shape tool did nothing", 0)
	end
	state.cal = { detail = detail, step = step }
end

---------------------------------------------------------------- board and pieces

local UP = Vector3.new(0, 1, 0)
local DIRS = { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1) }
local CODE = { Pawn = 1, Knight = 2, Bishop = 3, Rook = 4, Queen = 5, King = 6 }
local KINDS = { "Pawn", "Rook", "Knight", "Bishop", "Queen", "King" }
local BACK_RANK = { "Rook", "Knight", "Bishop", "Queen", "King", "Bishop", "Knight", "Rook" }

local function rightOf(forward)
	return Vector3.new(-forward.Z, 0, forward.X)
end

local function squarePos(sq)
	local board = state.board
	local fw = DIRS[board.dir]
	local f, r = sq % 8, math.floor(sq / 8)
	return board.center + rightOf(fw) * ((f - 3.5) * 12) + fw * ((r - 3.5) * 12) + UP * 4
end

local function squareAt(position)
	local board = state.board
	if not board then
		return nil
	end
	local fw = DIRS[board.dir]
	local rel = position - board.center
	local f = math.floor(rel:Dot(rightOf(fw)) / 12 + 4)
	local r = math.floor(rel:Dot(fw) / 12 + 4)
	if f < 0 or f > 7 or r < 0 or r > 7 then
		return nil
	end
	return r * 8 + f
end

local function homePiece(sq)
	local f, r = sq % 8, math.floor(sq / 8)
	if r == 0 then
		return BACK_RANK[f + 1], "white"
	elseif r == 1 then
		return "Pawn", "white"
	elseif r == 6 then
		return "Pawn", "black"
	elseif r == 7 then
		return BACK_RANK[f + 1], "black"
	end
	return nil
end

local function pieceOn(sq)
	for _, p in ipairs(state.pieces) do
		if p.sq == sq then
			return p
		end
	end
	return nil
end

local function facingFor(color, forward)
	return color == "white" and forward or -forward
end

local function newPiece(kind, color, sq, pos, facing, ground)
	return { kind = kind, color = color, sq = sq, pos = pos, facing = facing, baseY = pos.Y, ground = ground, bricks = {}, moved = false }
end

local function homeSetup(sq)
	local kind, color = homePiece(sq)
	local piece = newPiece(kind, color, sq, squarePos(sq), facingFor(color, DIRS[state.board.dir]), state.board.ground)
	return piece
end

-- world-space boxes of a piece (the blueprint's front is -Z)
local function pieceJobs(piece, jobs)
	jobs = jobs or {}
	local fw = piece.facing
	local right = rightOf(fw)
	for _, b in ipairs(BLUEPRINTS[piece.kind]) do
		local a = piece.pos + right * b[1] + UP * b[2] - fw * b[3]
		local c = piece.pos + right * (b[1] + b[4]) + UP * (b[2] + b[5]) - fw * (b[3] + b[6])
		table.insert(jobs, {
			mn = Vector3.new(round(math.min(a.X, c.X)), round(math.min(a.Y, c.Y)), round(math.min(a.Z, c.Z))),
			mx = Vector3.new(round(math.max(a.X, c.X)), round(math.max(a.Y, c.Y)), round(math.max(a.Z, c.Z))),
			color = piece.color == "black" and CONFIG.BLACK[b.c] or fromHex(b.c),
			material = b.m,
			owner = piece,
		})
	end
	piece.count = #BLUEPRINTS[piece.kind]
	return jobs
end

local function boardJobs(board)
	local fw = DIRS[board.dir]
	local right = rightOf(fw)
	local jobs = {}
	for sq = 0, 63 do
		local f, r = sq % 8, math.floor(sq / 8)
		for i = 0, 2 do
			for j = 0, 2 do
				local c = board.center + right * ((f - 4) * 12 + 4 * i + 2) + fw * ((r - 4) * 12 + 4 * j + 2) + UP * 2
				table.insert(jobs, {
					mn = Vector3.new(round(c.X - 2), round(c.Y - 2), round(c.Z - 2)),
					mx = Vector3.new(round(c.X + 2), round(c.Y + 2), round(c.Z + 2)),
					color = (f + r) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK,
					material = "concrete",
					owner = board,
				})
			end
		end
	end
	return jobs
end

local function dropPiece(piece)
	deleteBricks(piece.bricks)
	if #piece.bricks == 0 then
		local i = table.find(state.pieces, piece)
		if i then
			table.remove(state.pieces, i)
		end
	end
end

local function runJob(fn)
	if busy then
		setStatus("Still working... press Stop to cancel")
		return false
	end
	busy, cancelled = true, false
	task.spawn(function()
		local ok, err = pcall(fn)
		pcall(moveTools, false)
		busy = false
		if not ok then
			setStatus("Error: " .. tostring(err))
			warn(err)
		end
		refreshUI()
	end)
	return true
end

local function resetGame()
	state.turn, state.ep, state.lastTo = 1, nil, nil
end

local function loadBoard(center, dir, ground)
	if state.board then
		setStatus("Board already loaded. Press Unchess first")
		return
	end
	runJob(function()
		local fw = DIRS[dir]
		local spot = center - rightOf(fw) * 52 - fw * 52
		calibrate(spot, ground)
		local board = { center = center, dir = dir, ground = ground, baseY = center.Y, bricks = {} }
		board.jobs = boardJobs(board)
		state.board = board
		refreshUI()
		local jobs = table.clone(board.jobs)
		resetGame()
		for sq = 0, 63 do
			if homePiece(sq) then
				local piece = homeSetup(sq)
				table.insert(state.pieces, piece)
				pieceJobs(piece, jobs)
			end
		end
		buildAll(jobs, "Building")
		if not cancelled then
			giveMover()
		end
	end)
end

local function intact(piece)
	if #piece.bricks < (piece.count or 1) then
		return false
	end
	local alive = 0
	for _, b in ipairs(piece.bricks) do
		if b.Parent then
			alive = alive + 1
		end
	end
	return alive >= (piece.count or 1)
end

local function resetBoard()
	if not state.board then
		setStatus("Load the board first")
		return
	end
	runJob(function()
		local keep, missing = {}, {}
		for sq = 0, 63 do
			local kind, color = homePiece(sq)
			if kind then
				local p = pieceOn(sq)
				if p and p.kind == kind and p.color == color and intact(p) then
					keep[p] = true
					p.moved = false
				else
					table.insert(missing, sq)
				end
			end
		end
		local remove = {}
		for _, p in ipairs(state.pieces) do
			if not keep[p] then
				table.insert(remove, p)
			end
		end
		local bricks = {}
		for _, p in ipairs(remove) do
			for _, b in ipairs(p.bricks) do
				table.insert(bricks, b)
			end
		end
		setStatus("Removing moved pieces...")
		deleteBricks(bricks)
		for _, p in ipairs(remove) do
			table.remove(state.pieces, table.find(state.pieces, p))
		end
		resetGame()
		local jobs = {}
		for _, job in ipairs(state.board.jobs) do
			if not (job.brick and job.brick.Parent) then
				table.insert(jobs, job)
			end
		end
		for _, sq in ipairs(missing) do
			local piece = homeSetup(sq)
			table.insert(state.pieces, piece)
			pieceJobs(piece, jobs)
		end
		if #jobs > 0 then
			buildAll(jobs, "Resetting")
		else
			setStatus("Board reset")
		end
	end)
end

local function unchess()
	cancelled = true
	task.spawn(function()
		waitFor(function()
			return not busy
		end, 15)
		runJob(function()
			local bricks = {}
			for brick in pairs(brickOwner) do
				if brick.Parent then
					table.insert(bricks, brick)
				end
			end
			setStatus("Deleting " .. #bricks .. " bricks...")
			deleteBricks(bricks)
			if #bricks == 0 then
				table.clear(state.pieces)
				table.clear(grid)
				table.clear(brickOwner)
				state.board = nil
				resetGame()
				setStatus("Board removed")
			end
		end)
	end)
end

---------------------------------------------------------------- moves and ratings

local LABELS = {
	brilliant = "Brilliant Move!!",
	great = "Great Move!",
	good = "Good Move!",
	miss = "Miss!",
	mistake = "Mistake?",
	blunder = "Blunder??",
}

local function say(message)
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			TextChatService.TextChannels.RBXGeneral:SendAsync(message)
		else
			ReplicatedStorage.DefaultChatSystemChatEvents.SayMessageRequest:FireServer(message, "All")
		end
	end)
end

local function engineState()
	local b = table.create(64, 0)
	for _, p in ipairs(state.pieces) do
		if p.sq then
			b[p.sq + 1] = CODE[p.kind] * (p.color == "white" and 1 or -1)
		end
	end
	local function unmoved(sq, kind, color)
		local p = pieceOn(sq)
		return p ~= nil and p.kind == kind and p.color == color and not p.moved
	end
	local cr = 0
	if unmoved(4, "King", "white") then
		cr = cr + (unmoved(7, "Rook", "white") and 1 or 0) + (unmoved(0, "Rook", "white") and 2 or 0)
	end
	if unmoved(60, "King", "black") then
		cr = cr + (unmoved(63, "Rook", "black") and 4 or 0) + (unmoved(56, "Rook", "black") and 8 or 0)
	end
	return { b = b, turn = state.turn, cr = cr, ep = state.ep or -1 }
end

local function colorName(turn)
	return turn == 1 and "white" or "black"
end

-- to = square number, or nil with pos = a free spot (rules off)
local function doMove(piece, to, pos, moverName)
	if busy then
		setStatus("Still working...")
		return false
	end
	local move
	if state.rules and state.board and piece.sq then
		if not to then
			setStatus("Pick a square on the board")
			return false
		end
		if piece.color ~= colorName(state.turn) then
			setStatus("It's " .. colorName(state.turn) .. "'s turn")
			return false
		end
		move = Engine.find(engineState(), piece.sq, to)
		if not move then
			setStatus("Not a legal move")
			return false
		end
	end
	return runJob(function()
		local rating = move and state.rating and engineState()
		local lastTo = state.lastTo
		if rating then
			task.spawn(function()
				local result = Engine.rate(rating, move, lastTo)
				say(LABELS[result] .. " By: " .. moverName .. " (" .. piece.color .. ") team")
			end)
		end
		local victim
		if to then
			victim = pieceOn(move and move.ep and to - 8 * state.turn or to)
		end
		local rook, rookTo
		if move and move.castle then
			rook = pieceOn(to > piece.sq and piece.sq + 3 or piece.sq - 4)
			rookTo = (piece.sq + to) / 2
		end
		setStatus("Moving...")
		if victim and victim ~= piece then
			dropPiece(victim)
		end
		deleteBricks(piece.bricks)
		if rook then
			deleteBricks(rook.bricks)
		end

		if move then
			state.ep = move.double and piece.sq + 8 * state.turn or nil
			state.turn = -state.turn
			state.lastTo = to
			if move.promo then
				piece.kind = "Queen"
			end
		end
		piece.sq = to
		piece.pos = to and squarePos(to) or pos
		piece.baseY = piece.pos.Y
		piece.moved = true
		local jobs = pieceJobs(piece)
		if rook then
			rook.sq, rook.pos, rook.moved = rookTo, squarePos(rookTo), true
			pieceJobs(rook, jobs)
		end
		buildAll(jobs, "Moving")
		if move then
			local result = Engine.status(engineState())
			if result == "checkmate" then
				setStatus("Checkmate! " .. colorName(-state.turn) .. " wins")
			elseif result then
				setStatus(result == "check" and "Check!" or "Stalemate: draw")
			else
				setStatus(colorName(state.turn) .. " to move")
			end
		end
	end)
end

---------------------------------------------------------------- holograms

local holo = new("Folder", { Name = "ChessHologram", Parent = workspace })

local function holoPart(folder, size, color, transparency, position)
	return new("Part", {
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Size = size,
		Color = color,
		Transparency = transparency,
		Position = position,
		Parent = folder,
	})
end

local function sub(name)
	return new("Folder", { Name = name, Parent = holo })
end

local boardHolo, ghostHolo, marks = sub("Board"), sub("Piece"), sub("Marks")
local preview = { dir = 1 }

local function axisOf(v)
	if math.abs(v.X) > math.abs(v.Z) then
		return v.X > 0 and 1 or 3
	end
	return v.Z > 0 and 2 or 4
end

local function snap4(n)
	return round(n / 4) * 4
end

local function rayFilter(includeOnly)
	local params = RaycastParams.new()
	if includeOnly then
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { includeOnly }
	else
		local skip = { holo }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = skip
	end
	return params
end

local function setPreview(position, ground)
	preview.center = Vector3.new(snap4(position.X), snap4(position.Y), snap4(position.Z))
	preview.ground = ground or preview.ground or workspace.Terrain
end

local function drawBoard()
	boardHolo:ClearAllChildren()
	if state.board or not preview.center then
		return
	end
	local fw = DIRS[preview.dir]
	local right = rightOf(fw)
	for sq = 0, 63 do
		local f, r = sq % 8, math.floor(sq / 8)
		local position = preview.center + right * ((f - 3.5) * 12) + fw * ((r - 3.5) * 12) + UP * 2
		holoPart(boardHolo, Vector3.new(12, 4, 12), (f + r) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK, 0.45, position)
	end
	for _, side in ipairs({ { -54, "WHITE" }, { 54, "BLACK" } }) do
		local anchor = holoPart(boardHolo, Vector3.new(1, 1, 1), CONFIG.LIGHT, 1, preview.center + fw * side[1] + UP * 8)
		local tag = new("BillboardGui", { Size = UDim2.new(0, 90, 0, 26), AlwaysOnTop = true, Parent = anchor })
		new("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 0.3, Text = side[2], TextScaled = true, Parent = tag })
	end
end

local function startPreview()
	local character = LP.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	preview.dir = axisOf(workspace.CurrentCamera.CFrame.LookVector)
	local spot = root.Position + DIRS[preview.dir] * 60
	local hit = workspace:Raycast(spot + UP * 60, UP * -500, rayFilter())
	setPreview(hit and hit.Position or (spot - UP * 3), hit and hit.Instance)
end

local function drawGhost(piece)
	ghostHolo:ClearAllChildren()
	if not piece then
		return
	end
	for _, job in ipairs(pieceJobs(piece)) do
		holoPart(ghostHolo, job.mx - job.mn, job.color, 0.45, (job.mn + job.mx) / 2)
	end
end

local function marker(sq, color)
	holoPart(marks, Vector3.new(11.6, 0.2, 11.6), color, 0.55, squarePos(sq) + UP * 0.15)
end

---------------------------------------------------------------- UI

local gui = Instance.new("ScreenGui")
gui.Name = "ChessGui"
gui.ResetOnSpawn = false
if not pcall(function()
	gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end) then
	gui.Parent = LP:WaitForChild("PlayerGui")
end

local DARK_UI, BUTTON_UI, TEXT_UI = Color3.fromRGB(24, 24, 28), Color3.fromRGB(52, 52, 62), Color3.fromRGB(240, 240, 240)

local function corner(object)
	new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = object })
end

local function button(parent, text, callback, order)
	local b = new("TextButton", {
		Size = UDim2.new(1, -8, 0, 30),
		BackgroundColor3 = BUTTON_UI,
		TextColor3 = TEXT_UI,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Text = text,
		LayoutOrder = order or 0,
		Parent = parent,
	})
	corner(b)
	b.Activated:Connect(function()
		callback(b)
		refreshUI()
	end)
	return b
end

local status = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = UDim2.new(0, 380, 0, 28),
	BackgroundColor3 = DARK_UI,
	BackgroundTransparency = 0.15,
	TextColor3 = TEXT_UI,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextWrapped = true,
	Visible = false,
	Parent = gui,
})
corner(status)

local statusId = 0
setStatus = function(text)
	statusId = statusId + 1
	local id = statusId
	status.Text = text
	status.Visible = true
	task.delay(8, function()
		if id == statusId then
			status.Visible = false
		end
	end)
end

local panel = new("ScrollingFrame", {
	Position = UDim2.new(0, 70, 0, 40),
	Size = UDim2.new(0, 230, 0, 250),
	BackgroundColor3 = DARK_UI,
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Visible = false,
	Parent = gui,
})
corner(panel)
new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = panel })

local context = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -85),
	Size = UDim2.new(0, 348, 0, 76),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
new("UIGridLayout", { CellSize = UDim2.new(0, 84, 0, 34), CellPadding = UDim2.new(0, 4, 0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = context })

local active -- "chess", "pieces" or "mover" while that tool is held
local selection = { kindIndex = 1, color = "white", deleteMode = false, turns = 0 }

local function clearSelection()
	selection.piece, selection.ghost, selection.ghostSq = nil, nil, nil
	drawGhost(nil)
	marks:ClearAllChildren()
end

local function rebuildContext()
	for _, child in ipairs(context:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	context.Visible = active ~= nil
	local n = 0
	local function add(text, callback)
		n = n + 1
		button(context, text, callback, n)
	end
	if active == "chess" then
		if not state.board then
			local function nudge(forward, side)
				local look = DIRS[axisOf(workspace.CurrentCamera.CFrame.LookVector)]
				if preview.center then
					setPreview(preview.center + look * (4 * forward) + rightOf(look) * (4 * side))
					drawBoard()
				end
			end
			add("Load", function()
				if preview.center then
					loadBoard(preview.center, preview.dir, preview.ground)
					drawBoard()
				end
			end)
			add("Rotate", function()
				preview.dir = preview.dir % 4 + 1
				drawBoard()
			end)
			add("Forward", function()
				nudge(1, 0)
			end)
			add("Back", function()
				nudge(-1, 0)
			end)
			add("Left", function()
				nudge(0, -1)
			end)
			add("Right", function()
				nudge(0, 1)
			end)
		else
			add("Reset Board", resetBoard)
		end
		add("Unchess", unchess)
	elseif active == "pieces" then
		add(KINDS[selection.kindIndex], function()
			selection.kindIndex = selection.kindIndex % #KINDS + 1
			clearSelection()
		end)
		add(selection.color, function()
			selection.color = selection.color == "white" and "black" or "white"
			clearSelection()
		end)
		add("Rotate", function()
			selection.turns = (selection.turns + 1) % 4
			local g = selection.ghost
			if g then
				g.facing = rightOf(g.facing)
				drawGhost(g)
			end
		end)
		add(selection.deleteMode and "Delete: ON" or "Delete: OFF", function()
			selection.deleteMode = not selection.deleteMode
			clearSelection()
		end)
		add("Place", function()
			local g = selection.ghost
			if not g then
				setStatus("Tap where you want the piece first")
				return
			end
			if g.sq and pieceOn(g.sq) then
				setStatus("That square is taken")
				return
			end
			runJob(function()
				calibrate(g.pos + Vector3.new(6, 0, 6), g.ground or workspace.Terrain)
				local piece = newPiece(g.kind, g.color, g.sq, g.pos, g.facing, g.ground)
				local kind, color = nil, nil
				if g.sq then
					kind, color = homePiece(g.sq)
				end
				piece.moved = not (kind == g.kind and color == g.color)
				table.insert(state.pieces, piece)
				clearSelection()
				buildAll(pieceJobs(piece), "Placing")
			end)
		end)
	elseif active == "mover" then
		add("Place", function()
			if selection.piece and selection.ghost then
				if doMove(selection.piece, selection.ghostSq, selection.ghost.pos, LP.DisplayName) then
					clearSelection()
				end
			else
				setStatus("Tap a piece, then tap where it goes")
			end
		end)
		add("Cancel", clearSelection)
	end
end

local main = {}
local function mainButton(key, text, callback)
	local order = #main + 1
	main[key] = button(panel, text, callback, order)
	table.insert(main, key)
end

refreshUI = function()
	if main.rating then
		main.rating.Text = "Rating checker: " .. (state.rating and "ON" or "OFF")
		main.rules.Text = "Chess rules: " .. (state.rules and "ON" or "OFF")
		main.white.Text = "White player: " .. state.players.white
		main.black.Text = "Black player: " .. state.players.black
		main.speed.Text = "Speed: " .. CONFIG.SPEED
	end
	if state.board then
		boardHolo:ClearAllChildren()
	elseif active == "chess" and #boardHolo:GetChildren() == 0 then
		drawBoard()
	end
	rebuildContext()
end

---------------------------------------------------------------- tools

local myTools = {}
local mouse = LP:GetMouse()

local function part(props)
	props.CanCollide = false
	props.Massless = true
	props.Anchored = false
	return new("Part", props)
end

local function weld(handle, size, color, offset, shape)
	local p = part({ Size = size, Color = color, Material = Enum.Material.SmoothPlastic })
	if shape then
		p.Shape = shape
	end
	new("Weld", { Part0 = handle, Part1 = p, C0 = offset, Parent = p })
	p.Parent = handle
end

local function giveTool(name, kind, model, onTap)
	local existing = myTools[kind]
	if existing and existing.Parent then
		setStatus(name .. " is already in your inventory")
		return
	end
	local tool = new("Tool", { Name = name, CanBeDropped = false })
	local handle = model()
	handle.Name = "Handle"
	handle.Parent = tool
	tool.Equipped:Connect(function()
		active = kind
		mouse.TargetFilter = holo
		clearSelection()
		if kind == "chess" and not state.board then
			if not preview.center then
				startPreview()
			end
			drawBoard()
		end
		refreshUI()
	end)
	tool.Unequipped:Connect(function()
		if active == kind then
			active = nil
			boardHolo:ClearAllChildren()
			clearSelection()
			refreshUI()
		end
	end)
	if onTap then
		tool.Activated:Connect(onTap)
	end
	tool.Parent = LP:FindFirstChildOfClass("Backpack")
	myTools[kind] = tool
	setStatus(name .. " added to your inventory")
end

local function caseModel()
	local handle = part({ Size = Vector3.new(2.2, 0.35, 2.2), Color = Color3.fromRGB(110, 70, 40), Material = Enum.Material.Wood })
	for x = 0, 3 do
		for z = 0, 3 do
			weld(handle, Vector3.new(0.45, 0.08, 0.45), (x + z) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK,
				CFrame.new((x - 1.5) * 0.45, 0.21, (z - 1.5) * 0.45))
		end
	end
	return handle
end

local function pawnModel()
	local handle = part({ Size = Vector3.new(1, 0.3, 1), Color = Color3.fromRGB(128, 128, 128) })
	weld(handle, Vector3.new(0.45, 1, 0.45), Color3.fromRGB(192, 192, 192), CFrame.new(0, 0.6, 0))
	weld(handle, Vector3.new(0.75, 0.75, 0.75), Color3.fromRGB(192, 192, 192), CFrame.new(0, 1.35, 0), Enum.PartType.Ball)
	return handle
end

local function moverModel()
	local handle = part({ Size = Vector3.new(0.25, 2, 0.25), Color = Color3.fromRGB(60, 60, 70) })
	weld(handle, Vector3.new(0.6, 0.6, 0.6), Color3.fromRGB(0, 200, 255), CFrame.new(0, 1.2, 0), Enum.PartType.Ball)
	return handle
end

local function tappedPiece()
	local owner = mouse.Target and brickOwner[mouse.Target]
	if owner and owner.kind then
		return owner
	end
	return nil
end

local function tapPieces()
	if not mouse.Target then
		return
	end
	if selection.deleteMode then
		local piece = tappedPiece()
		if piece then
			runJob(function()
				setStatus("Removing " .. piece.color .. " " .. piece.kind)
				dropPiece(piece)
			end)
		else
			setStatus("Tap a chess piece to delete it")
		end
		return
	end
	local hit = mouse.Hit.Position
	local sq = squareAt(hit)
	local pos, forward, ground
	if sq then
		pos, forward, ground = squarePos(sq), DIRS[state.board.dir], state.board.ground
	else
		pos = Vector3.new(math.floor(hit.X / 4) * 4 + 2, round(hit.Y), math.floor(hit.Z / 4) * 4 + 2)
		forward = state.board and DIRS[state.board.dir] or DIRS[axisOf(workspace.CurrentCamera.CFrame.LookVector)]
		ground = mouse.Target
	end
	local facing = facingFor(selection.color, forward)
	for _ = 1, selection.turns do
		facing = rightOf(facing)
	end
	selection.ghost = { kind = KINDS[selection.kindIndex], color = selection.color, sq = sq, pos = pos, facing = facing, ground = ground }
	drawGhost(selection.ghost)
end

local function choose(piece)
	clearSelection()
	selection.piece = piece
	if state.board and piece.sq then
		marker(piece.sq, Color3.fromRGB(255, 220, 0))
		if state.rules then
			if piece.color ~= colorName(state.turn) then
				setStatus("It's " .. colorName(state.turn) .. "'s turn")
				return
			end
			for _, m in ipairs(Engine.legalMoves(engineState())) do
				if m.from == piece.sq then
					marker(m.to, pieceOn(m.to) and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(60, 255, 90))
				end
			end
		end
	end
	setStatus("Selected " .. piece.color .. " " .. piece.kind)
end

local function tapMover()
	if busy or not mouse.Target then
		return
	end
	local tapped = tappedPiece()
	local hit = mouse.Hit.Position
	local sq = tapped and tapped.sq
	if not tapped then
		sq = squareAt(hit)
	end
	local chosen = selection.piece
	if not chosen then
		local piece = tapped or (sq and pieceOn(sq))
		if piece then
			choose(piece)
		end
		return
	end
	local occupant = tapped or (sq and pieceOn(sq))
	if occupant and occupant.color == chosen.color then
		choose(occupant)
		return
	end
	if selection.ghost and sq and sq == selection.ghostSq then
		if doMove(chosen, sq, nil, LP.DisplayName) then -- second tap confirms
			clearSelection()
		end
		return
	end
	local pos
	if sq then
		pos = squarePos(sq)
		if state.rules and chosen.sq and not Engine.find(engineState(), chosen.sq, sq) then
			setStatus("Not a legal move")
			return
		end
	elseif not state.rules or not chosen.sq then
		pos = Vector3.new(math.floor(hit.X / 4) * 4 + 2, round(hit.Y), math.floor(hit.Z / 4) * 4 + 2)
	else
		return
	end
	selection.ghostSq = sq
	selection.ghost = { kind = chosen.kind, color = chosen.color, pos = pos, facing = chosen.facing }
	drawGhost(selection.ghost)
	setStatus("Press Place (or tap again) to move")
end

local function giveChess()
	giveTool("Chess", "chess", caseModel)
end
local function givePieces()
	giveTool("pieces", "pieces", pawnModel, tapPieces)
end
giveMover = function()
	giveTool("mover", "mover", moverModel, tapMover)
end

---------------------------------------------------------------- dragging the hologram

local drag, cameraType

local function screenRay(input, params)
	local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
	return workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
end

local function endDrag()
	if drag then
		drag = nil
		workspace.CurrentCamera.CameraType = cameraType
	end
end

connect(UIS.InputBegan, function(input, processed)
	local press = input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	if press and not processed and not drag and active == "chess" and not state.board and screenRay(input, rayFilter(boardHolo)) then
		drag = input
		cameraType = workspace.CurrentCamera.CameraType
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	end
end)

connect(UIS.InputChanged, function(input)
	if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local hit = screenRay(input, rayFilter())
		if hit then
			local before = preview.center
			setPreview(hit.Position, hit.Instance)
			if preview.center ~= before then
				drawBoard()
			end
		end
	end
end)

connect(UIS.InputEnded, function(input)
	if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseButton1) then
		endDrag()
	end
end)

---------------------------------------------------------------- commands

local function command(text)
	local t = string.lower(text):gsub("%s+", " "):match("^%s*(.-)%s*$")
	if t == "/chess" then
		giveChess()
	elseif t == "/manual" then
		givePieces()
	elseif t == "/mover" then
		giveMover()
	elseif t == "/unchess" then
		unchess()
	elseif t == "/rating checker" then
		state.rating = true
		setStatus("Rating checker ON")
	elseif t == "/off rating checker" then
		state.rating = false
		setStatus("Rating checker OFF")
	else
		return false
	end
	refreshUI()
	return true
end

local seen = {}
local function onChat(player, text)
	if not player or type(text) ~= "string" then
		return
	end
	local key = player.Name .. "|" .. text
	if seen[key] and os.clock() - seen[key] < 1.5 then
		return
	end
	seen[key] = os.clock()
	if player == LP and command(text) then
		return
	end
	local f1, r1, f2, r2 = string.lower(text):match("^%s*([a-h])([1-8])[%s%-]*([a-h])([1-8])%s*$")
	if f1 and state.board and state.rules and state.players[colorName(state.turn)] == player.Name then
		local from = (tonumber(r1) - 1) * 8 + string.byte(f1) - 97
		local to = (tonumber(r2) - 1) * 8 + string.byte(f2) - 97
		local piece = pieceOn(from)
		if piece and doMove(piece, to, nil, player.DisplayName) then
			clearSelection()
		end
	end
end

local function watch(player)
	connect(player.Chatted, function(text)
		onChat(player, text)
	end)
end
for _, player in ipairs(Players:GetPlayers()) do
	watch(player)
end
connect(Players.PlayerAdded, watch)

pcall(function()
	connect(TextChatService.MessageReceived, function(message)
		local source = message.TextSource
		if source then
			onChat(Players:GetPlayerByUserId(source.UserId), message.Text)
		end
	end)
	connect(TextChatService.SendingMessage, function(message)
		onChat(LP, message.Text)
	end)
end)

local chatCommands = {}
pcall(function()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	for _, alias in ipairs({ "/chess", "/manual", "/mover", "/unchess", "/rating", "/off" }) do
		local c = new("TextChatCommand", { Name = "Chess" .. alias:sub(2), PrimaryAlias = alias, Parent = TextChatService })
		table.insert(chatCommands, c)
		connect(c.Triggered, function(_, text)
			onChat(LP, text)
		end)
	end
end)

---------------------------------------------------------------- main menu

mainButton("chess", "/chess  (board case)", giveChess)
mainButton("manual", "/manual  (pieces tool)", givePieces)
mainButton("mover", "/mover  (move pieces)", giveMover)
mainButton("reset", "Reset Board", resetBoard)
mainButton("unchess", "/unchess  (delete all)", unchess)
mainButton("rating", "Rating checker", function()
	command(state.rating and "/off rating checker" or "/rating checker")
end)
mainButton("rules", "Chess rules", function()
	state.rules = not state.rules
	clearSelection()
end)
local function cyclePlayer(color)
	local names = {}
	for _, p in ipairs(Players:GetPlayers()) do
		table.insert(names, p.Name)
	end
	local i = table.find(names, state.players[color]) or 0
	state.players[color] = names[i % #names + 1]
end
mainButton("white", "White player", function()
	cyclePlayer("white")
end)
mainButton("black", "Black player", function()
	cyclePlayer("black")
end)
mainButton("speed", "Speed", function()
	CONFIG.SPEED = CONFIG.SPEED >= 500 and 100 or CONFIG.SPEED + 100
end)
mainButton("stop", "Stop building", function()
	cancelled = true
end)
new("TextLabel", {
	Size = UDim2.new(1, -8, 0, 92),
	BackgroundTransparency = 1,
	TextColor3 = TEXT_UI,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextWrapped = true,
	LayoutOrder = 100,
	Text = "Chat commands:\n/chess  /manual  /mover  /unchess\n/rating checker\n/off rating checker\nMove by chat: e2 e4",
	Parent = panel,
})

-- draggable open/close button
local toggle = new("TextButton", {
	Position = UDim2.new(0, 12, 0, 120),
	Size = UDim2.new(0, 48, 0, 48),
	BackgroundColor3 = DARK_UI,
	TextColor3 = TEXT_UI,
	TextSize = 28,
	Text = "\xE2\x99\x9E",
	Parent = gui,
})
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = toggle })

local press, pressAt, startPosition, moved
toggle.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		press, pressAt, startPosition, moved = input, input.Position, toggle.Position, false
	end
end)
connect(UIS.InputChanged, function(input)
	if press and (input == press or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local delta = input.Position - pressAt
		if delta.Magnitude > 8 then
			moved = true
		end
		if moved then
			toggle.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
		end
	end
end)
connect(UIS.InputEnded, function(input)
	if press and (input == press or input.UserInputType == Enum.UserInputType.MouseButton1) then
		press = nil
		if not moved then
			panel.Visible = not panel.Visible
		end
	end
end)

-- if the script is run again, keep tracking the board that is already built
local owners = table.clone(state.pieces)
if state.board then
	table.insert(owners, state.board)
end
for _, owner in ipairs(owners) do
	for _, b in ipairs(owner.bricks) do
		if b.Parent then
			brickOwner[b] = owner
			mark(b)
		end
	end
end

env.ChessCleanup = function()
	cancelled = true
	endDrag()
	for _, c in ipairs(connections) do
		c:Disconnect()
	end
	for _, c in ipairs(chatCommands) do
		c:Destroy()
	end
	for _, tool in pairs(myTools) do
		tool:Destroy()
	end
	gui:Destroy()
	holo:Destroy()
end

refreshUI()
setStatus("Chess loaded! Type /chess or tap the knight button")
