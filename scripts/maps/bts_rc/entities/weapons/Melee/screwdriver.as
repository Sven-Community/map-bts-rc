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
*   Sentry Model: Gamit
*   Idea by RaptorSKA, Mikk155 and FaLco
*/

enum WeaponScrewDriverAnim
{
	Idle1 = 0,
	Draw,
	Holster,
	Attack1Hit,
	Attack1Miss,
	Attack2Miss,
	Attack2Hit,
	Attack3Miss,
	Attack3Hit,
	Idle2,
	Idle3
};

final class ASWeaponScrewDriverConfig : ASWeaponConfig
{
	const string& GetName() const override {
		return "weapon_bts_screwdriver";
	}

	const string& get_player_model() override {
		return "models/bts_rc/weapons/p_screwdriver.mdl";
	}

	const string& get_world_model() override {
		return "models/bts_rc/weapons/w_screwdriver.mdl";
	}

	const string& get_view_model() override {
		return "models/bts_rc/weapons/v_screwdriver.mdl";
	}

	const string& get_animation_extension() override {
		return "crowbar";
	}

	const uint8 get_animation_draw() override {
		return WeaponScrewDriverAnim::Draw;
	}

	void Precache() override
	{
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_miss1.wav" );
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hitbod1.wav" );
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hitbod2.wav" );
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hitbod3.wav" );
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hit1.wav" );
		g_SoundSystem.PrecacheSound( "bts_rc/weapons/sd_hit2.wav" );
		g_SoundSystem.PrecacheSound( "buttons/button10.wav" );
		g_SoundSystem.PrecacheSound( "debris/metal6.wav" );
		g_Game.PrecacheModel( "models/bts_rc/monsters/sentry.mdl" );
		ASWeaponConfig::Precache();
	}

	void WeaponTertiaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, Character@ character ) override
	{
		if( ThrowMelee()
		.SetPlayer( player )
		.SetWeapon( weapon )
		.SetSpeed( this.tertiary_distance )
		.SetAngularVelocity( Vector( -800, 0, 0 ) )
		.SetAnglesOffset( Vector( 0, 0, -90 ) )
		.SetOffset( 10, 6, 20 )
		.SetDamage( this.tertiary_damage )
		.SetDelay( 0.3f )
		.SetTouch( @ThrowMeleeTouchCallback( function( CBaseEntity@ other, env_throwable_melee@ throwable )
		{
			TraceResult tr = g_Utility.GetGlobalTrace();
			Math.MakeVectors( throwable.self.pev.angles );

			if( DotProduct( g_Engine.v_forward, -tr.vecPlaneNormal ) > 0.65f )
			{
				throwable.self.pev.velocity = throwable.self.pev.avelocity = g_vecZero;
				throwable.data.Damage *= 3.0f;
			}

			return true;
		} ) )
		.SetCooldown( this.GetCooldown( ( character.IsSecurity || character.IsOperative ), AttackType::Tertiary ) )
		.SetModel( this.world_model )
		.SetHitSound( "bts_rc/weapons/sd_hit1.wav" )
		.SetHitFleshSound( "bts_rc/weapons/sd_hitbod1.wav" )
		.Throw() !is null )
		{
			weapon.SendWeaponAnim( WeaponScrewDriverAnim::Attack1Miss, 0, this.WeaponBody( player, weapon, character ) );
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

			switch( RandomUint( 2, weapon ) )
			{
				case 0: weapon.SendWeaponAnim( WeaponScrewDriverAnim::Attack1Hit, 0, this.WeaponBody( player, weapon, character ) ); break;
				case 1: weapon.SendWeaponAnim( WeaponScrewDriverAnim::Attack2Hit, 0, this.WeaponBody( player, weapon, character ) ); break;
				case 2: weapon.SendWeaponAnim( WeaponScrewDriverAnim::Attack3Hit, 0, this.WeaponBody( player, weapon, character ) ); break;
			}
		}
		else
		{
			ASWeaponConfig::WeaponPrimaryAttack( player, weapon, character );
		}
	}
}

ASWeaponScrewDriverConfig gpWeaponScrewDriverConfig;

final class weapon_bts_screwdriver : BTS_MeleeWeapon // disable-line W120
{
	ASWeaponConfig@ get_config() override
	{
		return @gpWeaponScrewDriverConfig;
	}

	void PrimaryAttack()
	{
		CBasePlayer@ player = this.owner;

		TraceResult tr;
		CBaseEntity@ hit = null;

		bool miss = this.Hit(tr, AttackType::Primary, hit);

		Character@ character = g_Characters.Get( player );
		bool is_trained_personal = ( character.IsSecurity || character.IsOperative );

		this.SetCooldown( is_trained_personal, miss, AttackType::Primary );

		switch( RandomUint(2) )
		{
			case 0: PlayAnim( ( miss ? WeaponScrewDriverAnim::Attack1Miss : WeaponScrewDriverAnim::Attack1Hit ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
			case 1: PlayAnim( ( miss ? WeaponScrewDriverAnim::Attack2Miss : WeaponScrewDriverAnim::Attack2Hit ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
			case 2: PlayAnim( ( miss ? WeaponScrewDriverAnim::Attack3Miss : WeaponScrewDriverAnim::Attack3Hit ), PLAYER_ANIM::PLAYER_ATTACK1 ); break;
		}

		if( miss )
		{
			this.PlaySound( "bts_rc/weapons/sd_miss1.wav" );
		}
		else
		{
			weapons::TraceEffects(tr);

			if( this.IsFlesh(hit) )
			{
				switch( RandomUint(2) )
				{
					case 0: PlaySound( "bts_rc/weapons/sd_hitbod3.wav" ); break;
					case 1: PlaySound( "bts_rc/weapons/sd_hitbod2.wav" ); break;
					case 2: PlaySound( "bts_rc/weapons/sd_hitbod1.wav" ); break;
				}
			}
			else if( this.IsBrush(hit) )
			{
				switch( RandomUint(1) )
				{
					case 0: PlaySound( "bts_rc/weapons/sd_hit2.wav" ); break;
					case 1: PlaySound( "bts_rc/weapons/sd_hit1.wav" ); break;
				}
			}
		}
	}
}
