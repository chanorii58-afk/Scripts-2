--[[
    DRUNKEN GODDESS REFLUX - host-side cup game for the paint-tool building game (you are Femme).
    In the game, tap the pink button on the left of the screen for the command list.

    SETUP
      Paint remote (from your Cobalt capture):
          Event:FireServer(brick, Enum.NormalId.Top, hitPos, "both <handshake>", Color3, "<paint type>", "")
      If "neon" is not the exact string your paint tool uses for neon, capture one neon paint in Cobalt and
      change PAINT.Neon.

      Global leaderboard (everyone who uses the script shares ONE board; free, about 3 minutes):
        1. console.firebase.google.com > create a project > Build > Realtime Database > Create Database.
        2. Open the Rules tab, paste the rules below and Publish (unlike "test mode" they don't expire):
           { "rules": { "dgr_leaderboard": { ".read": true, "$uid": { ".write": true,
               ".validate": "newData.hasChildren(['name','wins','score','games'])",
               "name":  { ".validate": "newData.isString() && newData.val().length < 40" },
               "wins":  { ".validate": "newData.isNumber() && newData.val() >= 0" },
               "score": { ".validate": "newData.isNumber() && newData.val() >= 0" },
               "games": { ".validate": "newData.isNumber() && newData.val() >= 0" },
               "xp":     { ".validate": "newData.isNumber() && newData.val() >= 0" },
               "coins":  { ".validate": "newData.isNumber() && newData.val() >= 0" },
               "rounds": { ".validate": "newData.isNumber() && newData.val() >= 0" } } } } }
        3. Copy the database URL into CONFIG.GlobalURL. EVERYONE must run the script with the same URL.
      /lbsync (host) checks the connection. Anyone who knows the URL can write to it, so it is an honor system.
      The same board also stores every player's level, xp and coins, so their progress follows them to any server
      and any host that uses the same URL (re-paste the rules above if you set them up before this update).

    NOTES
      - If the new Roblox chat swallows a slash command, type it without the slash.
      - A MSG entry written as a list (like MSG.Femme50) holds fallbacks: if Roblox tags the first line (####),
        the next line is sent instead.
      - The intro, the "Femme Soule" title and the toggle icon are GUIs on your screen only. Roblox doesn't send
        client-made GUIs to other players.
      - Wins and scores are also saved to CONFIG.LeaderboardFile in your executor's workspace folder.
      - /host gives you these tools: cup, soul-house (the store), meter (Femme's pink meter), player meter (blue)
        and, in 2v1 mode, player 2 meter. Paint types seen in your captures: smooth, plastic, tiles, bricks, planks,
        ice, grass, sand, snow, glass, wood, stone, pebble, marble, granite.
]]

local env = (getgenv and getgenv()) or _G
if env.DGR_Cleanup then pcall(env.DGR_Cleanup) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

------------------------------------------------------------------------ CONFIG
local CONFIG = {
    CupMin = 2,
    CupMax = 3,
    AntiDrop = 5,            -- intoxication removed by a green cup (whoever picks it)
    CoolOffAmount = 8,       -- intoxication removed by the Cool off! card
    ShuffleDelay = 5,        -- seconds between both picks and the reshuffle
    FlashTime = 2,           -- purple/green flash on a picked cup
    OrangeFlashTime = 3,     -- orange flash on a picked card cup
    ShufflePasses = 3,       -- how many times the blue light runs across the cups while shuffling
    BlinkTime = 0.2,         -- how long each cup stays blue
    Milestone1 = 30,         -- Femme: "that's what I like it!" (Femme reacts, and Nightmare gets a second safe cup)
    Milestone2 = 50,         -- Femme: unlocks see-safe-cup / swap
    GreenChance = 0.20,      -- per round: one toxic cup becomes anti-toxic (green)
    CardChance = 0.30,       -- per round: one toxic cup becomes a card cup (orange)
    SeeSafeChance = 0.25,    -- per round once Femme >= Milestone2
    SwapChance = 0.15,       -- per round once Femme >= Milestone2 (Femme's own cup swap)
    SwapWindow = 6,          -- seconds Femme has to swap before the swap tool disappears
    SwapTimeout = 25,        -- Swap! card: seconds the player has to touch a cup to toxify it
    SwapRedTime = 3,         -- Swap! card: how long the new toxic cup stays red
    SwapSkipsPick = true,    -- Swap! card replaces the player's own pick for that round
    CmdCooldown = 2,         -- seconds between /meters, /hand, /cardinfo replies
    HideCupRoles = true,     -- true: every cup stays pink neon until picked. false: toxic cups show their real paint
    PaintGap = 0.12,         -- seconds between paint remote calls
    EquipPaintTool = false,  -- set true if the server only accepts paint while the tool is equipped
    AutoDelayMin = 1.2,      -- /auto: Femme waits a random time between these two numbers (seconds) before picking
    AutoDelayMax = 2.6,
    AutoUsesBlessing = true, -- /auto: when the goddess blessing shows the safe cups, the auto picker uses it
    LeaderboardWindow = 60,  -- seconds someone has to say "top 8" / "mine" after /leaderboard
    LeaderboardRankBy = "wins", -- "wins" (ties broken by score) or "score" (ties broken by wins)
    LeaderboardFile = "DrunkenGoddessReflux_Leaderboard.json", -- saved in your executor's workspace folder
    NightmareCupMin = 3,     -- Nightmare / Till death: the script picks the number of cups at random between these
    NightmareCupMax = 6,     --   two numbers (3 to 6). You add the extra cups with the "extra cup" tool.
    TripleSafeChance = 0.10, -- Nightmare / Till death once Femme >= Milestone2: chance of 3 safe cups instead of 2
    BlackCupChance = 1.0,    -- Till death: chance per round that a black trick cup is among the cups
    BlackCupBonus = 5,       -- Till death: extra toxification toxic cups give the round after the black cup is picked
    ConfirmTimeout = 60,     -- every shuffle: seconds the player(s) have to say "lock in" / "change" before it locks in by itself (0 = wait forever)
    IntroEnabled = true,     -- show the intro when the script loads
    IntroTime = 4.5,         -- seconds the intro stays up once its decal has loaded
    IntroTitle = "Drunken Goddess Reflux",
    CreditText = "created by: SofiAkira",
    IntroDecal = 103435434931559, -- the decal in the intro
    TitleEnabled = true,     -- the animated title (only shown above TitleAccount)
    TitleAccount = "warmachine12908", -- the account (username) that gets the title, no matter who runs the script
    TitleText = "Femme Soule",
    TitleScale = 1,          -- size of the title: 1 = small name-tag size, 0.8 = smaller, 1.3 = bigger. It is measured in studs, so it shrinks when you zoom out.
    TitleGap = 0.3,          -- studs between the top of the head and the bottom of the title
    TitleMaxDistance = 100,  -- the title disappears when the camera is further away than this many studs
    ToggleIcon = 82939625486678, -- the icon on the pink toggle button (the one that opens the command list)
    Decals = { 128377740678279, 103435434931559, 81150204339744, 95246596097919, 91573019090673 },
    DecalSwapMin = 2,        -- the decal on top of the title changes at random every DecalSwapMin..DecalSwapMax seconds
    DecalSwapMax = 6,
    GlobalLeaderboard = true, -- share the leaderboard with everyone who uses the script (needs GlobalURL, see the header)
    GlobalURL = "",          -- your Firebase Realtime Database URL, e.g. "https://my-project-default-rtdb.firebaseio.com"
    GlobalAuth = "",         -- optional: a database secret/token (sent as ?auth=...). Leave empty if your rules allow it.
    GlobalPath = "dgr_leaderboard", -- folder name inside the database (must match the rules)
    GlobalSyncEvery = 30,    -- seconds between refreshes: other users' results show up on your board within this time
    -- Every cup gets a random toxicity each round (the % it adds to whoever drinks it). Each difficulty has its own
    -- range (DIFFS[..].ToxRange). A card / rule / mechanic can replace it for a while by setting
    -- g.ToxOverride = { min = .., max = .. }.
    ToxDefault = { min = 1, max = 12 },
    SafeCupChance = 0.30,    -- Casual / Hard / Difficult: chance per round that ONE cup is safe (never more than one)
    PassOffset = 1,          -- Casual / Hard / Difficult: a drink that would take the player to (max - this)% = 99% at level 1 goes to Femme
    PassMaxUses = 1,         --   how many times per player per game it can happen (0 = every time)
    LevelBaseXP = 100,       -- xp needed for level 1 -> 2
    LevelGrowth = 25,        --   every next level needs this much more xp (level 2 -> 3 needs 125, ...). Levels never cap.
    MaxPerLevel = 1,         -- every level adds this much to the player's max toxicity (100% + 1% per level above 1)
    FemmeGrowth = 6,         -- Femme's max toxicity grows by this much ...
    FemmeGrowthPer = "game", --   ... for every "game" (or "round") that player has played. Saved per player.
    CoinStep = 4,            -- a drink gives 1 coin, +1 more for every CoinStep% of toxicity in it
    WinCoins = 10,           -- beating Femme: this many coins x the difficulty (Casual 1 ... Till death 5)
    ShufflesPerCard = 3,     -- every this many shuffles each player earns a free card
    EffectEnabled = true,    -- when Femme reaches 99% the script builds a red neon "99" above her
    EffectHeight = 8,        --   studs above Femme
    EffectHold = 1,          --   seconds the finished (painted) 99 stays before the Delete tool starts removing it
    DeleteTool = "Delete",   --   name of the delete tool in your backpack
    AwayDistance = 40,       -- studs: a player further than this from Femme gets "going to the toilet?"
    AwayBack = 25,           --   and must come back within this many studs before it can be said again
    AwayCooldown = 20,       --   seconds between two of those messages for the same player
    ShopLeaveDistance = 12,  -- studs from the store block: walk further than this and Femme teleports back
    ShopCooldown = 3,        -- seconds before the store can open again after the player walked away
    ShopStockChance = 0.7,   -- every visit each card is in stock with this chance (at least one always is)
    TargetTimeout = 25,      -- Demon's Blessing / Breakthrough: seconds to say which cup
    DemonMin = 2,            -- Demon's Blessing multiplies a cup's toxicity by a random number between these
    DemonMax = 5,
    BellMinChance = 0.10,    -- Bell of Confusion: chance it works when Femme is at 0%
    BellMaxChance = 0.60,    --   ... and when she is at 100% (in between it grows with her meter)
    MeterReverse = false,    -- meters fill from the lowest brick (bottom / lowest coordinate). true = from the other end (/meterflip)
}

-- Difficulties (the player picks one after /start). Edit the numbers here.
--   ToxRange              : the random toxicity of every cup in this difficulty
--   PlayerMult / HostMult : multiplies a cup's toxicity when the player / Femme drinks it
--   XPMult                : multiplies the xp a drink gives (x1.5 for every step up)
--   Rank                  : 1-5, beating Femme gives CONFIG.WinCoins x Rank coins
--   Pass                  : Casual / Hard / Difficult: once per game a drink that would take the player to
--                           (max - CONFIG.PassOffset)% goes to Femme instead
--   CardChance            : chance per round that a toxic cup turns into an orange (card) cup
--   Brutal                : Nightmare rules: 3-6 cups and only 1 safe cup. Once Femme reaches Milestone1 the safe
--                           cup is doubled. At Milestone2: 2 safe cups (10% chance of 3) plus one anti-toxic cup
--                           every shuffle.
--   BlackCup              : a black trick cup hides among the cups (shows its color only when picked)
local DIFFS = {
    casual    = { Name = "Casual",     ToxRange = { min = 1, max = 12 }, PlayerMult = 1,   HostMult = 1,   XPMult = 1,      Rank = 1, Pass = true },
    hard      = { Name = "Hard",       ToxRange = { min = 1, max = 12 }, PlayerMult = 1.1, HostMult = 1,   XPMult = 1.5,    Rank = 2, Pass = true },
    difficult = { Name = "Difficult",  ToxRange = { min = 1, max = 12 }, PlayerMult = 1.5, HostMult = 1,   XPMult = 2.25,   Rank = 3, Pass = true,
                  CardChance = CONFIG.CardChance + 0.30 },
    nightmare = { Name = "Nightmare",  ToxRange = { min = 1, max = 20 }, PlayerMult = 1,   HostMult = 1,   XPMult = 3.375,  Rank = 4, Brutal = true },
    tilldeath = { Name = "Till death", ToxRange = { min = 1, max = 20 }, PlayerMult = 2,   HostMult = 1.5, XPMult = 5.0625, Rank = 5, Brutal = true, BlackCup = true },
}

local function diffDesc(key)
    local d = DIFFS[key]
    if key == "casual" then
        return "Casual: the normal game."
    elseif key == "hard" then
        return string.format("Hard: toxic cups hit you %d%% harder.", math.floor((d.PlayerMult - 1) * 100 + 0.5))
    elseif key == "difficult" then
        return string.format("Difficult: toxic cups hit you %d%% harder and orange (card) cups show up more often.",
            math.floor((d.PlayerMult - 1) * 100 + 0.5))
    elseif key == "nightmare" then
        return string.format("Nightmare: %d-%d cups and only 1 safe cup.", CONFIG.NightmareCupMin, CONFIG.NightmareCupMax)
    end
    return string.format("Till death: like Nightmare, but toxic cups hit you x%g (Femme x%g) and a black trick cup hides among the cups.",
        d.PlayerMult, d.HostMult)
end

local PAINT = {
    Mode = "both " .. string.char(240, 159, 164, 157), -- the "both <handshake>" string from the capture
    Neon = "neon",    -- <<< CONFIRM with Cobalt
    Toxic = "toxic",
    Smooth = "smooth", -- seen in your captures: used by the meters
    Glass = "glass",   -- seen in your captures: used by Breakthrough
    Extra = "",
}

local COLORS = {
    Pink = Color3.fromRGB(255, 152, 220),   -- 1, 0.596, 0.863 from the capture
    Green = Color3.fromRGB(80, 255, 120),
    Purple = Color3.fromRGB(170, 70, 255),
    Blue = Color3.fromRGB(60, 140, 255),
    Orange = Color3.fromRGB(255, 140, 0),
    Red = Color3.fromRGB(255, 30, 30),
    Black = Color3.fromRGB(15, 15, 15),
    Cyan = Color3.fromRGB(110, 225, 255),        -- player 2's meter (2v1)
    MeterEmpty = Color3.fromRGB(58, 52, 70),     -- the unfilled part of a meter
    Shop = Color3.fromRGB(190, 140, 255),        -- the store block's highlight
    Gold = Color3.fromRGB(255, 205, 70),         -- the xp meter
}

-- Emotes. Excited / fallback use Roblox's built-in emotes.
-- Paste your headpat animation id (e.g. "rbxassetid://123456") to use a custom animation.
local EMOTES = {
    Excited = { Emote = "cheer" },
    Headpat = { Emote = "wave", AnimationId = "" },
    -- Femme at 50%+ ("whooo" dances, "I don't feel good..." pukes). Paste a puke animation id to use your own
    -- animation; without one the script bends her forward and makes her heave.
    Dance = { Emote = "dance" },
    Puke = { AnimationId = "" },
}

local MSG = {
    Welcome = {
        "Welcome to the Goddess Reflux Game!",
        "I'm Femme and I will tell you how to play.",
    },
    HowTo = "Use command /rules to check rules and /start to start",
    LockPrompt = "Lock in or Change?",
    ChooseDifficulty = {
        "Choose difficulty: Casual, Hard, Difficult, Nightmare, till death",
        "Choose difficulty: Casual, Hard, Difficult, Nightmare, or the last one (say \"till\")",
    },
    BrutalCups = "This game has %d cups and only 1 safe cup!",
    ExtraCupsWait = "Femme is setting up the extra cups...",
    SafeDoubled = "Femme hit 30%! The safe cup is now doubled.",
    SafeBoost = "Femme hit 50%! Double safe cups (small chance of 3) and one anti-toxic cup every shuffle.",
    BlackPicked = "Trick cup! Toxic cups hit +%d%% harder next round.",
    Choose = "choose",
    Reshuffle = "reshuffling",
    Finished = "finished",
    Intoxicated = "Intoxicated! +%d%% (%d%%)",
    PassWait = "W-wait... What are you doing!?",
    LevelUp = "Level up! Level %d now (max toxicity %d%%)",
    LevelInfo = "Level %d (%d/%d xp), %d coins, max toxicity %d%%",
    WinCoins = "You beat Femme! +%d coins",
    CardEarned = "%s earned a free card: %s!",
    Toilet = "going to the toilet?",
    Refreshed = "Anti-toxic! -%d%% (%d%%)",
    PlayerSafe = "Safe!",
    Blehh = { "blehh", "blehh!" },
    FemmeMeter = "Femme (%d%%)",
    EarnedCard = "earned +1 card",
    ChooseAnother = "choose another!",
    TouchToxify = "touch any cup to toxify",
    Femme30 = "that's what I like it!",
    ShopWelcome = "Welcome to the store! Choose a card:",
    ShopBought = "bought %s for %d%%! (%d%%) Use it with /draw %s",
    ShopNotSold = "That card isn't in the store right now.",
    ShopClosed = "You're not in the store. Touch the store block to shop.",
    ShopTooMuch = "You can't pay for that: it would put you at %d%%.",
    DemonAsk = "Demon's Blessing! Say the number of the cup to curse (or touch it).",
    DemonUsed = "Cup %d is cursed!",
    BreakAsk = "Breakthrough! Say the number of the cup to remove for this round (or touch it).",
    BreakUsed = "Cup %d is removed for this round!",
    TargetTimeout = "Time's up. The card is back in your hand.",
    BellWorked = "Bell of Confusion! Femme must drink 2 cups!",
    BellFailed = "Bell of Confusion... Femme shrugged it off.",
    -- A LIST = fallbacks. The first line is sent; if Roblox's filter tags it (####), the next line is sent.
    Femme50 = {
        "Whoo! That hit the spot! You pushed Femme's meter past 50%!",
        "Femme's meter just passed 50%! The game is getting wilder...",
    },
    HostLose = "you win",
    Lose30 = "well that was disappointing",
    Lose50 = "aww come on! I was just getting started!",
    Lose90 = "you did well...",
    Draw = "we're both wasted! It's a draw.",
    Meters = "Meters - %s",
    NoCards = "You have no cards.",
    Hand = "Cards (%d): %s",
    CheckUsed = "Check! Every toxic cup turns red.",
    DoubleUsed = "Double-fist! You can choose 2 cups.",
    CoolUsed = "Cool off! -%d%% (%d%%)",
    SwapUsed = "Swap! Femme is blindfolded...",
    RulesMore = "Use /page %d for more rules, or /start to start.",
    RulesEnd = "That's all the rules! Say /start to start.",
    -- Femme at 50% or more: instead of "blehh" she says one of these (Do = the emote she does while saying it)
    Femme50Reactions = {
        { Say = "Ayaahh!" },
        { Say = "whooo", Do = "dance" },
        { Say = "aghh! Blegghh!", Do = "fall" },
        { Say = "I don't feel good... Blegghhh!", Do = "puke" },
    },
    ConfirmTimeout = "Time's up - locked in!",
    WaitSecond = "2v1 mode! Waiting for a second player. Say /play to join Femme!",
    CupLost = "A cup got deleted, so the game had to stop. Femme will set the cups again - say /play to start over.",
    -- /leaderboard
    LbAsk = "leaderboard? Okay! Wanna see yours or the top 8?",
    LbHow = "Say \"top 8\" to see the top 8. And \"mine\" to see yours in the leaderboard!",
    LbEmpty = "The leaderboard is empty. Finish a game to get on it!",
    LbTopHeader = "Top %d - wins and score (score = points earned from Femme):",
    LbMine = "%s is #%d on the leaderboard (out of %d): %d %s, %d score, %d %s.",
    LbNotYet = "%s isn't on the leaderboard yet. Finish a game to get on it!",
    -- one table per page: Title + Lines. Each line is one chat message (max 200 characters).
    -- The first line of a page gets "TITLE (page/total): " added in front automatically.
    RulePages = {
        { Title = "RULES", Lines = {
            "Pick a cup by saying its number (1, 2, 3...) or left/front/right, or just touch it. Femme picks after you.",
            "Every cup hides a random toxicity: pick one and you gain that much intoxication. Reach 100% and you lose!",
        } },
        { Title = "RULES", Lines = {
            "Green cups are anti-toxic and lower your meter by 5%. Orange cups give you +1 card.",
            "Cups all look the same until someone picks one, and they reshuffle after every round.",
        } },
        { Title = "RULES", Lines = {
            "Femme drinks too. If Femme's meter hits 100% YOU WIN. The more Femme drinks, the harder and sneakier the game gets.",
            "Every finished game earns you score from how high you push Femme's meter. See /leaderboard for the best players!",
        } },
        { Title = "TOXICITY", Lines = {
            "Every cup hides its own random toxicity: 1-12% in Casual, Hard and Difficult, and 1-20% in Nightmare and Till death.",
            "Only ONE cup per round can be safe, and only with a 30% chance. Once per game, in Casual, Hard and Difficult, a drink that would take you to 99% goes to Femme instead!",
        } },
        { Title = "SHOP", Lines = {
            "Touch the store block and Femme teleports there to sell you cards. You pay with toxicity: the price is added to your meter. Say a card's name or /buy (card).",
            "The stock changes every visit. Demon's Blessing curses a cup (x2-5), Bell of Confusion makes Femme drink 2 cups, Breakthrough removes a cup for a round. Use cards with /draw.",
        } },
        { Title = "LEVELS", Lines = {
            "Every drink gives xp (1% = 1 xp, more on harder difficulties) and coins. Each level adds +1% to your max toxicity and levels never cap. It's all saved, so come back anytime!",
            "Femme gets tougher the more you play (+6% max toxicity per game you played). Beat her for +10 coins per difficulty. Every 3 shuffles you earn a free card. /level shows your progress.",
        } },
        { Title = "DIFFICULTY", Lines = {
            "After /start I ask the difficulty. Say Casual, Hard, Difficult, Nightmare or till death.",
            diffDesc("casual") .. " " .. diffDesc("hard") .. " " .. diffDesc("difficult"),
            diffDesc("nightmare") .. " " .. diffDesc("tilldeath"),
        } },
        { Title = "2V1", Lines = {
            "In 2v1 mode two players drink with Femme. You take turns picking different cups, and each of you has your own meter and cards.",
            "If either of you reaches 100% you both lose. If Femme reaches 100% you both win!",
        } },
        { Title = "GUIDE", Lines = {
            "Cards: Check, Double-fist, Cool off!, Swap! (orange cups) and Demon's Blessing, Bell of Confusion, Breakthrough (store).",
            "/hand - check the cards in your deck.",
            "/cardinfo (card) - see what a card does. Example: /cardinfo swap",
        } },
        { Title = "GUIDE", Lines = {
            "/draw (card) - use a card from your hand. Example: /draw cool off!",
            "Every card except Cool off! is played on your turn before you pick a cup. Cool off! can be played any time.",
        } },
        { Title = "GUIDE", Lines = {
            "lock in - accepts the shuffle. I ask \"Lock in or Change?\" again before every new shuffle.",
            "change - rerolls the shuffle: the cups reshuffle with the light pattern, then you're asked again.",
        } },
        { Title = "GUIDE", Lines = {
            "/meters - see both meters.",
            "/buy (card) - in the store, buy a card (or just say its name). Prices are paid in toxicity.",
            "/leaderboard - I'll ask if you want the top 8 or yours. Say \"top 8\" or \"mine\".",
            "/page (number) jumps to a rules page. /rules all sends every page at once. Good luck!",
        } },
    },
}

local CARD_ORDER = { "check", "doublefist", "cooloff", "swap", "demon", "bell", "breakthrough" }
local SHOP_ORDER = { "demon", "bell", "breakthrough", "check", "doublefist", "swap" }
-- Weight = how often an orange cup gives it (0 = never). Price = what the store charges, in toxicity %.
local CARDS = {
    check = {
        Name = "Check", Weight = 1, Price = 6,
        Info = { "turns EVERY toxic cup red (its true color) until the round ends, so the cups that stay pink are safe. Play it on your turn before you pick." },
    },
    doublefist = {
        Name = "Double-fist", Weight = 1, Price = 8,
        Info = { "choose 2 cups this turn instead of 1. Both cups apply their effects. Play it before you pick." },
    },
    cooloff = {
        Name = "Cool off!", Weight = 1,
        Info = { "lowers your intoxication by " .. CONFIG.CoolOffAmount .. "%. Play it any time." },
    },
    swap = {
        Name = "Swap!", Weight = 1, Price = 10,
        Info = {
            "you decide which cup becomes the most toxic one. Femme is blindfolded while you touch a cup (it flashes red), then Femme picks.",
            "It replaces your own pick for that round. Play it on your turn before you pick.",
        },
    },
    demon = {
        Name = "Demon's Blessing", Weight = 0, Price = 15, Cmd = "demon",
        Info = {
            "multiplies the toxicity of a cup you choose by " .. CONFIG.DemonMin .. "-" .. CONFIG.DemonMax .. "x. Femme picks blind, so it may hit her. Store only, one use.",
            "Play it on your turn before you pick, then say the cup's number (or touch it).",
        },
    },
    bell = {
        Name = "Bell of Confusion", Weight = 0, Price = 12, Cmd = "bell",
        Info = {
            "forces Femme to drink 2 cups this round. It only works sometimes: " .. math.floor(CONFIG.BellMinChance * 100) .. "% when Femme's meter is low, more when it is high. Store only, one use.",
            "Play it on your turn before you pick.",
        },
    },
    breakthrough = {
        Name = "Breakthrough", Weight = 0, Price = 10, Cmd = "breakthrough",
        Info = {
            "removes a cup you choose for 1 round: nobody can pick it and it turns blue glass. Store only, one use.",
            "Play it on your turn before you pick, then say the cup's number (or touch it).",
        },
    },
}
local CARD_ALIASES = {
    check = "check",
    doublefist = "doublefist", double = "doublefist", fist = "doublefist", df = "doublefist",
    cooloff = "cooloff", cool = "cooloff", cooldown = "cooloff",
    swap = "swap",
    demon = "demon", demons = "demon", demonsblessing = "demon", demonblessing = "demon", blessing = "demon",
    bell = "bell", bellofconfusion = "bell", confusion = "bell",
    breakthrough = "breakthrough", brk = "breakthrough",
}
local CARD_MATCH = {
    { "cool", "cooloff" },
    { "double", "doublefist" },
    { "fist", "doublefist" },
    { "check", "check" },
    { "swap", "swap" },
    { "demon", "demon" },
    { "blessing", "demon" },
    { "bell", "bell" },
    { "confus", "bell" },
    { "break", "breakthrough" },
}

------------------------------------------------------------------------ STATE
local State = "Idle"
local Game = nil
local cups = {}
local tools = { cup = nil, swap = nil }
local wantCup = false
local wantTools = false
local HL = { setup = {}, safe = {}, pick = {}, swap = {}, meter = {}, shop = {} }
local conns = {}
local Auto = { On = false }
local Mode = { TwoVOne = false }
local lbPending = {}

------------------------------------------------------------------------ UTILS
local function shuffle(t)
    for i = #t, 2, -1 do
        local j = math.random(1, i)
        t[i], t[j] = t[j], t[i]
    end
end

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Drunken Goddess Reflux", Text = text, Duration = 5 })
    end)
end

local function normalize(text)
    local t = string.lower(tostring(text))
    t = string.gsub(t, "^%s+", "")
    t = string.gsub(t, "%s+$", "")
    t = string.gsub(t, "^[/!]+", "")
    t = string.gsub(t, "[%p%s]+$", "")
    return t
end

local function cardKey(arg)
    local k = string.lower(tostring(arg or ""))
    k = string.gsub(k, "[^%w]", "")
    if k == "" then return nil end
    if CARD_ALIASES[k] then return CARD_ALIASES[k] end
    for _, rule in ipairs(CARD_MATCH) do
        if string.find(k, rule[1], 1, true) then return rule[2] end
    end
    return nil
end

local function cardKeyExact(text)
    local k = string.gsub(string.lower(tostring(text or "")), "[^%w]", "")
    return CARD_ALIASES[k]
end

local function addHL(cat, part, color)
    local h = Instance.new("Highlight")
    h.Name = "DGR_" .. cat
    h.Adornee = part
    h.FillColor = color
    h.OutlineColor = color
    h.FillTransparency = 0.6
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = part
    HL[cat][#HL[cat] + 1] = h
    return h
end

local function clearHL(cat)
    for _, h in ipairs(HL[cat]) do
        pcall(function() h:Destroy() end)
    end
    HL[cat] = {}
end

local function removeTool(name)
    local t = tools[name]
    if t then pcall(function() t:Destroy() end) end
    tools[name] = nil
    if name == "cup" then wantCup = false end
end

------------------------------------------------------------------------ CHAT
local noteEcho, say
do -- DGR scope: CHAT
local lastSay, sayLock = 0, false

local FLOOD = nil
pcall(function() FLOOD = Enum.TextChatMessageStatus.Floodchecked end)

-- returns ok, status (status = what Roblox's chat said about the message, e.g. Floodchecked when it was spam-filtered)
local function sendChat(msg)
    local ok, status = false, nil
    if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
        local channels = TextChatService:FindFirstChild("TextChannels")
        local general = channels and channels:FindFirstChild("RBXGeneral")
        if general then
            local okSend, res = pcall(function() return general:SendAsync(msg) end)
            ok = okSend
            if okSend and typeof(res) == "Instance" then
                local okStatus, st = pcall(function() return res.Status end)
                if okStatus then status = st end
            end
        end
    end
    if not ok then
        local events = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        local req = events and events:FindFirstChild("SayMessageRequest")
        if req then pcall(function() req:FireServer(msg, "All") end) end
    end
    return ok, status
end

local echoSlot = nil

local function unescapeText(s)
    s = tostring(s)
    s = string.gsub(s, "&apos;", "'")
    s = string.gsub(s, "&quot;", '"')
    s = string.gsub(s, "&lt;", "<")
    s = string.gsub(s, "&gt;", ">")
    s = string.gsub(s, "&amp;", "&")
    return s
end

function noteEcho(text)
    local slot = echoSlot
    if slot and not slot.got and #unescapeText(text) == #slot.sent then
        slot.got = text
    end
end

local function wasTagged(sent, got)
    return got ~= nil
        and string.find(sent, "#", 1, true) == nil
        and string.find(got, "#", 1, true) ~= nil
end

-- Sends as you, spaced out. If Roblox's spam filter drops a message it is sent again after a short wait. A LIST of
-- lines is a set of fallbacks: if the first comes back tagged (####) the next one is sent instead.
function say(msg)
    local lines = (type(msg) == "table") and msg or { msg }
    while sayLock do task.wait() end
    sayLock = true
    pcall(function()
        for _, line in ipairs(lines) do
            local gap = 1.4 - (os.clock() - lastSay)
            if gap > 0 then task.wait(gap) end
            local slot = { sent = line }
            if #lines > 1 then echoSlot = slot end
            local tries = 0
            while true do
                local _, status = sendChat(line)
                lastSay = os.clock()
                tries = tries + 1
                if FLOOD and status == FLOOD and tries < 3 then
                    task.wait(3)
                else
                    break
                end
            end
            if #lines == 1 then break end
            local t0 = os.clock()
            while not slot.got and os.clock() - t0 < 2 do task.wait(0.05) end
            echoSlot = nil
            if not wasTagged(line, slot.got) then break end
        end
    end)
    echoSlot = nil
    sayLock = false
end

end -- DGR scope: CHAT
------------------------------------------------------------------------ PAINT
local paint, paintAllHidden, paintHidden, paintResting, paintRole
do -- DGR scope: PAINT
local lastPaint = 0
local warnedPaint = false

local function resolvePaintEvent()
    local function from(tool)
        local s = tool and tool:FindFirstChild("Script")
        return s and s:FindFirstChild("Event")
    end
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local ev = from(LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Paint"))
        or from(backpack and backpack:FindFirstChild("Paint"))
    if ev then return ev end
    if getnilinstances then
        for _, o in ipairs(getnilinstances()) do
            if o.Name == "Event" and o:IsA("RemoteEvent") then return o end
        end
    end
    return nil
end

function paint(part, color, paintType)
    if not (part and part.Parent) then return false end
    if CONFIG.EquipPaintTool then
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        local tool = backpack and backpack:FindFirstChild("Paint")
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if tool and hum then pcall(function() hum:EquipTool(tool) end) end
    end
    local ev = resolvePaintEvent()
    if not ev then
        if not warnedPaint then
            warnedPaint = true
            notify("Couldn't find your Paint tool. Get the Paint tool from the game first.")
        end
        return false
    end
    local gap = CONFIG.PaintGap - (os.clock() - lastPaint)
    if gap > 0 then task.wait(gap) end
    lastPaint = os.clock()
    local hitPos = part.Position + Vector3.new(0, part.Size.Y / 2, 0)
    local ok, err = pcall(function()
        ev:FireServer(part, Enum.NormalId.Top, hitPos, PAINT.Mode, color, paintType, PAINT.Extra)
    end)
    if not ok then warn("[DGR] paint failed: " .. tostring(err)) end
    return ok
end

function paintHidden(cup)
    return paint(cup, COLORS.Pink, PAINT.Neon)
end

function paintRole(cup, role)
    if role == "toxic" then return paint(cup, COLORS.Pink, PAINT.Toxic) end
    return paint(cup, COLORS.Pink, PAINT.Neon)
end

function paintResting(cup, role)
    if CONFIG.HideCupRoles then return paintHidden(cup) end
    return paintRole(cup, role)
end

function paintAllHidden()
    for _, cup in ipairs(cups) do paintHidden(cup) end
end

end -- DGR scope: PAINT
------------------------------------------------------------------------ EMOTES
local function playEmote(spec, duration)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if spec.AnimationId and spec.AnimationId ~= "" then
        local animator = hum:FindFirstChildOfClass("Animator")
        if not animator then return end
        local anim = Instance.new("Animation")
        anim.AnimationId = spec.AnimationId
        local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
        if ok and track then
            track:Play()
            task.delay(duration or 3, function() pcall(function() track:Stop() end) end)
        end
    else
        pcall(function() hum:PlayEmote(spec.Emote or "cheer") end)
    end
end

local function headpat(target)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local thrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not (hum and hrp and thrp) then return end
    local t0 = os.clock()
    while (hrp.Position - thrp.Position).Magnitude > 4 and os.clock() - t0 < 5 do
        hum:MoveTo(thrp.Position)
        task.wait(0.3)
    end
    hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(thrp.Position.X, hrp.Position.Y, thrp.Position.Z))
    playEmote(EMOTES.Headpat, 3)
end

local function ragdollAndFall()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and hrp) then return end
    local home = hrp.CFrame
    hum.PlatformStand = true
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Physics) end)
    local noclip = RunService.Stepped:Connect(function()
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then d.CanCollide = false end
        end
    end)
    hrp.AssemblyLinearVelocity = Vector3.new(math.random(-8, 8), 18, math.random(-8, 8))
    hrp.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
    task.wait(1.6)
    noclip:Disconnect()
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.CFrame = home
    hum.PlatformStand = false
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
end

local function pukeEmote()
    local spec = EMOTES.Puke
    if spec.AnimationId and spec.AnimationId ~= "" then
        playEmote(spec, 3)
        task.wait(3)
        return
    end
    local char = LocalPlayer.Character
    local waist = char and char:FindFirstChild("Waist", true)
    local neck = char and char:FindFirstChild("Neck", true)
    if not (waist and waist:IsA("Motor6D")) then return end
    local w0 = waist.C0
    local n0 = (neck and neck:IsA("Motor6D")) and neck.C0 or nil
    pcall(function()
        TweenService:Create(waist, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { C0 = w0 * CFrame.Angles(math.rad(-40), 0, 0) }):Play()
        if n0 then
            TweenService:Create(neck, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { C0 = n0 * CFrame.Angles(math.rad(-25), 0, 0) }):Play()
        end
        task.wait(0.4)
        for _ = 1, 3 do
            TweenService:Create(waist, TweenInfo.new(0.18), { C0 = w0 * CFrame.Angles(math.rad(-52), 0, 0) }):Play()
            task.wait(0.2)
            TweenService:Create(waist, TweenInfo.new(0.18), { C0 = w0 * CFrame.Angles(math.rad(-36), 0, 0) }):Play()
            task.wait(0.2)
        end
        task.wait(0.5)
    end)
    pcall(function() waist.C0 = w0 end)
    if n0 then pcall(function() neck.C0 = n0 end) end
end

local reacting = false
local function femmeDo(kind)
    if not kind or reacting then return end
    reacting = true
    task.spawn(function()
        pcall(function()
            if kind == "dance" then
                playEmote(EMOTES.Dance, 4)
                task.wait(4)
            elseif kind == "fall" then
                ragdollAndFall()
            elseif kind == "puke" then
                pukeEmote()
            end
        end)
        reacting = false
    end)
end

------------------------------------------------------------------------ BLINDFOLD (Swap! card)
local blindGui = nil

local function setBlind(on)
    if on then
        if blindGui then return end
        local gui = Instance.new("ScreenGui")
        gui.Name = "DGR_Blind"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 1000
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromScale(1, 1)
        frame.BackgroundColor3 = Color3.new(0, 0, 0)
        frame.BorderSizePixel = 0
        frame.Parent = gui
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.AnchorPoint = Vector2.new(0.5, 0.5)
        label.Position = UDim2.fromScale(0.5, 0.5)
        label.Size = UDim2.fromScale(0.8, 0.2)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 22
        label.TextWrapped = true
        label.TextColor3 = Color3.fromRGB(255, 152, 220)
        label.Text = "You're blindfolded...\nthe player is swapping the cups."
        label.Parent = frame
        blindGui = gui
    elseif blindGui then
        pcall(function() blindGui:Destroy() end)
        blindGui = nil
    end
end

------------------------------------------------------------------------ CUPS / TOOLS
local function getTarget()
    local mouse = LocalPlayer:GetMouse()
    if mouse.Target then return mouse.Target end
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local loc = UserInputService:GetMouseLocation()
    local ray = cam:ViewportPointToRay(loc.X, loc.Y)
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = { LocalPlayer.Character }
    local res = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
    return res and res.Instance
end

local function cupIndexOf(part)
    if not part then return nil end
    for i, cup in ipairs(cups) do
        if cup == part then return i end
    end
    return nil
end

local function isOwnBrick(part)
    local folder = workspace:FindFirstChild("Bricks")
    local mine = folder and folder:FindFirstChild(LocalPlayer.Name)
    return (mine and part:IsDescendantOf(mine)) and true or false
end

local function cupAlive(part)
    return part ~= nil and part.Parent ~= nil and part:IsDescendantOf(workspace)
end

local function minCups()
    if Mode.TwoVOne then return math.max(3, CONFIG.CupMin) end
    return CONFIG.CupMin
end

local function pruneCups()
    local removed = 0
    for i = #cups, 1, -1 do
        if not cupAlive(cups[i]) then
            table.remove(cups, i)
            removed = removed + 1
        end
    end
    return removed
end

------------------------------------------------------------------------ METER BRICKS + STORE
local Shop, closeShop, femmeMax, giveCupTool, giveSetupTools, hPct, levelInfo, meterDead, meterFlip, meterSet, rebuildSetupHL, refreshXPBar, removeSetupTools, seatLevel, seatMax, seatXP, syncMeterTools
do -- DGR scope: METER BRICKS + STORE
Shop = { part = nil, active = nil, home = nil, stock = {}, closedAt = -100, graceUntil = 0 }
closeShop = function() end

local Meters = {
    host = { label = "Femme", tool = "meter", color = COLORS.Pink, parts = {} },
    p1 = { label = "player", tool = "player meter", color = COLORS.Blue, parts = {} },
    p2 = { label = "player 2", tool = "player 2 meter", color = COLORS.Cyan, parts = {} },
    xp1 = { label = "xp", tool = "xp", color = COLORS.Gold, parts = {} },
    xp2 = { label = "player 2 xp", tool = "player 2 xp", color = COLORS.Orange, parts = {} },
}
local METER_KEYS = { "host", "p1", "p2", "xp1", "xp2" }
local meterPct = { host = 0, p1 = 0, p2 = 0, xp1 = 0, xp2 = 0 }
local meterState = {}
local meterOrig = {}
local meterWorkerOn = false
meterDead = false

local MATERIAL_PAINT = {
    SmoothPlastic = "smooth", Plastic = "plastic", Brick = "bricks", WoodPlanks = "planks", Ice = "ice",
    Grass = "grass", Sand = "sand", Snow = "snow", Glass = "glass", Wood = "wood", Slate = "stone",
    Concrete = "stone", Cobblestone = "stone", Pebble = "pebble", Marble = "marble", Granite = "granite",
}

local function isMeterBrick(part)
    for _, k in ipairs(METER_KEYS) do
        for _, p in ipairs(Meters[k].parts) do
            if p == part then return k end
        end
    end
    return nil
end

-- The bricks of one meter in fill order: from the lowest brick up. If the bricks are laid out sideways, along the
-- longest side from its lowest coordinate (CONFIG.MeterReverse / /meterflip turns it around).
local function sortedMeterParts(m)
    for i = #m.parts, 1, -1 do
        if not cupAlive(m.parts[i]) then table.remove(m.parts, i) end
    end
    local list = {}
    for i, p in ipairs(m.parts) do list[i] = p end
    if #list < 2 then return list end
    local lo, hi = {}, {}
    for _, axis in ipairs({ "X", "Y", "Z" }) do
        lo[axis], hi[axis] = math.huge, -math.huge
        for _, p in ipairs(list) do
            local v = p.Position[axis]
            if v < lo[axis] then lo[axis] = v end
            if v > hi[axis] then hi[axis] = v end
        end
    end
    local axis, best = "Y", -1
    for _, a in ipairs({ "Y", "X", "Z" }) do
        local ext = hi[a] - lo[a]
        if ext > best + 0.01 then axis, best = a, ext end
    end
    local function key(p, a) return math.floor(p.Position[a] * 100 + 0.5) end
    table.sort(list, function(a, b)
        local ka, kb = key(a, axis), key(b, axis)
        if ka ~= kb then return ka < kb end
        for _, o in ipairs({ "Y", "X", "Z" }) do
            local oa, ob = key(a, o), key(b, o)
            if oa ~= ob then return oa < ob end
        end
        return false
    end)
    if CONFIG.MeterReverse then
        for i = 1, math.floor(#list / 2) do
            list[i], list[#list - i + 1] = list[#list - i + 1], list[i]
        end
    end
    return list
end

-- how many of the n bricks are filled at pct%: 30% of 10 bricks = 3. It only shows full at 100%.
local function fillCount(n, pct)
    if n <= 0 then return 0 end
    if pct >= 100 then return n end
    return math.min(n - 1, math.floor(pct / 100 * n + 0.5))
end

-- Paints the bricks whose look is out of date (filled = the meter's color, empty = dark), one by one.
local function meterWorker()
    if meterWorkerOn then return end
    meterWorkerOn = true
    task.spawn(function()
        while not meterDead do
            local did, failed = false, false
            for _, k in ipairs(METER_KEYS) do
                local m = Meters[k]
                local list = sortedMeterParts(m)
                local filled = fillCount(#list, meterPct[k])
                for i, part in ipairs(list) do
                    if meterDead then break end
                    local want = (i <= filled) and "full" or "empty"
                    if meterState[part] ~= want and cupAlive(part) then
                        did = true
                        local ok = paint(part, (want == "full") and m.color or COLORS.MeterEmpty, PAINT.Smooth)
                        if ok then meterState[part] = want else failed = true end
                    end
                end
            end
            if not did or failed then break end
        end
        meterWorkerOn = false
    end)
end

function meterSet(key, pct)
    meterPct[key] = math.clamp(pct, 0, 100)
    meterWorker()
end

local function rebuildMeterHL()
    clearHL("meter")
    for _, k in ipairs(METER_KEYS) do
        for _, p in ipairs(Meters[k].parts) do addHL("meter", p, Meters[k].color) end
    end
end

local function restoreLook(part)
    local o = meterOrig[part]
    meterOrig[part] = nil
    meterState[part] = nil
    if o and cupAlive(part) then
        task.spawn(function() paint(part, o.color, o.paintType) end)
    end
end

local function clearMeter(key)
    for _, p in ipairs(Meters[key].parts) do restoreLook(p) end
    Meters[key].parts = {}
end

local function toggleMeterBrick(key, part)
    if not (part and part:IsA("BasePart")) then return end
    local model = part:FindFirstAncestorOfClass("Model")
    if model and Players:GetPlayerFromCharacter(model) then return end
    local m = Meters[key]
    local owner = isMeterBrick(part)
    if owner then
        if owner == key then
            for i, p in ipairs(m.parts) do
                if p == part then
                    table.remove(m.parts, i)
                    break
                end
            end
            restoreLook(part)
            notify(string.format("Removed from the %s meter (%d bricks left).", m.label, #m.parts))
        else
            notify("That brick is already part of the " .. Meters[owner].label .. " meter.")
            return
        end
    else
        if cupIndexOf(part) then
            notify("That brick is a cup.")
            return
        end
        if part == Shop.part then
            notify("That brick is the store.")
            return
        end
        m.parts[#m.parts + 1] = part
        meterOrig[part] = { color = part.Color, paintType = MATERIAL_PAINT[part.Material.Name] or "plastic" }
        meterState[part] = nil
        notify(string.format("%s meter: %d bricks. It fills from the lowest brick up.", m.label, #m.parts))
    end
    rebuildMeterHL()
    meterWorker()
end

local function giveMeterTool(key)
    local m = Meters[key]
    removeTool(m.tool)
    local tool = Instance.new("Tool")
    tool.Name = m.tool
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.ToolTip = "Tap bricks to use them as the " .. m.label .. " meter. Tap again to remove."
    tool.Activated:Connect(function() toggleMeterBrick(key, getTarget()) end)
    tool.Parent = LocalPlayer:WaitForChild("Backpack")
    tools[m.tool] = tool
end

local function toggleStore(part)
    if not (part and part:IsA("BasePart")) then return end
    local model = part:FindFirstAncestorOfClass("Model")
    if model and Players:GetPlayerFromCharacter(model) then return end
    if Shop.part == part then
        Shop.part = nil
        clearHL("shop")
        closeShop()
        notify("Store removed.")
        return
    end
    if cupIndexOf(part) then
        notify("That brick is a cup.")
        return
    end
    if isMeterBrick(part) then
        notify("That brick is part of a meter.")
        return
    end
    closeShop()
    Shop.part = part
    clearHL("shop")
    addHL("shop", part, COLORS.Shop)
    notify("Store set! When the player touches this brick you teleport here.")
end

local function giveStoreTool()
    removeTool("soul-house")
    local tool = Instance.new("Tool")
    tool.Name = "soul-house"
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.ToolTip = "Tap a brick to make it the store (tap it again to remove)"
    tool.Activated:Connect(function() toggleStore(getTarget()) end)
    tool.Parent = LocalPlayer:WaitForChild("Backpack")
    tools["soul-house"] = tool
end

function syncMeterTools()
    if not wantTools then return end
    if Mode.TwoVOne then
        giveMeterTool("p2")
        giveMeterTool("xp2")
    else
        removeTool(Meters.p2.tool)
        removeTool(Meters.xp2.tool)
        clearMeter("p2")
        clearMeter("xp2")
        rebuildMeterHL()
    end
end

function giveSetupTools()
    giveStoreTool()
    giveMeterTool("host")
    giveMeterTool("p1")
    giveMeterTool("xp1")
    if Mode.TwoVOne then
        giveMeterTool("p2")
        giveMeterTool("xp2")
    end
    wantTools = true
end

function removeSetupTools()
    removeTool("soul-house")
    for _, k in ipairs(METER_KEYS) do removeTool(Meters[k].tool) end
    wantTools = false
end

function meterFlip()
    CONFIG.MeterReverse = not CONFIG.MeterReverse
    for _, k in ipairs(METER_KEYS) do
        for _, p in ipairs(Meters[k].parts) do meterState[p] = nil end
    end
    meterWorker()
    notify(CONFIG.MeterReverse and "Meters now fill from the other end." or "Meters fill from the lowest brick again.")
end

-- Levels: xp needed for level L -> L+1 is LevelBaseXP + LevelGrowth x (L-1). Returns level, xp into this level, xp needed.
function levelInfo(xp)
    local level, remaining = 1, math.max(0, math.floor(xp))
    while true do
        local need = math.max(1, CONFIG.LevelBaseXP + CONFIG.LevelGrowth * (level - 1))
        if remaining < need then return level, remaining, need end
        remaining = remaining - need
        level = level + 1
    end
end

function seatXP(seat) return seat.BaseXP + seat.XPGain end

function seatLevel(seat)
    local level = levelInfo(seatXP(seat))
    return level
end

-- the player's max toxicity: 100% + 1% for every level above 1 (they lose when they reach it)
function seatMax(seat)
    return 100 + (seatLevel(seat) - 1) * CONFIG.MaxPerLevel
end

-- Femme's max toxicity: 100% + FemmeGrowth for every game (or round) the player has played. Saved per player.
function femmeMax(g)
    local best = 0
    for _, seat in ipairs(g.Seats) do
        local n = (CONFIG.FemmeGrowthPer == "round") and (seat.BaseRounds + seat.RoundsPlayed) or seat.BaseGames
        if n > best then best = n end
    end
    return 100 + best * CONFIG.FemmeGrowth
end

-- Femme's meter as a % of her max
function hPct(g)
    return g.H / femmeMax(g) * 100
end

function refreshXPBar(seat)
    if not seat.XPKey then return end
    local _, into, need = levelInfo(seatXP(seat))
    meterSet(seat.XPKey, into / need * 100)
end

function rebuildSetupHL()
    clearHL("setup")
    for _, cup in ipairs(cups) do addHL("setup", cup, Color3.fromRGB(255, 255, 255)) end
end

local function refreshSetupState()
    rebuildSetupHL()
    if #cups >= minCups() then
        State = "Ready"
        notify(string.format("Cups: %d/%d. Waiting for a player to say /play.", #cups, CONFIG.CupMax))
    else
        State = "Setup"
        notify(string.format("Cups: %d/%d. Need at least %d.", #cups, CONFIG.CupMax, minCups()))
    end
end

local function toggleCup(part)
    if State ~= "Setup" and State ~= "Ready" then return end
    if not (part and part:IsA("BasePart")) then return end
    local model = part:FindFirstAncestorOfClass("Model")
    if model and Players:GetPlayerFromCharacter(model) then return end
    pruneCups()
    if isMeterBrick(part) or part == Shop.part then
        notify("That brick is already a meter or the store.")
        return
    end
    local idx = cupIndexOf(part)
    if idx then
        table.remove(cups, idx)
    else
        if #cups >= CONFIG.CupMax then
            notify("Max " .. CONFIG.CupMax .. " cups. Tap a cup again to remove it.")
            return
        end
        cups[#cups + 1] = part
        if not isOwnBrick(part) then
            notify("Heads up: that isn't one of your bricks, the paint tool may not recolor it.")
        end
    end
    refreshSetupState()
end

function giveCupTool()
    removeTool("cup")
    local tool = Instance.new("Tool")
    tool.Name = "cup"
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.ToolTip = "Tap a brick to make it a cup"
    tool.Activated:Connect(function() toggleCup(getTarget()) end)
    tool.Parent = LocalPlayer:WaitForChild("Backpack")
    tools.cup = tool
    wantCup = true
end

end -- DGR scope: METER BRICKS + STORE
------------------------------------------------------------------------ METER GUI
local function makeBar(parent, y, name)
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.new(0, 8, 0, y)
    lbl.Size = UDim2.new(1, -16, 0, 16)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = name .. "  0%"
    lbl.Parent = parent

    local back = Instance.new("Frame")
    back.Position = UDim2.new(0, 8, 0, y + 18)
    back.Size = UDim2.new(1, -16, 0, 10)
    back.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
    back.BorderSizePixel = 0
    back.Parent = parent
    local c1 = Instance.new("UICorner")
    c1.CornerRadius = UDim.new(1, 0)
    c1.Parent = back

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BorderSizePixel = 0
    fill.BackgroundColor3 = Color3.fromHSV(0.33, 0.8, 0.9)
    fill.Parent = back
    local c2 = Instance.new("UICorner")
    c2.CornerRadius = UDim.new(1, 0)
    c2.Parent = fill

    -- value = the meter (can be negative or over 100), maxv = where it ends (100% + the level / Femme bonus)
    return function(value, maxv)
        maxv = maxv or 100
        lbl.Text = string.format("%s  %d%%", name, value)
        local f = math.clamp(value / maxv, 0, 1)
        TweenService:Create(fill, TweenInfo.new(0.3), {
            Size = UDim2.new(f, 0, 1, 0),
            BackgroundColor3 = Color3.fromHSV(0.33 * (1 - f), 0.8, 0.9),
        }):Play()
    end
end

local function buildGui(g)
    local gui = Instance.new("ScreenGui")
    gui.Name = "DGR_Meters"
    gui.ResetOnSpawn = false
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local panel = Instance.new("Frame")
    panel.AnchorPoint = Vector2.new(1, 0.5)
    panel.Position = UDim2.new(1, -8, 0.5, 0)
    panel.Size = UDim2.fromOffset(150, 8 + 38 * (1 + #g.Seats))
    panel.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    panel.BackgroundTransparency = 0.25
    panel.BorderSizePixel = 0
    panel.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = panel

    local setHost = makeBar(panel, 6, "Femme")
    g.SetHost = function(p)
        local mx = femmeMax(g)
        setHost(p, mx)
        meterSet("host", p / mx * 100)
    end
    g.SetHost(g.H)
    for i, seat in ipairs(g.Seats) do
        local level = levelInfo(seat.BaseXP + seat.XPGain)
        local setBar = makeBar(panel, 6 + 38 * i, seat.Name .. " Lv" .. level)
        local key = (i == 1) and "p1" or "p2"
        seat.XPKey = (i == 1) and "xp1" or "xp2"
        seat.SetBar = function(p)
            local mx = seatMax(seat)
            setBar(p, mx)
            meterSet(key, p / mx * 100)
        end
        seat.SetBar(seat.P)
        refreshXPBar(seat)
    end
    g.Gui = gui
end

------------------------------------------------------------------------ COMMANDS BUTTON
local HELP = {
    { "HOST (you)" },
    { "/host", "Get the tools: cup, soul-house (store), meter and player meter. Cup: tap a brick to make it a cup (max 3), tap it again to remove it. Deleted bricks are dropped automatically; /host reset clears every cup." },
    { "/stop", "Abort the current game." },
    { "/auto", "Toggle auto mode: the script picks Femme's cups for you (and uses the goddess blessing). /auto on, /auto off." },
    { "/meters", "Both meters in chat." },
    { "/hand", "The player's cards in chat." },
    { "/go", "Nightmare / Till death: carry on with the cups you already placed (3 or more) instead of waiting for all of them." },
    { "/2v1", "Toggle 2v1 mode: TWO players drink with Femme (needs 3+ cups). The first player says /play, then the second says /play too. /2v1 on, /2v1 off." },
    { "/cardinfo (card)", "What a card does, in chat." },
    { "1 / 2 / 3  or  left / front / right", "Pick a cup on your turn. Touching a cup works too." },
    { "PLAYER" },
    { "/play", "Join the game once your cups are set. In 2v1 mode a second player says /play too." },
    { "/rules", "Rules page 1. /rules all sends every page." },
    { "/page (number)", "Another rules page (the rules now include the full command guide)." },
    { "/start", "Begin, after the welcome message. The script then asks the difficulty." },
    { "casual / hard / difficult / nightmare / till death", diffDesc("casual") .. " " .. diffDesc("hard") .. " " .. diffDesc("difficult") .. " " .. diffDesc("nightmare") .. " " .. diffDesc("tilldeath") },
    { "lock in", "Accepts the shuffle. The script asks again before every new shuffle (every round)." },
    { "change", "Rerolls the shuffle: the cups reshuffle with the light pattern, then they get asked again." },
    { "1 / 2 / 3  or  left / front / right", "Pick a cup on their turn. Touching a cup works too." },
    { "/meters", "Both meters in chat." },
    { "/hand", "Check the cards in their deck, by name." },
    { "/cardinfo (card)", "What a card does. Cards: Check, Double-fist, Cool off!, Swap!, Demon's Blessing, Bell of Confusion, Breakthrough" },
    { "/draw (card)", "Use a card from their hand, e.g. /draw cool off! (every card except Cool off! on their turn before picking; Cool off! any time). Demon's Blessing and Breakthrough then ask for a cup number." },
    { "/buy (card)", "While Femme is in the store: buy a card (or just say its name). Prices are paid in toxicity." },
    { "/level", "Shows your level, xp, coins and max toxicity. Everything is saved, so it's still there next time you play." },
    { "LEADERBOARD (host and players)" },
    { "/leaderboard", "Asks: top 8 or mine? Say top 8 for the best 8 players (wins + score) or mine for your own rank. Global: everyone who uses the script shares one board (set CONFIG.GlobalURL). Also saved to a file as a backup." },
    { "/lbsync", "Host: sends any waiting results to the global leaderboard, refreshes it and tells you if it is connected." },
    { "STORE + METERS (host)" },
    { "soul-house", "Tool from /host. Equip it and tap a brick to make it the store (tap it again to remove it). When the player touches it you teleport there and sell cards; when they walk away you teleport back to where you were." },
    { "meter", "Tool from /host. Equip it and tap bricks to use them as Femme's meter. They fill pink (smooth) as she gets drunk: 3 of 10 bricks at 30%. Tap a brick again to remove it. It fills from the lowest brick up (or along the longest side)." },
    { "player meter", "Same, for the player's meter, in blue. In 2v1 mode there is also a player 2 meter (light blue)." },
    { "xp", "Tool from /host. Same as the meters: tap bricks to use them as the player's xp bar (gold). It fills as they earn xp towards their next level. In 2v1 there is also a player 2 xp tool." },
    { "/meterflip", "Make the meters fill from the other end." },
    { "CUPS" },
    { "Pink", "Every cup looks pink until picked. Toxic cups have a random toxicity (1-12%, or 1-20% in Nightmare / Till death), green = anti-toxic (random drop), orange = +1 card, black = trick, blue glass = removed by Breakthrough." },
    { "TIP" },
    { "No slash?", "If the chat swallows a slash command, type it without the slash (e.g. host)." },
}

local helpGui = nil
local helpIconOn = false

local function buildHelpGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "DGR_Help"
    gui.ResetOnSpawn = false
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

    local btn = Instance.new("TextButton")
    btn.Name = "Toggle"
    btn.AnchorPoint = Vector2.new(0, 0.5)
    btn.Position = UDim2.new(0, 8, 0.5, 0)
    btn.Size = UDim2.fromOffset(40, 40)
    btn.BackgroundColor3 = COLORS.Pink
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 22
    btn.TextColor3 = Color3.fromRGB(30, 30, 36)
    btn.Text = "?"
    btn.AutoButtonColor = true
    btn.Parent = gui
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(1, 0)
    bc.Parent = btn

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Visible = false
    panel.AnchorPoint = Vector2.new(0, 0.5)
    panel.Position = UDim2.new(0, 56, 0.5, 0)
    panel.Size = UDim2.new(0, 290, 0.8, 0)
    panel.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    panel.BackgroundTransparency = 0.1
    panel.BorderSizePixel = 0
    panel.Parent = gui
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0, 10)
    pc.Parent = panel

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 12, 0, 6)
    title.Size = UDim2.new(1, -24, 0, 22)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.TextColor3 = COLORS.Pink
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "Drunken Goddess Reflux - commands"
    title.Parent = panel

    local scroll = Instance.new("ScrollingFrame")
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.Position = UDim2.new(0, 0, 0, 32)
    scroll.Size = UDim2.new(1, 0, 1, -36)
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new()
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = panel
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 6)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = scroll
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 12)
    pad.PaddingRight = UDim.new(0, 12)
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.Parent = scroll

    for i, e in ipairs(HELP) do
        local lbl = Instance.new("TextLabel")
        lbl.LayoutOrder = i
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, 0, 0, 0)
        lbl.AutomaticSize = Enum.AutomaticSize.Y
        lbl.RichText = true
        lbl.TextWrapped = true
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextYAlignment = Enum.TextYAlignment.Top
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 13
        lbl.TextColor3 = Color3.fromRGB(230, 230, 235)
        if e[2] then
            lbl.Text = '<b><font color="#FF98DC">' .. e[1] .. "</font></b>\n" .. e[2]
        else
            lbl.TextSize = 12
            lbl.Text = '<b><font color="#9A9AA6">' .. e[1] .. "</font></b>"
        end
        lbl.Parent = scroll
    end

    btn.Activated:Connect(function()
        panel.Visible = not panel.Visible
        local icon = helpIconOn and btn:FindFirstChild("Icon")
        local ring = icon and icon:FindFirstChild("Ring")
        if ring then
            ring.Color = panel.Visible and Color3.new(1, 1, 1) or COLORS.Pink
            ring.Thickness = panel.Visible and 3 or 2
        else
            btn.Text = panel.Visible and "X" or "?"
        end
    end)
    helpGui = gui
end

------------------------------------------------------------------------ LEADERBOARD
local LB, lbCheck, lbChoice, lbLoad, progressOf, recordResult, saveProgress, sendMine, sendTop8, startLbSync
do -- DGR scope: LEADERBOARD
LB = {
    data = {},        -- what the board looks like (the global board when connected, else your saved board)
    pending = {},     -- results not sent to the global board yet, added up per player (sent as soon as it's reachable)
    canSave = false,  -- the executor can read/write files
    global = false,   -- the global board is set up (GlobalURL) and the executor can make web requests
    migrated = false, -- the old local-only board has been queued for the global board
    net = false,      -- one web call at a time
    dead = false,
    lastError = nil,
}

-- every player has one entry: wins/score/games for the leaderboard and xp/coins/rounds for their saved progress
local FIELDS = { "wins", "score", "games", "xp", "coins", "rounds" }

local function blankEntry(name)
    return { name = name, wins = 0, score = 0, games = 0, xp = 0, coins = 0, rounds = 0 }
end

local function plural(n, one, many)
    if n == 1 then return one end
    return many
end

local function pickRequest()
    return (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
end

local function globalUrl(path, query)
    local url = CONFIG.GlobalURL .. "/" .. path .. ".json"
    local q = {}
    if CONFIG.GlobalAuth ~= "" then q[#q + 1] = "auth=" .. CONFIG.GlobalAuth end
    if query then q[#q + 1] = query end
    if #q > 0 then url = url .. "?" .. table.concat(q, "&") end
    return url
end

local function globalRequest(method, path, body, query)
    local req = pickRequest()
    if not req then return false, "this executor has no web request function" end
    local opts = { Url = globalUrl(path, query), Method = method, Headers = { ["Content-Type"] = "application/json" } }
    if body ~= nil then
        local okJson, raw = pcall(function() return HttpService:JSONEncode(body) end)
        if not okJson then return false, "could not encode the data" end
        opts.Body = raw
    end
    local ok, res = pcall(req, opts)
    if not ok then return false, tostring(res) end
    if type(res) ~= "table" then return false, "no response" end
    local code = tonumber(res.StatusCode or res.status_code)
    local text = tostring(res.Body or res.body or "")
    if code and (code < 200 or code >= 300) then
        return false, "HTTP " .. code .. " " .. string.sub(text, 1, 100)
    end
    if res.Success == false and not code then return false, "the request failed" end
    return true, text
end

local function sanitizeBoard(raw)
    local out = {}
    if type(raw) == "table" then
        for id, e in pairs(raw) do
            if type(e) == "table" then
                local row = blankEntry(tostring(e.name or ("Player " .. tostring(id))))
                for _, f in ipairs(FIELDS) do row[f] = tonumber(e[f]) or 0 end
                out[tostring(id)] = row
            end
        end
    end
    return out
end

local function applyDelta(id, e)
    local row = LB.data[id]
    if not row then
        row = blankEntry(e.name)
        LB.data[id] = row
    end
    row.name = e.name
    for _, f in ipairs(FIELDS) do row[f] = row[f] + (e[f] or 0) end
end

local function addPending(id, e)
    local p = LB.pending[id]
    if not p then
        p = blankEntry(e.name)
        LB.pending[id] = p
    end
    p.name = e.name
    for _, f in ipairs(FIELDS) do p[f] = p[f] + (e[f] or 0) end
end

local function lbState()
    return { v = 2, data = LB.data, pending = LB.pending, migrated = LB.migrated }
end

local function lbSave()
    env.DGR_Board = lbState()
    if not LB.canSave then return false end
    local okJson, raw = pcall(function() return HttpService:JSONEncode(lbState()) end)
    if not okJson then return false end
    local okWrite = pcall(writefile, CONFIG.LeaderboardFile, raw)
    return okWrite
end

function lbLoad()
    LB.canSave = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
    local state = nil
    if LB.canSave then
        local okHas, has = pcall(isfile, CONFIG.LeaderboardFile)
        if okHas and has then
            local okRead, raw = pcall(readfile, CONFIG.LeaderboardFile)
            if okRead and type(raw) == "string" and raw ~= "" then
                local okJson, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
                if okJson and type(decoded) == "table" then
                    state = decoded
                else
                    pcall(writefile, CONFIG.LeaderboardFile .. ".bak", raw)
                end
            end
        end
    end
    if not state and type(env.DGR_Board) == "table" then state = env.DGR_Board end

    local rawData, rawPending = {}, {}
    LB.migrated = true
    if type(state) == "table" then
        if state.v == 2 then
            rawData = state.data or {}
            rawPending = state.pending or {}
            LB.migrated = state.migrated and true or false
        else
            rawData = state
            LB.migrated = false
        end
    end
    LB.data = sanitizeBoard(rawData)
    LB.pending = sanitizeBoard(rawPending)

    if not LB.migrated then
        for id, e in pairs(LB.data) do addPending(id, e) end
        LB.migrated = true
    end

    local url = tostring(CONFIG.GlobalURL or "")
    url = string.gsub(url, "%s+", "")
    url = string.gsub(url, "/+$", "")
    CONFIG.GlobalURL = url
    LB.global = false
    if CONFIG.GlobalLeaderboard then
        if string.sub(url, 1, 8) ~= "https://" then
            notify("Global leaderboard is OFF: paste your Firebase database URL into CONFIG.GlobalURL (see the top of the script). Using your own saved board.")
        elseif not pickRequest() then
            notify("Global leaderboard is OFF: this executor can't make web requests. Using your own saved board.")
        else
            LB.global = true
        end
    end
    if not LB.global and not LB.canSave then
        notify("Your executor can't save files, so the leaderboard and everyone's levels only last until you close the executor.")
    end
    lbSave()
end

local function lbPush(id, e)
    local body = { name = e.name }
    for _, f in ipairs(FIELDS) do
        body[f] = { [".sv"] = { increment = e[f] or 0 } }
    end
    return globalRequest("PATCH", CONFIG.GlobalPath .. "/" .. id, body, "print=silent")
end

local function withNet(fn)
    while LB.net do task.wait(0.1) end
    LB.net = true
    local ok, a, b = pcall(fn)
    LB.net = false
    if not ok then
        LB.lastError = tostring(a)
        return false, tostring(a)
    end
    return a, b
end

local function lbFlushInner()
    local allSent = true
    for id, e in pairs(LB.pending) do
        local snap = { name = e.name }
        for _, f in ipairs(FIELDS) do snap[f] = e[f] end
        local ok, err = lbPush(id, snap)
        if not ok then
            LB.lastError = err
            allSent = false
            break
        end
        local cur = LB.pending[id]
        if cur then
            local left = false
            for _, f in ipairs(FIELDS) do
                cur[f] = cur[f] - snap[f]
                if cur[f] > 0 then left = true end
            end
            if not left then LB.pending[id] = nil end
        end
    end
    lbSave()
    return allSent
end

local function lbPullInner()
    local ok, body = globalRequest("GET", CONFIG.GlobalPath)
    if not ok then
        LB.lastError = body
        return false
    end
    local decoded = nil
    if body ~= "" and body ~= "null" then
        local okJson, d = pcall(function() return HttpService:JSONDecode(body) end)
        if not okJson then
            LB.lastError = "unreadable answer from the database"
            return false
        end
        decoded = d
    end
    LB.data = sanitizeBoard(decoded)
    for id, e in pairs(LB.pending) do applyDelta(id, e) end
    LB.lastError = nil
    lbSave()
    return true
end

local function lbSync()
    if not LB.global then return false end
    return withNet(function()
        lbFlushInner()
        return lbPullInner()
    end) == true
end

function recordResult(player, feemePct, won)
    if not player then return end
    local id = tostring(player.UserId)
    local delta = { name = player.DisplayName, wins = won and 1 or 0, score = math.floor(feemePct + 0.5), games = 1 }
    applyDelta(id, delta)
    addPending(id, delta)
    lbSave()
    local e = LB.data[id]
    notify(string.format("Leaderboard: %s now has %d %s and %d score.", e.name, e.wins, plural(e.wins, "win", "wins"), e.score))
    if LB.global then
        task.spawn(function()
            if lbSync() then
                notify("Global leaderboard updated for everyone.")
            else
                notify("Couldn't reach the global leaderboard, will retry. (" .. tostring(LB.lastError) .. ")")
            end
        end)
    end
end

-- a player's saved progress (xp, coins, games and rounds played)
function progressOf(player)
    local e = LB.data[tostring(player.UserId)]
    if not e then return { xp = 0, coins = 0, games = 0, rounds = 0 } end
    return { xp = e.xp, coins = e.coins, games = e.games, rounds = e.rounds }
end

local function addProgress(player, dxp, dcoins, drounds)
    local id = tostring(player.UserId)
    local delta = { name = player.DisplayName, xp = dxp, coins = dcoins, rounds = drounds }
    applyDelta(id, delta)
    addPending(id, delta)
    lbSave()
    if LB.global then task.spawn(lbSync) end
end

-- saves what each player earned since the last save (called after every round and when a game ends)
function saveProgress(g)
    for _, seat in ipairs(g.Seats) do
        local dx = seat.XPGain - seat.XPSaved
        local dc = seat.CoinGain - seat.CoinSaved
        local dr = seat.RoundsPlayed - seat.RoundsSaved
        if dx ~= 0 or dc ~= 0 or dr ~= 0 then
            seat.XPSaved, seat.CoinSaved, seat.RoundsSaved = seat.XPGain, seat.CoinGain, seat.RoundsPlayed
            addProgress(seat.Player, dx, dc, dr)
        end
    end
end

local function sortedBoard()
    local list = {}
    for id, e in pairs(LB.data) do
        list[#list + 1] = { id = id, name = e.name, wins = e.wins, score = e.score, games = e.games }
    end
    local byScore = (CONFIG.LeaderboardRankBy == "score")
    table.sort(list, function(a, b)
        local a1, b1, a2, b2 = a.wins, b.wins, a.score, b.score
        if byScore then a1, b1, a2, b2 = a.score, b.score, a.wins, b.wins end
        if a1 ~= b1 then return a1 > b1 end
        if a2 ~= b2 then return a2 > b2 end
        return a.id < b.id
    end)
    return list
end

function lbChoice(cmd)
    local flat = string.gsub(cmd, "[^%w]", "")
    if flat == "top8" or flat == "top" or flat == "topeight" then return "top" end
    if flat == "mine" or flat == "me" or flat == "my" or flat == "myrank" then return "mine" end
    return nil
end

function sendTop8()
    if LB.global then lbSync() end
    local list = sortedBoard()
    local n = math.min(8, #list)
    if n == 0 then
        say(MSG.LbEmpty)
        return
    end
    say((LB.global and "Global " or "") .. string.format(MSG.LbTopHeader, n))
    local row = {}
    for i = 1, n do
        local e = list[i]
        row[#row + 1] = string.format("#%d %s - %d %s, %d score", i, e.name, e.wins, plural(e.wins, "win", "wins"), e.score)
        if #row == 2 or i == n then
            say(table.concat(row, "  |  "))
            row = {}
        end
    end
end

function sendMine(player)
    if LB.global then lbSync() end
    local list = sortedBoard()
    local id = tostring(player.UserId)
    for i, e in ipairs(list) do
        if e.id == id then
            say(string.format(MSG.LbMine, player.DisplayName, i, #list, e.wins, plural(e.wins, "win", "wins"),
                e.score, e.games, plural(e.games, "game", "games")))
            return
        end
    end
    say(string.format(MSG.LbNotYet, player.DisplayName))
end

function lbCheck()
    if not LB.global then
        notify("Global leaderboard is OFF. Paste your Firebase database URL into CONFIG.GlobalURL (see the top of the script).")
        return
    end
    notify("Syncing the global leaderboard...")
    if lbSync() then
        local n = 0
        for _ in pairs(LB.data) do n = n + 1 end
        notify(string.format("Global leaderboard connected: %d players.", n))
    else
        notify("Couldn't reach the global leaderboard: " .. tostring(LB.lastError))
    end
end

function startLbSync()
    if not LB.global then return end
    task.spawn(function()
        local first = true
        while not LB.dead do
            local ok = lbSync()
            if first then
                first = false
                if ok then
                    local n = 0
                    for _ in pairs(LB.data) do n = n + 1 end
                    notify(string.format("Global leaderboard connected (%d players).", n))
                else
                    notify("Couldn't reach the global leaderboard (" .. tostring(LB.lastError) .. "). Using saved data, will keep retrying.")
                end
            end
            local t0 = os.clock()
            while not LB.dead and os.clock() - t0 < math.max(10, CONFIG.GlobalSyncEvery) do task.wait(1) end
        end
    end)
end

end -- DGR scope: LEADERBOARD
------------------------------------------------------------------------ GAME CORE
local abortGame, availableCups, buildRoles, endGame, isHarmless, isLive, loadSeatProgress, newGame, newSeat, picksNeeded, refreshSafeHL, shuffleLights
do -- DGR scope: GAME CORE
function isLive(g)
    return g ~= nil and Game == g and g.Alive
end

function shuffleLights(g)
    local n = #cups
    for pass = 1, CONFIG.ShufflePasses do
        local order = {}
        for i = 1, n do order[i] = i end
        if pass == 2 then
            for i = 1, n do order[i] = n - i + 1 end
        elseif pass > 2 then
            shuffle(order)
        end
        for _, i in ipairs(order) do
            if not isLive(g) then return end
            paint(cups[i], COLORS.Blue, PAINT.Neon)
            task.wait(CONFIG.BlinkTime)
            paint(cups[i], COLORS.Pink, PAINT.Neon)
        end
    end
    for _, cup in ipairs(cups) do paintHidden(cup) end
    g.PaintedPink = true
end

function endGame(g)
    g.Alive = false
    setBlind(false)
    clearHL("pick")
    clearHL("safe")
    clearHL("swap")
    removeTool("swap")
    removeTool("extra")
    clearHL("setup")
    pcall(saveProgress, g)
    closeShop()
    task.delay(6, function()
        if not Game then
            meterSet("host", 0)
            meterSet("p1", 0)
            meterSet("p2", 0)
        end
    end)
    if g.BaseCups then
        for i = #cups, 1, -1 do cups[i] = nil end
        for _, c in ipairs(g.BaseCups) do
            if cupAlive(c) then cups[#cups + 1] = c end
        end
        g.BaseCups = nil
    end
    if Game == g then Game = nil end
    State = (#cups >= minCups()) and "Ready" or "Setup"
    task.delay(6, function()
        if g.Gui then pcall(function() g.Gui:Destroy() end) end
    end)
    task.delay(CONFIG.OrangeFlashTime + 1.5, function()
        if not Game then paintAllHidden() end
    end)
end

function abortGame(reason)
    if Game then
        endGame(Game)
        notify(reason)
    end
end

local SEAT_COLORS = { Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 80, 200) }

local function newHand()
    local h = {}
    for _, id in ipairs(CARD_ORDER) do h[id] = 0 end
    return h
end

-- a player's saved progress is read when their seat is made, and again when the game locks in
function loadSeatProgress(seat)
    if seat.XPGain ~= 0 or seat.CoinGain ~= 0 or seat.RoundsPlayed ~= 0 then return end
    local p = progressOf(seat.Player)
    seat.BaseXP, seat.BaseCoins, seat.BaseGames, seat.BaseRounds = p.xp, p.coins, p.games, p.rounds
end

function newSeat(player, n)
    local seat = {
        Player = player, Name = player.DisplayName, Color = SEAT_COLORS[n] or SEAT_COLORS[1],
        P = 0,
        Hand = newHand(),
        Pick = nil, Pick2 = nil, DoubleFist = false, Done = false,
        PassUsed = 0, Away = false, AwayAt = -1000,
        BaseXP = 0, BaseCoins = 0, BaseGames = 0, BaseRounds = 0,
        XPGain = 0, CoinGain = 0, RoundsPlayed = 0,
        XPSaved = 0, CoinSaved = 0, RoundsSaved = 0,
        XPKey = nil,
        SetBar = function() end,
    }
    loadSeatProgress(seat)
    return seat
end

function newGame(player)
    return {
        Player = player, Alive = true,
        Seats = { newSeat(player, 1) },
        H = 0, Hit30 = false, Hit50 = false,
        Round = 0, Roles = {}, Tox = {}, ToxOverride = nil, Removed = {},
        Pick = {}, Order = {}, Baseline = {}, HostPicks = 1, TargetPick = nil, CheckList = nil,
        Chooser = nil, Turn = nil, ShowSafe = false, PreRoles = nil, PaintedPink = false,
        CheckUsed = false, CardBusy = false, SwapTarget = nil,
        RoundActive = false, Confirming = false, LockedIn = false, ChangeReq = false,
        Diff = "casual", DiffCfg = DIFFS.casual, MaxCups = nil, BaseCups = nil,
        Curse = false, CursePending = false, ShuffleCount = 0, Effect99 = false,
        SetHost = function() end,
    }
end

function picksNeeded(g)
    local n = g.HostPicks or 1
    for _, s2 in ipairs(g.Seats) do n = n + 1 + (s2.DoubleFist and 1 or 0) end
    return n
end

function availableCups(g)
    local n = 0
    for i = 1, #cups do
        if not g.Removed[i] then n = n + 1 end
    end
    return n
end

function isHarmless(role)
    return role ~= "toxic" and role ~= "trick"
end

-- The toxicity range for this round: a card / rule can set g.ToxOverride = { min = .., max = .. }, a difficulty can
-- have ToxRange, otherwise CONFIG.ToxDefault is used.
local function toxRange(g)
    if g.ToxOverride then return g.ToxOverride.min, g.ToxOverride.max end
    local r = g.DiffCfg.ToxRange or CONFIG.ToxDefault
    return r.min, r.max
end

-- gives every toxic cup its random toxicity, and every anti-toxic cup its random drop (roles.tox[i])
local function assignTox(g, roles)
    local lo, hi = toxRange(g)
    lo, hi = math.floor(lo), math.floor(hi)
    if hi < lo then hi = lo end
    local tox = {}
    for i = 1, #roles do
        local r = roles[i]
        tox[i] = (r == "toxic" or r == "anti") and math.random(lo, hi) or 0
    end
    roles.tox = tox
    return roles
end

local function buildRolesBrutal(g)
    local d = g.DiffCfg
    local n = #cups
    local safe, anti = 1, 0
    if g.Hit50 then
        safe = (math.random() < CONFIG.TripleSafeChance) and 3 or 2
        anti = 1
    elseif g.Hit30 then
        safe = 2
    end
    while safe + anti > n - 1 do
        if safe > 1 then
            safe = safe - 1
        elseif anti > 0 then
            anti = anti - 1
        else
            break
        end
    end
    local roles = {}
    for _ = 1, anti do roles[#roles + 1] = "anti" end
    for _ = 1, safe do roles[#roles + 1] = "safe" end
    while #roles < n do roles[#roles + 1] = "toxic" end
    if safe >= 2 and math.random() < (d.CardChance or CONFIG.CardChance) then
        for i, r in ipairs(roles) do
            if r == "safe" then
                roles[i] = "card"
                break
            end
        end
    end
    if d.BlackCup and math.random() < CONFIG.BlackCupChance then
        local toxicIdx = {}
        for i, r in ipairs(roles) do
            if r == "toxic" then toxicIdx[#toxicIdx + 1] = i end
        end
        if #toxicIdx >= 2 then
            roles[toxicIdx[math.random(#toxicIdx)]] = "trick"
        end
    end
    shuffle(roles)
    return assignTox(g, roles)
end

-- Casual / Hard / Difficult: every cup is toxic with its own random toxicity. Only ONE cup can be safe, and only with
-- a CONFIG.SafeCupChance chance. Green (anti-toxic) and orange (card) cups take the place of a toxic cup, but at
-- least one toxic cup always stays.
function buildRoles(g)
    local d = g.DiffCfg
    if d.Brutal then return buildRolesBrutal(g) end
    local n = #cups
    local roles = {}
    for i = 1, n do roles[i] = "toxic" end
    if n >= 2 and math.random() < CONFIG.SafeCupChance then
        roles[math.random(n)] = "safe"
    end
    local specials = { { "anti", CONFIG.GreenChance }, { "card", d.CardChance or CONFIG.CardChance } }
    shuffle(specials)
    for _, sp in ipairs(specials) do
        local toxicIdx = {}
        for i, r in ipairs(roles) do
            if r == "toxic" then toxicIdx[#toxicIdx + 1] = i end
        end
        if #toxicIdx >= 2 and math.random() < sp[2] then
            roles[toxicIdx[math.random(#toxicIdx)]] = sp[1]
        end
    end
    shuffle(roles)
    return assignTox(g, roles)
end

-- the blessing shows the harmless cups; if there are none it shows the least toxic cup
function refreshSafeHL(g)
    clearHL("safe")
    if not g.ShowSafe then return end
    local any = false
    for i, cup in ipairs(cups) do
        if isHarmless(g.Roles[i]) and not g.Removed[i] then
            addHL("safe", cup, Color3.fromRGB(80, 255, 120))
            any = true
        end
    end
    if not any then
        local low, lowI = math.huge, nil
        for i = 1, #cups do
            if g.Roles[i] == "toxic" and not g.Removed[i] and (g.Tox[i] or 0) < low then
                low, lowI = g.Tox[i] or 0, i
            end
        end
        if lowI then addHL("safe", cups[lowI], Color3.fromRGB(80, 255, 120)) end
    end
end

end -- DGR scope: GAME CORE
------------------------------------------------------------------------ DIFFICULTY
local awaitPick, awaitSeatTurn, beginTurn, charOf, checkCups, choiceIndex, chooseDifficulty, difficultyKey, finishSeatPick, giveExtraCupTool, hostGo, isTouching, newRound, revealCup, seatOf, setAuto, sleepLive, startAbilities, submitChoice, swapRoles, tagged, takenBy
do -- DGR scope: DIFFICULTY

function difficultyKey(cmd)
    local flat = string.gsub(cmd, "[^%w]", "")
    local map = {
        casual = "casual", hard = "hard", difficult = "difficult", nightmare = "nightmare",
        tilldeath = "tilldeath", tildeath = "tilldeath", till = "tilldeath", death = "tilldeath",
    }
    return map[flat]
end

local function askLockIn(g)
    if not isLive(g) then return end
    removeTool("extra")
    clearHL("setup")
    g.PreRoles = buildRoles(g)
    State = "Confirm"
    say(MSG.LockPrompt)
end

local function toggleExtraCup(part)
    local g = Game
    if not (g and g.Alive and State == "ExtraCups") then return end
    if not (part and part:IsA("BasePart")) then return end
    local model = part:FindFirstAncestorOfClass("Model")
    if model and Players:GetPlayerFromCharacter(model) then return end
    pruneCups()
    local idx = cupIndexOf(part)
    if idx then
        table.remove(cups, idx)
    else
        if #cups >= g.MaxCups then
            notify("That's already " .. g.MaxCups .. " cups. Tap a cup again to remove it.")
            return
        end
        cups[#cups + 1] = part
        if not isOwnBrick(part) then
            notify("Heads up: that isn't one of your bricks, the paint tool may not recolor it.")
        end
    end
    rebuildSetupHL()
    if #cups >= g.MaxCups then
        askLockIn(g)
    else
        notify(string.format("Cups: %d/%d. Tap %d more with the extra cup tool.", #cups, g.MaxCups, g.MaxCups - #cups))
    end
end

function giveExtraCupTool()
    removeTool("extra")
    local tool = Instance.new("Tool")
    tool.Name = "extra cup"
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.ToolTip = "Tap a brick to add an extra cup (tap a cup again to remove it)"
    tool.Activated:Connect(function() toggleExtraCup(getTarget()) end)
    tool.Parent = LocalPlayer:WaitForChild("Backpack")
    tools.extra = tool
end

function hostGo()
    local g = Game
    if not (g and g.Alive and State == "ExtraCups") then return end
    if #cups < 3 then
        notify("You need at least 3 cups for this difficulty.")
        return
    end
    askLockIn(g)
end

function chooseDifficulty(g, key)
    if State ~= "Difficulty" or not isLive(g) then return end
    local d = DIFFS[key]
    if not d then return end
    State = "Preparing"
    g.Diff = key
    g.DiffCfg = d
    say(diffDesc(key))
    if not isLive(g) then return end

    if not d.Brutal then
        askLockIn(g)
        return
    end

    local lo = math.max(3, CONFIG.NightmareCupMin)
    local hi = math.min(6, math.max(lo, CONFIG.NightmareCupMax))
    g.MaxCups = math.random(lo, hi)
    g.BaseCups = {}
    for i, c in ipairs(cups) do g.BaseCups[i] = c end
    say(string.format(MSG.BrutalCups, g.MaxCups))
    if not isLive(g) then return end
    if #cups >= g.MaxCups then
        askLockIn(g)
        return
    end
    say(MSG.ExtraCupsWait)
    if not isLive(g) then return end
    State = "ExtraCups"
    rebuildSetupHL()
    giveExtraCupTool()
    notify(string.format("%s: %d cups this game, you have %d. Tap %d more bricks with the extra cup tool (or say /go to start with 3+ cups).",
        d.Name, g.MaxCups, #cups, g.MaxCups - #cups))
end

function newRound(g)
    g.Round = g.Round + 1
    g.Pick = {}
    g.Chooser = nil
    g.Turn = nil
    g.ShowSafe = false
    g.CheckUsed = false
    g.CheckList = nil
    g.SwapTarget = nil
    g.TargetPick = nil
    g.Removed = {}
    g.HostPicks = 1
    for _, seat in ipairs(g.Seats) do
        seat.Pick, seat.Pick2 = nil, nil
        seat.DoubleFist = false
        seat.Done = false
    end
    clearHL("pick")
    clearHL("safe")
    clearHL("swap")
    g.Curse = g.CursePending
    g.CursePending = false
    if g.PreRoles and #g.PreRoles ~= #cups then g.PreRoles = nil end
    g.Roles = g.PreRoles or buildRoles(g)
    g.PreRoles = nil
    g.Tox = g.Roles.tox or {}
    for i, cup in ipairs(cups) do
        if CONFIG.HideCupRoles then
            if not g.PaintedPink then paintHidden(cup) end
        else
            paintRole(cup, g.Roles[i])
        end
    end
    g.PaintedPink = false
    g.RoundActive = true
end

function checkCups()
    if #cups == 0 then return end
    local removed = pruneCups()
    if removed == 0 then return end
    local g = Game
    if not g then
        rebuildSetupHL()
        if State == "Setup" or State == "Ready" then
            State = (#cups >= minCups()) and "Ready" or "Setup"
        end
        notify(string.format("%d cup(s) got deleted and were removed. Cups: %d/%d.", removed, #cups, CONFIG.CupMax))
        return
    end
    notify(string.format("%d cup(s) got deleted. Cups left: %d.", removed, #cups))
    if State == "ExtraCups" then
        rebuildSetupHL()
        return
    end
    local need = minCups()
    if g.DiffCfg and g.DiffCfg.Brutal then need = math.max(need, 3) end
    if g.RoundActive or #cups < need then
        abortGame("A cup got deleted. Game stopped.")
        task.spawn(say, MSG.CupLost)
        return
    end
    if g.PreRoles then g.PreRoles = buildRoles(g) end
end

local function computeOrder(char)
    local order = {}
    for i = 1, #cups do order[i] = i end
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        table.sort(order, function(a, b)
            return hrp.CFrame:PointToObjectSpace(cups[a].Position).X
                < hrp.CFrame:PointToObjectSpace(cups[b].Position).X
        end)
    end
    return order
end

function isTouching(cup, char)
    if not (cup and cup.Parent and char) then return false end
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { char }
    local size = cup.Size + Vector3.new(1.2, 3, 1.2)
    local cf = cup.CFrame * CFrame.new(0, 1.5, 0)
    return #workspace:GetPartBoundsInBox(cf, size, params) > 0
end

function seatOf(g, player)
    if not g then return nil end
    for _, seat in ipairs(g.Seats) do
        if seat.Player == player then return seat end
    end
    return nil
end

local function picksStarted(g)
    for _, seat in ipairs(g.Seats) do
        if seat.Pick or seat.Done then return true end
    end
    return false
end

function tagged(g, seat, text)
    if #g.Seats > 1 then return seat.Name .. ": " .. text end
    return text
end

function charOf(g, who)
    if who == "host" then return LocalPlayer.Character end
    return g.Turn and g.Turn.Player.Character or nil
end

function beginTurn(g, who, seat)
    g.Turn = (who ~= "host") and seat or nil
    local char = charOf(g, who)
    g.Order = computeOrder(char)
    g.Baseline = {}
    if char then
        for i, cup in ipairs(cups) do
            if isTouching(cup, char) then g.Baseline[i] = true end
        end
    end
    g.Chooser = who
end

function takenBy(g, idx)
    if g.Removed[idx] then return true end
    if g.Pick.host == idx or g.Pick.host2 == idx then return true end
    for _, seat in ipairs(g.Seats) do
        if seat.Pick == idx or seat.Pick2 == idx then return true end
    end
    return false
end

function finishSeatPick(g, seat)
    seat.Done = true
    g.Chooser = nil
end

function submitChoice(who, idx)
    local g = Game
    if not (g and g.Alive and idx and cups[idx]) then return end
    if g.Chooser ~= who then return end
    local seat = g.Turn

    if who == "swap" then
        if g.Removed[idx] then return end
        g.SwapTarget = idx
        g.Chooser = nil
        return
    end

    if who == "target" then
        if g.Removed[idx] then return end
        g.TargetPick = idx
        g.Chooser = nil
        return
    end

    if takenBy(g, idx) then
        if who == "host" then notify("That cup is already taken - pick another one.") end
        return
    end

    if who == "player" then
        if not seat then return end
        if not seat.Pick then
            seat.Pick = idx
            removeTool("swap")
            clearHL("swap")
            addHL("pick", cups[idx], seat.Color)
            if not seat.DoubleFist then finishSeatPick(g, seat) end
        elseif seat.DoubleFist and not seat.Pick2 then
            seat.Pick2 = idx
            addHL("pick", cups[idx], seat.Color)
            finishSeatPick(g, seat)
        end
    else
        if not g.Pick.host then
            g.Pick.host = idx
            addHL("pick", cups[idx], Color3.fromRGB(80, 160, 255))
            if (g.HostPicks or 1) < 2 then g.Chooser = nil end
        elseif (g.HostPicks or 1) >= 2 and not g.Pick.host2 then
            g.Pick.host2 = idx
            addHL("pick", cups[idx], Color3.fromRGB(80, 160, 255))
            g.Chooser = nil
        end
    end
end

function choiceIndex(cmd)
    local n = #cups
    local mid = math.ceil(n / 2)
    local map = {
        ["1"] = 1, ["2"] = 2, ["3"] = 3, ["4"] = 4, ["5"] = 5, ["6"] = 6,
        one = 1, two = 2, three = 3, four = 4, five = 5, six = 6,
        left = 1, front = mid, middle = mid, center = mid, right = n,
    }
    local k = map[cmd]
    if k and k >= 1 and k <= n then return k end
    return nil
end

function swapRoles(g, a, b)
    g.Roles[a], g.Roles[b] = g.Roles[b], g.Roles[a]
    g.Tox[a], g.Tox[b] = g.Tox[b], g.Tox[a]
    refreshSafeHL(g)
    if not CONFIG.HideCupRoles then
        task.spawn(function()
            for i, cup in ipairs(cups) do paintRole(cup, g.Roles[i]) end
        end)
    end
end

-- /auto: if the player used Check (the most toxic cup shows red), the blessing swap moves that cup's toxicity
-- onto another cup so the red one is no longer the worst.
local function autoSwap(g, tool)
    local t0 = os.clock()
    while isLive(g) and tools.swap == tool and os.clock() - t0 < CONFIG.SwapWindow - 0.5 do
        if g.CheckUsed and g.CheckList and not picksStarted(g) then
            local safe = {}
            for i = 1, #cups do
                if g.Roles[i] ~= "toxic" and not g.Removed[i] then safe[#safe + 1] = i end
            end
            if #safe > 0 and #g.CheckList > 0 then
                swapRoles(g, g.CheckList[math.random(#g.CheckList)], safe[math.random(#safe)])
                removeTool("swap")
                clearHL("swap")
                notify("Auto: swapped the cups!")
            end
            return
        end
        task.wait(0.1)
    end
end

local function giveSwapTool(g)
    removeTool("swap")
    local sel = nil
    local tool = Instance.new("Tool")
    tool.Name = "swap"
    tool.RequiresHandle = false
    tool.CanBeDropped = false
    tool.ToolTip = "Tap one cup, then another, to swap them"
    tool.Activated:Connect(function()
        if not isLive(g) or picksStarted(g) then return end
        local idx = cupIndexOf(getTarget())
        if not idx then return end
        if not sel then
            sel = idx
            clearHL("swap")
            addHL("swap", cups[idx], Color3.fromRGB(255, 220, 60))
        elseif sel == idx then
            sel = nil
            clearHL("swap")
        else
            local a, b = sel, idx
            sel = nil
            clearHL("swap")
            removeTool("swap")
            swapRoles(g, a, b)
            notify("Swapped!")
        end
    end)
    tool.Parent = LocalPlayer:WaitForChild("Backpack")
    tools.swap = tool
    notify("Goddess blessing: you can swap two cups. Hurry!")
    task.delay(CONFIG.SwapWindow, function()
        if tools.swap == tool then
            removeTool("swap")
            clearHL("swap")
        end
    end)
    if Auto.On then task.spawn(autoSwap, g, tool) end
end

function startAbilities(g)
    if not g.Hit50 or picksStarted(g) then return end
    if math.random() < CONFIG.SeeSafeChance then
        g.ShowSafe = true
        refreshSafeHL(g)
        notify("Goddess blessing: the safe cup is glowing green for you.")
    end
    if math.random() < CONFIG.SwapChance then giveSwapTool(g) end
end

function sleepLive(g, t)
    local t0 = os.clock()
    while os.clock() - t0 < t do
        if not isLive(g) then return false end
        task.wait(0.1)
    end
    return isLive(g)
end

local function autoPickHost(g)
    task.wait(CONFIG.AutoDelayMin + math.random() * math.max(0, CONFIG.AutoDelayMax - CONFIG.AutoDelayMin))
    local needs = (not g.Pick.host) or ((g.HostPicks or 1) >= 2 and not g.Pick.host2)
    if not (isLive(g) and Auto.On and g.Chooser == "host" and needs) then return end
    local free, safe = {}, {}
    local lowI, low = nil, math.huge
    local sees = CONFIG.AutoUsesBlessing and (g.ShowSafe or not CONFIG.HideCupRoles)
    for i = 1, #cups do
        if not takenBy(g, i) then
            free[#free + 1] = i
            if sees then
                if isHarmless(g.Roles[i]) then
                    safe[#safe + 1] = i
                elseif g.Roles[i] == "toxic" and (g.Tox[i] or 0) < low then
                    low, lowI = g.Tox[i] or 0, i
                end
            end
        end
    end
    local pool = (#safe > 0) and safe or (lowI and { lowI } or free)
    if #pool == 0 then return end
    submitChoice("host", pool[math.random(#pool)])
end

function awaitPick(g, who)
    local autoBusy = false
    while isLive(g) do
        if who == "host" then
            if g.Pick.host and ((g.HostPicks or 1) < 2 or g.Pick.host2) then break end
        elseif g.Pick[who] then
            break
        end
        if who == "host" and Auto.On and not autoBusy and g.Chooser == "host" then
            autoBusy = true
            task.spawn(function()
                pcall(autoPickHost, g)
                autoBusy = false
            end)
        end
        task.wait(0.05)
    end
    return isLive(g)
end

function setAuto(arg)
    local a = string.lower(tostring(arg or ""))
    if a == "on" then
        Auto.On = true
    elseif a == "off" then
        Auto.On = false
    else
        Auto.On = not Auto.On
    end
    if Auto.On then
        notify("Auto mode ON: the script picks Femme's cups for you. Say /auto again to turn it off.")
    else
        notify("Auto mode OFF: you pick your own cups.")
    end
end

function awaitSeatTurn(g, seat)
    local prompted = false
    while isLive(g) and not seat.Done do
        if seat.DoubleFist and seat.Pick and not seat.Pick2 and not prompted then
            prompted = true
            say(tagged(g, seat, MSG.ChooseAnother))
        end
        task.wait(0.05)
    end
    return isLive(g)
end

function revealCup(idx, role)
    local cup = idx and cups[idx]
    if not cup or role == "safe" then return end
    task.spawn(function()
        local flash
        if role == "toxic" then
            paint(cup, COLORS.Purple, PAINT.Toxic)
            flash = CONFIG.FlashTime
        elseif role == "anti" then
            paint(cup, COLORS.Green, PAINT.Neon)
            flash = CONFIG.FlashTime
        elseif role == "card" then
            paint(cup, COLORS.Orange, PAINT.Neon)
            flash = CONFIG.OrangeFlashTime
        elseif role == "trick" then
            paint(cup, COLORS.Black, PAINT.Neon)
            flash = CONFIG.FlashTime
        else
            return
        end
        task.wait(flash)
        paintResting(cup, role)
    end)
end

end -- DGR scope: DIFFICULTY
------------------------------------------------------------------------ CARDS
local cardNames, giveRandomCard, handText, playCard
do -- DGR scope: CARDS
function giveRandomCard(seat)
    local total = 0
    for _, id in ipairs(CARD_ORDER) do total = total + CARDS[id].Weight end
    if total > 0 then
        local r = math.random() * total
        for _, id in ipairs(CARD_ORDER) do
            local w = CARDS[id].Weight
            if w > 0 then
                r = r - w
                if r <= 0 then
                    seat.Hand[id] = seat.Hand[id] + 1
                    return id
                end
            end
        end
    end
    seat.Hand.check = seat.Hand.check + 1
    return "check"
end

function handText(seat)
    local parts, total = {}, 0
    for _, id in ipairs(CARD_ORDER) do
        local n = seat.Hand[id]
        if n > 0 then
            parts[#parts + 1] = CARDS[id].Name .. " x" .. n
            total = total + n
        end
    end
    if total == 0 then return MSG.NoCards end
    return string.format(MSG.Hand, total, table.concat(parts, ", "))
end

function cardNames()
    local names = {}
    for _, id in ipairs(CARD_ORDER) do names[#names + 1] = CARDS[id].Name end
    return table.concat(names, ", ")
end

local function mostToxicIdx(g)
    local best, bi = -1, nil
    for i = 1, #cups do
        if g.Roles[i] == "toxic" and not g.Removed[i] and (g.Tox[i] or 0) > best then
            best, bi = g.Tox[i] or 0, i
        end
    end
    return bi
end

-- the number a player says for a cup (1/2/3...), as seen from their turn
local function cupNumber(g, idx)
    for k, i in ipairs(g.Order) do
        if i == idx then return k end
    end
    return idx
end

-- Swap! card: Femme is blindfolded, the player touches a cup and it becomes the most toxic cup
-- (it flashes red), then Femme is unblinded and picks.
local function runSwap(g, seat)
    seat.Hand.swap = seat.Hand.swap - 1

    if g.CheckUsed then
        g.CheckUsed = false
        for _, ci in ipairs(g.CheckList or {}) do
            if cups[ci] then paintResting(cups[ci], g.Roles[ci]) end
        end
        g.CheckList = nil
    end

    setBlind(true)
    say(MSG.SwapUsed)
    beginTurn(g, "swap", seat)
    say(MSG.TouchToxify)

    local t0 = os.clock()
    while isLive(g) and not g.SwapTarget and os.clock() - t0 < CONFIG.SwapTimeout do
        task.wait(0.05)
    end
    if not isLive(g) then
        setBlind(false)
        return
    end

    local target = g.SwapTarget
    g.SwapTarget = nil
    g.Chooser = nil

    if target then
        local from = mostToxicIdx(g)
        if from and from ~= target then swapRoles(g, from, target) end
        paint(cups[target], COLORS.Red, PAINT.Toxic)
        task.wait(CONFIG.SwapRedTime)
        paintResting(cups[target], g.Roles[target])
        if not CONFIG.HideCupRoles then
            for i, cup in ipairs(cups) do paintRole(cup, g.Roles[i]) end
        end
        refreshSafeHL(g)
    else
        seat.Hand.swap = seat.Hand.swap + 1
        say("Swap! timed out. The card is back in your hand.")
    end

    setBlind(false)
    if not isLive(g) then return end

    if target then
        notify("The cups are shuffled. Pick the SAFE cup!")
        if CONFIG.SwapSkipsPick then
            finishSeatPick(g, seat)
            return
        end
    end
    beginTurn(g, "player", seat)
end

-- Demon's Blessing / Breakthrough: the player names a cup (say its number or touch it), then keeps playing their turn.
local function runTargetCard(g, seat, id)
    if id == "breakthrough" and availableCups(g) - 1 < picksNeeded(g) then
        say(string.format("Breakthrough needs %d free cups.", picksNeeded(g) + 1))
        return
    end
    seat.Hand[id] = seat.Hand[id] - 1
    g.TargetPick = nil
    beginTurn(g, "target", seat)
    say(tagged(g, seat, (id == "demon") and MSG.DemonAsk or MSG.BreakAsk))

    local t0 = os.clock()
    while isLive(g) and not g.TargetPick and os.clock() - t0 < CONFIG.TargetTimeout do
        task.wait(0.05)
    end
    if not isLive(g) then return end

    local target = g.TargetPick
    g.TargetPick = nil
    g.Chooser = nil
    if not target then
        seat.Hand[id] = seat.Hand[id] + 1
        say(tagged(g, seat, MSG.TargetTimeout))
        beginTurn(g, "player", seat)
        return
    end

    local num = cupNumber(g, target)
    if id == "demon" then
        if g.Roles[target] == "toxic" then
            g.Tox[target] = g.Tox[target] * math.random(CONFIG.DemonMin, CONFIG.DemonMax)
        end
        say(tagged(g, seat, string.format(MSG.DemonUsed, num)))
    else
        g.Removed[target] = true
        task.spawn(function() paint(cups[target], COLORS.Blue, PAINT.Glass) end)
        refreshSafeHL(g)
        say(tagged(g, seat, string.format(MSG.BreakUsed, num)))
    end
    beginTurn(g, "player", seat)
end

function playCard(g, seat, id)
    local def = CARDS[id]
    if State ~= "Playing" or not isLive(g) then return end
    if (seat.Hand[id] or 0) <= 0 then
        say(tagged(g, seat, "You don't have the " .. def.Name .. " card. Check /hand"))
        return
    end

    local locks = (id ~= "cooloff")
    if locks then
        if g.CardBusy then
            say("One moment - another card is still being played.")
            return
        end
        g.CardBusy = true
    end

    local ok, err = pcall(function()
        if id == "cooloff" then
            if seat.P <= 0 then
                say(tagged(g, seat, "Your meter is already at 0%."))
                return
            end
            seat.Hand.cooloff = seat.Hand.cooloff - 1
            seat.P = math.max(0, seat.P - CONFIG.CoolOffAmount)
            seat.SetBar(seat.P)
            say(tagged(g, seat, string.format(MSG.CoolUsed, CONFIG.CoolOffAmount, seat.P)))
            return
        end

        if g.Chooser ~= "player" or g.Turn ~= seat or seat.Done or seat.Pick then
            say("Play that card on your turn, before you pick a cup.")
            return
        end

        if id == "check" then
            if g.CheckUsed then
                say("Every toxic cup is already revealed.")
                return
            end
            local list = {}
            for i = 1, #cups do
                if g.Roles[i] == "toxic" and not g.Removed[i] then list[#list + 1] = i end
            end
            if #list == 0 then
                say("There is no toxic cup to reveal.")
                return
            end
            seat.Hand.check = seat.Hand.check - 1
            g.CheckUsed = true
            g.CheckList = list
            say(tagged(g, seat, MSG.CheckUsed))
            for _, ci in ipairs(list) do paint(cups[ci], COLORS.Red, PAINT.Toxic) end
        elseif id == "doublefist" then
            if seat.DoubleFist then
                say("Double-fist is already active.")
                return
            end
            local needed = picksNeeded(g) + 1
            if availableCups(g) < needed then
                say(string.format("Double-fist needs %d free cups.", needed))
                return
            end
            seat.Hand.doublefist = seat.Hand.doublefist - 1
            seat.DoubleFist = true
            say(tagged(g, seat, MSG.DoubleUsed))
        elseif id == "swap" then
            runSwap(g, seat)
        elseif id == "demon" or id == "breakthrough" then
            runTargetCard(g, seat, id)
        elseif id == "bell" then
            if (g.HostPicks or 1) >= 2 then
                say("Femme is already confused this round.")
                return
            end
            local needed = picksNeeded(g) + 1
            if availableCups(g) < needed then
                say(string.format("Bell of Confusion needs %d free cups.", needed))
                return
            end
            seat.Hand.bell = seat.Hand.bell - 1
            -- 10% when Femme is sober, more as her meter climbs
            local chance = CONFIG.BellMinChance + (CONFIG.BellMaxChance - CONFIG.BellMinChance) * math.clamp(hPct(g) / 100, 0, 1)
            if math.random() < chance then
                g.HostPicks = 2
                say(tagged(g, seat, MSG.BellWorked))
            else
                say(tagged(g, seat, MSG.BellFailed))
            end
        end
    end)

    if locks then g.CardBusy = false end
    if not ok then warn("[DGR] card error: " .. tostring(err)) end
end

end -- DGR scope: CARDS
------------------------------------------------------------------------ STORE + TOILET CHECK
local awayTick, buyCard, shopTick
do -- DGR scope: STORE + TOILET CHECK
-- The store: when a player touches the store block (set with the soul-house tool) Femme teleports there and sells
-- cards. The stock is new every visit. When the player walks away Femme teleports back to where she was.
local function shopStock()
    local stock = {}
    for _, id in ipairs(SHOP_ORDER) do
        if math.random() < CONFIG.ShopStockChance then stock[#stock + 1] = id end
    end
    if #stock == 0 then stock[1] = SHOP_ORDER[math.random(#SHOP_ORDER)] end
    return stock
end

local function shopLines(stock)
    local parts = {}
    for _, id in ipairs(stock) do
        parts[#parts + 1] = string.format("%s (%d%%)", CARDS[id].Name, CARDS[id].Price)
    end
    return table.concat(parts, ", ")
end

local function openShop(g, seat)
    if Shop.active or not Shop.part or not cupAlive(Shop.part) then return end
    Shop.active = seat
    Shop.stock = shopStock()
    for _, s2 in ipairs(g.Seats) do s2.Away = false end

    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
        Shop.home = hrp.CFrame -- exactly where Femme was
        local p = Shop.part
        local pos = p.Position + Vector3.new(0, p.Size.Y / 2 + 3.2, 0)
        local ph = seat.Player.Character and seat.Player.Character:FindFirstChild("HumanoidRootPart")
        local look = ph and Vector3.new(ph.Position.X, pos.Y, ph.Position.Z) or (pos + Vector3.new(0, 0, -1))
        if (look - pos).Magnitude < 0.1 then look = pos + Vector3.new(0, 0, -1) end
        hrp.CFrame = CFrame.lookAt(pos, look)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end

    local list = shopLines(Shop.stock)
    if #MSG.ShopWelcome + 1 + #list <= 190 then
        say(MSG.ShopWelcome .. " " .. list)
    else
        say(MSG.ShopWelcome)
        say(list)
    end
end

closeShop = function()
    if not Shop.active then return end
    Shop.active = nil
    Shop.closedAt = os.clock()
    Shop.graceUntil = os.clock() + 8
    Shop.stock = {}
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp and Shop.home then
        hrp.CFrame = Shop.home
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    Shop.home = nil
end

function buyCard(g, seat, id)
    if Shop.active ~= seat then
        say(tagged(g, seat, MSG.ShopClosed))
        return
    end
    local at
    for i, sid in ipairs(Shop.stock) do
        if sid == id then at = i end
    end
    if not at then
        say(tagged(g, seat, MSG.ShopNotSold))
        return
    end
    local def = CARDS[id]
    if seat.P + def.Price >= seatMax(seat) - 1 then
        say(tagged(g, seat, string.format(MSG.ShopTooMuch, seat.P + def.Price)))
        return
    end
    table.remove(Shop.stock, at)
    seat.P = seat.P + def.Price
    seat.SetBar(seat.P)
    seat.Hand[id] = seat.Hand[id] + 1
    say(tagged(g, seat, string.format(MSG.ShopBought, def.Name, def.Price, seat.P, def.Cmd or id)))
end

function shopTick(g)
    if Shop.part and not cupAlive(Shop.part) then
        Shop.part = nil
        clearHL("shop")
        closeShop()
        notify("The store brick is gone. Set a new one with the soul-house tool.")
        return
    end
    if not Shop.part then return end
    if Shop.active then
        local char = Shop.active.Player.Character
        local phrp = char and char:FindFirstChild("HumanoidRootPart")
        if not phrp then
            closeShop()
            return
        end
        local p = Shop.part
        local reach = math.max(p.Size.X, p.Size.Y, p.Size.Z) / 2 + CONFIG.ShopLeaveDistance
        if (phrp.Position - p.Position).Magnitude > reach then closeShop() end
        return
    end
    if os.clock() - Shop.closedAt < CONFIG.ShopCooldown then return end
    for _, seat in ipairs(g.Seats) do
        local char = seat.Player.Character
        if char and isTouching(Shop.part, char) then
            task.spawn(openShop, g, seat)
            return
        end
    end
end

-- "going to the toilet?" when a player walks away from Femme
function awayTick(g)
    if Shop.active or os.clock() < Shop.graceUntil then return end
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local now = os.clock()
    for _, seat in ipairs(g.Seats) do
        local char = seat.Player.Character
        local phrp = char and char:FindFirstChild("HumanoidRootPart")
        if phrp then
            local dist = (phrp.Position - hrp.Position).Magnitude
            if seat.Away then
                if dist < CONFIG.AwayBack then seat.Away = false end
            elseif dist > CONFIG.AwayDistance and now - seat.AwayAt > CONFIG.AwayCooldown then
                seat.Away = true
                seat.AwayAt = now
                task.spawn(say, tagged(g, seat, MSG.Toilet))
            end
        end
    end
end

end -- DGR scope: STORE + TOILET CHECK
------------------------------------------------------------------------ ROUND RESOLUTION
local deleteEffect, runGame
do -- DGR scope: ROUND RESOLUTION
-- what a toxic cup adds to a meter: the cup's own toxicity x the difficulty's multiplier (+ the black cup's trick)
-- The red neon "99" built above Femme when she reaches 99%: the Build tool in detailed mode places the bricks, the Paint
-- tool makes them neon red and the Delete tool removes them again.
local effectBricks = {}
local effectBusy = false
local NINE = { "111", "101", "111", "001", "111" }

local function toolEvent(name)
    local function from(tool)
        local sc = tool and tool:FindFirstChild("Script")
        return sc and sc:FindFirstChild("Event")
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    return from(LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(name)) or from(bp and bp:FindFirstChild(name))
end

function deleteEffect()
    local list = effectBricks
    effectBricks = {}
    if #list == 0 then return end
    local ev = toolEvent(CONFIG.DeleteTool)
    if not ev then
        notify("The 99 stays up: couldn't find your " .. CONFIG.DeleteTool .. " tool. Delete the red bricks by hand.")
        return
    end
    for _, part in ipairs(list) do
        if part.Parent then
            pcall(function() ev:FireServer(part) end)
            task.wait(CONFIG.PaintGap)
        end
    end
end

local function femme99Effect(g)
    if not CONFIG.EffectEnabled or effectBusy then return end
    local buildEv = toolEvent("Build")
    local root = workspace:FindFirstChild("Bricks")
    local folder = root and root:FindFirstChild(LocalPlayer.Name)
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not (buildEv and folder and hrp) then
        notify("99 effect skipped: couldn't find your Build tool or your bricks folder.")
        return
    end
    effectBusy = true
    local made = {}
    local conn = folder.ChildAdded:Connect(function(c)
        if c:IsA("BasePart") then made[#made + 1] = c end
    end)
    pcall(function()
        -- the number faces the player: it runs along the world axis closest to the player's right-hand side
        local seat = g.Seats[1]
        local ph = seat.Player.Character and seat.Player.Character:FindFirstChild("HumanoidRootPart")
        local toPlayer = ph and (ph.Position - hrp.Position) or Vector3.new(0, 0, 1)
        toPlayer = Vector3.new(toPlayer.X, 0, toPlayer.Z)
        if toPlayer.Magnitude < 0.1 then toPlayer = Vector3.new(0, 0, 1) end
        local right = (-toPlayer.Unit):Cross(Vector3.yAxis)
        local dir
        if math.abs(right.X) >= math.abs(right.Z) then
            dir = Vector3.new(right.X >= 0 and 1 or -1, 0, 0)
        else
            dir = Vector3.new(0, 0, right.Z >= 0 and 1 or -1)
        end

        -- "99" as pixels: 7 columns (3 + gap + 3) x 5 rows
        local pixels = {}
        for d = 0, 1 do
            for r = 1, 5 do
                for c = 1, 3 do
                    if string.sub(NINE[r], c, c) == "1" then
                        pixels[#pixels + 1] = { col = d * 4 + (c - 1), row = r - 1 }
                    end
                end
            end
        end
        local origin = hrp.Position + Vector3.new(0, CONFIG.EffectHeight, 0)

        -- first brick: learn how big a detailed brick is and where the game really puts it, then lay out the rest
        local first = pixels[1]
        local guess = origin + dir * (first.col - 3) + Vector3.new(0, 2 - first.row, 0)
        buildEv:FireServer(workspace.Terrain, Enum.NormalId.Top, guess, "detailed")
        local t0 = os.clock()
        while #made < 1 and os.clock() - t0 < 2 do task.wait(0.05) end
        local b0 = made[1]
        if not b0 then
            notify("99 effect: the game didn't place a brick up there.")
            return
        end
        local cellH = (math.abs(dir.X) > 0) and b0.Size.X or b0.Size.Z
        local cellV = b0.Size.Y
        local shift = b0.Position - guess
        for i = 2, #pixels do
            local p = pixels[i]
            local center = b0.Position + dir * ((p.col - first.col) * cellH) + Vector3.new(0, (first.row - p.row) * cellV, 0)
            buildEv:FireServer(workspace.Terrain, Enum.NormalId.Top, center - shift, "detailed")
            task.wait(CONFIG.PaintGap + 0.03)
        end
        local t1 = os.clock()
        while #made < #pixels and os.clock() - t1 < 2 do task.wait(0.05) end
        for _, part in ipairs(made) do effectBricks[#effectBricks + 1] = part end
        for _, part in ipairs(made) do
            pcall(paint, part, COLORS.Red, PAINT.Neon)
        end
        task.wait(CONFIG.EffectHold)
    end)
    conn:Disconnect()
    for _, part in ipairs(made) do
        local known = false
        for _, e in ipairs(effectBricks) do
            if e == part then known = true end
        end
        if not known then effectBricks[#effectBricks + 1] = part end
    end
    deleteEffect()
    effectBusy = false
end

-- what a toxic cup adds to a meter: the cup's own toxicity x the difficulty's multiplier (+ the black cup's trick)
local function gainFor(g, who, idx)
    local d = g.DiffCfg
    local mult = (who == "host") and d.HostMult or d.PlayerMult
    local base = g.Tox[idx] or 0
    local v = math.floor(base * (mult or 1) + 0.5)
    if base > 0 and v < 1 then v = 1 end
    if g.Curse then v = v + CONFIG.BlackCupBonus end
    return v
end

-- Casual / Hard / Difficult: once per game a drink that would take the player to (max - 1)% goes to Femme instead
local function passAllowed(g, seat)
    if not g.DiffCfg.Pass then return false end
    return CONFIG.PassMaxUses <= 0 or seat.PassUsed < CONFIG.PassMaxUses
end

local function femmeDrinks(g, amount)
    g.H = g.H + amount
    g.SetHost(g.H)
    if hPct(g) >= CONFIG.Milestone2 then
        local r = MSG.Femme50Reactions[math.random(#MSG.Femme50Reactions)]
        if g.H < femmeMax(g) then femmeDo(r.Do) end
        say(r.Say)
    else
        say(MSG.Blehh[math.random(#MSG.Blehh)])
    end
    say(string.format(MSG.FemmeMeter, g.H))
end

-- every drink earns xp (1 xp per % of toxicity x the difficulty's multiplier) and coins (1, +1 per CoinStep%)
local function earn(g, seat, amount)
    amount = math.abs(amount)
    local before = seatLevel(seat)
    seat.XPGain = seat.XPGain + math.floor(amount * (g.DiffCfg.XPMult or 1) + 0.5)
    seat.CoinGain = seat.CoinGain + 1 + math.floor(amount / CONFIG.CoinStep)
    refreshXPBar(seat)
    local after = seatLevel(seat)
    if after > before then
        seat.SetBar(seat.P)
        task.spawn(say, tagged(g, seat, string.format(MSG.LevelUp, after, seatMax(seat))))
    end
end

local function restoreRemoved(g)
    for idx in pairs(g.Removed) do
        local cup = cups[idx]
        local role = g.Roles[idx]
        if cup then task.spawn(function() paintResting(cup, role) end) end
    end
    g.Removed = {}
end

-- returns true when the game is over
local function resolveRound(g)
    for _, seat in ipairs(g.Seats) do
        if seat.Pick then revealCup(seat.Pick, g.Roles[seat.Pick]) end
        if seat.Pick2 then revealCup(seat.Pick2, g.Roles[seat.Pick2]) end
    end
    local hostPicks = {}
    if g.Pick.host then hostPicks[#hostPicks + 1] = g.Pick.host end
    if g.Pick.host2 then hostPicks[#hostPicks + 1] = g.Pick.host2 end
    for _, hi in ipairs(hostPicks) do revealCup(hi, g.Roles[hi]) end

    if g.CheckUsed and g.CheckList then
        local list = g.CheckList
        task.spawn(function()
            task.wait(CONFIG.FlashTime + 0.5)
            for _, ci in ipairs(list) do
                if cups[ci] then paintResting(cups[ci], g.Roles[ci]) end
            end
        end)
    end

    for _, seat in ipairs(g.Seats) do
        local picks = {}
        if seat.Pick then picks[#picks + 1] = seat.Pick end
        if seat.Pick2 then picks[#picks + 1] = seat.Pick2 end
        local spoke = false
        for _, idx in ipairs(picks) do
            local role = g.Roles[idx]
            if role == "toxic" then
                spoke = true
                local gain = gainFor(g, "player", idx)
                if passAllowed(g, seat) and seat.P + gain >= seatMax(seat) - CONFIG.PassOffset then
                    -- 99%: the drink lands, Femme panics and it is handed to her instead (once per game)
                    seat.PassUsed = seat.PassUsed + 1
                    local before = seat.P
                    seat.P = seat.P + gain
                    seat.SetBar(seat.P)
                    say(tagged(g, seat, MSG.PassWait))
                    seat.P = before
                    seat.SetBar(seat.P)
                    femmeDrinks(g, gainFor(g, "host", idx))
                else
                    seat.P = seat.P + gain
                    seat.SetBar(seat.P)
                    say(tagged(g, seat, string.format(MSG.Intoxicated, gain, seat.P)))
                end
                earn(g, seat, gain)
            elseif role == "anti" then
                spoke = true
                local drop = g.Tox[idx] or CONFIG.AntiDrop
                seat.P = seat.P - drop
                seat.SetBar(seat.P)
                say(tagged(g, seat, string.format(MSG.Refreshed, drop, seat.P)))
                earn(g, seat, drop)
            elseif role == "card" then
                spoke = true
                giveRandomCard(seat)
                say(tagged(g, seat, MSG.EarnedCard))
                earn(g, seat, 0)
            elseif role == "trick" then
                spoke = true
                g.CursePending = true
                say(string.format(MSG.BlackPicked, CONFIG.BlackCupBonus))
                earn(g, seat, 0)
            else
                earn(g, seat, 0)
            end
            if not isLive(g) then return true end
        end
        if #picks > 0 and not spoke then say(tagged(g, seat, MSG.PlayerSafe)) end
        if not isLive(g) then return true end
    end

    for _, hi in ipairs(hostPicks) do
        local hRole = g.Roles[hi]
        if hRole == "toxic" then
            femmeDrinks(g, gainFor(g, "host", hi))
        elseif hRole == "anti" then
            g.H = g.H - (g.Tox[hi] or CONFIG.AntiDrop)
            g.SetHost(g.H)
        elseif hRole == "trick" then
            g.CursePending = true
            say(string.format(MSG.BlackPicked, CONFIG.BlackCupBonus))
        end
        if not isLive(g) then return true end
    end

    for _, seat in ipairs(g.Seats) do seat.RoundsPlayed = seat.RoundsPlayed + 1 end

    if not g.Effect99 and g.H >= femmeMax(g) * 0.99 then
        g.Effect99 = true
        task.spawn(femme99Effect, g)
    end

    if not g.Hit30 and hPct(g) >= CONFIG.Milestone1 then
        g.Hit30 = true
        task.spawn(playEmote, EMOTES.Excited, 3)
        say(MSG.Femme30)
        if g.DiffCfg.Brutal then say(MSG.SafeDoubled) end
    end
    if not g.Hit50 and hPct(g) >= CONFIG.Milestone2 then
        g.Hit50 = true
        say(MSG.Femme50)
        if g.DiffCfg.Brutal then say(MSG.SafeBoost) end
    end
    if not isLive(g) then return true end

    local pLost, hLost = false, g.H >= femmeMax(g)
    local loser = g.Seats[1]
    for _, seat in ipairs(g.Seats) do
        if seat.P >= seatMax(seat) then
            pLost = true
            loser = seat
        end
    end
    if not (pLost or hLost) then
        restoreRemoved(g)
        return false
    end

    local won = hLost and not pLost
    local winCoins = CONFIG.WinCoins * (g.DiffCfg.Rank or 1)
    if won then
        for _, seat in ipairs(g.Seats) do seat.CoinGain = seat.CoinGain + winCoins end
    end
    for _, seat in ipairs(g.Seats) do
        pcall(recordResult, seat.Player, g.H, won)
    end

    if pLost and hLost then
        say(MSG.Draw)
    elseif hLost then
        task.spawn(ragdollAndFall)
        say(MSG.HostLose)
    elseif hPct(g) >= 90 then
        task.spawn(headpat, loser.Player)
        say(MSG.Lose90)
    elseif hPct(g) >= 50 then
        task.spawn(playEmote, EMOTES.Excited, 3)
        say(MSG.Lose50)
    else
        say(MSG.Lose30)
    end
    if won then say(string.format(MSG.WinCoins, winCoins)) end
    endGame(g)
    return true
end

local function chooseLine(g, seat)
    if #g.Seats > 1 then return seat.Name .. ", " .. MSG.Choose end
    return MSG.Choose
end

local function shuffleAndConfirm(g)
    g.ShuffleCount = (g.ShuffleCount or 0) + 1
    local line = MSG.Reshuffle
    if CONFIG.ShufflesPerCard > 0 and g.ShuffleCount % CONFIG.ShufflesPerCard == 0 then
        -- the free card rides along with the reshuffle message (one message instead of two)
        local parts = {}
        for _, seat in ipairs(g.Seats) do
            local id = giveRandomCard(seat)
            parts[#parts + 1] = string.format(MSG.CardEarned, (#g.Seats > 1) and seat.Name or "You", CARDS[id].Name)
        end
        line = line .. " | " .. table.concat(parts, " ")
    end
    say(line)
    shuffleLights(g)
    if not isLive(g) then return false end
    while true do
        g.PreRoles = buildRoles(g)
        g.LockedIn, g.ChangeReq = false, false
        say(MSG.LockPrompt)
        if not isLive(g) then return false end
        g.Confirming = true
        local t0 = os.clock()
        while isLive(g) and not g.LockedIn and not g.ChangeReq do
            if CONFIG.ConfirmTimeout > 0 and os.clock() - t0 > CONFIG.ConfirmTimeout then
                g.LockedIn = true
                say(MSG.ConfirmTimeout)
            end
            task.wait(0.1)
        end
        g.Confirming = false
        if not isLive(g) then return false end
        if g.LockedIn then return true end
        say(MSG.Reshuffle)
        shuffleLights(g)
        if not isLive(g) then return false end
        say(MSG.Finished)
    end
end

function runGame(g)
    local firstRound = true
    while isLive(g) do
        if not firstRound then
            if not sleepLive(g, CONFIG.ShuffleDelay) then return end
            if not shuffleAndConfirm(g) then return end
        end
        firstRound = false

        newRound(g)
        if not isLive(g) then return end

        for i, seat in ipairs(g.Seats) do
            beginTurn(g, "player", seat)
            say(chooseLine(g, seat))
            if i == 1 then startAbilities(g) end
            if not awaitSeatTurn(g, seat) then return end
        end

        beginTurn(g, "host")
        if not Auto.On then
            if (g.HostPicks or 1) >= 2 then
                notify("Bell of Confusion! Pick TWO cups: say two cup numbers or touch two cups.")
            else
                notify("Your turn: say a cup number (1, 2, 3...), left/front/right, or touch a cup.")
            end
        end
        if not awaitPick(g, "host") then return end

        local over = resolveRound(g)
        g.RoundActive = false
        pcall(saveProgress, g)
        if over then return end
    end
end

end -- DGR scope: ROUND RESOLUTION
------------------------------------------------------------------------ LOBBY FLOW
local handleChat
do -- DGR scope: LOBBY FLOW
local function startHosting(arg)
    if Game then
        notify("A game is running. Say /stop first.")
        return
    end
    if string.lower(tostring(arg or "")) == "reset" then
        for i = #cups, 1, -1 do cups[i] = nil end
    end
    pruneCups()
    giveCupTool()
    giveSetupTools()
    State = (#cups >= minCups()) and "Ready" or "Setup"
    rebuildSetupHL()
    notify(string.format("Tools added: cup, soul-house (store), meter, player meter, xp. Cups: %d/%d. /host reset clears the cups.",
        #cups, CONFIG.CupMax))
end

local function sendWelcome()
    for _, line in ipairs(MSG.Welcome) do say(line) end
    say(MSG.HowTo)
end

local function startLobby(player)
    removeTool("cup")
    clearHL("setup")
    Game = newGame(player)
    if Mode.TwoVOne then
        State = "Waiting"
        say(MSG.WaitSecond)
    else
        State = "Lobby"
        sendWelcome()
    end
end

local function joinSecond(g, player)
    if State ~= "Waiting" or #g.Seats >= 2 or seatOf(g, player) then return end
    State = "Lobby"
    g.Seats[2] = newSeat(player, 2)
    sendWelcome()
end

local rulesBusy = false
local rulesSeen = {}

local function pageLines(n)
    local p = MSG.RulePages[n]
    local out = {}
    for i, line in ipairs(p.Lines) do
        if i == 1 then
            out[#out + 1] = string.format("%s (%d/%d): %s", p.Title, n, #MSG.RulePages, line)
        else
            out[#out + 1] = line
        end
    end
    return out
end

local function sendRulesPage(player, page)
    if rulesBusy then return end
    local total = #MSG.RulePages
    if page < 1 or page > total then
        say(string.format("There are %d pages. Use /page 1 to /page %d.", total, total))
        return
    end
    rulesBusy = true
    rulesSeen[player.UserId] = page
    for _, line in ipairs(pageLines(page)) do say(line) end
    if page < total then
        say(string.format(MSG.RulesMore, page + 1))
    else
        say(MSG.RulesEnd)
    end
    rulesBusy = false
end

local function sendAllRules(player)
    if rulesBusy then return end
    rulesBusy = true
    rulesSeen[player.UserId] = #MSG.RulePages
    for n = 1, #MSG.RulePages do
        for _, line in ipairs(pageLines(n)) do say(line) end
    end
    say(MSG.RulesEnd)
    rulesBusy = false
end

local lastCmd = {}
local function cooledDown(word)
    local now = os.clock()
    if lastCmd[word] and now - lastCmd[word] < CONFIG.CmdCooldown then return false end
    lastCmd[word] = now
    return true
end

local function setTwoVOne(arg)
    if Game then
        notify("Finish or /stop the current game first, then switch the mode.")
        return
    end
    local a = string.lower(tostring(arg or ""))
    if a == "on" then
        Mode.TwoVOne = true
    elseif a == "off" then
        Mode.TwoVOne = false
    else
        Mode.TwoVOne = not Mode.TwoVOne
    end
    if State == "Setup" or State == "Ready" then
        State = (#cups >= minCups()) and "Ready" or "Setup"
    end
    syncMeterTools()
    if Mode.TwoVOne then
        notify("2v1 mode ON: needs 3+ cups. Two players say /play to drink with Femme.")
    else
        notify("2v1 mode OFF: back to one player vs Femme.")
    end
end

local function meterLine(g)
    local parts = { string.format("Femme: %d%%", g.H) }
    for _, seat in ipairs(g.Seats) do
        parts[#parts + 1] = string.format("%s: %d%%", seat.Name, seat.P)
    end
    return string.format(MSG.Meters, table.concat(parts, " | "))
end

local function handleShared(word, arg, player)
    local g = Game
    if word == "meters" then
        if g and cooledDown("meters") then say(meterLine(g)) end
        return true
    elseif word == "hand" then
        if g and cooledDown("hand") then
            local mine = seatOf(g, player)
            if mine then
                say(tagged(g, mine, handText(mine)))
            else
                for _, seat in ipairs(g.Seats) do
                    if #g.Seats > 1 then
                        say(seat.Name .. " - " .. handText(seat))
                    else
                        say(handText(seat))
                    end
                end
            end
        end
        return true
    elseif word == "level" or word == "stats" then
        if cooledDown("level") then
            local function line(seat)
                local lv, into, need = levelInfo(seatXP(seat))
                local text = string.format(MSG.LevelInfo, lv, into, need, seat.BaseCoins + seat.CoinGain, seatMax(seat))
                return (#g.Seats > 1) and (seat.Name .. ": " .. text) or text
            end
            local mine = g and seatOf(g, player)
            if mine then
                say(line(mine))
            elseif g and player == LocalPlayer then
                for _, seat in ipairs(g.Seats) do say(line(seat)) end
            else
                local p = progressOf(player)
                local lv, into, need = levelInfo(p.xp)
                say(string.format(MSG.LevelInfo, lv, into, need, p.coins, 100 + (lv - 1) * CONFIG.MaxPerLevel))
            end
        end
        return true
    elseif word == "cardinfo" then
        if not cooledDown("cardinfo") then return true end
        local id = cardKey(arg)
        if not id then
            say("Cards: " .. cardNames() .. ". Use /cardinfo (card) for details.")
        else
            local def = CARDS[id]
            for i, line in ipairs(def.Info) do
                if i == 1 then say(def.Name .. ": " .. line) else say(line) end
            end
        end
        return true
    end
    return false
end

function handleChat(player, text)
    local cmd = normalize(text)
    if cmd == "" then return end
    local word, arg = string.match(cmd, "^(%S+)%s*(.*)$")
    local g = Game

    if word == "leaderboard" then
        if (player == LocalPlayer or State ~= "Idle") and cooledDown("leaderboard") then
            lbPending[player.UserId] = os.clock()
            say(MSG.LbAsk)
            say(MSG.LbHow)
        end
        return
    end
    local asked = lbPending[player.UserId]
    if asked then
        if os.clock() - asked > CONFIG.LeaderboardWindow then
            lbPending[player.UserId] = nil
        else
            local pick = lbChoice(cmd)
            if pick then
                lbPending[player.UserId] = nil
                if pick == "top" then sendTop8() else sendMine(player) end
                return
            end
        end
    end

    if player == LocalPlayer then
        if word == "host" then
            startHosting(arg)
        elseif word == "stop" then
            abortGame("Game stopped.")
        elseif word == "auto" then
            setAuto(arg)
        elseif word == "go" then
            hostGo()
        elseif word == "2v1" then
            setTwoVOne(arg)
        elseif word == "lbsync" then
            lbCheck()
        elseif word == "meterflip" then
            meterFlip()
        elseif handleShared(word, arg, player) then
            return
        elseif g and g.Chooser == "host" then
            local k = choiceIndex(cmd)
            if k then submitChoice("host", g.Order[k]) end
        end
        return
    end

    if State == "Idle" then return end

    if word == "rules" then
        if arg == "all" then
            sendAllRules(player)
        else
            sendRulesPage(player, 1)
        end
        return
    end
    if word == "page" then
        local n = tonumber(arg)
        if not n then n = (rulesSeen[player.UserId] or 0) + 1 end
        sendRulesPage(player, math.floor(n))
        return
    end
    if word == "play" then
        if State == "Ready" then
            startLobby(player)
        elseif State == "Waiting" then
            if g then joinSecond(g, player) end
        elseif State == "Setup" then
            notify(player.DisplayName .. " wants to play, but your cups aren't set yet (need " .. minCups() .. ").")
        end
        return
    end
    if handleShared(word, arg, player) then return end

    local seat = seatOf(g, player)
    if not seat then return end

    if Shop.active == seat and word ~= "draw" and word ~= "buy" and word ~= "cardinfo" then
        local sid = cardKeyExact(cmd)
        if sid then
            buyCard(g, seat, sid)
            return
        end
    end

    if word == "buy" then
        local sid = cardKey(arg)
        if sid then
            buyCard(g, seat, sid)
        elseif cooledDown("buy") then
            say("Which card? " .. cardNames() .. ". Example: /buy demon")
        end
    elseif word == "draw" then
        local id = cardKey(arg)
        if id then
            playCard(g, seat, id)
        elseif cooledDown("draw") then
            say("Which card? " .. cardNames() .. ". Example: /draw cool off!")
        end
    elseif word == "start" and State == "Lobby" then
        State = "Difficulty"
        say(MSG.ChooseDifficulty)
    elseif (word == "lock" or word == "lockin") and g.Confirming then
        g.LockedIn = true
    elseif (word == "lock" or word == "lockin") and State == "Confirm" then
        State = "Playing"
        for _, s2 in ipairs(g.Seats) do loadSeatProgress(s2) end
        buildGui(g)
        task.spawn(function()
            local ok, err = pcall(runGame, g)
            if not ok then
                warn("[DGR] " .. tostring(err))
                notify("Game error: " .. tostring(err))
                if isLive(g) then endGame(g) end
            end
        end)
    elseif word == "change" and g.Confirming then
        g.ChangeReq = true
    elseif word == "change" and State == "Confirm" then
        State = "Shuffling"
        say(MSG.Reshuffle)
        shuffleLights(g)
        if not isLive(g) then return end
        g.PreRoles = buildRoles(g)
        say(MSG.Finished)
        if not isLive(g) then return end
        State = "Confirm"
        say(MSG.LockPrompt)
    elseif State == "Difficulty" then
        local key = difficultyKey(cmd)
        if key then chooseDifficulty(g, key) end
    elseif g.Chooser == "player" or g.Chooser == "swap" or g.Chooser == "target" then
        if g.Turn == seat then
            local k = choiceIndex(cmd)
            if k then submitChoice(g.Chooser, g.Order[k]) end
        end
    end
end

end -- DGR scope: LOBBY FLOW
------------------------------------------------------------------------ INTRO + FEMME TITLE
local decorCleanup, startDecor
do -- DGR scope: INTRO + FEMME TITLE
local ContentProvider = game:GetService("ContentProvider")

local Deco = { dead = false, intro = nil, title = nil }

local decalImages = {}
local decalFailed = {}

local function thumbImage(id)
    return "rbxthumb://type=Asset&id=" .. tostring(id) .. "&w=420&h=420"
end

local function decalImage(id)
    return decalImages[id] or thumbImage(id)
end

local function tryLoad(cand)
    local lbl = Instance.new("ImageLabel")
    lbl.Image = cand
    local done, good = false, false
    task.spawn(function()
        pcall(function()
            ContentProvider:PreloadAsync({ lbl }, function(_, status)
                good = (status == Enum.AssetFetchStatus.Success)
            end)
        end)
        done = true
    end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < 4 do task.wait(0.1) end
    pcall(function() lbl:Destroy() end)
    return good
end

local function resolveDecal(id)
    local cands = {}
    local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(id)) end)
    if ok and type(objs) == "table" then
        local d = objs[1]
        if d and d:IsA("Decal") and d.Texture ~= "" then cands[#cands + 1] = d.Texture end
    end
    cands[#cands + 1] = thumbImage(id)
    cands[#cands + 1] = "rbxassetid://" .. tostring(id)
    for _, c in ipairs(cands) do
        if Deco.dead then return end
        if tryLoad(c) then
            decalImages[id] = c
            return
        end
    end
    decalFailed[id] = true
end

local function resolveAll()
    local ids = { CONFIG.IntroDecal }
    for _, id in ipairs(CONFIG.Decals) do
        if id ~= CONFIG.IntroDecal then ids[#ids + 1] = id end
    end
    local seen = {}
    for _, id in ipairs(ids) do seen[id] = true end
    if CONFIG.ToggleIcon and not seen[CONFIG.ToggleIcon] then ids[#ids + 1] = CONFIG.ToggleIcon end
    for _, id in ipairs(ids) do
        task.spawn(function() pcall(resolveDecal, id) end)
    end
end

local function usableDecals()
    local list = {}
    for _, id in ipairs(CONFIG.Decals) do
        if not decalFailed[id] then list[#list + 1] = id end
    end
    if #list == 0 then
        for _, id in ipairs(CONFIG.Decals) do list[#list + 1] = id end
    end
    if #list == 0 then list[1] = CONFIG.IntroDecal end
    return list
end

local function themeSequence()
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 152, 220)),
        ColorSequenceKeypoint.new(0.25, Color3.fromRGB(205, 150, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(130, 205, 255)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(205, 150, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 152, 220)),
    })
end

local function playIntro()
    local pg = LocalPlayer:WaitForChild("PlayerGui")
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local side = math.clamp(math.floor(math.min(vp.X, vp.Y) * 0.42), 120, 300)
    local titleSize = math.clamp(math.floor(vp.X * 0.06), 22, 44)

    local gui = Instance.new("ScreenGui")
    gui.Name = "DGR_Intro"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 900
    gui.Parent = pg
    Deco.intro = gui

    local root = Instance.new("CanvasGroup")
    root.Size = UDim2.fromScale(1, 1)
    root.BackgroundTransparency = 1
    root.GroupTransparency = 1
    root.Parent = gui

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.new(1, 1, 1)
    bg.BorderSizePixel = 0
    bg.Parent = root
    local bgGrad = Instance.new("UIGradient")
    bgGrad.Color = ColorSequence.new(Color3.fromRGB(38, 10, 56), Color3.fromRGB(10, 6, 24))
    bgGrad.Rotation = 90
    bgGrad.Parent = bg

    local box = Instance.new("Frame")
    box.AnchorPoint = Vector2.new(0.5, 0.5)
    box.Position = UDim2.fromScale(0.5, 0.46)
    box.Size = UDim2.new(0.92, 0, 0, side + titleSize + 40)
    box.BackgroundTransparency = 1
    box.Parent = root
    local list = Instance.new("UIListLayout")
    list.FillDirection = Enum.FillDirection.Vertical
    list.HorizontalAlignment = Enum.HorizontalAlignment.Center
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 16)
    list.Parent = box

    local img = Instance.new("ImageLabel")
    img.LayoutOrder = 1
    img.Size = UDim2.fromOffset(side, side)
    img.BackgroundColor3 = Color3.fromRGB(30, 14, 46)
    img.BackgroundTransparency = 0.3
    img.ScaleType = Enum.ScaleType.Fit
    img.ImageTransparency = 1
    img.Parent = box
    local ic = Instance.new("UICorner")
    ic.CornerRadius = UDim.new(0, 18)
    ic.Parent = img
    local istroke = Instance.new("UIStroke")
    istroke.Color = Color3.fromRGB(255, 152, 220)
    istroke.Thickness = 2
    istroke.Parent = img
    local iscale = Instance.new("UIScale")
    iscale.Scale = 0.6
    iscale.Parent = img

    local title = Instance.new("TextLabel")
    title.LayoutOrder = 2
    title.Size = UDim2.new(1, 0, 0, titleSize + 8)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBlack
    title.TextScaled = true
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Text = CONFIG.IntroTitle
    title.Parent = box
    local tcon = Instance.new("UITextSizeConstraint")
    tcon.MaxTextSize = titleSize
    tcon.Parent = title
    local tg = Instance.new("UIGradient")
    tg.Color = themeSequence()
    tg.Parent = title
    local ts = Instance.new("UIStroke")
    ts.Color = Color3.fromRGB(70, 20, 90)
    ts.Thickness = 2
    ts.Parent = title

    local credit = Instance.new("TextLabel")
    credit.AnchorPoint = Vector2.new(0.5, 1)
    credit.Position = UDim2.new(0.5, 0, 1, -16)
    credit.Size = UDim2.new(0.9, 0, 0, 18)
    credit.BackgroundTransparency = 1
    credit.Font = Enum.Font.GothamMedium
    credit.TextSize = 13
    credit.TextColor3 = Color3.fromRGB(255, 152, 220)
    credit.TextTransparency = 0.1
    credit.Text = CONFIG.CreditText
    credit.Parent = root

    local imgShown = false
    task.spawn(function()
        local id = CONFIG.IntroDecal
        local t1 = os.clock()
        while not decalImages[id] and not decalFailed[id] and os.clock() - t1 < 5 and not Deco.dead do
            task.wait(0.1)
        end
        if Deco.dead or not img.Parent then return end
        img.Image = decalImage(id)
        TweenService:Create(img, TweenInfo.new(0.5), { ImageTransparency = 0 }):Play()
        imgShown = true
    end)

    TweenService:Create(root, TweenInfo.new(0.7, Enum.EasingStyle.Sine), { GroupTransparency = 0 }):Play()
    TweenService:Create(iscale, TweenInfo.new(0.9, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

    local t0 = os.clock()
    local tShow = nil
    while not Deco.dead and gui.Parent do
        local now = os.clock()
        local t = now - t0
        if not tShow and (imgShown or t > 5.5) then tShow = now end
        if tShow and now - tShow >= CONFIG.IntroTime then break end
        img.Rotation = 3 * math.sin(t * 1.6)
        if t > 1 then iscale.Scale = 1 + 0.03 * math.sin(t * 2.4) end
        tg.Offset = Vector2.new(0.5 * math.sin(t * 1.6), 0)
        ts.Thickness = 1.6 + 0.8 * (0.5 + 0.5 * math.sin(t * 3))
        istroke.Color = Color3.fromHSV(0.85 + 0.06 * math.sin(t * 2), 0.55, 1)
        RunService.Heartbeat:Wait()
    end
    if not Deco.dead and gui.Parent then
        TweenService:Create(root, TweenInfo.new(0.6, Enum.EasingStyle.Sine), { GroupTransparency = 1 }):Play()
        task.wait(0.65)
    end
    pcall(function() gui:Destroy() end)
    if Deco.intro == gui then Deco.intro = nil end
end

local function buildTitle(char)
    if Deco.dead or not CONFIG.TitleEnabled then return end
    local head = char:WaitForChild("Head", 5)
    if not head or Deco.dead then return end
    if Deco.title then pcall(function() Deco.title:Destroy() end) end

    local k = CONFIG.TitleScale
    local GW, GH = 2.6 * k, 1.2 * k
    local baseY = head.Size.Y / 2 + CONFIG.TitleGap + GH / 2
    local IMG_W, IMG_H = 0.7 / 2.6, 0.7 / 1.2
    local TXT_Y, TXT_H = 0.78 / 1.2, 0.4 / 1.2

    local gui = Instance.new("BillboardGui")
    gui.Name = "DGR_Title"
    gui.Adornee = head
    gui.Size = UDim2.new(GW, 0, GH, 0)
    gui.StudsOffsetWorldSpace = Vector3.new(0, baseY, 0)
    gui.AlwaysOnTop = false
    gui.LightInfluence = 0
    gui.MaxDistance = CONFIG.TitleMaxDistance
    gui.Parent = head
    Deco.title = gui

    local holder = Instance.new("Frame")
    holder.Size = UDim2.fromScale(1, 1)
    holder.BackgroundTransparency = 1
    holder.Parent = gui

    local decals = usableDecals()
    local current = decals[math.random(#decals)]
    local img = Instance.new("ImageLabel")
    img.AnchorPoint = Vector2.new(0.5, 0)
    img.Position = UDim2.fromScale(0.5, 0)
    img.Size = UDim2.fromScale(IMG_W, IMG_H)
    img.BackgroundTransparency = 1
    img.ScaleType = Enum.ScaleType.Fit
    img.Image = decalImage(current)
    img.Parent = holder
    local ic = Instance.new("UICorner")
    ic.CornerRadius = UDim.new(0.18, 0)
    ic.Parent = img
    local istroke = Instance.new("UIStroke")
    istroke.Color = Color3.fromRGB(255, 152, 220)
    istroke.Thickness = 1
    istroke.Parent = img
    local iscale = Instance.new("UIScale")
    iscale.Parent = img

    local label = Instance.new("TextLabel")
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.fromScale(0.5, TXT_Y)
    label.Size = UDim2.fromScale(1, TXT_H)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBlack
    label.TextScaled = true
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Text = CONFIG.TitleText
    label.Parent = holder
    local lg = Instance.new("UIGradient")
    lg.Color = themeSequence()
    lg.Parent = label
    local ls = Instance.new("UIStroke")
    ls.Color = Color3.fromRGB(70, 20, 90)
    ls.Thickness = 1
    ls.Parent = label

    local sparks = {}
    local sparkColors = { Color3.fromRGB(255, 152, 220), Color3.fromRGB(205, 150, 255), Color3.fromRGB(130, 205, 255) }
    for i = 1, 6 do
        local f = Instance.new("Frame")
        local sz = (0.07 + (i % 3) * 0.03) * k
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Size = UDim2.fromScale(sz / GW, sz / GH)
        f.BackgroundColor3 = sparkColors[(i % 3) + 1]
        f.BorderSizePixel = 0
        f.BackgroundTransparency = 1
        f.Rotation = 45
        f.Parent = holder
        sparks[i] = { f = f, x = 0.1 + 0.8 * (i - 1) / 5, speed = 0.3 + 0.08 * (i % 3), phase = i / 6 }
    end

    local function alive()
        return gui.Parent ~= nil and not Deco.dead
    end
    local swapT = -10

    task.spawn(function()
        while alive() do
            local waitT = CONFIG.DecalSwapMin + math.random() * math.max(0, CONFIG.DecalSwapMax - CONFIG.DecalSwapMin)
            local w0 = os.clock()
            while alive() and os.clock() - w0 < waitT do task.wait(0.1) end
            if not alive() then break end
            local pool = usableDecals()
            local nextId = current
            if #pool > 1 then
                for _ = 1, 20 do
                    nextId = pool[math.random(#pool)]
                    if nextId ~= current then break end
                end
            end
            TweenService:Create(img, TweenInfo.new(0.22), { ImageTransparency = 1 }):Play()
            task.wait(0.25)
            if not alive() then break end
            current = nextId
            img.Image = decalImage(current)
            swapT = os.clock()
            TweenService:Create(img, TweenInfo.new(0.22), { ImageTransparency = 0 }):Play()
        end
    end)

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.IgnoreWater = true
    local function blockedView(from, to)
        local ex = { char }
        if LocalPlayer.Character then ex[#ex + 1] = LocalPlayer.Character end
        rayParams.FilterDescendantsInstances = ex
        for _ = 1, 5 do
            local hit = workspace:Raycast(from, to - from, rayParams)
            if not hit then return false end
            local inst = hit.Instance
            if inst.Transparency < 0.9 then return true end
            ex[#ex + 1] = inst
            rayParams.FilterDescendantsInstances = ex
        end
        return false
    end

    task.spawn(function()
        local t0 = os.clock()
        while alive() do
            local t = os.clock() - t0
            local y = baseY + 0.07 * k * math.sin(t * 2.1)
            gui.StudsOffsetWorldSpace = Vector3.new(0, y, 0)

            local kpx = 1
            local cam = workspace.CurrentCamera
            if cam then
                local target = head.Position + Vector3.new(0, y, 0)
                local camPos = cam.CFrame.Position
                local dist = (target - camPos).Magnitude
                local visible = not blockedView(camPos, target)
                if gui.Enabled ~= visible then gui.Enabled = visible end
                local pxPerStud = cam.ViewportSize.Y / (2 * math.max(dist, 0.5) * math.tan(math.rad(cam.FieldOfView) / 2))
                kpx = math.clamp(pxPerStud * 0.4 * k / 30, 0.12, 2)
            end

            local bump = math.max(0, 1 - (os.clock() - swapT) / 0.45)
            img.Rotation = 5 * math.sin(t * 1.7)
            iscale.Scale = 1 + 0.05 * math.sin(t * 2.6) + 0.18 * bump * bump
            istroke.Color = Color3.fromHSV(0.85 + 0.06 * math.sin(t * 2), 0.55, 1)
            istroke.Thickness = 1.5 * kpx
            lg.Offset = Vector2.new(0.5 * math.sin(t * 1.6), 0)
            ls.Thickness = (1.3 + 0.7 * (0.5 + 0.5 * math.sin(t * 3.2))) * kpx
            label.Rotation = 1.5 * math.sin(t * 1.3)
            for _, sp in ipairs(sparks) do
                local ph = (t * sp.speed + sp.phase) % 1
                sp.f.Position = UDim2.fromScale(sp.x, 0.97 - ph * 0.8)
                sp.f.BackgroundTransparency = 1 - math.sin(ph * math.pi) * 0.9
                sp.f.Rotation = 45 + ph * 120
            end
            RunService.Heartbeat:Wait()
        end
    end)
end

local function setHelpIcon()
    local id = CONFIG.ToggleIcon
    if not id then return end
    local t0 = os.clock()
    while not decalImages[id] and not decalFailed[id] and os.clock() - t0 < 8 and not Deco.dead do task.wait(0.1) end
    if Deco.dead or decalFailed[id] then return end
    local btn = helpGui and helpGui:FindFirstChild("Toggle")
    if not btn then return end

    local icon = Instance.new("ImageLabel")
    icon.Name = "Icon"
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    icon.Size = UDim2.fromScale(1, 1)
    icon.BackgroundTransparency = 1
    icon.ScaleType = Enum.ScaleType.Crop
    icon.Image = decalImage(id)
    icon.ImageTransparency = 1
    icon.Parent = btn
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = icon
    local ring = Instance.new("UIStroke")
    ring.Name = "Ring"
    ring.Color = COLORS.Pink
    ring.Thickness = 2
    ring.Parent = icon

    btn.Text = ""
    btn.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    btn.BackgroundTransparency = 0.35
    local panel = helpGui:FindFirstChild("Panel")
    if panel and panel.Visible then
        ring.Color = Color3.new(1, 1, 1)
        ring.Thickness = 3
    end
    helpIconOn = true
    TweenService:Create(icon, TweenInfo.new(0.4), { ImageTransparency = 0 }):Play()
end

function startDecor()
    task.spawn(function() pcall(resolveAll) end)
    task.spawn(function() pcall(setHelpIcon) end)
    if CONFIG.IntroEnabled then
        task.spawn(function()
            local ok, err = pcall(playIntro)
            if not ok then warn("[DGR] intro failed: " .. tostring(err)) end
        end)
    end
    if CONFIG.TitleEnabled then
        local wanted = string.lower(CONFIG.TitleAccount)
        local function attach(char)
            task.spawn(function()
                local ok, err = pcall(buildTitle, char)
                if not ok then warn("[DGR] title failed: " .. tostring(err)) end
            end)
        end
        local function hookTarget(p)
            if string.lower(p.Name) ~= wanted then return end
            if p.Character then attach(p.Character) end
            conns[#conns + 1] = p.CharacterAdded:Connect(attach)
        end
        for _, p in ipairs(Players:GetPlayers()) do hookTarget(p) end
        conns[#conns + 1] = Players.PlayerAdded:Connect(hookTarget)
    end
end

function decorCleanup()
    Deco.dead = true
    if Deco.intro then pcall(function() Deco.intro:Destroy() end) end
    if Deco.title then pcall(function() Deco.title:Destroy() end) end
end

end -- DGR scope: INTRO + FEMME TITLE
------------------------------------------------------------------------ HOOKS
do -- DGR scope: HOOKS
local seen = {}
local function onChat(player, text)
    local key = player.UserId .. ":" .. tostring(text)
    local now = os.clock()
    if seen[key] and now - seen[key] < 0.8 then return end
    seen[key] = now
    task.spawn(handleChat, player, text)
end

local function hookPlayer(p)
    conns[#conns + 1] = p.Chatted:Connect(function(m) onChat(p, m) end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
conns[#conns + 1] = Players.PlayerAdded:Connect(hookPlayer)

local function hookChannel(ch)
    if not ch:IsA("TextChannel") then return end
    conns[#conns + 1] = ch.MessageReceived:Connect(function(m)
        local src = m.TextSource
        if not src then return end
        local p = Players:GetPlayerByUserId(src.UserId)
        if p == LocalPlayer then noteEcho(m.Text) end
        if p then onChat(p, m.Text) end
    end)
end
pcall(function()
    if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
        local channels = TextChatService:WaitForChild("TextChannels", 5)
        if channels then
            for _, ch in ipairs(channels:GetChildren()) do hookChannel(ch) end
            conns[#conns + 1] = channels.ChildAdded:Connect(hookChannel)
        end
    end
end)

conns[#conns + 1] = Players.PlayerRemoving:Connect(function(p)
    if Game and seatOf(Game, p) then abortGame(p.DisplayName .. " left. Game ended.") end
end)

conns[#conns + 1] = LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if wantCup then giveCupTool() end
    if wantTools then giveSetupTools() end
    Shop.active = nil
    Shop.home = nil
    if State == "ExtraCups" and Game then giveExtraCupTool() end
end)

local acc = 0
local pruneAcc = 0
local tickAcc = 0
conns[#conns + 1] = RunService.Heartbeat:Connect(function(dt)
    pruneAcc = pruneAcc + dt
    if pruneAcc >= 0.5 then
        pruneAcc = 0
        local okCheck, errCheck = pcall(checkCups)
        if not okCheck then warn("[DGR] cup check failed: " .. tostring(errCheck)) end
    end

    tickAcc = tickAcc + dt
    if tickAcc >= 0.2 then
        tickAcc = 0
        local gg = Game
        if gg and gg.Alive then
            local okTick, errTick = pcall(function()
                shopTick(gg)
                awayTick(gg)
            end)
            if not okTick then warn("[DGR] tick failed: " .. tostring(errTick)) end
        end
    end

    acc = acc + dt
    if acc < 0.1 then return end
    acc = 0
    local g = Game
    if not (g and g.Alive and g.Chooser) then return end
    local who = g.Chooser
    local char = charOf(g, who)
    if not char then return end
    for i, cup in ipairs(cups) do
        if who == "swap" or who == "target" or not takenBy(g, i) then
            if isTouching(cup, char) then
                if not g.Baseline[i] then
                    submitChoice(who, i)
                    return
                end
            else
                g.Baseline[i] = nil
            end
        end
    end
end)

env.DGR_Cleanup = function()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    if Game then
        Game.Alive = false
        if Game.Gui then pcall(function() Game.Gui:Destroy() end) end
    end
    setBlind(false)
    if helpGui then pcall(function() helpGui:Destroy() end) end
    removeTool("cup")
    removeTool("swap")
    removeTool("extra")
    pcall(closeShop)
    pcall(deleteEffect)
    removeSetupTools()
    meterDead = true
    LB.dead = true
    decorCleanup()
    for k in pairs(HL) do clearHL(k) end
    env.DGR_Cleanup = nil
end

lbLoad()
startLbSync()
buildHelpGui()
startDecor()
notify("Loaded. Say /host to get the cup tool, /auto for auto mode. Tap the pink ? button for commands.")

end -- DGR scope: HOOKS