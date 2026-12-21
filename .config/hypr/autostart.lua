-- Extra autostart processes.
-- o.launch_on_start("my-service")
o.launch_on_start("hyprsunset")
-- New herdr-app spaces and tabs get two stacked shells, the top one tall.
o.launch_on_start("herdr-space-template")
-- Open and arrange the workspace-1 set (Notion, Emacs tasks/stoicism/agenda + herdr app)
-- on the monitor's own workspace 1.
o.launch_on_start("ws1-layout --startup")
