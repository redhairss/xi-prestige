"""Puts the module in the server's modules/prestige folder. No database, no program files. Your settings file is kept on updates."""
import os

FILES = "files/prestige/lua"


def install(ctx):
    target = os.path.join(ctx.server_dir, "modules", "prestige", "lua")
    ctx.install_file(FILES + "/prestige.lua", os.path.join(target, "prestige.lua"))
    ctx.install_file(FILES + "/prestige_af.lua", os.path.join(target, "prestige_af.lua"))
    settings = os.path.join(target, "prestige_settings.lua")
    if os.path.exists(settings):
        ctx.log("Your prestige_settings.lua was kept.")
    else:
        ctx.install_file(FILES + "/prestige_settings.lua", settings)
