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

	void WeaponTertiaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		if( ThrowMelee()
		.SetPlayer( player )
		.SetWeapon( weapon )
		.SetSpeed( this.tertiary_distance )
		.SetAngularVelocity( Vector( -800, 0, 0 ) )
		.SetAnglesOffset( Vector( 90, 0, -90 ) )
		.SetOffset( 10, 6, 20 )
		.SetDamage( this.tertiary_damage )
		.SetDelay( 0.3f )
		.SetCooldown( this.GetCooldown( ( character.IsSecurity || character.IsOperative ), AttackType::Tertiary ) )
		.SetDecal( DECAL_BIGSHOT5 )
		.SetModel( this.world_model )
		.SetHitSound( "weapons/cbar_hit1.wav" )
		.SetHitFleshSound( "weapons/cbar_hitbod1.wav" )
		.Throw() !is null )
		{
			weapon.SendWeaponAnim( WeaponSpannerAnim::Attack1, 0, this.WeaponBody( player, weapon, character ) );
		}
	}

	void WeaponSecondaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		this.WeaponTertiaryAttack( player, weapon, character );
	}

	void WeaponPrimaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		if( gpAlliedMachinery !is null && gpAlliedMachinery.CheckTarget( player, weapon ) )
		{
			weapons::SetCooldown( weapon, player, this.GetCooldown( ( character.IsSecurity || character.IsOperative ), AttackType::Primary ) );
			weapon.SendWeaponAnim( WeaponSpannerAnim::Attack1, 0, this.WeaponBody( player, weapon, character ) );
		}
		else
		{
			ASWeaponConfig::WeaponPrimaryAttack( player, weapon, character );
		}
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

		Character@ character = g_Characters.Get( player );
		bool isTrainedPersonal = ( character.IsSecurity || character.IsOperative );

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
}
