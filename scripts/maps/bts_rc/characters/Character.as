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
	Author: Mikk
*/

namespace Character
{
	// -TODO Remove dis shit when new armor system is implemented.
	const array<string>@ __ArmoredCharacters__ = {
		"bts_barney",
		"bts_barney2",
		"bts_cleansuit",
		"bts_construction",
		"bts_construction3",
		"bts_helmet",
		"bts_op",
		"bts_op2",
		"bts_op_back",
		"bts_op_free",
		"bts_op_hgrunt",
		"bts_op_otis",
		"bts_op_otis2",
		"bts_op_vet",
		"bts_otis",
		"bts_otis2",
		"bts_otis_blk",
		"bts_vet"
	};

	bool IsArmored( const string&in name )
	{
		return ( __ArmoredCharacters__.find( name ) >= 0 );
	}
}

void SerPlayerDurability( CBasePlayer@ player, float health, float armor )
{
	player.pev.armortype = armor;
	player.pev.armorvalue = Math.min( player.pev.armortype, player.pev.armorvalue );
	player.pev.max_health = health;
	player.pev.health = Math.min( player.pev.health, player.pev.max_health );
}

void UpdatePlayerData( CBasePlayer@ player, const Character::Classification&in classify )
{
	if( Difficulty::HellBound() )
	{
		player.pev.health = player.pev.max_health = 1;
		player.pev.armortype = player.pev.armorvalue = 0;
		return;
	}

	switch( classify )
	{
		case Character::Classification::HEV: SerPlayerDurability( player, 100, 100 ); break;
		case Character::Classification::Hazard: SerPlayerDurability( player, 50, 50 ); break;
		default: SerPlayerDurability( player, 50, 50 ); break;
	}
}

void UpdatePlayerData( CBasePlayer@ player )
{
	UpdatePlayerData( player, g_Characters.Get( player ).Classify );
}

final class Character : Character::T
{
	private
		Handle::Player m_Owner;

	CBasePlayer@ get_Player() property
	{
		return this.m_Owner.toPlayer;
	}

	Character( CBasePlayer@ player )
	{
		m_Owner.SetEntity( player );
		g_DataTracker.Track( player );
	}

	const string get_ModelName() property
	{
		string model;
		snprintf( model, "models/player/%1/%1.mdl", this.m_Name, this.m_Name );
		return model;
	}

	/// Set the player class
	void SetClass( const Character::Classification&in classify ) override
	{
		CBasePlayer@ player = this.Player;

		player.RemoveAllItems( false, false );

		Character::T@ template = g_Characters.GetRandomTemplate( classify );

		this.m_Classify = template.Classify;
		@this.m_Voices = template.Voices;
		this.m_Hands = template.HandsGroup;
		this.m_Name = template.Name;
		this.m_VoicePitch = template.VoicePitch;

		switch( this.Classify )
		{
			case Character::Classification::HEV:
			{
				env_flame::SetResistance( player, 0.65f );
				break;
			}
			case Character::Classification::Hazard:
			{
				env_flame::SetResistance( player, 0.75f );
				break;
			}
		}

		player.SetOverriddenPlayerModel( this.ModelName );
		UpdatePlayerData( player, this.Classify );

		if( player.IsAlive() )
		{
			CBaseEntity@ item;
			CBasePlayerWeapon@ weapon;

			// Re-Deploy weapon to update view model hands
			if( player.m_hActiveItem.IsValid()
			&& ( @item = player.m_hActiveItem.GetEntity() ) !is null
			&& ( @weapon = cast<CBasePlayerWeapon@>( item ) ) !is null )
			{
				weapon.Deploy();

				ASWeaponConfig@ config = g_WeaponsConfig.GetContext( weapon.GetClassname() );

				// Call deploy for vanilla weapons to update their models
				if( !config.IsCustomWeapon() )
				{
					config.WeaponDeploy( player, weapon, this );
				}
			}
		}
	}

	/// Is the player wearing a HEV suit?
	bool get_HasHEV() property
	{
		return ( this.Classify == Character::Classification::HEV );
	}

	/// Is the player wearing a Hazard suit?
	bool get_HasHazard() property
	{
		return ( this.Classify == Character::Classification::Hazard );
	}

	bool get_IsScientist() property
	{
		return ( this.Classify == Character::Classification::Scientist );
	}

	bool get_IsSecurity() property
	{
		return ( this.Classify == Character::Classification::Security );
	}

	bool get_IsMaintenance() property
	{
		return ( this.Classify == Character::Classification::Maintenance );
	}

	bool get_IsOperative() property
	{
		return ( this.Classify == Character::Classification::Operative );
	}

	bool get_IsPlaying() property
	{
		return ( this.Classify != Character::Classification::Unset );
	}

	bool get_HasArmorChestplate() property
	{
		return Character::IsArmored( this.m_Name );
	}

	bool get_HasArmorHelmet() property
	{
		return Character::IsArmored( this.m_Name );
	}

	void TakeDamage( CBasePlayer@ player, DamageInfo@ info )
	{
		if( info.flDamage <= 0 )
			return;

		if( this.Voices !is null )
		{
			ASVoice@ voices = this.Voices.GetVoices( "takedamage" );

			if( voices !is null )
			{
				voices.Play( player, player.GetUserData(), this );
			}
		}

		if( this.HasHEV )
		{
			// Radiation inmunity for HEV
			if( ( info.bitsDamageType & DMG_RADIATION ) != 0 )
			{
				info.flDamage = 0;
			}
		}
		else if( this.HasHazard )
		{
			// Radiation deduction for Hazard
			if( ( info.bitsDamageType & DMG_RADIATION ) != 0 )
			{
				float dmg = info.flDamage * 0.3;

				if( dmg > 1.0 )
					info.flDamage = dmg;
			}
			// Generic damage does deduct 3 of armor no matter the real damage
			else if( player.pev.armorvalue > 0 )
			{
				player.pev.armorvalue = Math.max( 0, player.pev.armorvalue - 3 );
			}
		}
	}
}
