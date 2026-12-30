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
	FLY_SPEED = 150, -- studs a second when travelling
	GLIDE_SPEED = 60, -- studs a second while building
	DELETE_RATE = 400, -- delete calls a second (lowered automatically if the game drops some)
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
local lastWork = -math.huge
local setStatus, refreshUI, giveMover, gui, status, shownName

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
	-- pieces: 1 pawn, 2 knight, 3 bishop, 4 rook, 5 queen, 6 king (negative = black)
	-- squares are 1..64 in here and 0..63 outside
	local VALUE = { 100, 320, 330, 500, 900, 0 }
	local INF, MATE = 1000000, 100000
	local MATE_LINE = MATE - 1000
	local RIGHTS_LOST = { [1] = 2, [5] = 3, [8] = 1, [57] = 8, [61] = 12, [64] = 4 }

	local KNIGHT, KING, RAYS, PAWN = {}, {}, {}, { [1] = {}, [-1] = {} }
	do
		local function targets(f, r, offsets)
			local out = {}
			for _, d in ipairs(offsets) do
				local x, y = f + d[1], r + d[2]
				if x >= 0 and x < 8 and y >= 0 and y < 8 then
					table.insert(out, y * 8 + x + 1)
				end
			end
			return out
		end
		-- 1..4 straight, 5..8 diagonal
		local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
		for sq = 1, 64 do
			local f, r = (sq - 1) % 8, math.floor((sq - 1) / 8)
			KNIGHT[sq] = targets(f, r, { { 1, 2 }, { 2, 1 }, { 2, -1 }, { 1, -2 }, { -1, -2 }, { -2, -1 }, { -2, 1 }, { -1, 2 } })
			KING[sq] = targets(f, r, DIRS)
			PAWN[1][sq] = targets(f, r, { { -1, 1 }, { 1, 1 } })
			PAWN[-1][sq] = targets(f, r, { { -1, -1 }, { 1, -1 } })
			RAYS[sq] = {}
			for i, d in ipairs(DIRS) do
				local ray, x, y = {}, f + d[1], r + d[2]
				while x >= 0 and x < 8 and y >= 0 and y < 8 do
					table.insert(ray, y * 8 + x + 1)
					x, y = x + d[1], y + d[2]
				end
				RAYS[sq][i] = ray
			end
		end
	end

	-------------------------------- rules

	local function attacked(b, sq, by)
		for _, t in ipairs(PAWN[-by][sq]) do
			if b[t] == by then
				return true
			end
		end
		for _, t in ipairs(KNIGHT[sq]) do
			if b[t] == 2 * by then
				return true
			end
		end
		for _, t in ipairs(KING[sq]) do
			if b[t] == 6 * by then
				return true
			end
		end
		local rays = RAYS[sq]
		for d = 1, 8 do
			local slider = (d <= 4 and 4 or 3) * by
			for _, t in ipairs(rays[d]) do
				local q = b[t]
				if q ~= 0 then
					if q == slider or q == 5 * by then
						return true
					end
					break
				end
			end
		end
		return false
	end

	local function inCheck(pos, color)
		local k = pos.king[color]
		return k ~= nil and attacked(pos.b, k, -color)
	end

	-- a move is from + to * 128 + flag * 16384 (1 double step, 2 en passant, 3 castle, 4 promotion)
	local function generate(pos, list, noisy)
		local b, turn, n = pos.b, pos.turn, 0
		for from = 1, 64 do
			local p = b[from] * turn
			if p == 1 then
				local to = from + 8 * turn
				local promo = (to > 56 or to <= 8) and 65536 or 0
				if b[to] == 0 and (promo > 0 or not noisy) then
					n = n + 1
					list[n] = from + to * 128 + promo
					local start = turn == 1 and from > 8 and from <= 16 or turn == -1 and from > 48 and from <= 56
					if start and b[to + 8 * turn] == 0 then
						n = n + 1
						list[n] = from + (to + 8 * turn) * 128 + 16384
					end
				end
				for _, t in ipairs(PAWN[turn][from]) do
					if b[t] * turn < 0 then
						n = n + 1
						list[n] = from + t * 128 + promo
					elseif t == pos.ep and b[t] == 0 then
						n = n + 1
						list[n] = from + t * 128 + 32768
					end
				end
			elseif p == 2 or p == 6 then
				for _, t in ipairs(p == 2 and KNIGHT[from] or KING[from]) do
					local q = b[t] * turn
					if q < 0 or (q == 0 and not noisy) then
						n = n + 1
						list[n] = from + t * 128
					end
				end
				local home = turn == 1 and 5 or 61
				if p == 6 and from == home and not noisy and not attacked(b, home, -turn) then
					local short, long = turn == 1 and 1 or 4, turn == 1 and 2 or 8
					if bit32.band(pos.cr, short) ~= 0 and b[home + 1] == 0 and b[home + 2] == 0 and b[home + 3] == 4 * turn
						and not attacked(b, home + 1, -turn) then
						n = n + 1
						list[n] = from + (home + 2) * 128 + 49152
					end
					if bit32.band(pos.cr, long) ~= 0 and b[home - 1] == 0 and b[home - 2] == 0 and b[home - 3] == 0
						and b[home - 4] == 4 * turn and not attacked(b, home - 1, -turn) then
						n = n + 1
						list[n] = from + (home - 2) * 128 + 49152
					end
				end
			elseif p > 0 then
				local rays = RAYS[from]
				for d = p == 3 and 5 or 1, p == 4 and 4 or 8 do
					for _, t in ipairs(rays[d]) do
						local q = b[t] * turn
						if q > 0 then
							break
						end
						if q < 0 or not noisy then
							n = n + 1
							list[n] = from + t * 128
						end
						if q < 0 then
							break
						end
					end
				end
			end
		end
		return n
	end

	-------------------------------- what a position is worth

	-- piece and square scores: middle game and end game, positive for white
	local MG, EG, PHASE = {}, {}, { 0, 1, 1, 2, 4, 0 }
	do
		for t = 1, 6 do
			MG[t], EG[t], MG[-t], EG[-t] = {}, {}, {}, {}
			for sq = 1, 64 do
				local f, r = (sq - 1) % 8, math.floor((sq - 1) / 8)
				local centre = 7 - math.abs(f - 3.5) - math.abs(r - 3.5) -- 0 in a corner, 6 in the middle
				local mg, eg = 0, 0
				if t == 1 then
					mg = ({ 0, 0, 4, 10, 18, 30, 50, 0 })[r + 1]
					eg = ({ 0, 0, 5, 14, 28, 50, 85, 0 })[r + 1]
					if (f == 3 or f == 4) then
						mg = mg + ({ 0, -10, 8, 24, 24, 10, 0, 0 })[r + 1]
					end
					if (f == 5 or f == 6) and r == 1 then
						mg = mg + 8 -- shelter for the king
					end
				elseif t == 2 then
					mg, eg = (centre - 3) * 11, (centre - 3) * 8
					if r == 0 then
						mg = mg - 12
					end
				elseif t == 3 then
					mg, eg = (centre - 3) * 6, (centre - 3) * 5
					if r == 0 then
						mg = mg - 14
					end
				elseif t == 4 then
					if r == 6 then
						mg, eg = 22, 15
					end
					if r == 0 and (f == 3 or f == 5) then
						mg = 8
					end
				elseif t == 5 then
					mg, eg = (centre - 3) * 2, (centre - 3) * 6
				else
					mg = -r * 18 + ({ 12, 26, 14, -8, 0, -12, 30, 14 })[f + 1]
					eg = (centre - 3) * 14
				end
				local mirror = (7 - r) * 8 + f + 1
				MG[t][sq], EG[t][sq] = VALUE[t] + mg, VALUE[t] + (t == 1 and 20 or 0) + eg
				MG[-t][mirror], EG[-t][mirror] = -MG[t][sq], -EG[t][sq]
			end
		end
	end

	local whitePawns, blackPawns = {}, {}

	-- from the point of view of the side to move
	local function evaluate(pos)
		local b = pos.b
		local mg, eg, phase = 0, 0, 0
		local whiteBishops, blackBishops = 0, 0
		for f = 0, 9 do
			whitePawns[f], blackPawns[f] = 0, 0
		end
		for sq = 1, 64 do
			local p = b[sq]
			if p ~= 0 then
				mg, eg = mg + MG[p][sq], eg + EG[p][sq]
				if p == 1 then
					whitePawns[(sq - 1) % 8 + 1] = whitePawns[(sq - 1) % 8 + 1] + 1
				elseif p == -1 then
					blackPawns[(sq - 1) % 8 + 1] = blackPawns[(sq - 1) % 8 + 1] + 1
				else
					phase = phase + PHASE[math.abs(p)]
					if p == 3 then
						whiteBishops = whiteBishops + 1
					elseif p == -3 then
						blackBishops = blackBishops + 1
					end
				end
			end
		end
		local both = (whiteBishops >= 2 and 35 or 0) - (blackBishops >= 2 and 35 or 0)
		mg, eg = mg + both, eg + both
		for sq = 1, 64 do
			local p = b[sq]
			if p == 1 or p == -1 then
				local f = (sq - 1) % 8 + 1
				local own = p == 1 and whitePawns or blackPawns
				local weak = 0
				if own[f] > 1 then
					weak = weak - 10
				end
				if own[f - 1] == 0 and own[f + 1] == 0 then
					weak = weak - 14
				end
				-- passed: no enemy pawn can ever get in its way
				local passed, enemy = true, -p
				local t = sq + 8 * p
				while t >= 1 and t <= 64 and passed do
					if b[t] == enemy or (f > 1 and b[t - 1] == enemy) or (f < 8 and b[t + 1] == enemy) then
						passed = false
					end
					t = t + 8 * p
				end
				local bonusMg, bonusEg = 0, 0
				if passed then
					local rank = p == 1 and math.floor((sq - 1) / 8) or 7 - math.floor((sq - 1) / 8)
					bonusMg, bonusEg = rank * rank * 1.5, rank * rank * 3.5
				end
				mg, eg = mg + p * (weak + bonusMg), eg + p * (weak + bonusEg)
			elseif p == 4 or p == -4 then
				local f = (sq - 1) % 8 + 1
				local own, other = whitePawns, blackPawns
				if p < 0 then
					own, other = blackPawns, whitePawns
				end
				if own[f] == 0 then
					mg = mg + (p > 0 and 1 or -1) * (other[f] == 0 and 22 or 11)
				end
			elseif p == 6 or p == -6 then
				local side = p > 0 and 1 or -1
				local f = (sq - 1) % 8 + 1
				for df = -1, 1 do
					local t = sq + 8 * side + df
					if f + df >= 1 and f + df <= 8 and b[t] == side then
						mg = mg + side * 9
					end
				end
			end
		end
		phase = math.min(phase, 24)
		return math.floor((mg * phase + eg * (24 - phase)) / 24 * pos.turn) + 8
	end

	-------------------------------- making moves

	local Z, ZSIDE, ZCR, ZEP = {}, 0, {}, {}
	do
		local seed = 20261230
		local function random()
			seed = (seed * 16807) % 2147483647
			return seed
		end
		for p = -6, 6 do
			Z[p] = {}
			for sq = 1, 64 do
				Z[p][sq] = random()
			end
		end
		ZSIDE = random()
		for i = 0, 15 do
			ZCR[i] = random()
		end
		for sq = 0, 64 do
			ZEP[sq] = sq == 0 and 0 or random()
		end
	end

	local function load(s)
		local pos = { b = {}, turn = s.turn, cr = s.cr, ep = 0, king = {}, key = 0, ply = 0, undo = {} }
		if s.ep and s.ep >= 0 then
			pos.ep = s.ep + 1
		end
		for sq = 1, 64 do
			local p = s.b[sq] or 0
			pos.b[sq] = p
			if p == 6 then
				pos.king[1] = sq
			elseif p == -6 then
				pos.king[-1] = sq
			end
			if p ~= 0 then
				pos.key = bit32.bxor(pos.key, Z[p][sq])
			end
		end
		pos.key = bit32.bxor(pos.key, ZCR[pos.cr], ZEP[pos.ep], pos.turn == 1 and 0 or ZSIDE)
		return pos
	end

	local function make(pos, m)
		local from, to, flag = m % 128, math.floor(m / 128) % 128, math.floor(m / 16384)
		local b, turn = pos.b, pos.turn
		local piece = b[from]
		local capSq = flag == 2 and to - 8 * turn or to
		local captured = b[capSq]
		local n = pos.ply + 1
		pos.ply = n
		local u = pos.undo[n]
		if not u then
			u = {}
			pos.undo[n] = u
		end
		u.piece, u.captured, u.capSq, u.ep, u.cr, u.key = piece, captured, capSq, pos.ep, pos.cr, pos.key
		u.king, u.enemy = pos.king[turn], pos.king[-turn]

		local key = pos.key
		if captured ~= 0 then
			b[capSq] = 0
			key = bit32.bxor(key, Z[captured][capSq])
			if captured == -6 * turn then
				pos.king[-turn] = nil
			end
		end
		local placed = flag == 4 and 5 * turn or piece
		b[to], b[from] = placed, 0
		key = bit32.bxor(key, Z[piece][from], Z[placed][to])
		if piece == 6 * turn then
			pos.king[turn] = to
		end
		if flag == 3 then
			local rookFrom = to > from and from + 3 or from - 4
			local rookTo = (from + to) / 2
			b[rookTo], b[rookFrom] = b[rookFrom], 0
			key = bit32.bxor(key, Z[4 * turn][rookFrom], Z[4 * turn][rookTo])
		end
		local ep = flag == 1 and from + 8 * turn or 0
		local cr = bit32.band(pos.cr, bit32.bnot(RIGHTS_LOST[from] or 0), bit32.bnot(RIGHTS_LOST[to] or 0))
		pos.key = bit32.bxor(key, ZEP[pos.ep], ZEP[ep], ZCR[pos.cr], ZCR[cr], ZSIDE)
		pos.ep, pos.cr, pos.turn = ep, cr, -turn
	end

	local function unmake(pos, m)
		local from, to, flag = m % 128, math.floor(m / 128) % 128, math.floor(m / 16384)
		local u = pos.undo[pos.ply]
		pos.ply = pos.ply - 1
		local b, turn = pos.b, -pos.turn
		pos.turn, pos.ep, pos.cr, pos.key = turn, u.ep, u.cr, u.key
		pos.king[turn], pos.king[-turn] = u.king, u.enemy
		b[to] = 0
		b[from] = u.piece
		b[u.capSq] = u.captured
		if flag == 3 then
			local rookFrom = to > from and from + 3 or from - 4
			local rookTo = (from + to) / 2
			b[rookFrom], b[rookTo] = b[rookTo], 0
		end
	end

	local function legalList(pos)
		local list, out, color = {}, {}, pos.turn
		for i = 1, generate(pos, list) do
			local m = list[i]
			make(pos, m)
			if not inCheck(pos, color) then
				table.insert(out, m)
			end
			unmake(pos, m)
		end
		return out
	end

	local function asMove(m)
		local flag = math.floor(m / 16384)
		return {
			from = m % 128 - 1, to = math.floor(m / 128) % 128 - 1,
			double = flag == 1 or nil, ep = flag == 2 or nil, castle = flag == 3 or nil, promo = flag == 4 and 5 or nil,
		}
	end

	function Engine.legalMoves(s)
		local out = {}
		for _, m in ipairs(legalList(load(s))) do
			table.insert(out, asMove(m))
		end
		return out
	end

	function Engine.find(s, from, to)
		for _, m in ipairs(Engine.legalMoves(s)) do
			if m.from == from and m.to == to then
				return m
			end
		end
		return nil
	end

	-- "checkmate", "stalemate", "check" or nil for the side to move
	function Engine.status(s)
		local pos = load(s)
		local check = inCheck(pos, pos.turn)
		if #legalList(pos) == 0 then
			return check and "checkmate" or "stalemate"
		end
		return check and "check" or nil
	end

	-------------------------------- search (one rating at a time)

	local pos, nodes, limit, used, sliced, stopped
	local ttDepth, ttScore, ttFlag, ttMove, killers, history, lists, ranks

	local function breathe()
		nodes = nodes + 1
		if nodes >= limit then
			stopped = true
		end
		if nodes % 200 == 0 then
			local now = os.clock()
			local spent = now - sliced
			if spent > 0.005 then -- let the game draw a frame, so building stays smooth
				used = used + spent
				if task then
					task.wait()
				end
				sliced = os.clock()
				if used > 2.5 then
					stopped = true
				end
			end
		end
	end

	local function order(list, rank, n, first, ply)
		local b, k = pos.b, killers[ply]
		for i = 1, n do
			local m = list[i]
			local to = math.floor(m / 128) % 128
			local victim = math.abs(b[to])
			local value
			if m == first then
				value = 10000000
			elseif victim > 0 then
				value = 1000000 + VALUE[victim] * 10 - VALUE[math.abs(b[m % 128])]
			elseif m >= 65536 then
				value = 900000
			elseif m == k then
				value = 800000
			else
				value = history[m % 16384] or 0
			end
			rank[i] = value
		end
	end

	-- brings the best of what is left to position i
	local function pick(list, rank, i, n)
		local best = i
		for j = i + 1, n do
			if rank[j] > rank[best] then
				best = j
			end
		end
		list[i], list[best] = list[best], list[i]
		rank[i], rank[best] = rank[best], rank[i]
		return list[i]
	end

	local function buffers(ply)
		local list, rank = lists[ply], ranks[ply]
		if not list then
			list, rank = {}, {}
			lists[ply], ranks[ply] = list, rank
		end
		return list, rank
	end

	-- plays out captures until the position is quiet
	local function quiesce(alpha, beta, ply)
		breathe()
		local stand = evaluate(pos)
		if stand >= beta or ply >= 30 or stopped then
			return stand
		end
		if stand > alpha then
			alpha = stand
		end
		local list, rank = buffers(ply)
		local n = generate(pos, list, true)
		order(list, rank, n, nil, ply)
		local color = pos.turn
		for i = 1, n do
			local m = pick(list, rank, i, n)
			local victim = math.abs(pos.b[math.floor(m / 128) % 128])
			if m >= 65536 or stand + (VALUE[victim] or 0) + 200 > alpha then
				make(pos, m)
				if inCheck(pos, color) then
					unmake(pos, m)
				else
					local v = -quiesce(-beta, -alpha, ply + 1)
					unmake(pos, m)
					if v >= beta then
						return v
					end
					if v > alpha then
						alpha = v
					end
				end
			end
		end
		return alpha
	end

	local function search(depth, alpha, beta, ply, mayPass)
		local color = pos.turn
		local check = inCheck(pos, color)
		if check and ply < 20 then
			depth = depth + 1
		end
		if depth <= 0 or ply >= 40 then
			return quiesce(alpha, beta, ply)
		end
		breathe()
		if stopped then
			return alpha
		end
		local key = pos.key
		local first = ttMove[key]
		if (ttDepth[key] or -1) >= depth then
			local score, flag = ttScore[key], ttFlag[key]
			if flag == 0 or (flag == 1 and score >= beta) or (flag == 2 and score <= alpha) then
				return score
			end
		end
		-- if passing would still be too good for us, a real move will be too
		if mayPass and not check and depth >= 3 and beta < MATE_LINE then
			local pieces = false
			for sq = 1, 64 do
				local p = pos.b[sq] * color
				if p > 1 and p < 6 then
					pieces = true
					break
				end
			end
			if pieces and evaluate(pos) >= beta then
				local ep, was = pos.ep, pos.key
				pos.turn, pos.ep, pos.key = -color, 0, bit32.bxor(was, ZEP[ep], ZSIDE)
				local v = -search(depth - 3, -beta, -beta + 1, ply + 1, false)
				pos.turn, pos.ep, pos.key = color, ep, was
				if v >= beta and not stopped then
					return beta
				end
			end
		end

		local list, rank = buffers(ply)
		local n = generate(pos, list)
		order(list, rank, n, first, ply)
		local legal, best, bestMove, start = 0, -INF, nil, alpha
		for i = 1, n do
			local m = pick(list, rank, i, n)
			local quiet = pos.b[math.floor(m / 128) % 128] == 0 and m < 32768
			make(pos, m)
			if inCheck(pos, color) then
				unmake(pos, m)
			else
				legal = legal + 1
				local v
				if legal == 1 then
					v = -search(depth - 1, -beta, -alpha, ply + 1, true)
				else
					-- late quiet moves get a shallower look first
					local less = (depth >= 3 and legal > 4 and quiet and not check and not inCheck(pos, -color)) and 1 or 0
					v = -search(depth - 1 - less, -alpha - 1, -alpha, ply + 1, true)
					if v > alpha and less > 0 then
						v = -search(depth - 1, -alpha - 1, -alpha, ply + 1, true)
					end
					if v > alpha and v < beta then
						v = -search(depth - 1, -beta, -alpha, ply + 1, true)
					end
				end
				unmake(pos, m)
				if stopped then
					return alpha
				end
				if v > best then
					best, bestMove = v, m
				end
				if v > alpha then
					alpha = v
				end
				if alpha >= beta then
					if quiet then
						killers[ply] = m
						history[m % 16384] = (history[m % 16384] or 0) + depth * depth
					end
					break
				end
			end
		end
		if legal == 0 then
			return check and -MATE + ply or 0
		end
		ttDepth[key], ttScore[key], ttMove[key] = depth, best, bestMove
		ttFlag[key] = best >= beta and 1 or best <= start and 2 or 0
		return best
	end

	-------------------------------- rating a move

	-- the cheapest piece of "side" that can take on sq
	local function cheapest(b, sq, side)
		for _, t in ipairs(PAWN[-side][sq]) do
			if b[t] == side then
				return t
			end
		end
		for _, t in ipairs(KNIGHT[sq]) do
			if b[t] == 2 * side then
				return t
			end
		end
		local found, worth = nil, math.huge
		for d = 1, 8 do
			for _, t in ipairs(RAYS[sq][d]) do
				local q = b[t] * side
				if b[t] ~= 0 then
					if (q == (d <= 4 and 4 or 3) or q == 5) and VALUE[q] < worth then
						found, worth = t, VALUE[q]
					end
					break
				end
			end
		end
		if found then
			return found
		end
		for _, t in ipairs(KING[sq]) do
			if b[t] == 6 * side and not attacked(b, sq, -side) then
				return t
			end
		end
		return nil
	end

	-- what "side" wins by trading everything off on sq (it may also choose not to)
	local function exchange(b, sq, side)
		local from = cheapest(b, sq, side)
		if not from then
			return 0
		end
		local piece, target = b[from], b[sq]
		b[sq], b[from] = piece, 0
		local gain = VALUE[math.abs(target)] - exchange(b, sq, -side)
		b[sq], b[from] = target, piece
		return math.max(0, gain)
	end

	local function clamp(v)
		return math.max(-2000, math.min(2000, v))
	end

	-- brilliant / great / miss / blunder / mistake / good, and the numbers behind it
	function Engine.rate(s, move, lastTo)
		pos = load(s)
		nodes, limit, used, sliced, stopped = 0, 120000, 0, os.clock(), false
		ttDepth, ttScore, ttFlag, ttMove, killers, history, lists, ranks = {}, {}, {}, {}, {}, {}, {}, {}
		local moves = legalList(pos)
		local played
		for _, m in ipairs(moves) do
			if m % 128 == move.from + 1 and math.floor(m / 128) % 128 == move.to + 1 then
				played = m
			end
		end
		if not played or #moves < 2 then
			return "good", { forced = true }
		end
		local from, to = move.from + 1, move.to + 1
		local mine, taken = math.abs(pos.b[from]), math.abs(pos.b[to])
		local side = pos.turn
		local before = evaluate(pos)
		local check = inCheck(pos, side)
		local threatened = mine > 1 and mine < 6 and exchange(pos.b, from, -side) >= 200

		-- look deeper and deeper until the time is up
		local best, bestMove, depth = -INF, moves[1], 0
		for d = 1, 10 do
			local alpha, found = -INF, nil
			for i, m in ipairs(moves) do
				make(pos, m)
				local v
				if i == 1 then
					v = -search(d - 1, -INF, INF, 1, true)
				else
					v = -search(d - 1, -alpha - 1, -alpha, 1, true)
					if v > alpha then
						v = -search(d - 1, -INF, -alpha, 1, true)
					end
				end
				unmake(pos, m)
				if stopped then
					break
				end
				if v > alpha then
					alpha, found = v, m
				end
			end
			if stopped then
				break
			end
			best, bestMove, depth = alpha, found or bestMove, d
			table.remove(moves, table.find(moves, bestMove))
			table.insert(moves, 1, bestMove)
			if best > MATE_LINE or nodes > limit * 0.4 or used > 0.8 then
				break
			end
		end
		depth = math.max(depth, 1)

		-- the move that was made, looked at exactly as deeply
		stopped, limit, used = false, nodes + 80000, 0
		local score = best
		if played ~= bestMove then
			make(pos, played)
			score = -search(depth - 1, -INF, INF, 1, true)
			unmake(pos, played)
			if stopped then
				score = math.min(score, best)
			end
			if score > best then
				best = score
			end
		end
		local loss = clamp(best) - clamp(score)
		local info = { best = best, score = score, depth = depth, nodes = nodes }

		-- material given away on the square moved to
		make(pos, played)
		local lost = exchange(pos.b, to, pos.turn)
		unmake(pos, played)
		local net = (taken > 0 and VALUE[taken] or 0) - lost

		if best > MATE_LINE and score <= MATE_LINE then
			return score >= 500 and "miss" or "blunder", info
		end
		if score < -MATE_LINE and best >= -MATE_LINE then
			return "blunder", info
		end
		if loss <= 30 and mine > 1 and mine < 6 and net <= -150 and score >= -50 and (before < 500 or score > MATE_LINE) then
			return "brilliant", info
		end
		-- "great": the one good move, and not one that anybody would see
		local obvious = (taken > 0 and net >= 100) or (taken > 0 and move.to == lastTo) or (check and #moves <= 3)
			or (threatened and taken == 0)
		if loss <= 10 and not obvious and depth >= 3 and best >= -120 then
			stopped, limit, used = false, nodes + 80000, 0
			-- does any other move come close?
			local bar = math.min(best - 180, 250)
			local close = false
			for _, m in ipairs(moves) do
				if m ~= played then
					make(pos, m)
					local v = -search(depth - 1, -bar, -bar + 1, 1, true)
					unmake(pos, m)
					if v >= bar or stopped then
						close = true
						break
					end
				end
			end
			if not close then
				return "great", info
			end
		end
		if clamp(best) - before >= 200 and loss >= 150 and score >= before - 90 then
			return "miss", info
		elseif loss >= 280 and score < 600 then
			return "blunder", info
		elseif loss >= 120 and score < 900 then
			return "mistake", info
		end
		return "good", info
	end

	-- for testing: counts the positions "depth" moves ahead
	function Engine.perft(s, depth)
		local p = load(s)
		local function count(d)
			local total = 0
			for _, m in ipairs(legalList(p)) do
				if d == 1 then
					total = total + 1
				else
					make(p, m)
					total = total + count(d - 1)
					unmake(p, m)
				end
			end
			return total
		end
		return count(depth)
	end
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
		mover.vel, mover.speed, mover.trail = Vector3.zero, CONFIG.FLY_SPEED, {}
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
			-- eases in and out, so changes of direction don't jerk
			local delta = mover.target - mover.pos
			local far = delta.Magnitude
			local want = Vector3.zero
			if far > 0.01 then
				-- while building it drifts at a gentle pace; travelling is brisk
				local pace = mover.speed > CONFIG.GLIDE_SPEED and far * 5 + 2 or far * 1.5 + 1
				want = delta.Unit * math.min(mover.speed, pace)
			end
			mover.vel = mover.vel + (want - mover.vel) * math.min(1, dt * 20)
			local step = mover.vel * dt
			if step.Magnitude >= far then
				mover.pos, mover.vel = mover.target, Vector3.zero
			else
				mover.pos = mover.pos + step
			end
			mover.root.CFrame = CFrame.new(mover.pos) * (mover.origin - mover.origin.Position)
			mover.root.AssemblyLinearVelocity = Vector3.zero
			mover.root.AssemblyAngularVelocity = Vector3.zero
			-- where you were a moment ago: the game may still think you are there
			local now = os.clock()
			table.insert(mover.trail, { now, mover.pos })
			while #mover.trail > 1 and mover.trail[2][1] <= now - 0.2 do
				table.remove(mover.trail, 1)
			end
		end)
		return true
	end

	local function rangeTo(position)
		local d = distTo(position)
		local old = mover.trail and mover.trail[1]
		if old then
			d = math.max(d, (old[2] - position).Magnitude)
		end
		return d
	end

	local function flyTo(position, always)
		if not mover.root and not takeHold() then
			return
		end
		mover.target, mover.speed = position, CONFIG.FLY_SPEED
		while mover.root and (mover.target - mover.pos).Magnitude > 0.3 and (always or not cancelled) do
			task.wait()
		end
		task.wait(lag() * 0.5) -- let the game see where you are now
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

	-- is there room? second value: only something unfinished is in the way, so try again soon
	local function roomFor(mn, mx)
		local found = partsAt((mn + mx) / 2, mx - mn - Vector3.new(0.1, 0.1, 0.1))
		if #found > 0 then
			-- a block still waiting to be reshaped can be bigger than it will end up
			for _, p in ipairs(found) do
				local other = claimed[p]
				if other and not other.done then
					return false, true
				end
			end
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

	local function isBad(job)
		local b = liveBrick(job)
		if job.temporary then
			return not b
		end
		return not b or wrongSize(job, b) or not painted(job, b)
	end

	-- may this block be started yet?
	local function ready(job, now)
		if now < (job.after or 0) or (job.parent and not job.parent.done) then
			return false
		end
		if job.needs then
			for _, other in ipairs(job.needs) do
				if not other.done then
					return false
				end
			end
		end
		return true
	end

	-- where to be for the blocks that are coming up: the middle of the next few, so that
	-- your character drifts along as they get done instead of jumping from spot to spot
	local function hover(queue, head)
		local first, sum, n, looked = nil, Vector3.zero, 0, 0
		for i = head, #queue do
			local job = queue[i]
			if not job.started then
				first = first or job
				if (job.tpos - first.tpos).Magnitude < reach then
					sum, n = sum + job.tpos, n + 1
				end
				looked = looked + 1
				if n >= 14 or looked >= 40 then
					break
				end
			end
		end
		if not first then
			return nil
		end
		local spot = sum / n
		local lean = first.middle - spot
		if lean.Magnitude > reach * 0.25 then
			lean = lean.Unit * (reach * 0.25)
		end
		spot = spot + lean + Vector3.new(0, math.min(6, reach * 0.35), 0)
		local away = spot - first.tpos
		if away.Magnitude > reach * 0.6 then
			spot = first.tpos + away.Unit * (reach * 0.6)
		end
		return spot
	end

	-- as far towards "spot" as you can go without leaving a block that is still being worked on
	local function tether(spot, active)
		local from = mover.pos
		local function fine(t)
			local p = from + (spot - from) * t
			for job in pairs(active) do
				if (p - job.tpos).Magnitude > math.max(reach - 2, (from - job.tpos).Magnitude) then
					return false
				end
			end
			return true
		end
		if fine(1) then
			return spot
		end
		local low, high = 0, 1
		for _ = 1, 7 do
			local mid = (low + high) / 2
			if fine(mid) then
				low = mid
			else
				high = mid
			end
		end
		return from + (spot - from) * low
	end

	-- One continuous pass: blocks are started as they come within reach while your character
	-- keeps gliding, and each one is checked shortly after it is done.
	local function run(queue, label, tally)
		local active, count, head, finished = {}, 0, 1, 0
		local checks, nextCheck = {}, 1
		local failure = nil
		for i, job in ipairs(queue) do
			job.index = i
		end
		local function start(job)
			job.started = true
			active[job], count = true, count + 1
			task.spawn(function()
				local ok, result = pcall(work, job)
				active[job], count = nil, count - 1
				if not ok then
					failure = result
				elseif result == "later" then
					job.started, job.after = false, os.clock() + 0.1
					head = math.min(head, job.index)
				else
					job.done = true
					finished = finished + 1
					if result == true then
						tally.good, tally.bad = tally.good + 1, 0
						if not job.temporary then
							table.insert(checks, { job = job, at = os.clock() + lag() })
						end
					else
						tally.bad = tally.bad + 1
						if tally.good == 0 and tally.bad >= 8 then
							failure = "The game isn't accepting blocks here. Check you have the Build tool and pick open, flat ground"
						end
					end
				end
			end)
		end
		while true do
			local now = os.clock()
			while checks[nextCheck] and checks[nextCheck].at <= now do
				local job = checks[nextCheck].job
				nextCheck = nextCheck + 1
				if not cancelled and job.done and (job.redone or 0) < 2 and isBad(job) then
					job.redone = (job.redone or 0) + 1
					job.done, job.started, job.after = false, false, 0
					finished = finished - 1
					head = math.min(head, job.index)
				end
			end
			if cancelled or failure then
				if count == 0 then
					break
				end
			else
				while queue[head] and queue[head].started do
					head = head + 1
				end
				local looked = 0
				for i = head, #queue do
					if count >= CONFIG.PARALLEL or looked >= 300 then
						break
					end
					local job = queue[i]
					if not job.started then
						looked = looked + 1
						if ready(job, now) and rangeTo(job.tpos) <= reach - 2 then
							start(job)
						end
					end
				end
				local spot = hover(queue, head)
				if spot and (mover.root or takeHold()) then
					mover.speed = count > 0 and CONFIG.GLIDE_SPEED or CONFIG.FLY_SPEED
					mover.target = tether(spot, active)
				end
				if finished >= #queue and count == 0 and not checks[nextCheck] then
					break
				end
			end
			setStatus(label .. " " .. finished .. "/" .. #queue)
			task.wait()
		end
		if failure then
			error(failure, 0)
		end
	end

	-- remembers every block of yours that appears while the script is working
	state.made = state.made or {}
	state.zones = state.zones or {}
	connect(workspace.DescendantAdded, function(part)
		if (busy or os.clock() - lastWork < 6) and part:IsA("BasePart") and isMine(part) then
			state.made[part] = true
		end
	end)

	Builder.live, Builder.claim = liveBrick, claim

	-- returns how many blocks are missing or wrong
	function Builder.build(jobs, label)
		if #jobs == 0 then
			return 0
		end
		-- one group per piece or board area, in the order given
		local groups, byKey = {}, {}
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
			job.done, job.started, job.after, job.redone, job.needs = false, false, 0, 0, nil
			table.insert(group, job)
		end
		local queue, supports, tops = {}, {}, {}
		local function cell(x, y, z)
			return string.format("%.1f,%.1f,%.1f", x, y, z)
		end
		for i, group in ipairs(groups) do
			-- a piece built in the same pass as the board waits for the squares under it
			for _, job in ipairs(group) do
				local seen = {}
				for x = job.mn.X, job.mx.X - 0.5 do
					for z = job.mn.Z, job.mx.Z - 0.5 do
						local under = tops[cell(x, job.mn.Y, z)]
						if under and under.owner ~= job.owner and not seen[under] then
							seen[under] = true
							job.needs = job.needs or {}
							table.insert(job.needs, under)
						end
					end
				end
			end
			local mn, mx = group[1].mn, group[1].mx
			for _, job in ipairs(group) do
				mn = Vector3.new(math.min(mn.X, job.mn.X), math.min(mn.Y, job.mn.Y), math.min(mn.Z, job.mn.Z))
				mx = Vector3.new(math.max(mx.X, job.mx.X), math.max(mx.Y, job.mx.Y), math.max(mx.Z, job.mx.Z))
				if job.group then
					for x = job.mn.X, job.mx.X - 0.5 do
						for z = job.mn.Z, job.mx.Z - 0.5 do
							tops[cell(x, job.mx.Y, z)] = job
						end
					end
				end
			end
			local middle = (mn + mx) / 2
			for _, job in ipairs(plan(group)) do
				if job.temporary then
					table.insert(supports, job)
				end
				job.middle = Vector3.new(middle.X, job.tpos.Y, middle.Z)
				table.insert(queue, job)
			end
			table.insert(state.zones, { mn = mn - Vector3.new(4, 1, 4), mx = mx + Vector3.new(4, 4, 4) })
			while #state.zones > 250 do
				table.remove(state.zones, 1)
			end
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

		-- one last look over everything
		for _ = 1, 2 do
			if cancelled then
				break
			end
			task.wait(lag())
			local again = {}
			for _, job in ipairs(queue) do
				if isBad(job) and not (job.temporary and job.done and job.brick) then
					job.done, job.started, job.after, job.redone = false, false, 0, 0
					table.insert(again, job)
				end
			end
			if #again == 0 then
				break
			end
			run(again, "Fixing", tally)
		end

		local bad = 0
		if not cancelled then
			for _, job in ipairs(queue) do
				if not job.temporary and isBad(job) then
					bad = bad + 1
				end
			end
		end
		-- the temporary supports are taken away again
		local spare = {}
		for _, job in ipairs(supports) do
			local b = liveBrick(job)
			if b then
				table.insert(spare, b)
			end
		end
		if #spare > 0 and not cancelled then
			Builder.delete(spare)
			for _, part in ipairs(spare) do
				if not Builder.standing(part) then
					brickOwner[part] = nil
				end
			end
		end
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

	local function standing(p)
		local root = bricksRoot()
		return p.Parent ~= nil and root ~= nil and p:IsDescendantOf(root)
	end
	Builder.standing = standing

	-- your blocks whose middle is inside this box
	function Builder.blocksIn(mn, mx)
		local out = {}
		local folder = myFolder()
		for _, p in ipairs(partsAt((mn + mx) / 2, mx - mn)) do
			local at = p.Position
			if at.X > mn.X and at.X < mx.X and at.Y > mn.Y and at.Y < mx.Y and at.Z > mn.Z and at.Z < mx.Z
				and isMine(p) and (folder or state.made[p]) then
				table.insert(out, p)
			end
		end
		return out
	end

	local function alive(list)
		local out = {}
		for _, p in ipairs(list) do
			if standing(p) then
				table.insert(out, p)
			end
		end
		return out
	end

	-- fires the delete call at each block, "rate" calls a second
	local function volley(event, list, rate)
		local started, sent, burst = os.clock(), 0, math.max(5, math.floor(rate / 16))
		for i = #list, 1, -1 do
			while not cancelled and sent >= (os.clock() - started) * rate + burst do
				task.wait()
			end
			if cancelled then
				return
			end
			local p = list[i]
			if p.Parent then
				event:FireServer(p, p.Position + Vector3.new(0, p.Size.Y / 2, 0))
				sent = sent + 1
			end
		end
	end

	-- wait until everything is gone, or removals stop arriving
	local function settle(list)
		local left = alive(list)
		local quiet = os.clock()
		while #left > 0 and not cancelled and os.clock() - quiet < lag() + 0.3 do
			task.wait()
			local now = alive(left)
			if #now < #left then
				left, quiet = now, os.clock()
			end
		end
	end

	-- Deletes every block in the list, sending again until the game has removed them all.
	-- Deletes from where you stand; only if the game refuses does your character go closer.
	function Builder.delete(list)
		local todo = alive(list)
		if #todo == 0 then
			return 0
		end
		local event, name = deleteRemote()
		if not event then
			error("Can't find your Delete tool", 0)
		end
		local limit = learned.deleteReach or math.huge
		local rate = math.min(learned.deleteRate or CONFIG.DELETE_RATE, CONFIG.DELETE_RATE)
		local stalls, rounds = 0, 0
		while #todo > 0 and not cancelled and stalls < 7 and rounds < 300 do
			rounds = rounds + 1
			local near = {}
			for _, p in ipairs(todo) do
				if distTo(p.Position) <= limit then
					table.insert(near, p)
				end
			end
			if #near == 0 then
				-- this game only deletes close by: go to the nearest one that is left
				local best, bestD
				for _, p in ipairs(todo) do
					local d = distTo(p.Position)
					if not bestD or d < bestD then
						best, bestD = p, d
					end
				end
				flyTo(best.Position + Vector3.new(0, math.min(3, limit * 0.4), 0))
				for _, p in ipairs(todo) do
					if distTo(p.Position) <= limit then
						table.insert(near, p)
					end
				end
				if #near == 0 then
					near = { best }
				end
			end
			setStatus("Deleting... " .. #todo .. " left")
			volley(event, near, rate)
			settle(near)
			local removedFar, leftNear, left = 0, math.huge, 0
			for _, p in ipairs(near) do
				local d = distTo(p.Position)
				if standing(p) then
					left, leftNear = left + 1, math.min(leftNear, d)
				else
					removedFar = math.max(removedFar, d)
				end
			end
			if left < #near then
				stalls = 0
				if limit < math.huge then
					learned.deleteReach = limit -- going closer did work
				end
				if left > 0 then
					if leftNear > removedFar - 0.5 and rounds == 1 then
						limit = math.max(4, removedFar) -- only the far ones stayed
					else
						rate = math.max(25, rate * 0.6) -- the game drops calls sent this fast
						learned.deleteRate = rate
					end
				end
			elseif not cancelled then
				stalls = stalls + 1
				if stalls == 1 then
					hold(name) -- some tools only start working once they have been held
					task.wait(0.3)
				elseif stalls == 2 then
					task.wait(0.8) -- the game may want a breather
				else
					limit = math.max(4, math.min(limit, leftNear) * 0.6)
				end
			end
			todo = alive(todo)
		end
		return #todo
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
								sq = r * 8 + f,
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

---------------------------------------------------------------- removing
-- Deleting goes by what is standing in a piece's space, not only by what was tracked,
-- so late, swapped and stray blocks go too.

local function forget(list)
	for _, p in ipairs(list) do
		if not Builder.standing(p) then
			brickOwner[p] = nil
			state.made[p] = nil
		end
	end
end

local function collector()
	local list, seen = {}, {}
	return list, function(p)
		if not seen[p] and Builder.standing(p) then
			seen[p] = true
			table.insert(list, p)
		end
	end
end

-- every block that belongs to this piece
local function blocksOf(piece, add)
	for _, b in ipairs(piece.bricks) do
		add(b)
	end
	local jobs = piece.jobs or pieceJobs(piece)
	local mn, mx = jobs[1].mn, jobs[1].mx
	for _, job in ipairs(jobs) do
		mn = Vector3.new(math.min(mn.X, job.mn.X), math.min(mn.Y, job.mn.Y), math.min(mn.Z, job.mn.Z))
		mx = Vector3.new(math.max(mx.X, job.mx.X), math.max(mx.Y, job.mx.Y), math.max(mx.Z, job.mx.Z))
	end
	-- anything of yours inside its outline that nothing else owns
	for _, p in ipairs(Builder.blocksIn(mn - Vector3.new(0.6, 0.05, 0.6), mx + Vector3.new(0.6, 0.6, 0.6))) do
		if brickOwner[p] == nil or brickOwner[p] == piece then
			add(p)
		end
	end
	-- and anything the script made on its square that ended up off its place
	if state.board and piece.sq then
		local centre = squarePos(piece.sq)
		for _, p in ipairs(Builder.blocksIn(centre - Vector3.new(6, 0.05, 6), centre + Vector3.new(6, 46, 6))) do
			if brickOwner[p] == nil and state.made[p] then
				add(p)
			end
		end
	end
end

-- deletes these pieces down to the last block; returns how many would not go
local function removePieces(pieces)
	local left = 0
	for pass = 1, 3 do
		local list, add = collector()
		for _, piece in ipairs(pieces) do
			blocksOf(piece, add)
		end
		left = #list
		if left == 0 or cancelled then
			break
		end
		left = Builder.delete(list)
		forget(list)
	end
	for _, piece in ipairs(pieces) do
		for i = #piece.bricks, 1, -1 do
			if not Builder.standing(piece.bricks[i]) then
				brickOwner[piece.bricks[i]] = nil
				table.remove(piece.bricks, i)
			end
		end
	end
	if left > 0 and not cancelled then
		setStatus(left .. " bricks would not delete. Move closer and try again")
	end
	return left
end

local function inZone(at)
	for _, z in ipairs(state.zones) do
		if at.X > z.mn.X and at.X < z.mx.X and at.Y > z.mn.Y and at.Y < z.mx.Y and at.Z > z.mn.Z and at.Z < z.mx.Z then
			return true
		end
	end
	return false
end

-- blocks the script made that belong to nothing: late answers, doubles, strays
local function orphans()
	local empty = {}
	local function spot(at)
		return string.format("%.1f,%.1f,%.1f", at.X, at.Y, at.Z)
	end
	local function note(owner)
		for _, job in ipairs(owner.jobs or {}) do
			if job.tpos and not (job.brick and Builder.standing(job.brick)) then
				empty[spot(job.tpos)] = job
			end
		end
	end
	for _, piece in ipairs(state.pieces) do
		note(piece)
	end
	if state.board then
		note(state.board)
	end
	local out = {}
	for p in pairs(state.made) do
		if not Builder.standing(p) then
			state.made[p] = nil
		elseif not brickOwner[p] then
			local job = empty[spot(p.Position)]
			if job and (p.Size - (job.mx - job.mn)).Magnitude < 0.05 then
				Builder.claim(job, p) -- the game swapped a block for a new one: keep it
				empty[spot(p.Position)] = nil
			elseif inZone(p.Position) then
				table.insert(out, p)
			end
		end
	end
	return out
end

local function sweep()
	local list = orphans()
	if #list > 0 then
		Builder.delete(list)
		forget(list)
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

-- fn may return a message to leave on screen when everything has finished
local function runJob(fn)
	if busy then
		setStatus("Still working... press Stop to cancel")
		return false
	end
	busy, cancelled = true, false
	task.spawn(function()
		local ok, result = pcall(fn)
		if ok and not cancelled then
			local swept, err = pcall(sweep)
			if not swept then
				ok, result = false, err
			end
		end
		pcall(Builder.release)
		busy, lastWork = false, os.clock()
		if not ok then
			setStatus("Error: " .. tostring(result))
			warn(result)
		elseif type(result) == "function" then
			result()
		end
		refreshUI()
		-- a block the game was slow to make can still turn up: look again shortly
		if ok and not cancelled then
			for _, delay in ipairs({ 3, 7 }) do
				task.delay(delay, function()
					if not busy and env.ChessState == state and gui.Parent and #orphans() > 0 then
						local text = status.Text
						runJob(function()
							sweep()
							return function()
								setStatus(text)
							end
						end)
					end
				end)
			end
		end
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
		-- one pass: each area of the board, then the pieces that stand on it
		local jobs, squares, group = {}, {}, nil
		local function addPieces()
			for _, sq in ipairs(squares) do
				if homePiece(sq) then
					local piece = homeSetup(sq)
					piece.jobs = pieceJobs(piece)
					table.insert(state.pieces, piece)
					for _, job in ipairs(piece.jobs) do
						table.insert(jobs, job)
					end
				end
			end
			table.clear(squares)
		end
		for _, job in ipairs(board.jobs) do
			if job.group ~= group then
				addPieces()
				group = job.group
			end
			if not table.find(squares, job.sq) then
				table.insert(squares, job.sq)
			end
			table.insert(jobs, job)
		end
		addPieces()
		local missing = Builder.build(jobs, "Building")
		if not cancelled then
			giveMover()
		end
		return function()
			report(missing, started) -- last, so the result stays on screen
		end
	end)
end

local function intact(piece)
	if #piece.bricks < (piece.count or 1) then
		return false
	end
	local alive = 0
	for _, b in ipairs(piece.bricks) do
		if Builder.standing(b) then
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
		setStatus("Removing moved pieces...")
		removePieces(remove)
		if cancelled then
			return function()
				setStatus("Stopped")
			end
		end
		for _, p in ipairs(remove) do
			table.remove(state.pieces, table.find(state.pieces, p))
		end
		resetGame()
		local started = os.clock()
		local jobs = {}
		for _, job in ipairs(state.board.jobs) do
			if not Builder.live(job) then
				table.insert(jobs, job)
			end
		end
		for _, sq in ipairs(missing) do
			local piece = homeSetup(sq)
			piece.jobs = pieceJobs(piece)
			table.insert(state.pieces, piece)
			for _, job in ipairs(piece.jobs) do
				table.insert(jobs, job)
			end
		end
		if #jobs == 0 then
			return function()
				setStatus("Board reset")
			end
		end
		local failed = Builder.build(jobs, "Resetting")
		return function()
			report(failed, started)
		end
	end)
end

-- everything /unchess has to remove
local function chessBlocks()
	local list, add = collector()
	for brick in pairs(brickOwner) do
		add(brick)
	end
	for brick in pairs(state.made) do
		if Builder.standing(brick) and inZone(brick.Position) then
			add(brick)
		end
	end
	for _, piece in ipairs(state.pieces) do
		blocksOf(piece, add)
	end
	-- leftovers from earlier: anything in a chess colour inside the board's space
	local board = state.board
	if board then
		local colors = { CONFIG.LIGHT, CONFIG.DARK }
		for _, color in pairs(CONFIG.BLACK) do
			table.insert(colors, color)
		end
		for _, boxes in pairs(BLUEPRINTS) do
			for _, b in ipairs(boxes) do
				table.insert(colors, fromHex(b.c))
			end
		end
		local c = board.center
		for _, p in ipairs(Builder.blocksIn(c - Vector3.new(48.5, 0.05, 48.5), c + Vector3.new(48.5, 52, 48.5))) do
			for _, color in ipairs(colors) do
				if math.abs(p.Color.R - color.R) + math.abs(p.Color.G - color.G) + math.abs(p.Color.B - color.B) < 0.02 then
					add(p)
					break
				end
			end
		end
	end
	return list
end

local function unchess()
	cancelled = true
	task.spawn(function()
		waitFor(function()
			return not busy
		end, 15)
		runJob(function()
			local started = os.clock()
			for _ = 1, 4 do
				local list = chessBlocks()
				if #list == 0 then
					break
				end
				Builder.delete(list)
				forget(list)
				if cancelled then
					return function()
						setStatus("Stopped")
					end
				end
				task.wait(0.3) -- anything still on its way
			end
			local rest = #chessBlocks()
			if rest > 0 then
				return function()
					setStatus(rest .. " bricks would not delete. Move closer and try again")
				end
			end
			table.clear(state.pieces)
			table.clear(brickOwner)
			table.clear(state.made)
			table.clear(state.zones)
			state.board = nil
			resetGame()
			return function()
				setStatus(string.format("Board removed in %d seconds", math.floor(os.clock() - started + 0.5)))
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

-- ratings are worked out one at a time and said in the order the moves were made
local waiting, rating = {}, false
local function rateLater(position, move, lastTo, subject, player)
	table.insert(waiting, { position, move, lastTo, subject, player })
	if rating then
		return
	end
	rating = true
	task.spawn(function()
		while #waiting > 0 do
			local job = table.remove(waiting, 1)
			local ok, result = pcall(Engine.rate, job[1], job[2], job[3])
			if ok then
				say(job[4] .. ": " .. LABELS[result] .. " By: " .. job[5])
			else
				warn(result)
			end
		end
		rating = false
	end)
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
		if move and state.rating then
			-- named after the team of the piece that moved, and whoever plays that team
			local team = piece.color == "white" and "White" or "Black"
			local player = state.players[piece.color]
			rateLater(engineState(), move, state.lastTo, team .. " " .. piece.kind, player and shownName(player) or moverName)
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
		if victim == piece then
			victim = nil
		end
		local leaving = { piece }
		if victim then
			table.insert(leaving, victim)
		end
		if rook then
			table.insert(leaving, rook)
		end
		removePieces(leaving) -- all of them in one go
		if cancelled then
			return
		end
		if victim then
			table.remove(state.pieces, table.find(state.pieces, victim))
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
		piece.jobs = pieceJobs(piece)
		local jobs = table.clone(piece.jobs)
		if rook then
			rook.sq, rook.pos, rook.moved = rookTo, squarePos(rookTo), true
			rook.jobs = pieceJobs(rook)
			for _, job in ipairs(rook.jobs) do
				table.insert(jobs, job)
			end
		end
		local missing = Builder.build(jobs, "Moving")
		local message = missing > 0 and (missing .. " blocks failed. Press Reset Board to repair")
		if move and not message then
			local result = Engine.status(engineState())
			if result == "checkmate" then
				message = "Checkmate! " .. colorName(-state.turn) .. " wins"
			elseif result then
				message = result == "check" and "Check!" or "Stalemate: draw"
			else
				message = colorName(state.turn) .. " to move"
			end
		end
		return function()
			if cancelled then
				setStatus("Stopped")
			elseif message then
				setStatus(message)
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

gui = Instance.new("ScreenGui")
gui.Name = "ChessGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- so the player list's own buttons show on top of it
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
		TextTruncate = Enum.TextTruncate.AtEnd,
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

status = new("TextLabel", {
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
				piece.jobs = pieceJobs(piece)
				table.insert(state.pieces, piece)
				clearSelection()
				local missing = Builder.build(table.clone(piece.jobs), "Placing")
				return function()
					report(missing, started)
				end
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

-- name, calls per second, seconds between reshapes, deletes per second
local SPEEDS = { { "Safe", 50, 0.12, 150 }, { "Fast", 100, 0.08, 400 }, { "Turbo", 200, 0.05, 800 } }
state.speed = state.speed or 2
local function applySpeed()
	CONFIG.SPEED, CONFIG.SHAPE_GAP, CONFIG.DELETE_RATE = SPEEDS[state.speed][2], SPEEDS[state.speed][3], SPEEDS[state.speed][4]
	if state.learned then
		state.learned.gap, state.learned.deleteRate = nil, nil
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
		main.white.Text = "White player: " .. shownName(state.players.white)
		main.black.Text = "Black player: " .. shownName(state.players.black)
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
				local left = removePieces({ piece })
				local i = table.find(state.pieces, piece)
				if left == 0 and i and not cancelled then
					table.remove(state.pieces, i)
					return function()
						setStatus("Removed " .. piece.color .. " " .. piece.kind)
					end
				end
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

---------------------------------------------------------------- player picker

shownName = function(name)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name == name then
			return p.DisplayName
		end
	end
	return name
end

local picker = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 310, 0, 250),
	BackgroundColor3 = DARK_UI,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 2,
	Parent = gui,
})
corner(picker)
new("TextLabel", {
	Position = UDim2.new(0, 10, 0, 4),
	Size = UDim2.new(1, -80, 0, 28),
	BackgroundTransparency = 1,
	TextColor3 = TEXT_UI,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Who plays which team?",
	Parent = picker,
})
local closePicker = button(picker, "Close", function()
	picker.Visible = false
	panel.Visible = true
end)
closePicker.Size = UDim2.new(0, 60, 0, 26)
closePicker.Position = UDim2.new(1, -66, 0, 5)
local playerList = new("ScrollingFrame", {
	Position = UDim2.new(0, 6, 0, 36),
	Size = UDim2.new(1, -12, 1, -42),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 8,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = picker,
})
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = playerList })

local teamButtons = {} -- { button, player name, team }

local function markTeams()
	for _, t in ipairs(teamButtons) do
		t[1].BackgroundColor3 = state.players[t[3]] == t[2] and Color3.fromRGB(40, 140, 70) or BUTTON_UI
	end
end

local function fillPlayers()
	for _, child in ipairs(playerList:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	table.clear(teamButtons)
	local everyone = Players:GetPlayers()
	-- you first, then everyone else by name
	table.sort(everyone, function(a, b)
		if (a == LP) ~= (b == LP) then
			return a == LP
		end
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	for i, p in ipairs(everyone) do
		local row = new("Frame", {
			Size = UDim2.new(1, -10, 0, 36),
			BackgroundColor3 = Color3.fromRGB(36, 36, 44),
			BorderSizePixel = 0,
			LayoutOrder = i,
			Parent = playerList,
		})
		corner(row)
		new("TextLabel", {
			Position = UDim2.new(0, 8, 0, 0),
			Size = UDim2.new(1, -140, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = TEXT_UI,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = p.DisplayName == p.Name and p.Name or (p.DisplayName .. " (@" .. p.Name .. ")"),
			Parent = row,
		})
		for j, team in ipairs({ "white", "black" }) do
			local name = p.Name
			local b = button(row, j == 1 and "White" or "Black", function()
				state.players[team] = name
				markTeams()
			end)
			b.Size = UDim2.new(0, 62, 0, 30)
			b.Position = UDim2.new(1, -132 + (j - 1) * 66, 0, 3)
			table.insert(teamButtons, { b, name, team })
		end
	end
	markTeams()
end

local function openPicker()
	panel.Visible = false
	picker.Visible = true
	fillPlayers()
end

local function playersChanged()
	task.delay(0.2, function()
		if picker.Visible then
			fillPlayers()
		end
		if gui.Parent then
			refreshUI()
		end
	end)
end
connect(Players.PlayerAdded, playersChanged)
connect(Players.PlayerRemoving, playersChanged)

---------------------------------------------------------------- main menu

mainButton("reset", "Reset Board", resetBoard)
mainButton("rating", "Rating checker", function()
	command(state.rating and "/off rating checker" or "/rating checker")
end)
mainButton("rules", "Chess rules", function()
	state.rules = not state.rules
	clearSelection()
end)
mainButton("white", "White player", openPicker)
mainButton("black", "Black player", openPicker)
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
			if picker.Visible then
				picker.Visible = false
			else
				panel.Visible = not panel.Visible
			end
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

