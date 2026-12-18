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

funcdef CBaseEntity@ PlayerEntityList_NewEntityCallback( CBasePlayer@ );

// Auxiliary class to store a entity of your choice for each player
class PlayerEntityList
{
    protected
        array<Handle@> m_Entities( g_Engine.maxClients );

    protected
        PlayerEntityList_NewEntityCallback@ m_CreateCallback;

    // Set the callback used when the system wants to initialize a new entity.
    PlayerEntityList@ SetCallbackInitialization( PlayerEntityList_NewEntityCallback@ pfn )
    {
        @this.m_CreateCallback = pfn;
        return this;
    }

    PlayerEntityList() {}

    PlayerEntityList( PlayerEntityList_NewEntityCallback@ pfn )
    {
        this.SetCallbackInitialization( pfn );
    }

    const array<Handle@>@ get_Entities() const property
    {
        return @this.m_Entities;
    }

    Handle@ opIndex( int player ) const
    {
        if( player < 0 || player >= int(this.m_Entities.length()) )
            return null;

        return this.opIndex( g_PlayerFuncs.FindPlayerByIndex( player ) );
    }

    // Get the entity corresponding to the given player.
    Handle@ opIndex( CBasePlayer@ player ) const
    {
        if( player is null )
            return null;

        int index = player.entindex() - 1;

        Handle@ entity = this.m_Entities[ index ];

        if( ( entity is null || !entity.Valid ) && this.m_CreateCallback !is null )
        {
            @this.m_Entities[ index ] = Handle( this.m_CreateCallback( player ) );
        }

        return entity;
    }

    // Get the entity corresponding to the given player.
    Handle@ opIndex( CBaseEntity@ player ) const
    {
        if( player is null || !player.IsPlayer() )
            return null;

        return this.opIndex( cast<CBasePlayer@>( player ) );
    }
}
