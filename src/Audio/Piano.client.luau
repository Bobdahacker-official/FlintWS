-- Harbor, an arrangement of the original recording for the client's bundled G4 chime.
-- Score rows hold an offset in seconds followed by the notes in the voicing.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local listener = game:GetService("Players").LocalPlayer
local score = {
	{ 0, 38, 54 },
	{ 0.72, 57, 61, 64, 69 },
	{ 1.12, 73 },
	{ 1.34, 47 },
	{ 1.87, 74 },
	{ 2.09, 57, 61, 66 },
	{ 2.54, 71 },
	{ 2.72, 40, 59 },
	{ 3.16, 73 },
	{ 3.42, 59, 62, 67, 74 },
	{ 3.9, 67 },
	{ 4.12, 45 },
	{ 4.61, 64 },
	{ 4.82, 61, 67, 70 },
	{ 5.24, 69 },
	{ 5.48, 38 },
	{ 6.17, 57, 61, 64, 66, 73 },
	{ 6.6, 74 },
	{ 6.85, 47 },
	{ 7.54, 57, 61, 62, 66 },
	{ 8.22, 40, 59, 62, 67, 71 },
	{ 8.72, 64, 73 },
	{ 8.93, 59, 67, 71 },
	{ 9.12, 62, 74 },
	{ 9.59, 45, 70 },
	{ 10.27, 58, 61, 64, 67 },
	{ 10.97, 38 },
	{ 11.4, 73, 78 },
	{ 11.64, 57, 61, 64, 66 },
	{ 12.1, 73 },
	{ 12.33, 47 },
	{ 12.79, 74 },
	{ 13.02, 57, 61, 66, 78 },
	{ 13.45, 71 },
	{ 13.7, 40, 59 },
	{ 14.15, 73 },
	{ 14.39, 59, 62, 67, 74 },
	{ 14.84, 67 },
	{ 15.07, 45 },
	{ 15.76, 59, 64, 67, 71 },
	{ 16.21, 69 },
	{ 16.44, 42 },
	{ 17.13, 57, 61, 64, 69 },
	{ 17.58, 75 },
	{ 17.81, 47 },
	{ 18.5, 57, 63, 66, 75 },
	{ 19.18, 40, 59, 67, 78 },
	{ 19.87, 59, 64, 67, 71 },
	{ 20.56, 45, 67 },
	{ 21.25, 59, 64, 67, 71, 74 },
	{ 21.72, 38, 57, 62, 66, 69, 73 },
}

local source =
	workspace:WaitForChild("Atlantic"):WaitForChild("Reception"):WaitForChild("Piano lounge"):WaitForChild("Keybed")

local function play(row)
	for i = 2, #row do
		local tone = Instance.new("Sound")
		tone.Name = "Harbor"
		tone.SoundId = "rbxasset://sounds/volume_slider.ogg"
		tone.PlaybackSpeed = 2 ^ ((row[i] - 67) / 12)
		tone.Volume = if i == #row then 0.32 else 0.17
		tone.RollOffMinDistance = 12
		tone.RollOffMaxDistance = 78
		tone.Parent = source
		tone:Play()
		Debris:AddItem(tone, 6)
	end
end

local cursor, last, connection = 1, -1, nil
local function sync()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	local start = source:GetAttribute("FirstBeat")
	if not start then
		return
	end
	cursor, last = 1, -1
	connection = RunService.Heartbeat:Connect(function()
		local elapsed = workspace:GetServerTimeNow() - start
		if elapsed < 0 then
			return
		end
		local t = elapsed % 24
		if t < last then
			cursor = 1
		end
		last = t
		while score[cursor] and score[cursor][1] <= t do
			if t - score[cursor][1] < 0.15 and listener:GetAttribute("AtlanticAudio") ~= false then
				play(score[cursor])
			end
			cursor += 1
		end
	end)
end
source:GetAttributeChangedSignal("FirstBeat"):Connect(sync)
sync()
