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

const bool Reg_env_scanner = CustomEntity( "env_scanner", true ); // disable-line W117

const int env_scanner_max_scans = 6;

final class env_scanner : ScriptBaseAnimating
{
	private Handle::Player m_Looker;
	private int m_iScans = 0;

	void Spawn()
	{
		self.pev.movetype = MOVETYPE::MOVETYPE_NONE;
		self.pev.solid = SOLID::SOLID_SLIDEBOX;
		g_EntityFuncs.SetModel( self, "models/bts_rc/furniture/w_eyescanner.mdl" );
		g_EntityFuncs.SetOrigin( self, self.pev.origin );
		g_EntityFuncs.SetSize( self.pev, Vector( -16, -4, 0 ), Vector( 16, 4, 40 ) );

		SetUse( UseFunction( this.Activate ) );
	}

	private void Reset()
	{
		self.pev.skin = 0;
		this.m_iScans = 0;
		this.m_Looker.Clear();
		SetThink( null );
	}

	private void Denied( CBasePlayer@ player )
	{
		g_SoundSystem.EmitSound( self.edict(), CHAN_ITEM, "buttons/button2.wav", 1.0f, ATTN_NORM );
		g_EntityFuncs.FireTargets( string( self.pev.message ), player, self, USE_TOGGLE );
		this.Reset();
	}

	private void Using()
	{
		CBasePlayer@ player = this.m_Looker.toPlayer;

		if( player is null
		|| !player.IsConnected()
		|| !player.IsAlive()
		|| ( self.pev.origin - player.pev.origin ).Length() > 64
		|| !Player::IsFacing( player, self, 0.6f ) )
		{
			this.Denied( player );
			return;
		}

		self.pev.nextthink = g_Engine.time + 0.1f;

		if( self.pev.max_health > g_Engine.time )
		{
			return;
		}

		if( this.m_iScans >= ( env_scanner_max_scans * 2 ) )
		{
			const bool isScientist = ( g_Characters.Get( player ).ClassifyBase == Character::Classification::Scientist );
			const string target = ( isScientist ? string( self.pev.target ) : string( self.pev.netname ) );
			const string sound = ( isScientist ? "buttons/button3.wav" : "buttons/button2.wav" );

			g_SoundSystem.EmitSound( self.edict(), CHAN_ITEM, sound, 1.0f, ATTN_NORM );
			g_EntityFuncs.FireTargets( target, player, self, USE_TOGGLE );
			this.Reset();
			return;
		}

		this.m_iScans++;
		self.pev.skin = ( self.pev.skin == 1 ? 2 : 1 );
		self.pev.max_health = g_Engine.time + ( ( 1.0f / this.m_iScans ) * self.pev.skin );

		if( self.pev.skin == 1 )
		{
			Player::ScreenFade::Create()
				.SetPlayer( player )
				.SetColor( 255, 255, 255, 50 )
				.SetDuration( 0.5f, 0.0f )
				.SetFlag( FFADE::FFADE_IN )
			.Send();

			g_SoundSystem.EmitSound( self.edict(), CHAN_ITEM, "bts_rc/items/retina_scanner.wav", 1.0f, ATTN_NORM );
		}
	}

	int ObjectCaps()
	{
		return ( BaseClass.ObjectCaps() | FCAP::FCAP_IMPULSE_USE );
	}

	void Activate( CBaseEntity@ activator, CBaseEntity@ caller, USE_TYPE useType, float value )
	{
		if( this.m_Looker.Valid || activator is null || !activator.IsPlayer() )
		{
			return;
		}

		this.m_Looker.SetEntity( activator );
		this.m_iScans = 0;
		self.pev.max_health = g_Engine.time + self.pev.health;
		self.pev.nextthink = g_Engine.time + 0.1f;
		SetThink( ThinkFunction( this.Using ) );

		if( self.pev.health < 0 )
		{
			SetUse( null );
		}
	}
}
