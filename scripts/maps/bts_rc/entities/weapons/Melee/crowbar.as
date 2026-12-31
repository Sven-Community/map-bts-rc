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
*   Author: mikk
*/

enum WeaponCrowbarAnim
{
	Idle = 0,
	Draw,
	Holster,
	Attack1Hit,
	Attack1Miss,
	Attack2Miss,
	Attack2Hit,
	Attack3Miss,
	Attack3Hit,
	Idle2,
	Idle3,
	Shove,
	ShoveMiss,
	ShoveAlt,
	ShoveAltMiss
};

final class ASWeaponCrowbarConfig : ASWeaponConfig
{
	const string& GetName() const override {
		return "weapon_crowbar";
	}

	const string& get_view_model() override {
		return "models/bts_rc/weapons/v_crowbar.mdl";
	}

	const string& get_player_model() override {
		return "models/hlclassic/p_crowbar.mdl";
	}

	const string& get_world_model() override {
		return "models/hlclassic/w_crowbar.mdl";
	}

	const string& get_animation_extension() override {
		return "crowbar";
	}

	const uint8 get_hands_group() override {
		return 0;
	}

	const bool IsCustomWeapon() override
	{
		return false;
	}

	void Precache() override
	{
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/cbar_draw.wav" );
		ASWeaponConfig::Precache();
	}

	void WeaponDeploy( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		ASWeaponConfig::WeaponDeploy( player, weapon, character );
		g_SoundSystem.EmitSoundDyn( player.edict(), CHAN_WEAPON, "bts_rc/weapons/cbar_draw.wav", 1.0f, ATTN_NORM );
		weapons::Deploy( weapon, player, this );
	}

	void WeaponPrimaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		TraceResult tr;
		float prevCooldown = weapon.m_flNextPrimaryAttack;
		weapon.PrimaryAttack();
		weapon.m_flNextPrimaryAttack = prevCooldown;

		bool miss = weapons::Hit( weapon, player, tr, AttackType::Primary, void, this );

		if( !miss )
			weapons::TraceEffects(tr);

		weapons::SetCooldown( weapon, player, this.GetCooldown( ( character.IsSecurity || character.IsOperative ), AttackType::Primary, miss ) );
	}

	void WeaponSecondaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		TraceResult tr;
		float prevCooldown = weapon.m_flNextSecondaryAttack;
		weapon.PrimaryAttack();
		weapon.SendWeaponAnim( player.pev.weaponanim, 0, this.WeaponBody( player, weapon, character ) );
		weapon.m_flNextSecondaryAttack = weapon.m_flNextPrimaryAttack = prevCooldown;

		bool miss = weapons::Hit( weapon, player, tr, AttackType::Secondary, void, this, true );

		int body = this.WeaponBody( player, weapon, character );

		if( miss )
		{
			switch( RandomUint( 2, player ) )
			{
				case 0: weapon.SendWeaponAnim( WeaponCrowbarAnim::ShoveMiss, 0, body ); break;
				case 1: weapon.SendWeaponAnim( WeaponCrowbarAnim::ShoveAltMiss, 0, body ); break;
				case 2: weapon.SendWeaponAnim( WeaponCrowbarAnim::ShoveMiss, 0, body ); break;
			}
		}
		else
		{
			switch( RandomUint( 2, player ) )
			{
				case 0: weapon.SendWeaponAnim( WeaponCrowbarAnim::Shove, 0, body ); break;
				case 1: weapon.SendWeaponAnim( WeaponCrowbarAnim::ShoveAlt, 0, body ); break;
				case 2: weapon.SendWeaponAnim( WeaponCrowbarAnim::Shove, 0, body ); break;
			}

			weapons::TraceEffects(tr);
		}

		weapons::SetCooldown( weapon, player, this.GetCooldown( ( character.IsSecurity || character.IsOperative ), AttackType::Secondary, miss ) );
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
			weapon.SendWeaponAnim( WeaponCrowbarAnim::Attack2Miss, 0, this.WeaponBody( player, weapon, character ) );
		}
	}

	bool Register( meta_api::json::v2::json@ json ) override
	{
		ASWeaponConfig::Register( json );

		if( g_MapConfig.MapLoading )
		{
			g_EngineFuncs.CVarSetFloat( "sk_plr_crowbar", 0 );
		}

		return true;
	}
}

ASWeaponCrowbarConfig gpWeaponCrowbarConfig;
