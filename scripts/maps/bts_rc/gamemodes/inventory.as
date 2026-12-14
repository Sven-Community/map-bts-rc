/**
*   Copyright (c) 2026 Mikk155 and contributors of bts_rc
*
*   Permission is hereby granted, free of charge, to any person obtaining a copy
*   of this software to use, copy, modify, merge, publish, distribute, sublicense,
*   and/or sell copies of the Software under the following conditions:
*
*   A reference to the original project must be included in all copies or substantial
*   portions of the Software. This must include, at minimum, a URL to:
*   https://github.com/Sven-Community/map-bts-rc
*
*   The above copyright notice and this permission notice shall be included in all
*   copies of the Software when distributed as a whole.
*
*   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
**/

namespace InventoryItem
{
    void Activate( CBaseEntity@ activator, CBaseEntity@ caller, USE_TYPE useType, float value )
    {
        CBasePlayer@ player;
        CItemInventory@ itemInventory;

        if( activator is null
        || caller is null
        || !activator.IsPlayer()
        || ( @player = cast<CBasePlayer@>( activator ) ) is null
        || ( @itemInventory = cast<CItemInventory@>( caller ) ) is null )
            return;

        dictionary@ data = player.GetUserData();

        string equipItemName = string( itemInventory.pev.netname );

        if( !equipItemName.IsEmpty() )
        {
            string message;

            ASWeaponConfig@ weaponConfig = g_WeaponsConfig.GetContext( equipItemName );

            if( weaponConfig !is null )
            {
                CBasePlayerWeapon@ weapon = cast<CBasePlayerWeapon@>( player.HasNamedPlayerItem( equipItemName ) );

                // An actual weapon.
                if( weapon !is null )
                {
                    // Melee weapons
                    if( weaponConfig.primary_maxammo == WEAPON_NOCLIP )
                    {
                        snprintf( message, "You've already equiped %1\n", itemInventory.m_szDisplayName );
                        ChatColor::Say( player, ChatColor::Color::Red, message, player, true );
                        return;
                    }
                    // Full ammo
                    else if( weapon.m_iPrimaryAmmoType >= 0 && weapon.m_iPrimaryAmmoType < int( MAX_AMMO_TYPES )
                    && player.m_rgAmmo( weapon.m_iPrimaryAmmoType ) == weaponConfig.primary_maxammo )
                    {
                        if( gpEquipment.m_Logger.get() !is null && gpEquipment.m_Logger.get().trace.active )
                            gpEquipment.m_Logger.get().trace( "Player \"{}\" already has maximum ammo for \"{}\".", { player.pev.netname, equipItemName } );

                        snprintf( message, "You're full of ammo for %1\n", itemInventory.m_szDisplayName );
                        ChatColor::Say( player, ChatColor::Color::Red, message, player, true );
                        return;
                    }

                    Player::GiveItem( player, equipItemName, null, false, true );
                }
                else if( equipItemName == "antidote" )
                {
                    float antidoteTime;

                    if( data.get( "antidote", antidoteTime ) && antidoteTime > g_Engine.time )
                    {
                        snprintf( message, "You've already equiped %1\n", itemInventory.m_szDisplayName );
                        ChatColor::Say( player, ChatColor::Color::Red, message, player, true );
                        return;
                    }

                    // 60 seconds in harder difficulty, 60 additional seconds for every difficulty level down.
                    antidoteTime = ( 60.0f * ( Difficulty::__Size__ - Difficulty::Level() ) );

                    HUDSpriteParams hudParams;
                    hudParams.fadeinTime = 0.0;
                    hudParams.fadeoutTime = 0.0;
                    hudParams.holdTime = antidoteTime;
                    hudParams.effect = HUD_EFFECT::HUD_EFFECT_NONE;
                    hudParams.channel = 1;
                    hudParams.spritename = "bts_rc/bts_rc_snapbug.spr";
                    hudParams.x = 0.002;
                    hudParams.y = 0.88;
                    hudParams.color1 = RGBA_WHITE;
                    hudParams.frame = 0;

                    g_PlayerFuncs.HudCustomSprite( player, hudParams );

                    data[ "antidote" ] = g_Engine.time + antidoteTime;
                }
                // Assume ammo/item
                else
                {
                    Player::GiveItem( player, equipItemName, null, false, true );
                }

                snprintf( message, "Equiped %1\n", itemInventory.m_szDisplayName );
                ChatColor::Say( player, ChatColor::Color::Green, message, player, true );

                if( gpEquipment.m_Logger.get() !is null && gpEquipment.m_Logger.get().debug.active )
                    gpEquipment.m_Logger.get().debug( "Player \"{}\" equipped inventory item \"{}\".", { player.pev.netname, equipItemName } );
            }
        }

        if( gpEquipment.m_Logger.get() !is null && gpEquipment.m_Logger.get().error.active )
            gpEquipment.m_Logger.get().error( "Unknown item with name \"{}\" for item_inventory at \"{}\".", { equipItemName, String::from_Vector( itemInventory.pev.origin, true ) } );

        itemInventory.Destroy();
    }
}
