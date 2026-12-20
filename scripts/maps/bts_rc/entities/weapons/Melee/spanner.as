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
*   Author: AraseFiq
*   Idea from RaptorSKA, Mikk155 and FaLco
*/

final class ASWeaponSpannerConfig : ASWeaponConfig
{
	const string& GetName() const override
	{
		return "weapon_bts_spanner";
	}

	const string& get_player_model() override
	{
		return "models/bts_rc/weapons/p_spanner.mdl";
	}

	const string& get_world_model() override
	{
		return "models/bts_rc/weapons/w_spanner.mdl";
	}

	const string& get_view_model() override
	{
		return "models/bts_rc/weapons/v_spanner.mdl";
	}

	const string& get_animation_extension() override
	{
		return "crowbar";
	}

	const uint8 get_animation_draw() override
	{
		return WeaponSpannerAnim::Draw;
	}

	void Precache() override
	{
		g_SoundSystem.PrecacheSound( "weapons/cbar_miss1.wav" );
		g_SoundSystem.PrecacheSound( "weapons/cbar_hitbod1.wav" );
		g_SoundSystem.PrecacheSound( "weapons/cbar_hitbod2.wav" );
		g_SoundSystem.PrecacheSound( "weapons/cbar_hitbod3.wav" );
		g_SoundSystem.PrecacheSound( "buttons/button10.wav" );
		ASWeaponConfig::Precache();
	}

	void WeaponTertiaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
	{
		weapon.SendWeaponAnim( WeaponSpannerAnim::Attack1, 0, this.WeaponBody( player, weapon, character ) );
		player.SetAnimation( PLAYER_ANIM::PLAYER_ATTACK1 );

		ThrowMelee()
			.SetPlayer( player )
			.SetWeapon( weapon )
			.SetSpeed( this.tertiary_distance )
			.SetAngularVelocity( Vector( -800, 0, 0 ) )
			.SetAnglesOffset( Vector( 90, 0, -90 ) )
			.SetOffset( 10, 6, 20 )
			.SetDamage( this.tertiary_damage )
			.SetDelay( 0.3f )
			.SetCooldown( this.GetCooldown( util::IsTrainedPersonal( player ), AttackType::Tertiary ) )
			.SetDecal( DECAL_BIGSHOT5 )
			.SetModel( this.world_model )
			.SetHitSound( "weapons/cbar_hit1.wav" )
			.SetHitFleshSound( "weapons/cbar_hitbod1.wav" )
		.Throw();
	}
}

ASWeaponSpannerConfig gpWeaponSpannerConfig;

enum WeaponSpannerAnim
{
	Idle = 0,
	Attack1,
	Attack2,
	Use,
	Draw,
	Holster
};

class weapon_bts_spanner : BTS_MeleeWeapon // disable-line W120
{
	ASWeaponConfig@ get_config() override
	{
		return @gpWeaponSpannerConfig;
	}

	float Idle() override
	{
		PlayAnim( WeaponSpannerAnim::Idle );
		return 2.0f;
	}

	void PrimaryAttack()
	{
		CBasePlayer@ player = this.owner;

		TraceResult tr;
		CBaseEntity@ hit = null;

		bool miss = this.Hit( tr, AttackType::Primary, hit, false );

		bool isTrainedPersonal = util::IsTrainedPersonal( player );

		this.SetCooldown( isTrainedPersonal, miss, AttackType::Primary );

		if( miss )
		{
			switch( ( m_iSwing++ ) % 2 )
			{
				case 0:
				{
					PlayAnim( WeaponSpannerAnim::Attack1, PLAYER_ANIM::PLAYER_ATTACK1 );
					break;
				}
				case 1:
				{
					PlayAnim( WeaponSpannerAnim::Attack2, PLAYER_ANIM::PLAYER_ATTACK1 );
					break;
				}
			}

			PlaySound( "weapons/cbar_miss1.wav" );
		}
		else
		{
			switch( ( m_iSwing++ ) % 2 )
			{
				case 0:
				{
					PlayAnim( WeaponSpannerAnim::Attack1, PLAYER_ANIM::PLAYER_ATTACK1 );
					break;
				}
				case 1:
				{
					PlayAnim( WeaponSpannerAnim::Attack2, PLAYER_ANIM::PLAYER_ATTACK1 );
					break;
				}
			}

			weapons::TraceEffects(tr);

			if( this.IsFlesh( hit ) )
			{
				switch( RandomUint( 2 ) )
				{
					case 0:
					{
						PlaySound( "weapons/cbar_hitbod1.wav" );
						break;
					}
					case 1:
					{
						PlaySound( "weapons/cbar_hitbod2.wav" );
						break;
					}
					case 2:
					{
						PlaySound( "weapons/cbar_hitbod3.wav" );
						break;
					}
				}
			}
			else if( this.IsBrush( hit ) )
			{
				switch( RandomUint( 1 ) )
				{
					case 0:
					{
						PlaySound( "weapons/cbar_hit1.wav" );
						break;
					}
					case 1:
					{
						PlaySound( "weapons/cbar_hit2.wav" );
						break;
					}
				}
			}
		}
	}

	void RepairHud( const string&in text, float hold, int r = 255, int g = 255, int b = 255 )
	{
		CBasePlayer@ player = this.owner;

		if( player is null )
			return;

		HUDTextParams params;
			params.x = -1;
			params.y = 0.8;
			params.effect = 0;
			params.r1 = r;
			params.g1 = g;
			params.b1 = b;
			params.a1 = 255;
			params.fadeinTime = 0;
			params.fadeoutTime = 0;
			params.holdTime = hold;
			params.channel = 3;
		g_PlayerFuncs.HudMessage( player, params, text );
	}

	// Alt attack: restore health on a friendly turret/sentry. Maintenance role only.
	void SecondaryAttack()
	{
		CBasePlayer@ player = this.owner;

		this.SetCooldown( util::IsTrainedPersonal( player ), AttackType::Secondary );

		if( util::GetBaseClass( player ) != Classification::Maintenance )
		{
			RepairHud( "ONLY MAINTENANCE CAN REPAIR TURRETS", 1.5f, 255, 50, 50 );
			this.PlaySound( "buttons/button10.wav" );
			return;
		}

		TraceResult tr;
		Math.MakeVectors( player.pev.v_angle );
		Vector vecSrc = player.GetGunPosition();
		Vector vecEnd = vecSrc + g_Engine.v_forward * this.config.secondary_distance;

		g_Utility.TraceLine( vecSrc, vecEnd, dont_ignore_monsters, player.edict(), tr );

		if( tr.flFraction >= 1.0f )
			g_Utility.TraceHull( vecSrc, vecEnd, dont_ignore_monsters, head_hull, player.edict(), tr );

		CBaseEntity@ hit = null;

		if( tr.pHit is null || ( @hit = g_EntityFuncs.Instance( tr.pHit ) ) is null )
			return;

		string classname = hit.GetClassname();

		// Not aiming at a turret: nothing happens
		if( classname != "monster_sentry" && classname != "monster_turret" && classname != "monster_miniturret" )
			return;

		// Don't patch up a turret that is shooting at us
		if( hit.IRelationship( player ) != R_AL )
		{
			RepairHud( "TARGET IS NOT ALLIED - CANNOT REPAIR", 1.0f, 255, 50, 50 );
			this.PlaySound( "buttons/button10.wav" );
			return;
		}

		float maxHealth = hit.pev.max_health;

		if( maxHealth <= 0.0f || hit.pev.health >= maxHealth )
		{
			RepairHud( "TURRET FULLY REPAIRED", 1.0f, 0, 255, 0 );
			this.PlaySound( "buttons/button10.wav" );
			return;
		}

		hit.pev.health = Math.min( maxHealth, hit.pev.health + Math.max( 1.0f, maxHealth * this.config.secondary_damage ) );

		PlayAnim( WeaponSpannerAnim::Use, PLAYER_ANIM::PLAYER_ATTACK1 );

		weapons::TraceEffects( tr );

		this.PlaySound( ( RandomUint(1) == 0 ? "weapons/cbar_hit1.wav" : "weapons/cbar_hit2.wav" ) );

		int filled = int( ( hit.pev.health / maxHealth ) * 16 );
		string bar = "";

		for( int i = 0; i < 16; i++ )
		{
			bar += ( i < filled ? "|" : "." );
		}

		int percent = int( ( hit.pev.health / maxHealth ) * 100.0f );

		if( hit.pev.health >= maxHealth )
		{
			RepairHud( "REPAIR COMPLETE [" + bar + "] 100%", 1.2f, 0, 255, 0 );
		}
		else
		{
			RepairHud( "REPAIRING: [" + bar + "] " + percent + "%", 0.5f, RGBA_SVENCOOP_HUD.r, RGBA_SVENCOOP_HUD.g, RGBA_SVENCOOP_HUD.b );
		}
	}
}
