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

/*
	Original idea: Arase
	Refactored, Optimized and exported config by Mikk155 21/12/2026
*/

final class ASAlliedMachinery : EntityOverriden, IConfigurable
{
	const string& GetName() const override
	{
		return "allied_machines";
	}

	const string GetSchema() const override
	{
		return """{
			"type": "object",
			"unevaluatedProperties": false,
			"title": "Allied machinery",
			"description": "Controls Hackable and repairable machines.",
			"allOf":
			[
				"IConfigurable"
			],
			"properties":
			{
				"hits_to_hack":
				{
					"type": "array",
					"items":
					{
						"type": "integer",
						"minimum": 1
					},
					"minItems": 2,
					"maxItems": 2,
					"description": "Minimum and maximum hits required to HACK a machine based on difficulty level."
				},
				"repair_points":
				{
					"type": "number",
					"description": "Points to give to a player when they repairs a machine."
				},
				"repair_health":
				{
					"type": "integer",
					"description": "Health recover when repair"
				},
				"attack_points":
				{
					"type": "number",
					"description": "Points to give to a player when their hacked machine damages something."
				}
			}
		}""";
	}

	private
		int[] __hitsForHacking__(2);

	// -TODO This is wrong. initialize propertly, once, and not at 3AM.
	int get_HackHitsRequired() property
	{
#if SERVER
		if( true ) // Allow runtime difficulty changes on testing.
			return int( util::ScaleDifficulty( this.__hitsForHacking__[0], this.__hitsForHacking__[1] ) );
#endif
		this.__hitsForHacking__ = { int( util::ScaleDifficulty( this.__hitsForHacking__[0], this.__hitsForHacking__[1] ) ) };
		return this.__hitsForHacking__[0];
	}

	float repair_points;
	float attack_points;
	int repair_health;

	bool Register( meta_api::json::v2::json@ config ) override
	{
		meta_api::json::v2::json@ hackHits = config[ "hits_to_hack" ];
		this.__hitsForHacking__[0] = int( hackHits[0] );
		this.__hitsForHacking__[1] = int( hackHits[1] );
		this.attack_points = float( config[ "attack_points" ] );
		this.repair_points = float( config[ "repair_points" ] );
		this.repair_health = int( config[ "repair_health" ] );

		if( g_MapConfig.MapLoading )
		{
			if( !bool( config[ "active" ] ) )
				return false;

			@gpAlliedMachinery = this;
		}

		return true;
	}

	void ShowProgress( CBasePlayer@ player, float current, float expected )
	{
		float percent = Math.clamp( 0.0f, 1.0f, current / expected );

		int filled = int( percent * 16 );

		string message = "[";

		for( int i = 0; i < 16; i++ )
		{
			message.opAddAssign( i < filled ? '|' : '.' );
		}

		message.opAddAssign( ']' );
		message.opAddAssign( ' ' );
		message.opAddAssign( string( int( percent * 100.0f ) ) );
		message.opAddAssign( "% " );
		message.opAddAssign( current );
		message.opAddAssign( '/' );
		message.opAddAssign( expected );
		message.opAddAssign( '\n' );

		HUDTextParams params;
		params.x = -1;
		params.y = 0.8;
		params.effect = 0;

		params.g1 = Math.clamp( 0, 255, int( 255 * ( 1.0f - percent ) ) );
		params.g1 = Math.clamp( 0, 255, int( 255 * percent ) );
		params.b1 = 0;
		params.a1 = 255;
		params.fadeinTime = 0;
		params.fadeoutTime = 0;
		params.holdTime = 1.2f;
		params.channel = 3;

		g_PlayerFuncs.HudMessage( player, params, message );
	}

	bool CheckTarget( CBasePlayer@ player, CBasePlayerWeapon@ weapon )
	{
		bool canHack;
		bool canRepair;

		Character@ character = g_Characters.Get( player );

		switch( character.ClassifyBase )
		{
			case Character::Classification::Security:
			case Character::Classification::Operative:
			{
				// Security can repair in Relaxed or lesser
				if( Difficulty::Level() <= Difficulty::Relaxed )
					canRepair = true;
				break;
			}
			case Character::Classification::Maintenance:
			{
				// Maintenance can not hack in Relaxed or lesser
				if( Difficulty::Level() <= Difficulty::Medium )
					canHack = true;
				canRepair = true;
				break;
			}
			case Character::Classification::Scientist:
			{
				// Scientist can not repair in Punished or lesser
				if( Difficulty::Level() <= Difficulty::Punished )
					canRepair = true;
				canHack = true;
				break;
			}
		}

		if( !canRepair && !canHack )
			return false;

		TraceResult tr;
		Math.MakeVectors( player.pev.v_angle );
		Vector vecSrc = player.GetGunPosition();
		Vector vecEnd = vecSrc + ( g_Engine.v_forward * 72 );

		g_Utility.TraceLine( vecSrc, vecEnd, dont_ignore_monsters, player.edict(), tr );

		if( tr.flFraction >= 1.0f )
			g_Utility.TraceHull( vecSrc, vecEnd, dont_ignore_monsters, head_hull, player.edict(), tr );

		CBaseEntity@ target = null;

		if( tr.pHit is null || ( @target = g_EntityFuncs.Instance( tr.pHit ) ) is null || !target.IsAlive() )
			return false;

		int index;

		// Entity not in context. can HACK it's an enemy.
		if( !this.Find( target, index, void ) )
		{
			if( !canHack )
				return false;

			string classname = target.GetClassname();

			if( classname != "monster_sentry" && classname != "monster_turret" && classname != "monster_miniturret" )
				return false;

			player.SetAnimation( PLAYER_ANIM::PLAYER_ATTACK1 );
			g_SoundSystem.EmitSoundDyn( player.edict(), SOUND_CHANNEL::CHAN_WEAPON, ( RandomUint( 1, weapon ) == 0 ? "debris/metal1.wav" : "debris/metal3.wav" ), 1.0f, ATTN_NORM, 0, PITCH_NORM );

			dictionary@ data = target.GetUserData();

			int hackHits;

			if( !data.get( "hack_hits", hackHits ) )
				hackHits = 0;

			hackHits++;
			this.ShowProgress( player, hackHits, this.HackHitsRequired );

			if( hackHits >= this.HackHitsRequired )
			{
				g_SoundSystem.EmitSoundDyn( target.edict(), SOUND_CHANNEL::CHAN_AUTO, "buttons/button3.wav", 1.0f, ATTN_NORM, 0, PITCH_NORM );

				// Put the captured model and skin on a hacked sentry
				if( target.GetClassname() == "monster_sentry" )
				{
					Vector mins = target.pev.mins;
					Vector maxs = target.pev.maxs;
					g_EntityFuncs.SetModel( target, "models/bts_rc/monsters/sentry.mdl" );
					g_EntityFuncs.SetSize( target.pev, mins, maxs );
					target.pev.skin = 2; // sentry.mdl skin family: HECU(0) / Black Ops(1) / Captured(2) -- RaptorSKA
				}

				target.SetClassification( CLASS_PLAYER_ALLY );

				@data[ "hack_owner" ] = Handle( player );
//				@target.pev.owner = player.edict(); // Stupid arse FindEntityForward skips owning entities.

				CBaseMonster@ sentry = cast<CBaseMonster@>( target );

				if( sentry.m_hEnemy.IsValid() )
				{
					sentry.m_hEnemy = EHandle();
					@sentry.pev.enemy = null;
				}

				string monsterName = classname;
				monsterName = monsterName.Replace( "monster_", '' );
				monsterName = monsterName.Replace( '_', ' ' );
				monsterName = string( monsterName[0] ).ToUppercase() + monsterName.SubString( 1 );
				sentry.m_FormattedName = string( player.pev.netname ) + "'s " + monsterName;

				data.delete( "hack_hits" );

				EntityOverriden::AddEntity( target, sentry );

				return true;
			}

			g_SoundSystem.EmitSoundDyn( target.edict(), SOUND_CHANNEL::CHAN_AUTO, "debris/metal6.wav", 1.0f, ATTN_NORM, 0, PITCH_NORM );

			data[ "hack_hits" ] = hackHits;

			return true;
		}

		if( !canRepair )
			return false;

		if( target.pev.health < target.pev.max_health && target.TakeHealth( this.repair_health, DMG::DMG_MEDKITHEAL, int( target.pev.max_health ) ) )
		{
			player.pev.frags += this.repair_points;
		}

		this.ShowProgress( player, target.pev.health, target.pev.max_health );

		player.SetAnimation( PLAYER_ANIM::PLAYER_ATTACK1 );
		g_SoundSystem.EmitSoundDyn( player.edict(), SOUND_CHANNEL::CHAN_WEAPON, ( RandomUint( 1, weapon ) == 0 ? "weapons/cbar_hit1.wav" : "weapons/cbar_hit2.wav" ) , 1.0f, ATTN_NORM, 0, PITCH_NORM );
		return true;
	}

	// This just gives point to owning player.
	uint DealsDamage( uint index, CBaseMonster@ monster, DamageInfo@ info )
	{
		if( info.flDamage > 0 )
		{
			dictionary@ data = monster.GetUserData();

			Handle@ player;

			if( data.get( "hack_owner", @player ) )
			{
				if( player is null || !player.Valid )
				{
					data.delete( "hack_owner" );
				}
				else
				{
					player.toEntity.pev.frags += this.attack_points;
				}
			}
		}

		return EntityOverridenAction::None;
	}

	// Intentionally disabled. We add entities manually ourselves.
	bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster ) override
	{
		return false;
	}
}

ASAlliedMachinery@ gpAlliedMachinery;
