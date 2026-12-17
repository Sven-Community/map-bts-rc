funcdef CBaseEntity@ PlayerEntityList_NewEntityCallback( CBasePlayer@ );

// Auxiliary class to store a entity of your choice for each player
class PlayerEntityList
{
    protected
        array<Entity@> m_Entities( g_Engine.maxClients );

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

    const array<Entity@>@ get_Entities() const property
    {
        return @this.m_Entities;
    }

    Entity@ opIndex( int player ) const
    {
        if( player < 0 || player >= int(this.m_Entities.length()) )
            return null;

        return this.opIndex( g_PlayerFuncs.FindPlayerByIndex( player ) );
    }

    // Get the entity corresponding to the given player.
    Entity@ opIndex( CBasePlayer@ player ) const
    {
        if( player is null )
            return null;

        int index = player.entindex() - 1;

        Entity@ entity = this.m_Entities[ index ];

        if( ( entity is null || !entity.Valid ) && this.m_CreateCallback !is null )
        {
            @this.m_Entities[ index ] = Entity( this.m_CreateCallback( player ) );
        }

        return entity;
    }

    // Get the entity corresponding to the given player.
    Entity@ opIndex( CBaseEntity@ player ) const
    {
        if( player is null || !player.IsPlayer() )
            return null;

        return this.opIndex( cast<CBasePlayer@>( player ) );
    }
}
