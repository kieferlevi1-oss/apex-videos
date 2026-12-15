--!strict
-- Kleine UI-Bibliothek: einheitlicher Look (runde Ecken, Umrandung, kräftige Farben).

local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Ui = {}

Ui.Colors = {
	Panel = Color3.fromRGB(30, 40, 70),
	PanelLight = Color3.fromRGB(45, 60, 100),
	Stroke = Color3.fromRGB(15, 20, 40),
	Text = Color3.new(1, 1, 1),
	Sub = Color3.fromRGB(190, 200, 230),
	Green = Color3.fromRGB(60, 200, 90),
	Red = Color3.fromRGB(230, 70, 70),
	Blue = Color3.fromRGB(60, 140, 255),
	Gold = Color3.fromRGB(255, 190, 40),
	Pink = Color3.fromRGB(255, 90, 170),
	Purple = Color3.fromRGB(150, 80, 240),
	Grey = Color3.fromRGB(110, 115, 130),
}

Ui.Font = Enum.Font.FredokaOne

function Ui.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = props.Parent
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
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Ui.corner(radius: number?): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function Ui.stroke(thickness: number?, color: Color3?): UIStroke
	return Ui.new("UIStroke", { Thickness = thickness or 3, Color = color or Ui.Colors.Stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Ui.textStroke(): UIStroke
	return Ui.new("UIStroke", { Thickness = 2, Color = Ui.Colors.Stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

function Ui.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return Ui.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function Ui.label(props: { [string]: any }): TextLabel
	local defaults = {
		BackgroundTransparency = 1,
		Font = Ui.Font,
		TextColor3 = Ui.Colors.Text,
		TextScaled = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	local l = Ui.new("TextLabel", defaults)
	Ui.textStroke().Parent = l
	return l
end

-- Knopf mit kleinem Drück-Effekt
function Ui.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local defaults = {
		BackgroundColor3 = Ui.Colors.Blue,
		Font = Ui.Font,
		TextColor3 = Ui.Colors.Text,
		TextScaled = true,
		AutoButtonColor = true,
	}
	for k, v in props do
		defaults[k] = v
	end
	local b = Ui.new("TextButton", defaults)
	Ui.corner(10).Parent = b
	Ui.stroke(3).Parent = b
	Ui.textStroke().Parent = b
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }).Parent = b
	local scale = Ui.new("UIScale", { Scale = 1, Parent = b })
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		scale.Scale = 1
	end)
	b.Activated:Connect(onClick)
	return b
end

export type Panel = {
	Frame: Frame,
	Body: Frame,
	Title: TextLabel,
	Open: () -> (),
	Close: () -> (),
	Toggle: () -> (),
	IsOpen: () -> boolean,
	OnOpen: BindableEvent,
}

local openPanel: Panel? = nil

local function usingGamepad(): boolean
	return string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
end

-- Offenes Fenster schließen (B-Knopf am Controller). true = es war eins offen
function Ui.CloseOpen(): boolean
	if openPanel then
		openPanel.Close()
		return true
	end
	return false
end

-- Fenster in der Bildschirmmitte mit Titel und X
function Ui.panel(parent: Instance, title: string, color: Color3): Panel
	local frame = Ui.new("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.62, 0.7),
		BackgroundColor3 = Ui.Colors.Panel,
		Visible = false,
		Parent = parent,
	})
	Ui.new("UISizeConstraint", { MaxSize = Vector2.new(760, 560), MinSize = Vector2.new(320, 260), Parent = frame })
	Ui.corner(18).Parent = frame
	Ui.stroke(5).Parent = frame
	local header = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = color, Parent = frame })
	Ui.corner(18).Parent = header
	local titleLabel = Ui.label({ Text = title, Size = UDim2.new(1, -120, 1, -10), Position = UDim2.new(0, 16, 0, 5), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local body = Ui.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 62), Size = UDim2.new(1, -24, 1, -74), Parent = frame })
	local uiScale = Ui.new("UIScale", { Scale = 1, Parent = frame })

	local panel: Panel
	local onOpen = Instance.new("BindableEvent")
	local function close()
		frame.Visible = false
		if openPanel == panel then
			openPanel = nil
			GuiService.SelectedObject = nil
		end
	end
	local function open()
		if openPanel and openPanel ~= panel then
			openPanel.Close()
		end
		openPanel = panel
		frame.Visible = true
		uiScale.Scale = 0.8
		TweenService:Create(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		onOpen:Fire()
		if usingGamepad() then
			GuiService:Select(frame)
		end
	end
	panel = {
		Frame = frame,
		Body = body,
		Title = titleLabel,
		Open = open,
		Close = close,
		Toggle = function()
			if frame.Visible then
				close()
			else
				open()
			end
		end,
		IsOpen = function()
			return frame.Visible
		end,
		OnOpen = onOpen,
	}
	Ui.button({ Text = "X", BackgroundColor3 = Ui.Colors.Red, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(40, 40), Parent = header }, close)
	return panel
end

function Ui.scroll(parent: Instance, props: { [string]: any }?): ScrollingFrame
	local defaults = {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		BorderSizePixel = 0,
		Parent = parent,
	}
	if props then
		for k, v in props do
			defaults[k] = v
		end
	end
	return Ui.new("ScrollingFrame", defaults)
end

function Ui.clear(container: Instance)
	for _, c in container:GetChildren() do
		if not c:IsA("UIGridStyleLayout") and not c:IsA("UIPadding") and not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end

return Ui
