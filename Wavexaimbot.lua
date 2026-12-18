-- Wave X
if not game:IsLoaded() then game.Loaded:Wait() end
local cr = cloneref or function(x) return x end
local function svc(n)
	local ok, s = pcall(function() return cr(game:GetService(n)) end)
	if ok and s then return s end
	return game:GetService(n)
end
local Players, RunService, UIS = svc("Players"), svc("RunService"), svc("UserInputService")
local TweenService, HttpService = svc("TweenService"), svc("HttpService")
local Lighting, Workspace = svc("Lighting"), svc("Workspace")
local LP = Players.LocalPlayer
while not LP do task.wait() LP = Players.LocalPlayer end

-- avisos na tela: mostram até onde o script chegou
local function note(text)
	pcall(function() svc("StarterGui"):SetCore("SendNotification", { Title = "Wave X", Text = text, Duration = 8 }) end)
end
note("Carregando...")

-- recarregar: descarrega a instância anterior
local genv = (getgenv and getgenv()) or _G
if genv.WaveXUnload then pcall(genv.WaveXUnload) end

local alive = true
local conns = {}
local function track(c) conns[#conns + 1] = c return c end
local function kill(o) if o then pcall(function() o:Destroy() end) end end
local function new(c, p, par)
	local i = Instance.new(c)
	for k, v in pairs(p or {}) do i[k] = v end
	if par then i.Parent = par end
	return i
end
local function tween(o, t, p, st, dr)
	local tw = TweenService:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dr or Enum.EasingDirection.Out), p)
	tw:Play()
	return tw
end
local function hex(h)
	return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
end

------------------------------------------------------------
-- CONFIG (padrões + arquivo)
------------------------------------------------------------
local CFGFILE = "WaveX_config.json"
local HAS_FILE = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local D = {
	speed = false, speedVal = 50, jump = false, jumpVal = 100, infJump = false,
	fly = false, flyVal = 60, noclip = false,
	espOutline = false, espName = false, espBar = false, espItem = false, espTracer = false, espNoTeam = false,
	radar = false, radarRange = 150, cross = false, crossSize = 10, fullbright = false,
	fov = false, fovVal = 90, zoom = false, zoomVal = 400, aimMsg = true,
	aim = false, aimBtn = false, aimBtnLock = false, aimBtnX = -90, aimBtnY = 0, aimKey = "", holdKey = "", circle = true, circleR = 150, strength = 95, pause = 400,
	lockTarget = true, hardLock = true, wall = true, noTeam = true, target = "Head",
	ignore = {}, ignoreTeams = {},
	antiAfk = false, fpsShow = false, pingShow = false, fpsX = 96, fpsY = 60, pingX = 96, pingY = 150, lang = "pt", accent = "6EB4FF",
}
local cfg = {}
for k, v in pairs(D) do cfg[k] = v end
if HAS_FILE then
	pcall(function()
		if isfile(CFGFILE) then
			local d = HttpService:JSONDecode(readfile(CFGFILE))
			if type(d) == "table" then
				for k, v in pairs(D) do
					if type(d[k]) == type(v) then cfg[k] = d[k] end
				end
			end
		end
	end)
end
if cfg.lang ~= "pt" and cfg.lang ~= "en" then cfg.lang = "pt" end
if cfg.target ~= "Head" and cfg.target ~= "Torso" then cfg.target = "Head" end
if not tostring(cfg.accent):match("^%x%x%x%x%x%x$") then cfg.accent = D.accent end
for _, k in ipairs({ "aimKey", "holdKey" }) do
	if cfg[k] ~= "" then
		local ok = pcall(function() return Enum.KeyCode[cfg[k]] end)
		if not ok then cfg[k] = "" end
	end
end
if cfg.aimKey ~= "" and cfg.aimKey == cfg.holdKey then cfg.holdKey = "" end

------------------------------------------------------------
-- CORES, TEMA E IDIOMA
------------------------------------------------------------
local C = {
	white = Color3.fromRGB(255, 255, 255), gray = Color3.fromRGB(150, 150, 162),
	rail = Color3.fromRGB(52, 52, 62), green = Color3.fromRGB(80, 255, 120),
	red = Color3.fromRGB(255, 80, 80), blue = Color3.fromRGB(110, 180, 255),
	bg = Color3.fromRGB(13, 13, 17), side = Color3.fromRGB(21, 21, 27),
	cont = Color3.fromRGB(19, 19, 25), row = Color3.fromRGB(28, 28, 36),
	box = Color3.fromRGB(36, 36, 44), stroke = Color3.fromRGB(42, 42, 52),
	rowStroke = Color3.fromRGB(38, 38, 48),
}
local TH = {}
local accFns = {}
local function onAcc(f) accFns[#accFns + 1] = f pcall(f) end
local function setAccent(h)
	cfg.accent = h
	TH.acc = hex(h)
	TH.dark = TH.acc:Lerp(C.bg, 0.66)
	TH.light = TH.acc:Lerp(C.white, 0.55)
	for _, f in ipairs(accFns) do pcall(f) end
end
setAccent(cfg.accent)

-- cor do ESP/radar: inimigo = cor da GUI, meu time = versão clara
local function espCol(team) return team and TH.light or TH.acc end

local L = {
	["Jogador"] = "Player", ["Mira"] = "Aim",
	["Buscar..."] = "Search...", ["Nada encontrado"] = "Nothing found",
	["Velocidade"] = "Speed", ["Valor da velocidade"] = "Speed value", ["Pulo alto"] = "High jump",
	["Força do pulo"] = "Jump power", ["Pulo infinito"] = "Infinite jump", ["Voar"] = "Fly",
	["Velocidade do voo"] = "Fly speed", ["ESP contorno"] = "ESP outline", ["ESP nome e vida"] = "ESP name and health",
	["ESP barra de vida"] = "ESP health bar", ["ESP item na mão"] = "ESP held item",
	["ESP sem meu time"] = "ESP hide my team", ["Radar 2D"] = "2D radar", ["Alcance do radar"] = "Radar range",
	["Tamanho da crosshair"] = "Crosshair size", ["FOV da câmera"] = "Camera FOV", ["Valor do FOV"] = "FOV value",
	["Zoom máximo da câmera"] = "Max camera zoom", ["Valor do zoom"] = "Zoom value",
	["Mensagens da mira na tela"] = "On-screen aim messages",
	["Ativar aimbot na tecla"] = "Toggle aimbot with key", ["Segurar tecla para aimbot"] = "Hold key for aimbot",
	["Botão de aimbot na tela"] = "On-screen aimbot button", ["Travar botão AIM"] = "Lock AIM button", ["Mostrar círculo"] = "Show circle", ["Raio do círculo"] = "Circle radius", ["Força da grudada"] = "Lock strength",
	["Pausa ao trocar alvo (ms)"] = "Target switch pause (ms)", ["Travar no alvo"] = "Lock onto target",
	["Grudar forte (nunca solta)"] = "Hard lock (never lets go)",
	["Não mirar atrás da parede"] = "Don't aim behind walls", ["Não mirar no meu time"] = "Don't aim at my team",
	["Alvo: Cabeça"] = "Target: Head", ["Alvo: Tronco"] = "Target: Torso",
	["Reentrar no servidor"] = "Rejoin server", ["Resetar personagem"] = "Reset character",
	["Salvar config"] = "Save config", ["Config salva"] = "Config saved",
	["Sem suporte a arquivos"] = "No file support", ["Descarregar Wave X"] = "Unload Wave X",
	["Idioma: Português (BR)"] = "Language: English (US)", ["Nenhuma"] = "None",
	["Pressione a tecla..."] = "Press a key...", ["Mirando: %s"] = "Aiming: %s",
	["Bloqueado: parede"] = "Blocked: wall", ["Ignorado: seu time"] = "Ignored: your team",
	["Cor da interface"] = "Interface color",
	["Não mirar em..."] = "Don't aim at...", ["Times"] = "Teams", ["Jogadores"] = "Players",
	["Este jogo não tem times"] = "This game has no teams", ["Ninguém no servidor"] = "No one else here",
	["Limpar seleção"] = "Clear selection", ["Ignorado: sua lista"] = "Ignored: your list",
	["Contador de FPS (gráfico)"] = "FPS counter (graph)", ["Contador de Ping"] = "Ping counter",
}
local langFns = {}
local function tr(s) if cfg.lang == "en" then return L[s] or s end return s end
local function onLang(f) langFns[#langFns + 1] = f pcall(f) end

------------------------------------------------------------
-- GUI: host, proteção e limpeza das antigas
------------------------------------------------------------
local gui = new("ScreenGui", { Name = "WaveX", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function()
	if syn and syn.protect_gui then syn.protect_gui(gui)
	elseif protect_gui then protect_gui(gui)
	elseif protectgui then protectgui(gui) end
end)
local hosts = {}
pcall(function() if gethui then local h = gethui() if h then hosts[#hosts + 1] = h end end end)
pcall(function() hosts[#hosts + 1] = svc("CoreGui") end)
pcall(function() local pg = LP:WaitForChild("PlayerGui", 10) if pg then hosts[#hosts + 1] = pg end end)
for _, h in ipairs(hosts) do
	pcall(function()
		for _, c in ipairs(h:GetChildren()) do
			if c.Name == "WaveX" or c.Name == "WaveXESP" then c:Destroy() end
		end
	end)
end
pcall(function()
	local cm = Workspace.CurrentCamera
	if cm then for _, c in ipairs(cm:GetChildren()) do if c.Name == "WaveXESP" then c:Destroy() end end end
end)
local host
for _, h in ipairs(hosts) do
	pcall(function() gui.Parent = h end)
	if gui.Parent == h then host = h break end
end
if not host then return end

-- pasta do ESP (Highlights e Billboards) com vigia: se a câmera trocar ou a pasta morrer, recria
local isPG = false
pcall(function() isPG = host:IsA("PlayerGui") end)
local espFolder
local function mkFolder()
	kill(espFolder)
	espFolder = new("Folder", { Name = "WaveXESP" })
	local cam = Workspace.CurrentCamera
	if isPG and cam then espFolder.Parent = cam else espFolder.Parent = host end
end
mkFolder()
local function checkFolder()
	local cam = Workspace.CurrentCamera
	if not espFolder.Parent or (isPG and cam and espFolder.Parent ~= cam) then mkFolder() end
end

-- linhas de tracer
local tracerFrame = new("Frame", { Name = "Tracers", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, gui)

------------------------------------------------------------
-- ESTADO GERAL
------------------------------------------------------------
local sv = { nc = {}, ncList = {} }
local esp, dots, hlAllowed, pconn = {}, {}, {}, {}
local hooks, widgets, keyW = {}, {}, {}
local hold = { on = false, prev = false }
local binding = nil

local saveTok = 0
local function doSave()
	if not HAS_FILE then return false end
	local t = {}
	for k, v in pairs(cfg) do t[k] = v end
	if hold.on then t.aim = false end
	local ok = pcall(function() writefile(CFGFILE, HttpService:JSONEncode(t)) end)
	return ok
end
local function queueSave()
	saveTok = saveTok + 1
	local t = saveTok
	task.delay(1.5, function() if alive and t == saveTok then doSave() end end)
end
local function setVal(k, v)
	cfg[k] = v
	if widgets[k] then pcall(widgets[k]) end
	if hooks[k] then pcall(hooks[k], v) end
	queueSave()
end

local function myHum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function myHRP() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end

-- mesmo time: Team, TeamColor ou atributo "Team"
local function sameTeam(p)
	if LP.Team and p.Team then return LP.Team == p.Team end
	if not LP.Neutral and not p.Neutral and LP.TeamColor == p.TeamColor then return true end
	local a, b = LP:GetAttribute("Team"), p:GetAttribute("Team")
	if a ~= nil and b ~= nil then return a == b end
	return false
end

-- lista "não mirar": por jogador (UserId) ou por time (nome)
local function isIgnored(p)
	if cfg.ignore[tostring(p.UserId)] then return true end
	return p.Team ~= nil and cfg.ignoreTeams[p.Team.Name] == true
end

------------------------------------------------------------
-- ARRASTAR (mouse e toque; base refeita ao virar arrasto, sem pulo)
------------------------------------------------------------
local function makeDrag(handle, target, onClick, locked, onMoved)
	local dragging, moved, inp = false, false, nil
	local start, startPos, startAbs
	track(handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, inp = true, false, i
			start = Vector2.new(i.Position.X, i.Position.Y)
			startPos, startAbs = target.Position, target.AbsolutePosition
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					c:Disconnect()
					if dragging and inp == i then
						dragging = false
						if not moved and onClick then onClick() end
						if moved and onMoved then onMoved() end
					end
				end
			end)
		end
	end))
	track(UIS.InputChanged:Connect(function(i)
		if not dragging or (locked and locked()) then return end
		if i == inp or (i.UserInputType == Enum.UserInputType.MouseMovement and inp.UserInputType == Enum.UserInputType.MouseButton1) then
			local cur = Vector2.new(i.Position.X, i.Position.Y)
			if not moved then
				if (cur - start).Magnitude < 6 then return end
				-- vira arrasto: refaz a base aqui para não dar salto
				moved = true
				start, startPos, startAbs = cur, target.Position, target.AbsolutePosition
				return
			end
			local d = cur - start
			local vs, sz = gui.AbsoluteSize, target.AbsoluteSize
			local nx = math.clamp(startAbs.X + d.X, 0, math.max(vs.X - sz.X, 0))
			local ny = math.clamp(startAbs.Y + d.Y, 0, math.max(vs.Y - sz.Y, 0))
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + (nx - startAbs.X), startPos.Y.Scale, startPos.Y.Offset + (ny - startAbs.Y))
		end
	end))
end

------------------------------------------------------------
-- RADAR, CROSSHAIR, CÍRCULO DA MIRA
------------------------------------------------------------
local radar = new("Frame", { Name = "Radar", Size = UDim2.fromOffset(130, 130), Position = UDim2.new(1, -150, 0, 70), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, radar)
local radarStroke = new("UIStroke", { Color = C.stroke, Thickness = 1.5 }, radar)
onAcc(function() radarStroke.Color = TH.acc:Lerp(C.bg, 0.5) end)
new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.new(1, -8, 0, 1), BackgroundColor3 = C.gray, BackgroundTransparency = 0.6, BorderSizePixel = 0 }, radar)
new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.new(0, 1, 1, -8), BackgroundColor3 = C.gray, BackgroundTransparency = 0.6, BorderSizePixel = 0 }, radar)
local rc = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(5, 5), BorderSizePixel = 0 }, radar)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, rc)
onAcc(function() rc.BackgroundColor3 = TH.acc end)
makeDrag(radar, radar)

local cross = new("Frame", { Name = "Cross", AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 3 }, gui)
local cb = {}
for i = 1, 5 do
	cb[i] = new("Frame", { BackgroundColor3 = C.white, BorderSizePixel = 0 }, cross)
	new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1 }, cb[i])
end
local lastCross
local function layoutCross()
	local s, g, t = cfg.crossSize, 4, 2
	cb[1].AnchorPoint, cb[1].Position, cb[1].Size = Vector2.new(.5, 1), UDim2.fromOffset(0, -g), UDim2.fromOffset(t, s)
	cb[2].AnchorPoint, cb[2].Position, cb[2].Size = Vector2.new(.5, 0), UDim2.fromOffset(0, g), UDim2.fromOffset(t, s)
	cb[3].AnchorPoint, cb[3].Position, cb[3].Size = Vector2.new(1, .5), UDim2.fromOffset(-g, 0), UDim2.fromOffset(s, t)
	cb[4].AnchorPoint, cb[4].Position, cb[4].Size = Vector2.new(0, .5), UDim2.fromOffset(g, 0), UDim2.fromOffset(s, t)
	cb[5].AnchorPoint, cb[5].Position, cb[5].Size = Vector2.new(.5, .5), UDim2.fromOffset(0, 0), UDim2.fromOffset(2, 2)
end

local circ = new("Frame", { Name = "AimCircle", AnchorPoint = Vector2.new(.5, .5), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, circ)
local circStroke = new("UIStroke", { Thickness = 1.5 }, circ)
onAcc(function() circStroke.Color = TH.acc end)
local status = new("TextLabel", { AnchorPoint = Vector2.new(.5, 0), Size = UDim2.fromOffset(260, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextStrokeTransparency = 0.3, Text = "", Visible = false, ZIndex = 3 }, gui)

------------------------------------------------------------
-- MENU
------------------------------------------------------------
local menu = new("Frame", { Name = "Menu", AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromScale(.74, .88), BackgroundColor3 = C.white, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, menu)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(19, 19, 25), Color3.fromRGB(10, 10, 13)) }, menu)
local menuStroke = new("UIStroke", { Color = C.white, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, menu)
local msg = new("UIGradient", { Rotation = 60 }, menuStroke)
onAcc(function()
	msg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, TH.acc),
		ColorSequenceKeypoint.new(.45, Color3.fromRGB(42, 42, 52)),
		ColorSequenceKeypoint.new(.55, Color3.fromRGB(42, 42, 52)),
		ColorSequenceKeypoint.new(1, TH.acc),
	})
end)
new("UISizeConstraint", { MinSize = Vector2.new(340, 230), MaxSize = Vector2.new(660, 440) }, menu)
local mscale = new("UIScale", { Scale = 0.85 }, menu)
menu.Active = true

-- barra de título
local titleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 }, menu)
local pill = new("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 16, .5, 0), Size = UDim2.fromOffset(4, 20), BorderSizePixel = 0 }, titleBar)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
local pg = new("UIGradient", { Rotation = 90 }, pill)
onAcc(function() pg.Color = ColorSequence.new(TH.light, TH.acc) end)
local titleRow = new("Frame", { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -46, 1, 0), BackgroundTransparency = 1 }, titleBar)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, titleRow)
local title = new("TextLabel", { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "WaveX", Font = Enum.Font.GothamBold, TextSize = 19, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, titleRow)
local tg = new("UIGradient", {}, title)
onAcc(function() tg.Color = ColorSequence.new(C.white, TH.light) end)
local subtitle = new("TextLabel", { Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = "Aimbot Universal", Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = C.gray, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = 2 }, titleRow)
new("UIPadding", { PaddingBottom = UDim.new(0, 5) }, subtitle)
local line = new("Frame", { Position = UDim2.new(0, 12, 0, 43), Size = UDim2.new(1, -24, 0, 1), BorderSizePixel = 0 }, menu)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.5, .1), NumberSequenceKeypoint.new(1, 1) }) }, line)
onAcc(function() line.BackgroundColor3 = TH.acc end)
makeDrag(titleBar, menu)

-- barra lateral
local side = new("Frame", { Position = UDim2.fromOffset(8, 50), Size = UDim2.new(0, 140, 1, -58), BackgroundColor3 = C.side, BorderSizePixel = 0 }, menu)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, side)
new("UIStroke", { Color = C.rowStroke, Thickness = 1 }, side)
local sbWrap = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 30), BackgroundColor3 = C.box, BorderSizePixel = 0, ClipsDescendants = true }, side)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, sbWrap)
local sbStroke = new("UIStroke", { Color = C.rowStroke, Thickness = 1 }, sbWrap)
-- lupa desenhada com Frames
local lens = new("Frame", { Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, BorderSizePixel = 0 }, sbWrap)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, lens)
local lensS = new("UIStroke", { Color = C.gray, Thickness = 1.5 }, lens)
local handleF = new("Frame", { Position = UDim2.fromOffset(17, 18), Size = UDim2.fromOffset(6, 2), Rotation = 45, BackgroundColor3 = C.gray, BorderSizePixel = 0 }, sbWrap)
local sbox = new("TextBox", { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0), BackgroundTransparency = 1, Text = "", PlaceholderColor3 = C.gray, TextColor3 = C.white, Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ClipsDescendants = true, ClearTextOnFocus = false }, sbWrap)
onLang(function() sbox.PlaceholderText = tr("Buscar...") end)
track(sbox.Focused:Connect(function()
	tween(sbStroke, .15, { Color = TH.acc })
	tween(lensS, .15, { Color = TH.acc })
	tween(handleF, .15, { BackgroundColor3 = TH.acc })
end))
track(sbox.FocusLost:Connect(function()
	tween(sbStroke, .15, { Color = C.rowStroke })
	tween(lensS, .15, { Color = C.gray })
	tween(handleF, .15, { BackgroundColor3 = C.gray })
end))
local secList = new("ScrollingFrame", { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 1, -54), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y }, side)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, secList)
new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, secList)

-- conteúdo
local cont = new("Frame", { Position = UDim2.fromOffset(156, 50), Size = UDim2.new(1, -164, 1, -58), BackgroundColor3 = C.cont, BorderSizePixel = 0 }, menu)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, cont)
new("UIStroke", { Color = C.rowStroke, Thickness = 1 }, cont)
local scroll = new("ScrollingFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y }, cont)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, scroll)
onAcc(function() scroll.ScrollBarImageColor3 = TH.acc end)
local empty = new("TextLabel", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = C.gray, Visible = false, LayoutOrder = 99999 }, scroll)
onLang(function() empty.Text = tr("Nada encontrado") end)

------------------------------------------------------------
-- LINHAS (toggle, slider, botão, keybind, cores)
------------------------------------------------------------
local rows, ord = {}, 0
local function baseRow(sec, h, getLabel)
	ord = ord + 1
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.row, BorderSizePixel = 0, LayoutOrder = ord, Visible = false }, scroll)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
	local st = new("UIStroke", { Color = C.rowStroke, Thickness = 1 }, f)
	track(f.MouseEnter:Connect(function() tween(st, .15, { Color = TH.acc:Lerp(C.bg, 0.55) }) end))
	track(f.MouseLeave:Connect(function() tween(st, .15, { Color = C.rowStroke }) end))
	rows[#rows + 1] = { f = f, sec = sec, get = getLabel }
	return f
end
local function mkLabel(par, key, pos, size)
	local l = new("TextLabel", { BackgroundTransparency = 1, Position = pos, Size = size, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, par)
	onLang(function() l.Text = tr(key) end)
	return l
end

local function addToggle(sec, key, label)
	local f = baseRow(sec, 38, function() return label end)
	mkLabel(f, label, UDim2.fromOffset(12, 0), UDim2.new(1, -66, 1, 0))
	local sw = new("Frame", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(40, 22), BackgroundColor3 = C.rail, BorderSizePixel = 0 }, f)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, sw)
	local swS = new("UIStroke", { Color = C.rowStroke, Thickness = 1 }, sw)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 3, .5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = C.white, BorderSizePixel = 0 }, sw)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local btn = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "" }, f)
	local function refresh(instant)
		local on = cfg[key]
		local pos = on and UDim2.new(0, 21, .5, 0) or UDim2.new(0, 3, .5, 0)
		local col = on and TH.acc or C.rail
		local sc = on and TH.light or C.rowStroke
		if instant == true then knob.Position, sw.BackgroundColor3, swS.Color = pos, col, sc
		else tween(knob, .15, { Position = pos }) tween(sw, .15, { BackgroundColor3 = col }) tween(swS, .15, { Color = sc }) end
	end
	widgets[key] = refresh
	onAcc(function() refresh(true) end)
	track(btn.Activated:Connect(function() setVal(key, not cfg[key]) end))
end

local function addSlider(sec, key, label, mn, mx)
	cfg[key] = math.clamp(math.floor(cfg[key] + 0.5), mn, mx)
	local f = baseRow(sec, 52, function() return label end)
	mkLabel(f, label, UDim2.fromOffset(12, 6), UDim2.new(1, -70, 0, 18))
	local val = new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(52, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right }, f)
	local bar = new("Frame", { Position = UDim2.new(0, 12, 0, 34), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = C.rail, BorderSizePixel = 0 }, f)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.white, BorderSizePixel = 0 }, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local fg = new("UIGradient", {}, fill)
	local knob = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(0, 0, .5, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.white, BorderSizePixel = 0 }, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local ks = new("UIStroke", { Thickness = 2 }, knob)
	local hit = new("TextButton", { BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 26) }, f)
	local function refresh()
		local a = (cfg[key] - mn) / (mx - mn)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, .5, 0)
		val.Text = tostring(cfg[key])
	end
	widgets[key] = refresh
	onAcc(function()
		fg.Color = ColorSequence.new(TH.dark:Lerp(TH.acc, .4), TH.light)
		val.TextColor3, ks.Color = TH.acc, TH.acc
	end)
	local dragging = nil
	local function fromX(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(mn + (mx - mn) * a + 0.5)
		if v ~= cfg[key] then setVal(key, v) end
	end
	track(hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = i
			scroll.ScrollingEnabled = false
			fromX(i.Position.X)
		end
	end))
	track(UIS.InputChanged:Connect(function(i)
		if dragging and (i == dragging or (i.UserInputType == Enum.UserInputType.MouseMovement and dragging.UserInputType == Enum.UserInputType.MouseButton1)) then
			fromX(i.Position.X)
		end
	end))
	track(UIS.InputEnded:Connect(function(i)
		if dragging and (i == dragging or (i.UserInputType == Enum.UserInputType.MouseButton1 and dragging.UserInputType == Enum.UserInputType.MouseButton1)) then
			dragging = nil
			scroll.ScrollingEnabled = true
		end
	end))
	refresh()
end

local function addButton(sec, getLabel, cb)
	local f = baseRow(sec, 38, getLabel)
	local b = new("TextButton", { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -8), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.white, AutoButtonColor = false, BorderSizePixel = 0, Text = "" }, f)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	local bs = new("UIStroke", { Thickness = 1, Transparency = 0.5 }, b)
	onAcc(function() b.BackgroundColor3 = TH.dark bs.Color = TH.acc end)
	local w = { over = nil }
	function w.refresh() b.Text = tr(w.over or getLabel()) end
	function w.set(k) w.over = k w.refresh() end
	onLang(w.refresh)
	track(b.MouseEnter:Connect(function() tween(b, .12, { BackgroundColor3 = TH.dark:Lerp(TH.acc, .3) }) end))
	track(b.MouseLeave:Connect(function() tween(b, .12, { BackgroundColor3 = TH.dark }) end))
	track(b.Activated:Connect(function() cb(w) end))
	return w
end

local function keyText(k)
	if k == "" then return tr("Nenhuma") end
	return (k:gsub("^Left", "L"):gsub("^Right", "R"))
end
local function addKey(sec, key, label)
	local f = baseRow(sec, 42, function() return label end)
	local lab = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -86, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, f)
	local box = new("TextButton", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(60, 24), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.white, AutoButtonColor = false, BorderSizePixel = 0, Text = "" }, f)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
	new("UIStroke", { Color = C.stroke, Thickness = 1 }, box)
	local waiting = false
	local function refresh()
		if waiting then
			box.Text, box.BackgroundColor3, lab.Text = "...", TH.acc, tr("Pressione a tecla...")
		else
			box.Text, box.BackgroundColor3, lab.Text = keyText(cfg[key]), C.box, tr(label)
		end
	end
	widgets[key] = refresh
	onLang(refresh)
	onAcc(refresh)
	keyW[key] = { start = function() waiting = true refresh() end, stop = function() waiting = false refresh() end }
	track(box.Activated:Connect(function()
		if binding == key then binding = nil keyW[key].stop() return end
		if binding then keyW[binding].stop() end
		binding = key
		keyW[key].start()
	end))
end

local ACCENTS = { "6EB4FF", "FF4B4B", "50FF78", "A878FF", "FF78C8", "FFA050", "FFE150", "50E6FF", "FFFFFF", "B4FF50" }
local function addColors(sec, label)
	local f = baseRow(sec, 40, function() return label end)
	f.AutomaticSize = Enum.AutomaticSize.Y
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, f)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12) }, f)
	local l = mkLabel(f, label, UDim2.new(), UDim2.new(1, 0, 0, 18))
	l.LayoutOrder = 1
	local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2 }, f)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(26, 26), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	local strokes = {}
	for idx, h in ipairs(ACCENTS) do
		local s = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = hex(h), BorderSizePixel = 0, LayoutOrder = idx }, holder)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, s)
		strokes[h] = new("UIStroke", { Color = C.white, Thickness = 2, Transparency = 1 }, s)
		track(s.Activated:Connect(function() setVal("accent", h) end))
	end
	widgets.accent = function()
		for h, st in pairs(strokes) do st.Transparency = (h == cfg.accent) and 0 or 1 end
	end
	widgets.accent()
end

-- seletor com setinha: marca quem a mira deve ignorar
local function addIgnoreList(sec, label)
	local Teams = svc("Teams")
	local f = baseRow(sec, 38, function() return label end)
	f.AutomaticSize = Enum.AutomaticSize.Y
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, f)
	local head = new("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = "", LayoutOrder = 1 }, f)
	local lab = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -48, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, head)
	local arrow = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -12, .5, 0), Size = UDim2.fromOffset(20, 20), Font = Enum.Font.GothamBold, TextSize = 12, Text = "▼" }, head)
	local body = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 2 }, f)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, body)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, body)

	local open, n = false, 0
	local rebuild

	local function updHead()
		local count = 0
		for _, t in ipairs(Teams:GetTeams()) do
			if cfg.ignoreTeams[t.Name] then count = count + 1 end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and cfg.ignore[tostring(p.UserId)] then count = count + 1 end
		end
		lab.Text = tr(label) .. (count > 0 and (" (" .. count .. ")") or "")
		arrow.TextColor3 = TH.acc
	end

	local function item(text, col, checked, cb)
		n = n + 1
		local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = checked and TH.dark or C.box, AutoButtonColor = false, BorderSizePixel = 0, Text = "", LayoutOrder = n }, body)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		local dot = new("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, 8, .5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = col, BorderSizePixel = 0 }, b)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -56, 1, 0), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = text }, b)
		new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -8, .5, 0), Size = UDim2.fromOffset(20, 20), Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TH.light, Text = checked and "✓" or "" }, b)
		b.Activated:Connect(cb)
	end

	local function caption(key)
		n = n + 1
		new("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C.gray, TextXAlignment = Enum.TextXAlignment.Left, Text = tr(key), LayoutOrder = n }, body)
	end

	local function toggleIn(list, key)
		if list[key] then list[key] = nil else list[key] = true end
		queueSave()
		rebuild()
	end

	rebuild = function()
		updHead()
		if not open then return end
		for _, c in ipairs(body:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		n = 0

		caption("Times")
		local teams = Teams:GetTeams()
		if #teams == 0 then caption("Este jogo não tem times") end
		for _, t in ipairs(teams) do
			local name = t.Name
			item(name, t.TeamColor.Color, cfg.ignoreTeams[name] == true, function() toggleIn(cfg.ignoreTeams, name) end)
		end

		caption("Jogadores")
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then list[#list + 1] = p end
		end
		table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
		if #list == 0 then caption("Ninguém no servidor") end
		for _, p in ipairs(list) do
			local id = tostring(p.UserId)
			local col = p.Team and p.TeamColor.Color or C.gray
			item(p.DisplayName .. "  @" .. p.Name, col, isIgnored(p), function()
				-- marcado só pelo time: desmarque o time lá em cima
				if p.Team and cfg.ignoreTeams[p.Team.Name] and not cfg.ignore[id] then return end
				toggleIn(cfg.ignore, id)
			end)
		end

		item(tr("Limpar seleção"), C.red, false, function()
			cfg.ignore, cfg.ignoreTeams = {}, {}
			queueSave()
			rebuild()
		end)
	end

	track(head.Activated:Connect(function()
		open = not open
		body.Visible = open
		arrow.Text = open and "▲" or "▼"
		rebuild()
	end))

	local function later() task.defer(function() if alive then rebuild() end end) end
	local function watchTeam(p) track(p:GetPropertyChangedSignal("Team"):Connect(later)) end
	for _, p in ipairs(Players:GetPlayers()) do watchTeam(p) end
	track(Players.PlayerAdded:Connect(function(p) watchTeam(p) later() end))
	track(Players.PlayerRemoving:Connect(later))
	track(Teams.ChildAdded:Connect(later))
	track(Teams.ChildRemoved:Connect(later))
	onLang(rebuild)
	onAcc(rebuild)
end

------------------------------------------------------------
-- ABAS E FUNÇÕES
------------------------------------------------------------
-- Jogador
addToggle("Jogador", "speed", "Velocidade")
addSlider("Jogador", "speedVal", "Valor da velocidade", 16, 200)
addToggle("Jogador", "jump", "Pulo alto")
addSlider("Jogador", "jumpVal", "Força do pulo", 20, 300)
addToggle("Jogador", "infJump", "Pulo infinito")
addToggle("Jogador", "fly", "Voar")
addSlider("Jogador", "flyVal", "Velocidade do voo", 10, 200)
addToggle("Jogador", "noclip", "Noclip")
-- Visual
addToggle("Visual", "espOutline", "ESP contorno")
addToggle("Visual", "espName", "ESP nome e vida")
addToggle("Visual", "espBar", "ESP barra de vida")
addToggle("Visual", "espItem", "ESP item na mão")
addToggle("Visual", "espTracer", "ESP tracers")
addToggle("Visual", "espNoTeam", "ESP sem meu time")
addToggle("Visual", "radar", "Radar 2D")
addSlider("Visual", "radarRange", "Alcance do radar", 50, 500)
addToggle("Visual", "cross", "Crosshair")
addSlider("Visual", "crossSize", "Tamanho da crosshair", 4, 30)
addToggle("Visual", "fullbright", "Fullbright")
addToggle("Visual", "fov", "FOV da câmera")
addSlider("Visual", "fovVal", "Valor do FOV", 40, 120)
addToggle("Visual", "zoom", "Zoom máximo da câmera")
addSlider("Visual", "zoomVal", "Valor do zoom", 20, 1000)
addToggle("Visual", "aimMsg", "Mensagens da mira na tela")
-- Mira
addToggle("Mira", "aim", "Aimbot")
addKey("Mira", "aimKey", "Ativar aimbot na tecla")
addKey("Mira", "holdKey", "Segurar tecla para aimbot")
addToggle("Mira", "aimBtn", "Botão de aimbot na tela")
addToggle("Mira", "aimBtnLock", "Travar botão AIM")
addToggle("Mira", "circle", "Mostrar círculo")
addSlider("Mira", "circleR", "Raio do círculo", 5, 400)
addSlider("Mira", "strength", "Força da grudada", 1, 100)
addSlider("Mira", "pause", "Pausa ao trocar alvo (ms)", 0, 1500)
addToggle("Mira", "lockTarget", "Travar no alvo")
addToggle("Mira", "hardLock", "Grudar forte (nunca solta)")
addToggle("Mira", "wall", "Não mirar atrás da parede")
addToggle("Mira", "noTeam", "Não mirar no meu time")
do
	local ok, err = pcall(addIgnoreList, "Mira", "Não mirar em...")
	if not ok then
		warn("[WaveX] lista: " .. tostring(err))
		note("Erro na lista: " .. tostring(err))
	end
end
addButton("Mira", function() return cfg.target == "Head" and "Alvo: Cabeça" or "Alvo: Tronco" end, function(w)
	cfg.target = (cfg.target == "Head") and "Torso" or "Head"
	w.refresh()
	queueSave()
end)
-- Info
addToggle("Info", "fpsShow", "Contador de FPS (gráfico)")
addToggle("Info", "pingShow", "Contador de Ping")
-- Extras
addToggle("Extras", "antiAfk", "Anti-AFK")
addButton("Extras", function() return "Reentrar no servidor" end, function()
	pcall(function()
		local TS = svc("TeleportService")
		if #Players:GetPlayers() <= 1 then TS:Teleport(game.PlaceId, LP)
		else TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end
	end)
end)
addButton("Extras", function() return "Resetar personagem" end, function()
	local h = myHum()
	if h then pcall(function() h.Health = 0 end) end
end)
addButton("Extras", function() return "Salvar config" end, function(w)
	local ok = doSave()
	w.set(ok and "Config salva" or "Sem suporte a arquivos")
	task.delay(1.5, function() if alive then w.set(nil) end end)
end)
addColors("Extras", "Cor da interface")
addButton("Extras", function() return "Idioma: Português (BR)" end, function()
	cfg.lang = (cfg.lang == "pt") and "en" or "pt"
	for _, f in ipairs(langFns) do pcall(f) end
	queueSave()
end)
local unload -- definido adiante
addButton("Extras", function() return "Descarregar Wave X" end, function() if unload then unload() end end)

------------------------------------------------------------
-- SEÇÕES + BUSCA
------------------------------------------------------------
local SECS = { "Jogador", "Visual", "Mira", "Info", "Extras" }
local activeSec = "Jogador"
local secBtns, secBars = {}, {}
local function refreshSecs()
	for name, b in pairs(secBtns) do
		local on = (name == activeSec)
		b.BackgroundTransparency = on and 0 or 1
		b.BackgroundColor3 = TH.dark
		b.TextColor3 = on and C.white or C.gray
		secBars[name].BackgroundColor3 = TH.acc
		secBars[name].Visible = on
	end
end
local function applyFilter()
	local q = string.lower(sbox.Text or "")
	q = q:gsub("^%s+", "")
	q = q:gsub("%s+$", "")
	local any = false
	for _, r in ipairs(rows) do
		local vis
		if q == "" then vis = (r.sec == activeSec)
		else
			local lk = r.get()
			vis = string.lower(lk):find(q, 1, true) or string.lower(L[lk] or lk):find(q, 1, true)
				or string.lower(r.sec):find(q, 1, true) or string.lower(L[r.sec] or r.sec):find(q, 1, true)
		end
		r.f.Visible = vis and true or false
		if vis then any = true end
	end
	empty.Visible = (q ~= "" and not any)
	scroll.CanvasPosition = Vector2.zero
end
for idx, name in ipairs(SECS) do
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 34), BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = idx, Text = "" }, secList)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	new("UIPadding", { PaddingLeft = UDim.new(0, 16) }, b)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0, .5), Position = UDim2.new(0, -10, .5, 0), Size = UDim2.fromOffset(3, 16), BorderSizePixel = 0, Visible = false }, b)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	secBtns[name], secBars[name] = b, bar
	onLang(function() b.Text = tr(name) end)
	track(b.Activated:Connect(function()
		activeSec = name
		sbox.Text = ""
		refreshSecs()
		applyFilter()
	end))
end
onAcc(refreshSecs)
track(sbox:GetPropertyChangedSignal("Text"):Connect(applyFilter))
applyFilter()

------------------------------------------------------------
-- BOLINHA (abre/fecha o menu)
------------------------------------------------------------
local orb = new("TextButton", { Name = "Orb", Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(24, 120), BackgroundColor3 = Color3.new(0, 0, 0), Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 10 }, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, orb)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(28, 28, 36), Color3.fromRGB(0, 0, 0)) }, orb)
local orbStroke = new("UIStroke", { Thickness = 1.5 }, orb)
onAcc(function() orbStroke.Color = TH.acc:Lerp(C.bg, 0.45) end)
local orbScale = new("UIScale", {}, orb)
local xh = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, ZIndex = 11 }, orb)
for _, rot in ipairs({ 45, -45 }) do
	local b = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(32, 5), Rotation = rot, BackgroundColor3 = C.white, BorderSizePixel = 0, ZIndex = 11 }, xh)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local g = new("UIGradient", {}, b)
	local s = new("UIStroke", { Thickness = 1, Transparency = 0.6 }, b)
	onAcc(function()
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, TH.acc), ColorSequenceKeypoint.new(.5, C.white), ColorSequenceKeypoint.new(1, TH.acc) })
		s.Color = TH.acc
	end)
end
local menuOpen = false
local function setMenu(open)
	menuOpen = open
	if open then
		menu.Visible = true
		mscale.Scale = 0.85
		tween(mscale, .28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	else
		local t = tween(mscale, .18, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		t.Completed:Connect(function() if not menuOpen then menu.Visible = false end end)
	end
end
makeDrag(orb, orb, function()
	orbScale.Scale = 0.88
	tween(orbScale, .25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(xh, .35, { Rotation = xh.Rotation + 90 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	setMenu(not menuOpen)
end)

------------------------------------------------------------
-- BOTÃO DE AIMBOT NA TELA (toca: gruda / toca de novo: solta)
------------------------------------------------------------
do
	local b = new("TextButton", { Name = "AimButton", AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(1, cfg.aimBtnX, .45, cfg.aimBtnY), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = C.bg, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.white, AutoButtonColor = false, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, gui)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local st = new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local function refresh()
		b.Visible = cfg.aimBtn
		b.Text = cfg.aim and "AIM\nON" or "AIM\nOFF"
		b.BackgroundColor3 = cfg.aim and TH.dark or C.bg
		st.Color = cfg.aim and TH.acc or C.stroke
	end
	hooks.aim = refresh
	hooks.aimBtn = function(on)
		if not on and cfg.aim then setVal("aim", false) end
		refresh()
	end
	onAcc(refresh)
	-- mantém o botão dentro da tela (ex.: depois de girar o celular)
	local function fit()
		local v = gui.AbsoluteSize
		if v.X < 64 or v.Y < 64 then return end
		local x = math.clamp(cfg.aimBtnX, 32 - v.X, -32)
		local y = math.clamp(cfg.aimBtnY, 32 - v.Y * .45, v.Y * .55 - 32)
		b.Position = UDim2.new(1, x, .45, y)
	end
	track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()
	makeDrag(b, b, function() setVal("aim", not cfg.aim) end,
		function() return cfg.aimBtnLock end,
		function()
			cfg.aimBtnX, cfg.aimBtnY = b.Position.X.Offset, b.Position.Y.Offset
			queueSave()
		end)
end

------------------------------------------------------------
-- INFO: contador de FPS com gráfico e contador de ping
------------------------------------------------------------
do
	local BARS, STEP = 40, 0.25
	local Stats
	pcall(function() Stats = svc("Stats") end)

	-- painel arrastável que guarda a própria posição
	local function panel(name, w, h, kx, ky)
		local f = new("Frame", { Name = name, Active = true, Position = UDim2.fromOffset(cfg[kx], cfg[ky]), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.bg, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false, ZIndex = 4 }, gui)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
		local st = new("UIStroke", { Thickness = 1.5 }, f)
		onAcc(function() st.Color = TH.acc:Lerp(C.bg, 0.45) end)
		local lab = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 18), Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.white, TextXAlignment = Enum.TextXAlignment.Left }, f)
		makeDrag(f, f, nil, nil, function()
			cfg[kx], cfg[ky] = f.Position.X.Offset, f.Position.Y.Offset
			queueSave()
		end)
		-- mantém dentro da tela (girar o celular, mudar a janela)
		local function fit()
			local v = gui.AbsoluteSize
			if v.X < w or v.Y < h then return end
			f.Position = UDim2.fromOffset(math.clamp(cfg[kx], 0, v.X - w), math.clamp(cfg[ky], 0, v.Y - h))
		end
		track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
		fit()
		return f, lab
	end

	local fpsF, fpsL = panel("FPSCounter", 176, 82, "fpsX", "fpsY")
	local graph = new("Frame", { Position = UDim2.fromOffset(8, 26), Size = UDim2.fromOffset(160, 48), BackgroundColor3 = C.side, BorderSizePixel = 0, ClipsDescendants = true }, fpsF)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, graph)
	local bars = {}
	for i = 1, BARS do
		bars[i] = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, (i - 1) * 4, 1, 0), Size = UDim2.fromOffset(3, 0), BorderSizePixel = 0 }, graph)
	end

	local pingF, pingL = panel("PingCounter", 120, 26, "pingX", "pingY")

	local function fpsColor(v)
		if v >= 50 then return C.green end
		if v >= 30 then return Color3.fromRGB(255, 225, 80) end
		return C.red
	end
	local function pingColor(v)
		if v <= 90 then return C.green end
		if v <= 180 then return Color3.fromRGB(255, 225, 80) end
		return C.red
	end

	-- ping de ida e volta em ms; nil se o jogo não informar
	local function readPing()
		local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		if ok and type(v) == "number" and v > 0 then return v end
		ok, v = pcall(function() return LP:GetNetworkPing() * 2000 end)
		if ok and type(v) == "number" then return v end
		return nil
	end

	local hist, frames, elapsed = {}, 0, 0
	local function drawGraph()
		local top = 60
		for _, v in ipairs(hist) do top = math.max(top, v) end
		local first = BARS - #hist
		for i = 1, BARS do
			local v = hist[i - first]
			if v then
				bars[i].Size = UDim2.fromOffset(3, math.max(1, math.floor(v / top * 46)))
				bars[i].BackgroundColor3 = fpsColor(v)
			else
				bars[i].Size = UDim2.fromOffset(3, 0)
			end
		end
	end

	hooks.fpsShow = function(on)
		fpsF.Visible = on
		hist, frames, elapsed = {}, 0, 0
		fpsL.Text, fpsL.TextColor3 = "FPS: --", C.white
		drawGraph()
	end
	local pingT = 0
	hooks.pingShow = function(on)
		pingF.Visible = on
		pingT = 1
	end
	hooks.fpsShow(cfg.fpsShow)
	hooks.pingShow(cfg.pingShow)

	track(RunService.RenderStepped:Connect(function(dt)
		if cfg.fpsShow then
			frames, elapsed = frames + 1, elapsed + dt
			if elapsed >= STEP then
				local fps = math.floor(frames / elapsed + 0.5)
				frames, elapsed = 0, 0
				hist[#hist + 1] = fps
				if #hist > BARS then table.remove(hist, 1) end
				fpsL.Text, fpsL.TextColor3 = "FPS: " .. fps, fpsColor(fps)
				drawGraph()
			end
		end
		if cfg.pingShow then
			pingT = pingT + dt
			if pingT >= 0.5 then
				pingT = 0
				local p = readPing()
				if p then
					p = math.floor(p + 0.5)
					pingL.Text, pingL.TextColor3 = "Ping: " .. p .. " ms", pingColor(p)
				else
					pingL.Text, pingL.TextColor3 = "Ping: --", C.gray
				end
			end
		end
	end))
end

------------------------------------------------------------
-- JOGADOR: velocidade, pulo, voo, noclip (guardam e restauram)
------------------------------------------------------------
local function modWalk()
	local h = myHum()
	if cfg.speed then
		if h then
			if sv.wsH ~= h then sv.wsH, sv.ws = h, h.WalkSpeed end
			h.WalkSpeed = cfg.speedVal
		end
	elseif sv.wsH then
		if sv.wsH.Parent then sv.wsH.WalkSpeed = sv.ws end
		sv.wsH = nil
	end
	if cfg.jump then
		if h then
			if sv.jH ~= h then sv.jH, sv.jUse, sv.jp = h, h.UseJumpPower, h.JumpPower end
			h.UseJumpPower = true
			h.JumpPower = cfg.jumpVal
		end
	elseif sv.jH then
		if sv.jH.Parent then sv.jH.UseJumpPower = sv.jUse sv.jH.JumpPower = sv.jp end
		sv.jH = nil
	end
end
local function modFly()
	local h, hrp, cam = myHum(), myHRP(), Workspace.CurrentCamera
	if cfg.fly then
		if h and hrp and cam then
			if not sv.bv or sv.bv.Parent ~= hrp then
				kill(sv.bv) kill(sv.bg)
				sv.bv = new("BodyVelocity", { MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
				sv.bg = new("BodyGyro", { MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, CFrame = hrp.CFrame }, hrp)
			end
			sv.flyH = h
			h.PlatformStand = true
			local look = cam.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			local fl = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
			local rt = cam.CFrame.RightVector
			local mv = h.MoveDirection
			local f = mv:Dot(fl)
			local r = mv:Dot(Vector3.new(rt.X, 0, rt.Z))
			local dir = look * f + rt * r
			local up = (UIS:IsKeyDown(Enum.KeyCode.Space) or h.Jump) and 1 or 0
			local dn = UIS:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0
			sv.bv.Velocity = dir * cfg.flyVal + Vector3.new(0, (up - dn) * cfg.flyVal, 0)
			sv.bg.CFrame = CFrame.new(hrp.Position, hrp.Position + fl)
		end
	elseif sv.bv or sv.flyH then
		kill(sv.bv) kill(sv.bg)
		sv.bv, sv.bg = nil, nil
		if sv.flyH and sv.flyH.Parent then pcall(function() sv.flyH.PlatformStand = false end) end
		sv.flyH = nil
	end
end
-- noclip com lista de partes em cache (atualiza a cada 1s ou ao trocar de personagem)
local function modNoclip()
	local c = LP.Character
	if cfg.noclip then
		if c then
			local now = tick()
			if sv.ncChar ~= c or now - (sv.ncT or 0) > 1 then
				sv.ncChar, sv.ncT = c, now
				local list = {}
				for _, p in ipairs(c:GetDescendants()) do
					if p:IsA("BasePart") then list[#list + 1] = p end
				end
				sv.ncList = list
			end
			for _, p in ipairs(sv.ncList) do
				if p.CanCollide then sv.nc[p] = true p.CanCollide = false end
			end
		end
	elseif next(sv.nc) then
		for p in pairs(sv.nc) do if p.Parent then p.CanCollide = true end end
		sv.nc, sv.ncList, sv.ncChar = {}, {}, nil
	end
end
track(UIS.JumpRequest:Connect(function()
	if cfg.infJump then
		local h = myHum()
		if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
	end
end))

------------------------------------------------------------
-- VISUAL: FOV, zoom, fullbright
------------------------------------------------------------
local function modView()
	local cam = Workspace.CurrentCamera
	if cfg.fov and cam then
		if sv.fov == nil then sv.fov = cam.FieldOfView end
		if cam.FieldOfView ~= cfg.fovVal then cam.FieldOfView = cfg.fovVal end
	elseif sv.fov ~= nil and not cfg.fov then
		if cam then cam.FieldOfView = sv.fov end
		sv.fov = nil
	end
	if cfg.zoom then
		if sv.zm == nil then sv.zm = LP.CameraMaxZoomDistance end
		if LP.CameraMaxZoomDistance ~= cfg.zoomVal then LP.CameraMaxZoomDistance = cfg.zoomVal end
	elseif sv.zm ~= nil then
		LP.CameraMaxZoomDistance = sv.zm
		sv.zm = nil
	end
	if cfg.fullbright then
		if not sv.lt then
			sv.lt = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
		end
		local g = Color3.fromRGB(178, 178, 178)
		if Lighting.Brightness ~= 2 then Lighting.Brightness = 2 end
		if Lighting.ClockTime ~= 14 then Lighting.ClockTime = 14 end
		if Lighting.FogEnd ~= 100000 then Lighting.FogEnd = 100000 end
		if Lighting.GlobalShadows then Lighting.GlobalShadows = false end
		if Lighting.Ambient ~= g then Lighting.Ambient = g end
		if Lighting.OutdoorAmbient ~= g then Lighting.OutdoorAmbient = g end
	elseif sv.lt then
		for k, v in pairs(sv.lt) do pcall(function() Lighting[k] = v end) end
		sv.lt = nil
	end
end

------------------------------------------------------------
-- ESP (Highlight, Billboard, barra, item, tracer) — cor segue a GUI
------------------------------------------------------------
local MAXHL = 30 -- o Roblox só desenha ~31 Highlights ao mesmo tempo

local function killD(d)
	kill(d.hl) kill(d.bb)
	d.hl, d.bb, d.n, d.bgf, d.fl, d.it = nil, nil, nil, nil, nil, nil
end
local function makeBB(d, head)
	kill(d.bb)
	local bb = new("BillboardGui", { Name = "WXB", Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(170, 50), StudsOffset = Vector3.new(0, 2.8, 0), LightInfluence = 0, ResetOnSpawn = false }, espFolder)
	d.bb = bb
	d.n = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.white, TextStrokeTransparency = 0.4, Text = "" }, bb)
	d.bgf = new("Frame", { AnchorPoint = Vector2.new(.5, 0), Size = UDim2.fromOffset(64, 5), BackgroundColor3 = Color3.fromRGB(20, 20, 24), BorderSizePixel = 0 }, bb)
	new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1 }, d.bgf)
	d.fl = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, d.bgf)
	d.it = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Color3.fromRGB(225, 225, 235), TextStrokeTransparency = 0.4, Text = "" }, bb)
end
local function espUpdate(p)
	local d = esp[p]
	if not d then d = {} esp[p] = d end
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head") or hrp
	if d.char ~= char then killD(d) d.char = char end
	local team = sameTeam(p)
	local show = (hum and hrp and hum.Health > 0 and not (cfg.espNoTeam and team)) and true or false
	d.show, d.hrp, d.team = show, hrp, team
	local col = espCol(team)
	-- contorno (só os mais próximos, por causa do limite de Highlights)
	if show and cfg.espOutline and hlAllowed[p] ~= false then
		if not d.hl or not d.hl.Parent or d.hl.Adornee ~= char then
			kill(d.hl)
			d.hl = new("Highlight", { Name = "WXH", FillTransparency = 1, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = char }, espFolder)
		end
		d.hl.OutlineColor = col
	elseif d.hl then kill(d.hl) d.hl = nil end
	-- nome / vida / item
	if show and head and (cfg.espName or cfg.espBar or cfg.espItem) then
		if not d.bb or not d.bb.Parent or d.bb.Adornee ~= head then makeBB(d, head) end
		local y = 0
		d.n.Visible = cfg.espName
		if cfg.espName then
			d.n.Position = UDim2.fromOffset(0, y)
			d.n.Text = string.format("%s  [%d]", p.DisplayName, math.floor(hum.Health + 0.5))
			y = y + 16
		end
		d.bgf.Visible = cfg.espBar
		if cfg.espBar then
			local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			d.bgf.Position = UDim2.new(.5, 0, 0, y + 2)
			d.fl.Size = UDim2.fromScale(pct, 1)
			d.fl.BackgroundColor3 = C.red:Lerp(C.green, pct) -- barra de vida não muda com a GUI
			y = y + 9
		end
		local tool = char:FindFirstChildOfClass("Tool")
		d.it.Visible = cfg.espItem and tool ~= nil
		if cfg.espItem and tool then
			d.it.Position = UDim2.fromOffset(0, y)
			d.it.Text = tool.Name
		end
	elseif d.bb then kill(d.bb) d.bb, d.n, d.bgf, d.fl, d.it = nil, nil, nil, nil, nil end
	-- tracer
	if show and cfg.espTracer then
		if not d.tr or not d.tr.Parent then
			kill(d.tr)
			d.tr = new("Frame", { AnchorPoint = Vector2.new(.5, .5), BorderSizePixel = 0, Visible = false }, tracerFrame)
		end
	elseif d.tr then kill(d.tr) d.tr = nil end
end
local function refreshESP()
	checkFolder()
	-- ranking por distância da câmera para limitar os Highlights
	local cam = Workspace.CurrentCamera
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local c = p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local dist = (cam and r) and (r.Position - cam.CFrame.Position).Magnitude or math.huge
			list[#list + 1] = { p = p, d = dist }
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	hlAllowed = {}
	for i, e in ipairs(list) do hlAllowed[e.p] = (i <= MAXHL) end
	for _, e in ipairs(list) do pcall(espUpdate, e.p) end
end
local function updTracers()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vs = cam.ViewportSize
	local from = Vector2.new(vs.X / 2, vs.Y)
	for _, d in pairs(esp) do
		local t = d.tr
		if t then
			local ok = false
			if cfg.espTracer and d.show and d.hrp and d.hrp.Parent then
				local sp = cam:WorldToViewportPoint(d.hrp.Position)
				if sp.Z > 0 then
					local to = Vector2.new(sp.X, sp.Y)
					local dl = to - from
					t.Size = UDim2.fromOffset(dl.Magnitude, 2)
					t.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
					t.Rotation = math.deg(math.atan2(dl.Y, dl.X))
					t.BackgroundColor3 = espCol(d.team)
					ok = true
				end
			end
			t.Visible = ok
		end
	end
end
-- ao trocar a cor da GUI, o ESP atualiza na hora
hooks.accent = function(h)
	setAccent(h)
	pcall(refreshESP)
end
-- ligar/desligar qualquer ESP atualiza na hora
for _, k in ipairs({ "espOutline", "espName", "espBar", "espItem", "espTracer", "espNoTeam" }) do
	hooks[k] = function() pcall(refreshESP) end
end

-- reação imediata a spawn/morte/troca de personagem
local function watchPlayer(p)
	if p == LP or pconn[p] then return end
	pconn[p] = {
		p.CharacterAdded:Connect(function()
			task.defer(function() if alive then pcall(espUpdate, p) end end)
		end),
		p.CharacterRemoving:Connect(function()
			local d = esp[p]
			if d then killD(d) d.char = nil d.show = false end
		end),
	}
end
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
track(Players.PlayerAdded:Connect(watchPlayer))
-- câmera trocada pelo jogo: recria a pasta e atualiza
track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	task.defer(function() if alive then pcall(refreshESP) end end)
end))

-- radar 2D
local function updRadar()
	radar.Visible = cfg.radar
	if not cfg.radar then return end
	local cam, me = Workspace.CurrentCamera, myHRP()
	local R = radar.AbsoluteSize.X / 2
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local dot = dots[p]
			local c = p.Character
			local hrp = c and c:FindFirstChild("HumanoidRootPart")
			local hm = c and c:FindFirstChildOfClass("Humanoid")
			if me and cam and hrp and hm and hm.Health > 0 then
				if not dot then
					dot = new("Frame", { AnchorPoint = Vector2.new(.5, .5), Size = UDim2.fromOffset(6, 6), BorderSizePixel = 0 }, radar)
					new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
					dots[p] = dot
				end
				local rel = hrp.Position - me.Position
				local look = cam.CFrame.LookVector
				local fw = Vector3.new(look.X, 0, look.Z)
				fw = fw.Magnitude > 0.001 and fw.Unit or Vector3.new(0, 0, -1)
				local rt = fw:Cross(Vector3.yAxis)
				local x, z = rel:Dot(rt), rel:Dot(fw)
				local dist = math.sqrt(x * x + z * z)
				local k = dist > cfg.radarRange and cfg.radarRange / dist or 1
				x, z = x * k, z * k
				dot.Position = UDim2.new(.5, x / cfg.radarRange * (R - 4), .5, -z / cfg.radarRange * (R - 4))
				dot.BackgroundColor3 = espCol(sameTeam(p))
				dot.Visible = true
			elseif dot then dot.Visible = false end
		end
	end
end

local function updCross()
	cross.Visible = cfg.cross
	if cfg.cross and lastCross ~= cfg.crossSize then lastCross = cfg.crossSize layoutCross() end
end

------------------------------------------------------------
-- MIRA (aimbot)
------------------------------------------------------------
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
pcall(function() rp.RespectCanCollide = true end)
local function visible(part, cam)
	local o = cam.CFrame.Position
	local r = Workspace:Raycast(o, part.Position - o, rp)
	return r == nil or r.Instance:IsDescendantOf(part.Parent)
end
-- raycast e checagem de time só para quem está dentro do alcance
local function evalPlayer(p, cam, cx, cy, R)
	local ch = p.Character
	if not ch then return end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local part = (cfg.target == "Head" and ch:FindFirstChild("Head")) or ch:FindFirstChild("HumanoidRootPart")
	if not part then return end
	local sp = cam:WorldToViewportPoint(part.Position)
	if sp.Z <= 0 then return end
	local dist = math.sqrt((sp.X - cx) ^ 2 + (sp.Y - cy) ^ 2)
	if dist > R then return part, dist, "out" end
	if isIgnored(p) then return part, dist, "ignored" end
	if cfg.noTeam and sameTeam(p) then return part, dist, "team" end
	if cfg.wall and not visible(part, cam) then return part, dist, "wall" end
	return part, dist, "ok"
end
local aimS = { t = nil, ramp = 1, holdUntil = 0 }
local function aimStep(dt)
	local cam = Workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(0, 0)
	local cx, cy, R = vs.X / 2, vs.Y / 2, cfg.circleR
	circ.Visible = cfg.aim and cfg.circle
	circ.Position = UDim2.fromOffset(cx, cy)
	circ.Size = UDim2.fromOffset(R * 2, R * 2)
	status.Position = UDim2.fromOffset(cx, cy + R + 8)
	if not cfg.aim or not cam then
		aimS.t, aimS.ramp, aimS.holdUntil = nil, 1, 0
		status.Visible = false
		return
	end
	rp.FilterDescendantsInstances = LP.Character and { LP.Character } or {}
	local best, bestPart, bestD
	local blocked, teamIg, listIg = false, false, false
	local cur = aimS.t
	if (cfg.lockTarget or cfg.hardLock) and cur and cur.Parent then
		local part, dist, st = evalPlayer(cur, cam, cx, cy, cfg.hardLock and math.huge or R)
		if part and st == "ok" then best, bestPart = cur, part end
	end
	if not best then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				local part, dist, st = evalPlayer(p, cam, cx, cy, R)
				if part then
					if st == "ok" then
						if not bestD or dist < bestD then best, bestPart, bestD = p, part, dist end
					elseif st == "wall" then blocked = true
					elseif st == "team" then teamIg = true
					elseif st == "ignored" then listIg = true end
				end
			end
		end
	end
	local now = tick()
	if best then
		aimS.t = best
		if now >= aimS.holdUntil then
			aimS.ramp = math.min(1, aimS.ramp + dt * 3)
			local alpha = cfg.hardLock and 1 or (cfg.strength / 100) * aimS.ramp
			local goal = CFrame.lookAt(cam.CFrame.Position, bestPart.Position)
			if alpha >= 0.999 then cam.CFrame = goal
			elseif alpha > 0 then cam.CFrame = cam.CFrame:Lerp(goal, 1 - (1 - alpha) ^ (dt * 60)) end
		end
	elseif aimS.t then
		-- perdeu o alvo: pausa e depois volta a força suavemente
		aimS.t = nil
		aimS.ramp = 0
		aimS.holdUntil = now + cfg.pause / 1000
	end
	local txt, col
	if best then txt, col = string.format(tr("Mirando: %s"), best.DisplayName), C.green
	elseif blocked then txt, col = tr("Bloqueado: parede"), C.red
	elseif teamIg then txt, col = tr("Ignorado: seu time"), C.blue
	elseif listIg then txt, col = tr("Ignorado: sua lista"), C.blue end
	status.Visible = cfg.aimMsg and txt ~= nil
	if txt then status.Text, status.TextColor3 = txt, col end
end

-- teclas: aimbot toggle / segurar
local function holdBegin()
	if hold.on then return end
	hold.on, hold.prev = true, cfg.aim
	setVal("aim", true)
end
local function holdEnd()
	if not hold.on then return end
	hold.on = false
	setVal("aim", hold.prev)
end
track(UIS.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.Keyboard or i.KeyCode == Enum.KeyCode.Unknown then return end
	local name = i.KeyCode.Name
	if binding then
		local k = binding
		binding = nil
		if i.KeyCode == Enum.KeyCode.Escape then
		elseif i.KeyCode == Enum.KeyCode.Backspace then setVal(k, "")
		else
			local other = (k == "aimKey") and "holdKey" or "aimKey"
			if cfg[other] == name then setVal(other, "") end
			setVal(k, name)
		end
		keyW[k].stop()
		return
	end
	if UIS:GetFocusedTextBox() then return end
	if cfg.aimKey ~= "" and name == cfg.aimKey then setVal("aim", not cfg.aim)
	elseif cfg.holdKey ~= "" and name == cfg.holdKey then holdBegin() end
end))
track(UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Keyboard and cfg.holdKey ~= "" and i.KeyCode.Name == cfg.holdKey then holdEnd() end
end))
track(UIS.WindowFocusReleased:Connect(holdEnd))

------------------------------------------------------------
-- EXTRAS: Anti-AFK
------------------------------------------------------------
pcall(function()
	local VU = svc("VirtualUser")
	track(LP.Idled:Connect(function()
		if cfg.antiAfk then pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end) end
	end))
end)

------------------------------------------------------------
-- LOOPS E LIMPEZA POR JOGADOR
------------------------------------------------------------
local espAcc = 0
track(RunService.Heartbeat:Connect(function(dt)
	pcall(modWalk)
	pcall(modFly)
	espAcc = espAcc + dt
	if espAcc >= 0.1 then espAcc = 0 pcall(refreshESP) end
end))
track(RunService.Stepped:Connect(function() pcall(modNoclip) end))
pcall(function() RunService:UnbindFromRenderStep("WaveXAim") end)
pcall(function() RunService:UnbindFromRenderStep("WaveXVisual") end)
RunService:BindToRenderStep("WaveXAim", Enum.RenderPriority.Last.Value, function(dt) pcall(aimStep, dt) end)
RunService:BindToRenderStep("WaveXVisual", Enum.RenderPriority.Last.Value + 1, function()
	pcall(modView)
	pcall(updTracers)
	pcall(updRadar)
	pcall(updCross)
end)
track(Players.PlayerRemoving:Connect(function(p)
	local d = esp[p]
	if d then killD(d) kill(d.tr) esp[p] = nil end
	local dt = dots[p]
	if dt then kill(dt) dots[p] = nil end
	local pc = pconn[p]
	if pc then
		for _, c in ipairs(pc) do pcall(function() c:Disconnect() end) end
		pconn[p] = nil
	end
	hlAllowed[p] = nil
end))

------------------------------------------------------------
-- DESCARREGAR
------------------------------------------------------------
unload = function()
	if not alive then return end
	for _, k in ipairs({ "speed", "jump", "infJump", "fly", "noclip", "espOutline", "espName", "espBar", "espItem", "espTracer", "radar", "cross", "fullbright", "fov", "zoom", "aim" }) do
		cfg[k] = false
	end
	pcall(modWalk) pcall(modFly) pcall(modNoclip) pcall(modView)
	alive = false
	pcall(function() RunService:UnbindFromRenderStep("WaveXAim") end)
	pcall(function() RunService:UnbindFromRenderStep("WaveXVisual") end)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, pc in pairs(pconn) do
		for _, c in ipairs(pc) do pcall(function() c:Disconnect() end) end
	end
	pconn = {}
	for _, d in pairs(esp) do killD(d) kill(d.tr) end
	esp = {}
	for _, dt in pairs(dots) do kill(dt) end
	dots = {}
	kill(espFolder)
	kill(gui)
	if genv.WaveXUnload == unload then genv.WaveXUnload = nil end
end
genv.WaveXUnload = unload
note("Carregado")
