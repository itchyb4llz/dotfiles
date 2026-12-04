-- Extra autostart processes.
-- o.launch_on_start("my-service")
o.launch_on_start("hyprsunset")
-- New herdr-app spaces get the pharmasyncv2 layout: nvim watch over a shell | claude.
o.launch_on_start("herdr-space-template")
-- Open and arrange the workspace-1 set (Emacs tasks/stoicism/agenda + herdr)
-- on the external's workspace 1, or the laptop's when no external is plugged in.
o.launch_on_start("ws1-layout --startup")
