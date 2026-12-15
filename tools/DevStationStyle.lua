-- Edit the three values below. Run in Edit mode, or on the server during Play.
local PLOT_ID = 1
local SLOT_INDEX = 1
local STYLE_ID = 12 -- 01..20, same numbering as the concepts
local Builder = require(game.ReplicatedStorage.Shared.PlotBuilder)
local plot = assert(workspace.PlayerPlots:FindFirstChild("Plot_"..PLOT_ID),"Plot not found")
Builder.SetStationStyle(plot,SLOT_INDEX,STYLE_ID)
print(("[StationStyle] Plot %d / slot %d -> design %02d"):format(PLOT_ID,SLOT_INDEX,STYLE_ID))
