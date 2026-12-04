local wezterm = require("wezterm")

local config = wezterm.config_builder()

-- Resize after the GUI has attached, rather than during window creation.
wezterm.on("gui-attached", function()
	local workspace = wezterm.mux.get_active_workspace()
	for _, window in ipairs(wezterm.mux.all_windows()) do
		if window:get_workspace() == workspace then
			window:gui_window():maximize()
		end
	end
end)

config.font = wezterm.font("PlemolJP35 Console NF Light")
config.font_size = 13

config.window_background_opacity = 0.95
-- Keep resizing enabled; NONE can prevent maximizing on macOS.
config.window_decorations = "RESIZE"
if wezterm.target_triple:find("apple-darwin", 1, true) then
	config.window_decorations = "RESIZE | MACOS_FORCE_SQUARE_CORNERS"
end
config.window_padding = { left = 0, right = 0, top = 0, bottom = 0 }
config.hide_tab_bar_if_only_one_tab = true
config.send_composed_key_when_left_alt_is_pressed = false
config.send_composed_key_when_right_alt_is_pressed = false
config.term = "tmux-256color"

config.ssh_domains = {
	{
		name = "prox-docker",
		remote_address = "192.168.5.214",
		username = "kovaxs",
		ssh_option = {
			identityfile = wezterm.home_dir .. "/.ssh/ansible",
		},
	},
}

config.colors = {
	background = "#1d2021",
	foreground = "#d4be98",
	-- Gruvbox warm off-white.
	cursor_bg = "#ebdbb2",
	cursor_border = "#ebdbb2",
	cursor_fg = "#1d2021",
	ansi = { "#32302f", "#ea6962", "#a9b665", "#d8a657", "#7daea3", "#d3869b", "#89b482", "#d4be98" },
	brights = { "#32302f", "#ea6962", "#a9b665", "#d8a657", "#7daea3", "#d3869b", "#89b482", "#d4be98" },
}

return config
