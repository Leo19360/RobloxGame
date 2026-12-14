--!strict
-- Boutique des améliorations du treuil. Le prix et l'achat sont vérifiés par le serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Upgrades = require(Shared.Config.Upgrades)
local Remotes = require(Shared.Remotes)

local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)

local Shop = {}

local _, body = Hud.makeWindow("Shop", "Améliorations du treuil", Color3.fromRGB(255, 150, 30))
Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })

type Row = { level: TextLabel, info: TextLabel, buy: TextButton }
local rows: { [string]: Row } = {}

for i, u in Upgrades.list do
	local row = Ui.panel({ Name = u.id, Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Ui.PANEL, LayoutOrder = i, Parent = body })
	Ui.label({ Size = UDim2.new(0.5, 0, 0, 28), Position = UDim2.fromOffset(12, 4), Text = u.name, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
	local info = Ui.label({ Size = UDim2.new(0.55, 0, 0, 22), Position = UDim2.fromOffset(12, 34), Text = "", Font = Ui.BODY, TextColor3 = Color3.fromRGB(200, 205, 220), TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
	local level = Ui.label({ Size = UDim2.fromOffset(90, 26), Position = UDim2.new(0.55, 0, 0, 18), Text = "", Font = Ui.BODY, Parent = row })
	local buy = Ui.button({ Size = UDim2.fromOffset(170, 46), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Text = "", BackgroundColor3 = Ui.GREEN, Parent = row }, function()
		Sfx.play("buy")
		Remotes.BuyUpgrade:FireServer(u.id)
	end)
	rows[u.id] = { level = level, info = info, buy = buy }
end

local function refresh(profile: any)
	if not profile then
		return
	end
	for _, u in Upgrades.list do
		local row = rows[u.id]
		local lvl = profile.upgrades[u.id] or 1
		row.level.Text = string.format("Niv. %d/%d", lvl, u.maxLevel)
		if lvl >= u.maxLevel then
			row.info.Text = u.format(u.value(lvl)) .. " (max)"
			row.buy.Text = "MAX"
			row.buy.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
		else
			local price = Upgrades.cost(u, lvl)
			row.info.Text = string.format("%s → %s", u.format(u.value(lvl)), u.format(u.value(lvl + 1)))
			row.buy.Text = Ui.formatMoney(price)
			row.buy.BackgroundColor3 = if profile.money >= price then Ui.GREEN else Color3.fromRGB(120, 70, 70)
		end
	end
end
State.observe(refresh)

Hud.addMenuButton("Treuil", Color3.fromRGB(255, 150, 30), 1, function()
	Hud.openPanel("Shop")
end)
Hud.registerOpener("Shop", function()
	Hud.openPanel("Shop")
end)

return Shop
