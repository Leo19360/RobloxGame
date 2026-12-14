--!strict
-- Petits outils pour créer une interface cohérente (panneaux sombres, coins arrondis, contours colorés).

local Ui = {}

Ui.FONT = Enum.Font.FredokaOne
Ui.BODY = Enum.Font.GothamBold
Ui.DARK = Color3.fromRGB(22, 24, 32)
Ui.PANEL = Color3.fromRGB(32, 35, 46)
Ui.ACCENT = Color3.fromRGB(255, 190, 30)
Ui.GREEN = Color3.fromRGB(70, 200, 100)
Ui.RED = Color3.fromRGB(230, 70, 60)
Ui.WHITE = Color3.new(1, 1, 1)

function Ui.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Ui.corner(radius: number?): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Ui.stroke(color: Color3?, thickness: number?): UIStroke
	return Ui.new("UIStroke", {
		Color = color or Color3.fromRGB(0, 0, 0),
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return Ui.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function Ui.panel(props: { [string]: any }): Frame
	local frame = Ui.new("Frame", props, { Ui.corner(14), Ui.stroke(Color3.fromRGB(70, 75, 95), 2) })
	if props.BackgroundColor3 == nil then
		frame.BackgroundColor3 = Ui.PANEL
	end
	return frame
end

function Ui.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = Ui.FONT,
		TextColor3 = Ui.WHITE,
		TextScaled = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	local l = Ui.new("TextLabel", defaults)
	Ui.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.2, Parent = l })
	return l
end

function Ui.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local defaults = {
		AutoButtonColor = true,
		Font = Ui.FONT,
		TextColor3 = Ui.WHITE,
		TextScaled = true,
		BackgroundColor3 = Ui.ACCENT,
	}
	for k, v in props do
		defaults[k] = v
	end
	local b = Ui.new("TextButton", defaults, { Ui.corner(12), Ui.stroke(Color3.fromRGB(0, 0, 0), 2.5) })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = b })
	b.Activated:Connect(onClick)
	return b
end

function Ui.formatMoney(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (formatted:gsub("^ ", "")) .. " $"
end

-- Revenu par seconde : une décimale tant qu'il est petit et pas entier (multiplicateur de renaissance)
function Ui.formatRate(n: number): string
	if n < 100 and n ~= math.floor(n) then
		return (string.format("%.1f", n):gsub("%.", ","))
	end
	return Ui.formatNumber(n)
end

function Ui.formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (formatted:gsub("^ ", ""))
end

return Ui
