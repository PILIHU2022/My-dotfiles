-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/Configuring/Start/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")

------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
  output = "",
  mode = "preferred",
  position = "auto",
  scale = "auto",
})

---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal = "kitty"
local fileManager = "thunar"
local menu = "fuzzel"

-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function ()
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

hl.on("hyprland.start", function()
  -- 终端改为在合成器里直接起（原先由 kitty.service 托管，该 unit 已删除）。
  -- 理由：systemd 启动的 kitty 拿不到合成器注入的环境（HYPRLAND_INSTANCE_SIGNATURE
  -- 等），窗口规则/ hyprctl 相关行为会与手动启动不一致；而且终端本来就是
  -- “关了就是关了”，不需要 Restart= 语义。
  hl.exec_cmd(terminal)
  -- polkit 认证代理已改为声明式：hyprland-autostart.target 里
  -- Wants=hyprpolkitagent.service，随 graphical-session.target 一起拉起。
  -- 原先这里的 `systemctl --user start hyprpolkitagent` 已删除；如果哪天 target
  -- 没被拉起（graphical-session.target.wants/ 软链接失效），把那一行加回来即可
  -- ——它只对未启动的 unit 生效，重复调用是幂等的。
  -- KDE DrKonqi 会在非 KDE 会话下因 kwalletd6 等启动崩溃而弹出“服务崩溃”通知。
  -- 屏蔽其 socket，避免每次开机 mako 弹出这条无意义通知，同时不影响 mako 本身。
  -- 这一条保留：mask 是策略而不是“启动应用”，而且 --now 会顺手停掉已在跑的 socket，
  -- 单靠仓库里放一个指向 /dev/null 的软链接做不到这一点。
  hl.exec_cmd("systemctl --user mask --now drkonqi-coredump-launcher.socket 2>/dev/null || true")
end)

-- [[ 已迁移到 systemd user service 管理
-- hl.on("hyprland.start", function()
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("mako")
--   hl.exec_cmd(
--     "waybar"
--     -- "waybar -c ~/.config/hypr/waybar/config.jsonc -s ~/.config/hypr/waybar/style/style-dark.css"
--   )
--   hl.exec_cmd("fcitx5 -d --replace")
--   hl.exec_cmd("swww-daemon & swww img ~/Pictures/Wallpapers/Raiden_Shogun_Wallpaper.jpg")
--   -- polkit
--   hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
-- end)
-- ]]

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- change to qt6ct if you have that
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- QT
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

-- GTK / Theme
hl.env("GDK_SCALE", "1")
hl.env("GDK_DPI_SCALE", "1")
hl.env("HYPRCURSOR_THEME", "breeze_dark")
hl.env("XCURSOR_THEME", "breeze_dark")
hl.env("GDK_BACKEND", "wayland, x11")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("GTK_THEME", "catppuccin-mocha-blue-standard+default")
hl.env("QT_STYLE_OVERRIDE", "kvantum")

-- Screenshot
-- hl.env("")

hl.env("VDPAU", "radeonsi")
hl.env("LIBVA_DRIVER_NAME", "radeonsi")

-- 设置 GTK 黑暗主题（每次启动 Hyprland 时应用）
-- 注意：需要安装 catppuccin-gtk-theme-mocha 包
hl.exec_cmd(
  "gsettings set org.gnome.desktop.interface gtk-theme 'catppuccin-mocha-blue-standard+default'"
)
hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme 'breeze-dark'")
hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'breeze_dark'")

-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")

-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
  general = {
    gaps_in = 5,
    gaps_out = 20,

    border_size = 2,

    col = {
      active_border = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
      inactive_border = "rgba(595959aa)",
    },

    -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
    resize_on_border = false,

    -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
    allow_tearing = false,

    layout = "dwindle",
  },

  decoration = {
    rounding = 5,
    rounding_power = 2,

    -- Change transparency of focused and unfocused windows
    active_opacity = 1.0,
    inactive_opacity = 1.0,

    shadow = {
      enabled = true,
      range = 4,
      render_power = 3,
      color = 0xee1a1a1a,
    },

    blur = {
      enabled = true,
      size = 3,
      passes = 1,
      vibrancy = 0.1696,
    },
  },

  animations = {
    enabled = true,
  },
})

-- Default curves and animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

-- Default springs
hl.curve("easy", { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, spring = "easy" })
hl.animation({
  leaf = "windowsIn",
  enabled = true,
  -- speed = 4.1,
  speed = 1.96,
  spring = "easy",
  style = "popin 87%",
})
hl.animation({
  leaf = "windowsOut",
  enabled = true,
  speed = 1.49,
  bezier = "linear",
  style = "popin 87%",
})
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({
  leaf = "layersIn",
  enabled = true,
  speed = 4,
  bezier = "easeOutQuint",
  style = "fade",
})
hl.animation({
  leaf = "layersOut",
  enabled = true,
  speed = 1.5,
  bezier = "linear",
  style = "fade",
})
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({
  leaf = "workspaces",
  enabled = true,
  speed = 1.94,
  bezier = "almostLinear",
  style = "fade",
})
hl.animation({
  leaf = "workspacesIn",
  enabled = true,
  speed = 1.21,
  bezier = "almostLinear",
  style = "fade",
})
hl.animation({
  leaf = "workspacesOut",
  enabled = true,
  speed = 1.94,
  bezier = "almostLinear",
  style = "fade",
})
hl.animation({ leaf = "zoomFactor", enabled = true, speed = 7, bezier = "quick" })

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
  dwindle = {
    preserve_split = true, -- You probably want this
  },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
  master = {
    new_status = "master",
  },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
  scrolling = {
    fullscreen_on_one_column = true,
  },
})

----------------
----  MISC  ----
----------------

hl.config({
  misc = {
    force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
    disable_hyprland_logo = false, -- If true disables the random hyprland logo / anime girl background. :(
  },
})

---------------
---- INPUT ----
---------------

hl.config({
  input = {
    kb_layout = "us",
    kb_variant = "",
    kb_model = "",
    kb_options = "",
    kb_rules = "",

    follow_mouse = 1,

    sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

    touchpad = {
      natural_scroll = false,
    },
  },
})

hl.config({
  cursor = {
    sync_gsettings_theme = true,
  },
})

hl.gesture({
  fingers = 3,
  direction = "horizontal",
  action = "workspace",
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
  name = "epic-mouse-v1",
  sensitivity = -0.5,
})

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Set key to change layout(Vertical/Horizontal)
hl.bind(mainMod .. " + W", hl.dsp.layout("togglesplit"))

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + return", hl.dsp.exec_cmd(terminal))
local closeWindowBind = hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)
hl.bind(
  mainMod .. " + SHIFT + M",
  hl.dsp.exec_cmd(
    "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch exit"
  )
)
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + S", hl.dsp.layout("togglesplit")) -- dwindle only

hl.bind(mainMod .. " + F", hl.dsp.exec_cmd("firefox"))

-- 暂停等歌曲快捷键
hl.bind("CTRL + ALT + space", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("CTRL + ALT + left", hl.dsp.exec_cmd("playerctl previous"))
hl.bind("CTRL + ALT + right", hl.dsp.exec_cmd("playerctl next"))

-- 将当前窗口发送到特殊工作区
hl.bind(mainMod .. " + ALT + grave", hl.dsp.window.move({ workspace = "special:magic" }))
-- 显示和隐藏特殊工作区
hl.bind(mainMod .. " + grave", hl.dsp.workspace.toggle_special("magic"))

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
  local key = i % 10 -- 10 maps to key 0
  hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind(
  "XF86AudioRaiseVolume",
  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86AudioLowerVolume",
  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86AudioMute",
  hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86AudioMicMute",
  hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86MonBrightnessUp",
  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),
  { locked = true, repeating = true }
)
hl.bind(
  "XF86MonBrightnessDown",
  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),
  { locked = true, repeating = true }
)

-- Requires playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- 重启Fcitx5
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("fcitx5 -r"))

-- 调节音量(支持长按一直调节)
hl.bind(
  "CTRL + ALT + up",
  hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ +5%"),
  { repeating = true }
)
hl.bind(
  "CTRL + ALT + down",
  hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ -5%"),
  { repeating = true }
)

-- 调节亮度(支持长按一直调节)
-- hl.bind(mainMod .. " + 112", hl.dsp.exec_cmd("ddcutil setvcp 10 + 5"), { repeating = true })
-- hl.bind(mainMod .. " + 117", hl.dsp.exec_cmd("ddcutil setvcp 10 - 5"), { repeating = true })

-- 打开missioncenter(类似于任务管理器)
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("missioncenter"))

-- Open Tor Browser
-- hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("torbrowser-launcher"))

-- 打开OBS
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("obs"))

-- CopyQ 菜单
-- hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("copyq menu"))

-- Screenshot 截图
-- hl.bind("ALT + J", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))
hl.bind("ALT + J", hl.dsp.exec_cmd('mark-shot'))
-- hl.bind("ALT + K", hl.dsp.exec_cmd('grim -g "$(slurp)" - | swappy -f -'))
-- hl.bind("ALT + K", hl.dsp.exec_cmd('grim -g "$(slurp)" - | satty -f -'))
hl.bind("ALT + K", hl.dsp.exec_cmd('mark-shot'))
hl.bind(
  "Print",
  hl.dsp.exec_cmd(
    "grim -l 2 ~/Pictures/Screenshot/grim-fullscreen-$(date '+%Y%m%d-%H:%M:%S').png && notify-send 'Took screenshot successfully!'"
  )
)
hl.bind(
  "CTRL + Print",
  hl.dsp.exec_cmd(
    "grim -l 2 -c ~/Pictures/Screenshot/grim-fullscreen-$(date '+%Y%m%d-%H:%M:%S')-WC.png && notify-send 'Took screenshot successfully!(With cursor)'"
  )
)

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
  -- Ignore maximize requests from all apps. You'll probably like this.
  name = "suppress-maximize-events",
  match = { class = ".*" },

  suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
  -- Fix some dragging issues with XWayland
  name = "fix-xwayland-drags",
  match = {
    class = "^$",
    title = "^$",
    xwayland = true,
    float = true,
    fullscreen = false,
    pin = false,
  },

  no_focus = true,
})

-- Custom Rules
hl.window_rule({
  name = "floating satty",
  match = {
    class = "com.gabm.satty",
    title = "satty",
  },

  float = true,
})

-- Fcitx5 XWayland 输入法候选/预编辑窗（class=fcitx）是独立窗口。
-- 不设规则时 Hyprland 会给它叠加窗口边框、阴影和动画；候选栏的额外描边即由此而来。
-- 只关闭合成器装饰，不改 Fcitx5 自身主题。
hl.window_rule({
  name = "fcitx-popup-no-decoration",
  match = { class = "^fcitx$", xwayland = true },
  float = true,
  no_focus = true,
  no_initial_focus = true,
  no_anim = true,
  border_size = 0,
  no_shadow = true,
  no_blur = true,
  rounding = 0,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- DMS/Quickshell layer surfaces: 不在合成器里 tween DMS 的 bar/popup 移动
-- （只补层动画规则，不引入 DMS 生成的 gaps/layout/input 配置）
hl.layer_rule({ match = { namespace = "^(quickshell)$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^dms:.*" }, no_anim = true })

-- Hyprland-run windowrule
hl.window_rule({
  name = "move-hyprland-run",
  match = { class = "hyprland-run" },

  move = "20 monitor_h-120",
  float = true,
})

-- Waybar 通知历史查看器（zenity --text-info）浮动显示，避免被平铺
hl.window_rule({
  name = "float waybar notification viewer",
  match = { title = "通知历史" },
  float = true,
})

-- DMS Include Configs
require("dms.windowrules")
require("dms.binds")
require("dms.binds-user")
require("dms.input")
