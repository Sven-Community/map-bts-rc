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
	float hack_timeout = 1.6f;   // seconds without a hit before the hack is aborted
	float hack_break_range = 128.0f; // walking further than this from the sentry aborts the hack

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

	void WeaponTertiaryAttack( CBasePlayer@ player, CBasePlayerWeapon@ weapon, CCharacter@ character ) override
	{
		weapon.SendWeaponAnim( WeaponScrewDriverAnim::Attack1Miss, 0, this.WeaponBody( player, weapon, character ) );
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
			.SetTouch( @ThrowMeleeTouchCallback( function( CBaseEntity@ other, env_throwable_melee@ throwable )
			{
				TraceResult tr = g_Utility.GetGlobalTrace();
				Math.MakeVectors( throwable.self.pev.angles );

				if( DotProduct( g_Engine.v_forward, -tr.vecPlaneNormal ) > 0.45f )
				{
					throwable.self.pev.velocity = throwable.self.pev.avelocity = g_vecZero;
					throwable.data.Damage *= 2.0f;
				}

				return true;
			} ) )
			.SetCooldown( this.GetCooldown( util::IsTrainedPersonal( player ), AttackType::Tertiary ) )
			.SetModel( this.world_model )
			.SetHitSound( "bts_rc/weapons/sd_hit1.wav" )
			.SetHitFleshSound( "bts_rc/weapons/sd_hitbod1.wav" )
		.Throw();
	}

	// Put the captured model and skin on a hacked sentry
	void ApplyCapturedLook( CBaseEntity@ sentry )
	{
		if( sentry is null || sentry.GetClassname() != "monster_sentry" )
			return;

		if( string( sentry.pev.model ) != "models/bts_rc/monsters/sentry.mdl" )
		{
			// SetModel resets the collision box, so keep the old one
			Vector mins = sentry.pev.mins;
			Vector maxs = sentry.pev.maxs;
			g_EntityFuncs.SetModel( sentry, "models/bts_rc/monsters/sentry.mdl" );
			g_EntityFuncs.SetSize( sentry.pev, mins, maxs );
		}

		sentry.pev.skin = 2; // sentry.mdl skin family: HECU(0) / Black Ops(1) / Captured(2) -- RaptorSKA
	}
}

ASWeaponScrewDriverConfig gpWeaponScrewDriverConfig;

final class weapon_bts_screwdriver : BTS_MeleeWeapon // disable-line W120
{
	ASWeaponConfig@ get_config() override
	{
		return @gpWeaponScrewDriverConfig;
	}

	// ---- Hacking state ----
	private int m_iHackHits = 0;
	private EHandle m_hHackTarget;
	private float m_flHackLastHit = 0.0f;
	private CScheduledFunction@ m_pHackTimer = null;

	void Holster( int skiplocal = 0 ) override
	{
		CancelHack( true );
		BTS_MeleeWeapon::Holster( skiplocal );
	}

	void UpdateOnRemove() override
	{
		CancelHack( true );
		BTS_MeleeWeapon::UpdateOnRemove();
	}

	void PrimaryAttack()
	{
		CBasePlayer@ player = this.owner;

		TraceResult tr;
		CBaseEntity@ hit = null;

		bool miss = this.Hit(tr, AttackType::Primary, hit);

		bool is_trained_personal = util::IsTrainedPersonal( player );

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

	void HackHud( const string&in text, float hold, int r = 255, int g = 255, int b = 255 )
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

	void UpdateHackHud()
	{
		int filled = int( ( m_iHackHits * 16 ) / this.config.secondary_damage );

		string bar = "";

		for( int i = 0; i < 16; i++ )
		{
			bar += ( i < filled ? "|" : "." );
		}

		int percent = int( ( m_iHackHits * 100 ) / this.config.secondary_damage );

		HackHud( "HACKING: [" + bar + "] " + percent + "%", 0.25f, RGBA_SVENCOOP_HUD.r, RGBA_SVENCOOP_HUD.g, RGBA_SVENCOOP_HUD.b );
	}

	void StopHackTimer()
	{
		if( this.m_pHackTimer !is null )
		{
			g_Scheduler.RemoveTimer( this.m_pHackTimer );
			@this.m_pHackTimer = null;
		}
	}

	void ResetHackState()
	{
		StopHackTimer();
		m_iHackHits = 0;
		EHandle none;
		m_hHackTarget = none;
	}

	void SecondaryAttack()
	{
		CBasePlayer@ player = this.owner;

		this.SetCooldown( util::IsTrainedPersonal( player ), AttackType::Secondary );

		// Only the Scientist role knows how to hack sentries (a Scientist wearing a HEV / Hazard suit still counts)
		if( util::GetBaseClass( player ) != Classification::Scientist )
		{
			HackHud( "ONLY SCIENTISTS CAN HACK SENTRIES", 1.5f, 255, 50, 50 );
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

		if( tr.pHit is null || ( @hit = g_EntityFuncs.Instance( tr.pHit ) ) is null || !hit.IsAlive() || hit.IRelationship(player) == R_AL )
			return;

		bool hacked;
		dictionary@ data = hit.GetUserData();

		if( data.get( "sentry_hacked", hacked ) && hacked )
			return;

		string classname = hit.GetClassname();

		if( classname != "monster_sentry" && classname != "monster_turret" && classname != "monster_miniturret" )
			return;

		switch( RandomUint(2) )
		{
			case 0: PlayAnim( WeaponScrewDriverAnim::Attack1Hit, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
			case 1: PlayAnim( WeaponScrewDriverAnim::Attack2Hit, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
			case 2: PlayAnim( WeaponScrewDriverAnim::Attack3Hit, PLAYER_ANIM::PLAYER_ATTACK1 ); break;
		}

		// Switched to another sentry: abort the previous one (it wakes up)
		if( m_hHackTarget.GetEntity() !is hit )
		{
			CancelHack( true );
			m_hHackTarget = EHandle( hit );
		}

		m_iHackHits++;
		m_flHackLastHit = g_Engine.time;

		weapons::TraceEffects( tr );
		this.PlaySound( "buttons/blip1.wav", 1.0f, 100 + m_iHackHits * 5 ); // Hacking the mainframe right now buddy -- Arase

		// Own channel (CHAN_ITEM): sounds of one entity on the same channel cut each other off, so the clang never played over the blip
		this.PlaySound( RandomUint(1) == 0 ? "debris/metal1.wav" : "debris/metal3.wav", 1.0f, PITCH_NORM, ATTN_NORM, CHAN_ITEM ); // plays clang metallic sound when hacking

		if( m_iHackHits >= this.config.secondary_damage )
		{
			CompleteHack();
			return;
		}

		if( this.m_pHackTimer is null )
		{
			@this.m_pHackTimer = g_Scheduler.SetInterval( @this, "HackThink", 0.1f, g_Scheduler.REPEAT_INFINITE_TIMES );
			this.StartSchedule( this.m_pHackTimer );
		}

		UpdateHackHud();
	}

	// Runs while a hack is in progress: keeps the HUD alive and aborts on timeout / distance / invalid target
	void HackThink()
	{
		CBasePlayer@ player = this.owner;
		CBaseEntity@ sentry = m_hHackTarget.GetEntity();

		if( player is null || !player.IsAlive() || sentry is null || !sentry.IsAlive() )
		{
			CancelHack( true );
			return;
		}

		if( g_Engine.time - m_flHackLastHit > gpWeaponScrewDriverConfig.hack_timeout
		|| ( sentry.pev.origin - player.pev.origin ).Length() > gpWeaponScrewDriverConfig.hack_break_range )
		{
			CancelHack( false );
			return;
		}

		UpdateHackHud();
	}

	// Hack aborted: the sentry activates and stays hostile (classification untouched)
	void CancelHack( bool silent = false )
	{
		CBaseEntity@ sentry = m_hHackTarget.GetEntity();
		bool wasHacking = ( m_iHackHits > 0 );

		ResetHackState();

		if( !wasHacking )
			return;

		if( sentry !is null && sentry.IsAlive() )
			sentry.Use( null, null, USE_ON, 0.0f );

		if( !silent )
		{
			HackHud( "HACK CANCELLED - SENTRY ACTIVATED", 1.5f, 255, 50, 50 );
			this.PlaySound( "buttons/button10.wav" );
		}
	}

	// 8/8: the sentry becomes a player ally
	void CompleteHack()
	{
		CBaseEntity@ sentry = m_hHackTarget.GetEntity();

		ResetHackState();

		if( sentry is null || !sentry.IsAlive() )
			return;

		// Flag read by lasers.as to switch the beam to green
		sentry.GetUserData()[ "sentry_hacked" ] = true;

		sentry.SetClassification( CLASS_PLAYER_ALLY );

		// Switch to the "Captured" skin (the model stores its variants as skins, not bodygroups). Sentry only.
		if( sentry.GetClassname() == "monster_sentry" )
		{
			gpWeaponScrewDriverConfig.ApplyCapturedLook( sentry );
		}

		// CHAN_BODY: not the same channel as the hit clang (CHAN_ITEM) or the success beep (CHAN_WEAPON), or they'd cut each other off
		this.PlaySound( "debris/metal6.wav", 1.0f, PITCH_NORM, ATTN_NORM, CHAN_BODY ); // get hacked ya ASSHOLE -- Arase

		// Forget whoever it was targeting (it might have been the player)
		CBaseMonster@ monster = cast<CBaseMonster@>( sentry );

		if( monster !is null )
		{
			EHandle none;
			monster.m_hEnemy = none;
		}

		// Make sure an ally sentry is actually up and running
		sentry.Use( null, null, USE_ON, 0.0f );

		HackHud( "SENTRY HACKED", 2.0f, 0, 255, 0 );
		this.PlaySound( "buttons/button3.wav" );
	}
}
