--[[
	CHESS
	Chat: /chess  /manual  /mover  /unchess  /rating checker  /off rating checker
	Move by chat: e2 e4
	Needs the game's Build, Paint, Delete and Shape tools.
	Your character flies next to the blocks while building, then returns.
]]

local CONFIG = {
	SPEED = 100, -- build / paint / delete calls per second
	SHAPE_GAP = 0.08, -- seconds between reshapes (raised automatically if the game ignores some)
	PARALLEL = 10, -- blocks being worked on at once
	REACH = 20, -- studs: how close your character gets to each block
	FLY_SPEED = 150,
	TRIES = 4, -- attempts per block
	PAINT_MODE = "both \u{1F91D}",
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
local RunService = game:GetService("RunService")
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

-- Reshaping is slow (one stud per call) but copying a neighbouring block is one call.
-- So each box is cut into the pieces that are quickest to make, e.g. a 12x1x12 slab
-- becomes one reshaped 4x1x4 block and eight copies of it.
local cuts = {}

local function reshapes(x, y, z)
	-- from a 1x1x1 ("detailed") block or a 4x4x4 ("normal") block, whichever is nearer
	return math.min(x + y + z - 3, math.abs(x - 4) + math.abs(y - 4) + math.abs(z - 4))
end

local function bestCut(x, y, z)
	local key = x * 10000 + y * 100 + z
	local best = cuts[key]
	if best then
		return best
	end
	local RESHAPE, CALL = 0.08, 0.04
	best = { cost = reshapes(x, y, z) * RESHAPE + CALL }
	for a = 1, math.min(x, 6) do
		for b = 1, math.min(y, 6) do
			for c = 1, math.min(z, 6) do
				if x % a == 0 and y % b == 0 and z % c == 0 then
					local count = math.floor(x / a) * math.floor(y / b) * math.floor(z / c)
					local cost = reshapes(a, b, c) * RESHAPE + count * CALL
					if cost < best.cost - 1e-9 then
						best = { cost = cost, tile = { a, b, c } }
					end
				end
			end
		end
	end
	local size = { x, y, z }
	for axis = 1, 3 do
		for at = 1, math.floor(size[axis] / 2) do
			local one, two = { x, y, z }, { x, y, z }
			one[axis], two[axis] = at, size[axis] - at
			local cost = bestCut(one[1], one[2], one[3]).cost + bestCut(two[1], two[2], two[3]).cost
			if cost < best.cost - 1e-9 then
				best = { cost = cost, axis = axis, at = at }
			end
		end
	end
	cuts[key] = best
	return best
end

local function cutUp(b, out)
	local x, y, z = b[4], b[5], b[6]
	local cut = bestCut(x, y, z)
	if cut.axis then
		local one, two = table.clone(b), table.clone(b)
		one[cut.axis + 3] = cut.at
		two[cut.axis] = b[cut.axis] + cut.at
		two[cut.axis + 3] = b[cut.axis + 3] - cut.at
		cutUp(one, out)
		cutUp(two, out)
	elseif cut.tile then
		local a, h, c = cut.tile[1], cut.tile[2], cut.tile[3]
		for i = 0, math.floor(x / a) - 1 do
			for j = 0, math.floor(y / h) - 1 do
				for k = 0, math.floor(z / c) - 1 do
					table.insert(out, { b[1] + i * a, b[2] + j * h, b[3] + k * c, a, h, c, c = b.c, m = b.m })
				end
			end
		end
	else
		table.insert(out, b)
	end
end

-- SHAPES: the outline of each piece (used by the hologram). BLUEPRINTS: the blocks to build.
local SHAPES = {
	Pawn = makePawn(),
	Rook = merge(parseBlueprint(ROOK_JSON)),
	Knight = merge(parseBlueprint(KNIGHT_JSON)),
	Bishop = merge(parseBlueprint(BISHOP_JSON)),
	Queen = merge(parseBlueprint(QUEEN_JSON)),
	King = makeKing(),
}

local BLUEPRINTS = {}
for kind, boxes in pairs(SHAPES) do
	BLUEPRINTS[kind] = {}
	for _, b in ipairs(boxes) do
		cutUp(b, BLUEPRINTS[kind])
	end
end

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

---------------------------------------------------------------- builder
-- Builds and deletes the way BuildSaver does: holds the tools together, flies within
-- reach, copies neighbouring blocks, reshapes what is left, then checks every block.

local brickOwner = {} -- brick -> board or piece it belongs to
local Builder = {}

local function addBrick(owner, brick)
	if brickOwner[brick] ~= owner then
		brickOwner[brick] = owner
		table.insert(owner.bricks, brick)
	end
end

do
	local G = 4
	local AXES = { "X", "Y", "Z" }
	local UNIT = { X = Vector3.new(1, 0, 0), Y = Vector3.new(0, 1, 0), Z = Vector3.new(0, 0, 1) }
	local FACE = {
		X = { [1] = Enum.NormalId.Right, [-1] = Enum.NormalId.Left },
		Y = { [1] = Enum.NormalId.Top, [-1] = Enum.NormalId.Bottom },
		Z = { [1] = Enum.NormalId.Back, [-1] = Enum.NormalId.Front },
	}
	local HOLD_TOOLS = { "Build", "Paint", "Shape" }
	local WORDS = {
		concrete = { "concrete", "stone" }, metal = { "metal" }, smooth = { "smooth", "plastic" },
		planks = { "planks", "wood" }, bricks = { "bricks", "brick" },
	}
	local ENUMS = { concrete = "Concrete", metal = "Metal", smooth = "SmoothPlastic", planks = "WoodPlanks", bricks = "Brick" }

	-- what has been found out about the game's tools
	state.learned = state.learned or { invert = false, words = {} }
	local learned = state.learned

	local claimed = setmetatable({}, { __mode = "k" }) -- brick -> block it is
	local pending = {} -- build calls that have not been answered yet
	local reserved = {} -- space those calls will fill
	local nextSend, lastShape, lastSlowdown = 0, 0, 0
	local misses, hits = 0, 0 -- recent reshape calls that were ignored / obeyed
	local peak = nil
	local reach = CONFIG.REACH

	local function bricksRoot()
		return workspace:FindFirstChild("Bricks")
	end

	local function myFolder()
		local root = bricksRoot()
		return root and root:FindFirstChild(LP.Name)
	end

	local function isMine(part)
		local root = bricksRoot()
		if not root or not part:IsDescendantOf(root) then
			return false
		end
		local mine = myFolder()
		return not mine or part:IsDescendantOf(mine)
	end

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include

	local function partsAt(center, size)
		local root = bricksRoot()
		if not root then
			return {}
		end
		overlapParams.FilterDescendantsInstances = { root }
		return workspace:GetPartBoundsInBox(CFrame.new(center), size, overlapParams)
	end

	local function getRoot()
		local character = LP.Character
		return character and character:FindFirstChild("HumanoidRootPart"), character
	end

	local function distTo(position)
		local root = getRoot()
		return root and (root.Position - position).Magnitude or 0
	end

	local function lag()
		local ok, ping = pcall(function()
			return LP:GetNetworkPing()
		end)
		return math.clamp((ok and ping or 0.1) * 2 + 0.15, 0.25, 1.2)
	end

	local function patience()
		return math.clamp((peak or lag()) * 1.5 + 0.3, 0.9, 3)
	end

	local function pace()
		local now = os.clock()
		nextSend = math.max(nextSend, now)
		local wait = nextSend - now
		nextSend = nextSend + 1 / CONFIG.SPEED
		if wait > 0.015 then
			task.wait(wait)
		end
	end

	-------------------------------- tools

	local held, hidden, guiConns = {}, {}, {}

	local function findTool(name)
		local character = LP.Character
		local backpack = LP:FindFirstChildOfClass("Backpack")
		local tool = (character and character:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name))
		return tool, character, backpack
	end

	local function remoteOf(tool)
		local holder = tool and tool:FindFirstChild("Script")
		return holder and holder:FindFirstChild("Event")
	end

	-- puts a tool in your hand without putting the others away
	local function hold(name)
		local tool, character = findTool(name)
		if not tool or not character then
			return false
		end
		if held[tool] == nil then
			held[tool] = tool.ManualActivationOnly == true
		end
		tool.ManualActivationOnly = true -- a stray tap must not use it
		if tool.Parent ~= character then
			tool.Parent = character
			return true
		end
		return false
	end

	local function remote(name)
		if hold(name) then
			task.wait(0.15)
		end
		local event = remoteOf(findTool(name))
		if not event then
			error("Can't find your " .. name .. " tool", 0)
		end
		return event
	end

	local function refresh(name)
		local tool, character, backpack = findTool(name)
		if tool and backpack and tool.Parent == character then
			tool.Parent = backpack
			task.wait(0.05)
		end
		hold(name)
		task.wait(0.15)
	end

	-- hides whatever the game tools put on screen while they are all held
	local function holdAll()
		local playerGui = LP:FindFirstChildOfClass("PlayerGui")
		if playerGui and #guiConns == 0 then
			local function hide(screen)
				if screen:IsA("ScreenGui") and screen ~= state.gui and screen.Enabled then
					hidden[screen] = true
					screen.Enabled = false
				end
			end
			local wasOff = {}
			for _, screen in ipairs(playerGui:GetChildren()) do
				if screen:IsA("ScreenGui") and not screen.Enabled then
					table.insert(wasOff, screen)
				end
			end
			table.insert(guiConns, playerGui.ChildAdded:Connect(function(screen)
				task.defer(hide, screen)
			end))
			task.delay(0.3, function()
				for _, screen in ipairs(wasOff) do
					if #guiConns > 0 then
						hide(screen)
					end
				end
			end)
		end
		for _, name in ipairs(HOLD_TOOLS) do
			hold(name)
		end
		task.wait(0.3)
	end

	local function releaseTools()
		for _, c in ipairs(guiConns) do
			c:Disconnect()
		end
		table.clear(guiConns)
		-- shown again first, so each tool's own script can put its GUI away as usual
		for screen in pairs(hidden) do
			pcall(function()
				screen.Enabled = true
			end)
		end
		table.clear(hidden)
		local backpack = LP:FindFirstChildOfClass("Backpack")
		for tool, manual in pairs(held) do
			pcall(function()
				tool.ManualActivationOnly = manual
				if backpack and tool.Parent == LP.Character then
					tool.Parent = backpack
				end
			end)
		end
		table.clear(held)
	end

	-------------------------------- moving your character

	local mover = {}

	local function letGo()
		if mover.beat then
			mover.beat:Disconnect()
		end
		if mover.noclip then
			mover.noclip:Disconnect()
		end
		for part, value in pairs(mover.saved or {}) do
			if part.Parent then
				part.CanCollide = value
			end
		end
		table.clear(mover)
	end

	local function takeHold()
		local root, character = getRoot()
		if not root then
			return false
		end
		mover.root, mover.origin = root, root.CFrame
		mover.pos, mover.target = root.Position, root.Position
		mover.saved = {}
		for _, p in ipairs(character:GetDescendants()) do
			if p:IsA("BasePart") then
				mover.saved[p] = p.CanCollide
			end
		end
		mover.noclip = RunService.Stepped:Connect(function()
			for p in pairs(mover.saved or {}) do
				p.CanCollide = false
			end
		end)
		mover.beat = RunService.Heartbeat:Connect(function(dt)
			if getRoot() ~= mover.root then
				letGo()
				return
			end
			local delta = mover.target - mover.pos
			local step = CONFIG.FLY_SPEED * dt
			if delta.Magnitude <= step then
				mover.pos = mover.target
			else
				mover.pos = mover.pos + delta.Unit * step
			end
			mover.root.CFrame = CFrame.new(mover.pos) * (mover.origin - mover.origin.Position)
			mover.root.AssemblyLinearVelocity = Vector3.zero
			mover.root.AssemblyAngularVelocity = Vector3.zero
		end)
		return true
	end

	local function flyTo(position, always)
		if not mover.root and not takeHold() then
			return
		end
		mover.target = position
		while mover.root and (mover.target - mover.pos).Magnitude > 0.1 and (always or not cancelled) do
			task.wait()
		end
		task.wait(lag() * 0.5) -- let the game see where you are now
	end

	-- goes within reach of a spot, standing towards "middle" so the next spots are close too
	local function approach(spot, middle)
		if distTo(spot) <= reach - 2 and not mover.root then
			return
		end
		local lead = (middle or spot) - spot
		if lead.Magnitude > reach * 0.4 then
			lead = lead.Unit * (reach * 0.4)
		end
		flyTo(spot + lead + Vector3.new(0, math.min(6, reach * 0.4), 0))
	end

	function Builder.release()
		releaseTools()
		if mover.root then
			flyTo(mover.origin.Position, true)
			letGo()
		end
	end

	function Builder.abort()
		releaseTools()
		if mover.root then
			mover.root.CFrame = mover.origin
			letGo()
		end
	end

	-------------------------------- looking at blocks

	local function boxOverlaps(mn, mx, mn2, mx2)
		return mn.X < mx2.X - 0.05 and mx.X > mn2.X + 0.05
			and mn.Y < mx2.Y - 0.05 and mx.Y > mn2.Y + 0.05
			and mn.Z < mx2.Z - 0.05 and mx.Z > mn2.Z + 0.05
	end

	-- is there room? second value: only a call that is still in flight is in the way
	local function roomFor(mn, mx)
		if #partsAt((mn + mx) / 2, mx - mn - Vector3.new(0.1, 0.1, 0.1)) > 0 then
			return false, false
		end
		for r in pairs(reserved) do
			if boxOverlaps(mn, mx, r.mn, r.mx) then
				return false, true
			end
		end
		return true, false
	end

	local function reshapesFrom(position, size, job)
		local step, total = learned.step or 1, 0
		for _, a in ipairs(AXES) do
			total = total + math.abs(job.mn[a] - (position[a] - size[a] / 2)) / step
			total = total + math.abs(job.mx[a] - (position[a] + size[a] / 2)) / step
		end
		return total
	end

	local function claim(job, brick)
		job.brick = brick
		job.lastPos = brick.Position
		claimed[brick] = job
		addBrick(job.owner, brick)
	end

	local function free(brick, job)
		local owner = brickOwner[brick]
		return (claimed[brick] == nil or claimed[brick] == job) and (owner == nil or owner == job.owner)
	end

	local function closestPending(position)
		local best, bestD
		for req in pairs(pending) do
			local d = (req.pos - position).Magnitude
			if not bestD or d < bestD then
				best, bestD = req, d
			end
		end
		return best, bestD
	end

	-- the block for this job, even if the game swapped it for a new one
	local function liveBrick(job)
		local b = job.brick
		if b and b.Parent then
			return b
		end
		local spot = job.lastPos
		if not b or not spot then
			return nil
		end
		local best, bestD
		for _, p in ipairs(partsAt(spot, Vector3.new(0.5, 0.5, 0.5))) do
			if isMine(p) and claimed[p] == nil then
				local _, incoming = closestPending(p.Position)
				local d = (p.Position - spot).Magnitude
				if (not incoming or incoming > 1.6) and (not bestD or d < bestD) then
					best, bestD = p, d
				end
			end
		end
		if best then
			claim(job, best)
		end
		return best
	end

	-- a block of yours that is already standing where this one goes
	local function findExisting(job)
		local size = job.mx - job.mn
		for _, p in ipairs(partsAt(job.tpos, size - Vector3.new(0.1, 0.1, 0.1))) do
			if isMine(p) and free(p, job) then
				local _, d = closestPending(p.Position)
				local rel = p.Position - job.tpos
				local inside = math.abs(rel.X) <= size.X / 2 + 0.1 and math.abs(rel.Y) <= size.Y / 2 + 0.1
					and math.abs(rel.Z) <= size.Z / 2 + 0.1
				if inside and (not d or d > 1.6) then
					return p
				end
			end
		end
		return nil
	end

	-------------------------------- colour and material

	local function enumName(material)
		return ENUMS[material] or (material:sub(1, 1):upper() .. material:sub(2))
	end

	local function colorClose(a, b)
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end

	local function colorRight(job, b)
		if colorClose(b.Color, job.color) then
			return true
		end
		local ok, snapped = pcall(function()
			return BrickColor.new(job.color).Color
		end)
		return ok and colorClose(b.Color, snapped)
	end

	local function painted(job, b)
		return colorRight(job, b) and (learned["no" .. job.material] or b.Material.Name == enumName(job.material))
	end

	local function sendPaint(job, b, word)
		pace()
		remote("Paint"):FireServer(b, Enum.NormalId.Top, b.Position + Vector3.new(0, b.Size.Y / 2, 0),
			CONFIG.PAINT_MODE, job.color, word, "")
	end

	local probing = false

	-- The first block of a material waits for the answer, to learn which paint word works.
	-- After that paint is sent without waiting and checked at the end.
	local function dress(job)
		local material = job.material
		while probing and not learned.words[material] do
			task.wait()
		end
		local b = liveBrick(job)
		if not b or painted(job, b) then
			return
		end
		if learned.words[material] then
			sendPaint(job, b, learned.words[material])
			return
		end
		probing = true
		local ok, err = pcall(function()
			local words = WORDS[material] or { material }
			local colored = false
			for _, word in ipairs(words) do
				for _ = 1, 2 do
					b = liveBrick(job)
					if not b or cancelled then
						return
					end
					sendPaint(job, b, word)
					local start = os.clock()
					repeat
						task.wait()
						b = liveBrick(job)
					until not b or cancelled or os.clock() - start > patience()
						or (colorRight(job, b) and b.Material.Name == enumName(material))
					if b and colorRight(job, b) then
						colored = true
						if b.Material.Name == enumName(material) then
							learned.words[material] = word
							return
						end
						break -- painted, but this word makes another material
					end
				end
			end
			if colored then
				learned["no" .. material] = true
				learned.words[material] = words[1]
			end
		end)
		probing = false
		if not ok then
			error(err, 0)
		end
	end

	-------------------------------- reshaping

	local function faceCoord(b, axis, sign)
		return b.Position[axis] + sign * b.Size[axis] / 2
	end

	local function wrongSize(job, b)
		return (b.Size - (job.mx - job.mn)).Magnitude > 0.05 or (b.Position - job.tpos).Magnitude > 0.05
	end

	-- can whole reshape steps turn this block into the one wanted?
	local function lineable(job, b)
		local step = learned.step or 1
		for _, a in ipairs(AXES) do
			for _, s in ipairs({ -1, 1 }) do
				local steps = ((s == 1 and job.mx[a] or job.mn[a]) - faceCoord(b, a, s)) / step
				if math.abs(steps - math.floor(steps + 0.5)) > 0.05 then
					return false
				end
			end
		end
		return true
	end

	local function shapeSlot()
		while os.clock() - lastShape < math.max(CONFIG.SHAPE_GAP, learned.gap or 0) do
			task.wait()
		end
		lastShape = os.clock()
	end

	local function resize(job)
		local stuck, flipped, calls = 0, false, 0
		while not cancelled and calls < 200 do
			local b = liveBrick(job)
			if not b then
				return false
			end
			job.lastPos = b.Position

			-- growing faces first, then the biggest difference
			local axis, sign, err
			for _, a in ipairs(AXES) do
				for _, s in ipairs({ -1, 1 }) do
					local goal = s == 1 and job.mx[a] or job.mn[a]
					local e = (goal - faceCoord(b, a, s)) * s
					if math.abs(e) > math.max(0.02, (learned.step or 0) * 0.5) and (not err or e > err) then
						axis, sign, err = a, s, e
					end
				end
			end
			if not axis then
				return true
			end

			-- read once per round: another block may re-measure it while this one waits
			local step = learned.step
			local measuring = not step
			local n = (measuring or learned.oneByOne) and 1 or math.clamp(math.floor(math.abs(err) / step + 0.5), 1, 60)
			local word = ((err > 0) ~= learned.invert) and "increase" or "decrease"
			local before = faceCoord(b, axis, sign)
			local sent = 0
			for _ = 1, n do
				if cancelled then
					return false
				end
				shapeSlot()
				local current = liveBrick(job)
				if not current then
					break -- being swapped for a new block: wait for it below
				end
				b, sent = current, sent + 1
				remote("Shape"):FireServer(b, FACE[axis][sign], b.Position + UNIT[axis] * (sign * b.Size[axis] / 2), word)
				job.lastPos = b.Position
			end
			calls = calls + math.max(sent, 1)

			-- wait until the face arrives, or the block stops changing
			local goal = not measuring and (sign == 1 and job.mx[axis] or job.mn[axis])
			local position, size = b.Position, b.Size
			local start, changedAt = os.clock(), nil
			while not cancelled do
				task.wait()
				local now = os.clock()
				local nb = liveBrick(job)
				if nb and (nb ~= b or nb.Position ~= position or nb.Size ~= size) then
					b, position, size = nb, nb.Position, nb.Size
					job.lastPos = position
					changedAt = now
				end
				if changedAt then
					if not goal or math.abs(faceCoord(b, axis, sign) - goal) < 0.02 or now - changedAt > lag() + 0.2 then
						break
					end
				elseif now - start > patience() then
					break
				end
			end
			if cancelled then
				return false
			end

			local moved = (faceCoord(b, axis, sign) - before) * sign
			if not changedAt then
				stuck = stuck + 1
				if stuck == 1 then
					refresh("Shape")
				elseif stuck == 3 and not flipped then
					flipped = true
					learned.invert = not learned.invert
				elseif stuck >= 5 then
					return false
				end
			else
				stuck = 0
				if measuring then
					if math.abs(moved) > 0.01 and math.abs(moved) <= 4 then
						learned.step = math.abs(moved)
						learned.invert = (word == "increase") ~= (moved > 0)
					end
				elseif moved * err < 0 or math.abs(moved) > sent * step + 0.05 then
					learned.step = nil -- not what was measured before
				elseif math.abs(moved) < sent * step - 0.05 then
					-- Some calls were ignored. One lost call is just lag; several close together
					-- mean the game wants more time between them.
					misses = misses + 1
					if misses >= 2 and os.clock() - lastSlowdown > 2 then
						lastSlowdown, misses, hits = os.clock(), 0, 0
						local gap = math.max(CONFIG.SHAPE_GAP, learned.gap or 0)
						if gap >= 0.3 then
							learned.oneByOne = true
						else
							learned.gap = math.min(0.3, gap * 1.3)
						end
					end
				else
					hits = hits + sent
					if hits >= 30 then -- going well again: speed back up
						misses, hits = 0, 0
						if learned.gap then
							learned.gap = math.max(CONFIG.SHAPE_GAP, learned.gap * 0.85)
						end
					end
				end
			end
		end
		return false
	end

	-------------------------------- placing

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local function paintPenalty(job, source)
		return painted(job, source) and 0 or 0.02
	end

	-- every way of putting a block in this spot, quickest first
	local function methods(job)
		local list, blockedByFlight = {}, false
		local size = job.mx - job.mn
		local function add(mode, inst, face, hit, position, landSize, extra, key)
			local mn, mx = position - landSize / 2, position + landSize / 2
			if mn.Y < job.floor - 0.05 or not boxOverlaps(mn, mx, job.mn, job.mx) then
				return
			end
			local ok, inFlight = roomFor(mn, mx)
			if not ok then
				blockedByFlight = blockedByFlight or inFlight
				return
			end
			table.insert(list, {
				mode = mode, inst = inst, face = face, hit = hit, pos = position, mn = mn, mx = mx, key = key,
				cost = reshapesFrom(position, landSize, job) * CONFIG.SHAPE_GAP + extra + (hit - job.tpos).Magnitude * 0.0001,
			})
		end

		-- copy one of your blocks: the copy lands right beside it, same size and paint
		for _, p in ipairs(partsAt(job.tpos, size + Vector3.new(8, 8, 8))) do
			local other = claimed[p]
			if isMine(p) and brickOwner[p] and not (other and not other.done) then
				for _, a in ipairs(AXES) do
					for _, s in ipairs({ -1, 1 }) do
						add("normal", p, FACE[a][s], p.Position + UNIT[a] * (s * p.Size[a] / 2),
							p.Position + UNIT[a] * (s * p.Size[a]), p.Size, 0.04 + paintPenalty(job, p),
							string.format("%g,%g,%g%s%d", p.Position.X, p.Position.Y, p.Position.Z, a, s))
					end
				end
			end
		end

		-- click a surface that touches the spot
		local skip = { state.holo }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		rayParams.FilterDescendantsInstances = skip
		local low = job.mn + Vector3.new(0.5, 0.5, 0.5)
		local detail = learned.detail or Vector3.new(1, 1, 1)
		local function probe(a, s)
			local b, c = a == "X" and "Y" or "X", a == "Z" and "Y" or "Z"
			local base = s == 1 and low + UNIT[a] * (size[a] - 1) or low
			for i = 0, math.floor(size[b] + 0.5) - 1 do
				for j = 0, math.floor(size[c] + 0.5) - 1 do
					local result = workspace:Raycast(base + UNIT[b] * i + UNIT[c] * j, UNIT[a] * (s * 1.1), rayParams)
					if result then
						return result
					end
				end
			end
			return nil
		end
		for _, d in ipairs({ { "Y", -1 }, { "X", -1 }, { "X", 1 }, { "Z", -1 }, { "Z", 1 }, { "Y", 1 } }) do
			local a, s = d[1], d[2]
			local result = probe(a, s)
			if result then
				local hit, n = result.Position, result.Normal
				-- on ground of uneven height a small block put on a SIDE face lands off-line
				if a == "Y" or math.abs(job.floor - math.floor(job.floor + 0.5)) < 0.05 then
					add("detailed", result.Instance, FACE[a][-s], hit, hit + n * (detail[a] / 2), detail, 0.06, "d" .. a .. s)
				end
				local root = bricksRoot()
				if not (root and result.Instance:IsDescendantOf(root)) then
					-- on the map a normal click makes a full block in the grid cell in front
					local c = {}
					for _, axis in ipairs(AXES) do
						if axis == a then
							c[axis] = hit[axis] - s * G / 2
						else
							c[axis] = math.floor(hit[axis] / G) * G + G / 2
						end
					end
					add("normal", result.Instance, FACE[a][-s], hit, Vector3.new(c.X, c.Y, c.Z),
						Vector3.new(G, G, G), 0.06, "n" .. a .. s)
				end
			end
		end
		table.sort(list, function(x, y)
			return x.cost < y.cost
		end)
		return list, blockedByFlight
	end

	local function awaitBrick(request, before, seconds)
		local start = os.clock()
		while true do
			local best, bestD
			local late = os.clock() - start > seconds
			local window = late and 8 or 3.2
			for _, p in ipairs(partsAt(request.pos, Vector3.new(window, window, window))) do
				if not before[p] and not claimed[p] and isMine(p) then
					local d = (p.Position - request.pos).Magnitude
					local nearest = closestPending(p.Position)
					if d <= (late and 4 or 1.6) and nearest == request and (not bestD or d < bestD) then
						best, bestD = p, d
					end
				end
			end
			if best or late or cancelled then
				return best
			end
			task.wait()
		end
	end

	-- true = there is a block for this job, "later" = wait for another call first
	local function place(job)
		if liveBrick(job) then
			return true
		end
		local tried = {}
		for attempt = 1, CONFIG.TRIES do
			if cancelled then
				return false
			end
			local existing = findExisting(job)
			if existing then
				claim(job, existing)
				return true
			end
			if attempt == 2 then
				refresh("Build")
			end
			local event = remote("Build")
			pace()
			local list, inFlight = methods(job)
			local m
			for _, option in ipairs(list) do
				if not tried[option.key] then
					m = option
					break
				end
			end
			m = m or list[1]
			if not m then
				return inFlight and "later" or false
			end
			local before = {}
			for _, p in ipairs(partsAt(m.pos, Vector3.new(8, 8, 8))) do
				before[p] = true
			end
			local request = { pos = m.pos }
			local space = { mn = m.mn, mx = m.mx }
			pending[request], reserved[space] = true, true
			local distance, sent = distTo(m.hit), os.clock()
			event:FireServer(m.inst, m.face, m.hit, m.mode)
			local brick = awaitBrick(request, before, patience())
			pending[request], reserved[space] = nil, nil
			if brick then
				peak = math.max(os.clock() - sent, (peak or 0) * 0.95)
				if m.mode == "detailed" and math.max(brick.Size.X, brick.Size.Y, brick.Size.Z) < G then
					learned.detail = brick.Size
				end
				if lineable(job, brick) then
					claim(job, brick)
					return true
				end
				Builder.delete({ brick }) -- it landed off-line: remove it and try another way
			end
			tried[m.key] = true
			if attempt >= 2 and distance > 10 and not cancelled then
				reach = math.max(10, math.min(reach, distance - 1)) -- this game may have a shorter range
			end
		end
		return false
	end

	-------------------------------- order

	-- Works out which block each block is made from: ground first, then spreading out,
	-- preferring copies that need no reshaping.
	local function plan(jobs)
		local cells = {}
		local function key(x, y, z)
			return string.format("%g,%g,%g", x, y, z)
		end
		for _, job in ipairs(jobs) do
			for x = job.mn.X, job.mx.X - 0.5 do
				for y = job.mn.Y, job.mx.Y - 0.5 do
					for z = job.mn.Z, job.mx.Z - 0.5 do
						cells[key(x, y, z)] = job
					end
				end
			end
		end
		local function touching(job)
			local found, list = {}, {}
			local function look(x, y, z)
				local other = cells[key(x, y, z)]
				if other and other ~= job and not found[other] then
					found[other] = true
					table.insert(list, other)
				end
			end
			local mn, mx = job.mn, job.mx
			for x = mn.X, mx.X - 0.5 do
				for z = mn.Z, mx.Z - 0.5 do
					look(x, mn.Y - 1, z)
					look(x, mx.Y, z)
				end
				for y = mn.Y, mx.Y - 0.5 do
					look(x, y, mn.Z - 1)
					look(x, y, mx.Z)
				end
			end
			for y = mn.Y, mx.Y - 0.5 do
				for z = mn.Z, mx.Z - 0.5 do
					look(mn.X - 1, y, z)
					look(mx.X, y, z)
				end
			end
			return list
		end
		local function fresh(job)
			local s = job.mx - job.mn
			return reshapes(s.X, s.Y, s.Z) * CONFIG.SHAPE_GAP + 0.06
		end
		local function from(source, job)
			local best = fresh(job)
			local size = source.mx - source.mn
			for _, a in ipairs(AXES) do
				for _, s in ipairs({ -1, 1 }) do
					local position = source.tpos + UNIT[a] * (s * size[a])
					if boxOverlaps(position - size / 2, position + size / 2, job.mn, job.mx) then
						local same = source.color == job.color and source.material == job.material
						local cost = reshapesFrom(position, size, job) * CONFIG.SHAPE_GAP + 0.04 + (same and 0 or 0.02)
						best = math.min(best, cost)
					end
				end
			end
			return best
		end

		-- Parts that only touch corner to corner (the queen's crown) have no face to build
		-- against. Find the shortest line of spare studs to them; they are deleted afterwards.
		local SIDES = { UNIT.X, -UNIT.X, UNIT.Y, -UNIT.Y, UNIT.Z, -UNIT.Z }
		local function supportsFor(job, isBuilt)
			local queue, from, seen = {}, {}, {}
			local function visit(x, y, z, parent)
				local k = key(x, y, z)
				if seen[k] or cells[k] or y < job.floor - 0.5 then
					return
				end
				seen[k] = true
				local at = Vector3.new(x, y, z)
				from[at] = parent
				table.insert(queue, at)
			end
			for x = job.mn.X, job.mx.X - 0.5 do
				for y = job.mn.Y, job.mx.Y - 0.5 do
					for z = job.mn.Z, job.mx.Z - 0.5 do
						for _, d in ipairs(SIDES) do
							visit(x + d.X, y + d.Y, z + d.Z, nil)
						end
					end
				end
			end
			local head = 1
			while queue[head] and head < 4000 do
				local at = queue[head]
				head = head + 1
				local touches, onto = at.Y <= job.floor + 0.5, nil
				for _, d in ipairs(SIDES) do
					local other = cells[key(at.X + d.X, at.Y + d.Y, at.Z + d.Z)]
					if other and isBuilt(other) then
						touches, onto = true, other
					end
				end
				if touches then
					local chain = {}
					while at do
						local support = {
							mn = at, mx = at + Vector3.new(1, 1, 1), tpos = at + Vector3.new(0.5, 0.5, 0.5),
							color = job.color, material = job.material, owner = job.owner, floor = job.floor,
							temporary = true, parent = onto, done = false, started = false,
						}
						cells[key(at.X, at.Y, at.Z)] = support
						table.insert(chain, support)
						onto = support
						at = from[at]
					end
					return chain
				end
				for _, d in ipairs(SIDES) do
					visit(at.X + d.X, at.Y + d.Y, at.Z + d.Z, at)
				end
			end
			return {}
		end

		local cost, waiting, order = {}, {}, {}
		local function relax(source)
			for _, other in ipairs(touching(source)) do
				if waiting[other] then
					local c = from(source, other)
					if not cost[other] or c < cost[other] then
						cost[other], other.parent = c, source
					end
				end
			end
		end
		for _, job in ipairs(jobs) do
			job.parent = nil
			waiting[job] = true
			if job.mn.Y <= job.floor + 0.5 then
				cost[job] = fresh(job)
			end
		end
		for _ = 1, #jobs do
			local pick
			for _, job in ipairs(jobs) do
				if waiting[job] and cost[job] and (not pick or cost[job] < cost[pick]) then
					pick = job
				end
			end
			if not pick then
				for _, job in ipairs(jobs) do
					if waiting[job] and (not pick or job.mn.Y < pick.mn.Y) then
						pick = job
					end
				end
				for _, support in ipairs(supportsFor(pick, function(other)
					return not waiting[other]
				end)) do
					table.insert(order, support)
					pick.parent = support
				end
			end
			waiting[pick] = nil
			table.insert(order, pick)
			relax(pick)
		end
		return order
	end

	-------------------------------- building

	local function work(job)
		local result = place(job)
		if result == true then
			resize(job)
			if not job.temporary then
				dress(job)
			end
		end
		return result
	end

	-- runs the queue, several blocks at a time, flying on when nothing is in reach
	local function run(queue, label, tally)
		local active, finished, head = 0, 0, 1
		local failure = nil
		while finished < #queue do
			if cancelled or failure then
				if active == 0 then
					break
				end
			else
				while queue[head] and queue[head].done do
					head = head + 1
				end
				while active < CONFIG.PARALLEL do
					local pick, far
					local looked = 0
					for i = head, #queue do
						local job = queue[i]
						if not job.started and (not job.parent or job.parent.done) and os.clock() >= (job.after or 0) then
							if distTo(job.tpos) <= reach - 2 then
								pick = job
								break
							end
							far = far or job
							looked = looked + 1
							if looked > 300 then
								break
							end
						end
					end
					if not pick and far and active == 0 then
						approach(far.tpos, far.middle)
						pick = far
					end
					if not pick or cancelled then
						break
					end
					pick.started = true
					active = active + 1
					task.spawn(function()
						local ok, result = pcall(work, pick)
						active = active - 1
						if not ok then
							failure = result
						elseif result == "later" then
							pick.started, pick.after = false, os.clock() + 0.1
							return
						end
						pick.done = true
						finished = finished + 1
						if result == true then
							tally.good, tally.bad = tally.good + 1, 0
						else
							tally.bad = tally.bad + 1
							if tally.good == 0 and tally.bad >= 8 then
								failure = "The game isn't accepting blocks here. Check you have the Build tool and pick open, flat ground"
							end
						end
					end)
				end
			end
			setStatus(label .. " " .. finished .. "/" .. #queue)
			task.wait()
		end
		if failure then
			error(failure, 0)
		end
	end

	local function isBad(job)
		local b = liveBrick(job)
		if job.temporary then
			return not b
		end
		return not b or wrongSize(job, b) or not painted(job, b)
	end

	-- blocks that appear while building, so that none are ever left behind
	local watching = {}
	Builder.spawned = {}

	local function noteStray(part)
		if not next(watching) or not part:IsA("BasePart") or not isMine(part) then
			return
		end
		for area in pairs(watching) do
			local p = part.Position
			if p.X > area.mn.X and p.X < area.mx.X and p.Y > area.mn.Y and p.Y < area.mx.Y
				and p.Z > area.mn.Z and p.Z < area.mx.Z then
				table.insert(area.seen, part)
				Builder.spawned[part] = true
				return
			end
		end
	end

	connect(workspace.DescendantAdded, noteStray)

	Builder.live = liveBrick

	-- returns how many blocks are missing or wrong
	function Builder.build(jobs, label)
		if #jobs == 0 then
			return 0
		end
		-- one group per piece or board area, in the order given
		local groups, byKey, areas = {}, {}, {}
		for _, job in ipairs(jobs) do
			local key = job.group or job.owner
			local group = byKey[key]
			if not group then
				group = {}
				byKey[key] = group
				table.insert(groups, group)
			end
			job.tpos = (job.mn + job.mx) / 2
			job.floor = job.floor or job.owner.baseY
			job.done, job.started, job.after = false, false, nil
			table.insert(group, job)
		end
		local queue, supports = {}, {}
		for i, group in ipairs(groups) do
			local mn, mx = group[1].mn, group[1].mx
			for _, job in ipairs(group) do
				mn = Vector3.new(math.min(mn.X, job.mn.X), math.min(mn.Y, job.mn.Y), math.min(mn.Z, job.mn.Z))
				mx = Vector3.new(math.max(mx.X, job.mx.X), math.max(mx.Y, job.mx.Y), math.max(mx.Z, job.mx.Z))
			end
			local middle = (mn + mx) / 2
			for _, job in ipairs(plan(group)) do
				if job.temporary then
					table.insert(supports, job)
				end
				job.middle = Vector3.new(middle.X, job.tpos.Y, middle.Z)
				table.insert(queue, job)
			end
			local area = {
				mn = mn - Vector3.new(4, 1, 4), mx = mx + Vector3.new(4, 4, 4), seen = {},
			}
			watching[area] = true
			table.insert(areas, area)
			if i % 4 == 0 then
				task.wait()
			end
		end

		holdAll()
		if not remoteOf(findTool("Build")) then
			error("Can't find your Build tool", 0)
		end
		local tally = { good = 0, bad = 0 }
		run(queue, label, tally)

		-- check everything and redo what the game skipped
		for _ = 1, 3 do
			if cancelled then
				break
			end
			task.wait(lag())
			local again = {}
			for _, job in ipairs(queue) do
				if isBad(job) and not (job.temporary and job.done and job.brick) then
					job.done, job.started = false, false
					table.insert(again, job)
				end
			end
			if #again == 0 then
				break
			end
			for _, job in ipairs(again) do
				if not (job.parent and job.parent.temporary) then
					job.parent = nil
				end
			end
			run(again, "Fixing", tally)
		end

		local bad = 0
		if not cancelled then
			task.wait(lag())
			for _, job in ipairs(queue) do
				if not job.temporary and isBad(job) then
					bad = bad + 1
				end
			end
		end
		-- spare blocks and supports are removed
		local strays = {}
		for _, job in ipairs(supports) do
			local b = liveBrick(job)
			if b then
				table.insert(strays, b)
			end
		end
		for _, area in ipairs(areas) do
			for _, part in ipairs(area.seen) do
				if part.Parent and not claimed[part] then
					table.insert(strays, part)
				end
			end
		end
		if #strays > 0 and not cancelled then
			Builder.delete(strays)
			for _, part in ipairs(strays) do
				if not part.Parent then
					brickOwner[part] = nil
				end
			end
		end
		-- keep listening a little: a late block is still tracked, so it can be deleted
		task.delay(6, function()
			for _, area in ipairs(areas) do
				watching[area] = nil
			end
		end)
		return bad
	end

	-------------------------------- deleting

	local function deleteRemote()
		for _, name in ipairs({ "delete", "delet", "remov", "eras", "destroy" }) do
			for _, box in ipairs({ LP:FindFirstChildOfClass("Backpack"), LP.Character }) do
				for _, tool in ipairs(box:GetChildren()) do
					if tool:IsA("Tool") and string.find(string.lower(tool.Name), name, 1, true) then
						local event = remoteOf(tool)
						if not event then
							for _, d in ipairs(tool:GetDescendants()) do
								if d:IsA("RemoteEvent") then
									event = d
									break
								end
							end
						end
						if event then
							return event, tool.Name
						end
					end
				end
			end
		end
		return nil
	end

	local function sendDelete(event, p)
		event:FireServer(p, p.Position + Vector3.new(0, p.Size.Y / 2, 0))
	end

	local function alive(list)
		local out = {}
		for _, p in ipairs(list) do
			if p.Parent then
				table.insert(out, p)
			end
		end
		return out
	end

	-- wait until removals stop arriving
	local function settle(list)
		local count = #alive(list)
		local start, quiet = os.clock(), os.clock()
		while count > 0 and os.clock() - quiet < lag() + 0.3 and os.clock() - start < 6 do
			task.wait(0.05)
			local now = #alive(list)
			if now < count then
				count, quiet = now, os.clock()
			end
		end
	end

	local function gone(p, seconds)
		local start = os.clock()
		while p.Parent and os.clock() - start < seconds do
			task.wait()
		end
		return not p.Parent
	end

	-- Deletes from where you stand. Only if the game refuses does your character go closer.
	function Builder.delete(list)
		local todo = alive(list)
		if #todo == 0 then
			return 0
		end
		local event, name = deleteRemote()
		if not event then
			error("Can't find your Delete tool", 0)
		end
		local first = todo[#todo]
		sendDelete(event, first)
		local anyRange = gone(first, patience())
		if not anyRange then
			hold(name) -- some tools only start working once they have been held
			task.wait(0.3)
			sendDelete(event, first)
			anyRange = gone(first, patience())
		end
		if anyRange then
			local sent = 0
			for _ = 1, 3 do
				local left = alive(todo)
				if #left == 0 or cancelled then
					break
				end
				for i = #left, 1, -1 do
					if cancelled then
						break
					end
					if left[i].Parent then
						pace()
						sendDelete(event, left[i])
						sent = sent + 1
						if sent % 25 == 0 then
							setStatus("Deleting... " .. #alive(todo) .. " left")
						end
					end
				end
				settle(left)
			end
		end
		local left = alive(todo)
		if #left > 0 and not cancelled then
			hold(name)
			task.wait(0.2)
			for i = #left, 1, -1 do
				if cancelled then
					break
				end
				local p = left[i]
				if p.Parent then
					if distTo(p.Position) > reach - 2 then
						task.wait(lag())
						approach(p.Position)
					end
					pace()
					sendDelete(event, p)
				end
			end
			settle(left)
		end
		return #alive(todo)
	end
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

local function newPiece(kind, color, sq, pos, facing)
	return { kind = kind, color = color, sq = sq, pos = pos, facing = facing, baseY = pos.Y, bricks = {}, moved = false }
end

local function homeSetup(sq)
	local kind, color = homePiece(sq)
	local piece = newPiece(kind, color, sq, squarePos(sq), facingFor(color, DIRS[state.board.dir]))
	return piece
end

-- world-space boxes of a piece (the blueprint's front is -Z)
local function pieceJobs(piece, jobs, shapes)
	jobs = jobs or {}
	local fw = piece.facing
	local right = rightOf(fw)
	local boxes = (shapes or BLUEPRINTS)[piece.kind]
	for _, b in ipairs(boxes) do
		local a = piece.pos + right * b[1] + UP * b[2] - fw * b[3]
		local c = piece.pos + right * (b[1] + b[4]) + UP * (b[2] + b[5]) - fw * (b[3] + b[6])
		-- heights are not rounded: the ground is not always on a whole stud
		table.insert(jobs, {
			mn = Vector3.new(round(math.min(a.X, c.X)), math.min(a.Y, c.Y), round(math.min(a.Z, c.Z))),
			mx = Vector3.new(round(math.max(a.X, c.X)), math.max(a.Y, c.Y), round(math.max(a.Z, c.Z))),
			color = piece.color == "black" and CONFIG.BLACK[b.c] or fromHex(b.c),
			material = b.m,
			owner = piece,
			floor = piece.pos.Y,
		})
	end
	if not shapes then
		piece.count = #boxes
	end
	return jobs
end

local function boardJobs(board)
	local fw = DIRS[board.dir]
	local right = rightOf(fw)
	local jobs = {}
	-- in areas of 2 x 2 squares, snaking, so your character hardly has to move
	for zr = 0, 3 do
		for step = 0, 3 do
			local zf = zr % 2 == 0 and step or 3 - step
			for r = zr * 2, zr * 2 + 1 do
				for f = zf * 2, zf * 2 + 1 do
					for i = 0, 2 do
						for j = 0, 2 do
							local c = board.center + right * ((f - 4) * 12 + 4 * i + 2) + fw * ((r - 4) * 12 + 4 * j + 2)
							table.insert(jobs, {
								mn = Vector3.new(round(c.X - 2), board.center.Y, round(c.Z - 2)),
								mx = Vector3.new(round(c.X + 2), board.center.Y + 4, round(c.Z + 2)),
								color = (f + r) % 2 == 1 and CONFIG.LIGHT or CONFIG.DARK,
								material = "concrete",
								owner = board,
								group = "area" .. zr .. zf,
							})
						end
					end
				end
			end
		end
	end
	return jobs
end

local function deleteBricks(list)
	Builder.delete(list)
	for i = #list, 1, -1 do
		if not list[i].Parent then
			brickOwner[list[i]] = nil
			table.remove(list, i)
		end
	end
	if #list > 0 and not cancelled then
		setStatus(#list .. " bricks would not delete. Move closer and try again")
	end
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

local function report(missing, started)
	if cancelled then
		setStatus("Stopped")
	elseif missing > 0 then
		setStatus(missing .. " blocks failed. Clear the area, then press Reset Board")
	else
		setStatus(string.format("Done in %d seconds", math.floor(os.clock() - started + 0.5)))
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
		pcall(Builder.release)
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

local function loadBoard(center, dir)
	if state.board then
		setStatus("Board already loaded. Press Unchess first")
		return
	end
	runJob(function()
		local started = os.clock()
		local board = { center = center, dir = dir, baseY = center.Y, bricks = {} }
		board.jobs = boardJobs(board)
		state.board = board
		refreshUI()
		resetGame()
		local jobs = {}
		for sq = 0, 63 do
			if homePiece(sq) then
				local piece = homeSetup(sq)
				table.insert(state.pieces, piece)
				pieceJobs(piece, jobs)
			end
		end
		local missing = Builder.build(board.jobs, "Building board")
		if not cancelled then
			missing = missing + Builder.build(jobs, "Building pieces")
		end
		if not cancelled then
			giveMover()
		end
		report(missing, started) -- last, so the result stays on screen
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
		local started = os.clock()
		local boardWork, jobs = {}, {}
		for _, job in ipairs(state.board.jobs) do
			if not Builder.live(job) then
				table.insert(boardWork, job)
			end
		end
		for _, sq in ipairs(missing) do
			local piece = homeSetup(sq)
			table.insert(state.pieces, piece)
			pieceJobs(piece, jobs)
		end
		if #boardWork + #jobs == 0 then
			setStatus("Board reset")
			return
		end
		local failed = Builder.build(boardWork, "Repairing board")
		if not cancelled then
			failed = failed + Builder.build(jobs, "Resetting")
		end
		report(failed, started)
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
			for brick in pairs(Builder.spawned) do -- late or spare blocks
				if brick.Parent and not brickOwner[brick] then
					table.insert(bricks, brick)
				end
			end
			setStatus("Deleting " .. #bricks .. " bricks...")
			deleteBricks(bricks)
			if #bricks == 0 then
				table.clear(state.pieces)
				table.clear(brickOwner)
				table.clear(Builder.spawned)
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
		local missing = Builder.build(jobs, "Moving")
		if missing > 0 then
			setStatus(missing .. " blocks failed. Press Reset Board to repair")
		end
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
state.holo = holo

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
		params.RespectCanCollide = true -- look through invisible zones
	end
	return params
end

local function setPreview(position)
	-- the height is the real ground height, so the board never sinks into it or floats
	preview.center = Vector3.new(snap4(position.X), math.floor(position.Y * 100 + 0.5) / 100, snap4(position.Z))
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
	setPreview(hit and hit.Position or (spot - UP * 3))
end

local function drawGhost(piece)
	ghostHolo:ClearAllChildren()
	if not piece then
		return
	end
	for _, job in ipairs(pieceJobs(piece, nil, SHAPES)) do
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
state.gui = gui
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
					loadBoard(preview.center, preview.dir)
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
				local started = os.clock()
				local piece = newPiece(g.kind, g.color, g.sq, g.pos, g.facing)
				local kind, color = nil, nil
				if g.sq then
					kind, color = homePiece(g.sq)
				end
				piece.moved = not (kind == g.kind and color == g.color)
				table.insert(state.pieces, piece)
				clearSelection()
				report(Builder.build(pieceJobs(piece), "Placing"), started)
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

-- name, calls per second, seconds between reshapes
local SPEEDS = { { "Safe", 50, 0.12 }, { "Fast", 100, 0.08 }, { "Turbo", 200, 0.05 } }
state.speed = state.speed or 2
local function applySpeed()
	CONFIG.SPEED, CONFIG.SHAPE_GAP = SPEEDS[state.speed][2], SPEEDS[state.speed][3]
	if state.learned then
		state.learned.gap = nil
	end
end
applySpeed()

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
		main.speed.Text = "Speed: " .. SPEEDS[state.speed][1]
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
	local pos, forward
	if sq then
		pos, forward = squarePos(sq), DIRS[state.board.dir]
	else
		pos = Vector3.new(math.floor(hit.X / 4) * 4 + 2, math.floor(hit.Y * 100 + 0.5) / 100, math.floor(hit.Z / 4) * 4 + 2)
		forward = state.board and DIRS[state.board.dir] or DIRS[axisOf(workspace.CurrentCamera.CFrame.LookVector)]
	end
	local facing = facingFor(selection.color, forward)
	for _ = 1, selection.turns do
		facing = rightOf(facing)
	end
	selection.ghost = { kind = KINDS[selection.kindIndex], color = selection.color, sq = sq, pos = pos, facing = facing }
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
		pos = Vector3.new(math.floor(hit.X / 4) * 4 + 2, math.floor(hit.Y * 100 + 0.5) / 100, math.floor(hit.Z / 4) * 4 + 2)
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
			setPreview(hit.Position)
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
		local from =(tonumber(r1) - 1) * 8 + string.byte(f1) - 97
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

mainButton("reset", "Reset Board", resetBoard)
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
	state.speed = state.speed % #SPEEDS + 1
	applySpeed()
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
		end
	end
end

env.ChessCleanup = function()
	cancelled = true
	Builder.abort()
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
