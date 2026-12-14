savedcmd_dsi_dcs.mod := printf '%s\n'   dsi_dcs.o | awk '!x[$$0]++ { print("./"$$0) }' > dsi_dcs.mod
