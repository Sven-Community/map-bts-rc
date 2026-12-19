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
	Author: Nero
*/

// based on the original Half-Life zombie

final class ASZombieGrenadier : ASZombieConfig
{
	const string& GetName() const override
	{
		return "monster_zombie_grenadier";
	}

	const string GetSchema() const override
	{
		return """{
			"type": "object",
			"unevaluatedProperties": false,
			"title": "Zombie grenadier",
			"description": "Controls the zombie grenadier behaviour.",
			"allOf":
			[
				"ASZombieConfig"
			],
			"properties":
			{
				"grenade_timer":
				{
					"type": "number",
					"minimum": 0,
					"description": "Seconds before a deployed grenade detonates."
				},
				"grenade_damage":
				{
					"type": "number",
					"minimum": 0,
					"description": "Explosion damage when the grenade detonates in the zombie's hand."
				},
				"grenade_trigger":
				{
					"type": "integer",
					"minimum": 1,
					"maximum": 100,
					"description": "Health percentage at or below which the zombie pulls out the grenade."
				},
				"grenade_drop_maxtime":
				{
					"type": "number",
					"minimum": 0,
					"description": "Maximum amount of time before a dropped grenade explodes."
				}
			}
		}""";
	}

	float grenade_timer;
	float grenade_damage;
	int grenade_trigger;
	float grenade_drop_maxtime;

	bool Register( meta_api::json::v2::json@ config ) override
	{
		this.grenade_timer = config.ValueOrDefault( "grenade_timer", this.grenade_timer, false, false );
		this.grenade_damage = config.ValueOrDefault( "grenade_damage", this.grenade_damage, false, false );
		this.grenade_trigger = config.ValueOrDefault( "grenade_trigger", this.grenade_trigger, false, false );
		this.grenade_drop_maxtime = config.ValueOrDefault( "grenade_drop_maxtime", this.grenade_drop_maxtime, false, false );

		if( g_MapConfig.MapLoading )
		{
			g_Game.PrecacheModel( "models/bts_rc/monsters/zombie_soldier3.mdl" );

			g_CustomEntityFuncs.RegisterCustomEntity( "monster_zombie_grenadier", "monster_zombie_grenadier" );
		}

		return ASZombieConfig::Register( config );
	}
}

ASZombieGrenadier gpZombieGrenadier;

final class monster_zombie_grenadier : ASZombieBase
{
	private bool m_bGrenadeHalftime;
	private float m_flGrenadeTimer;

	ASZombieConfig@ get_Config() const override
	{
		return @gpZombieGrenadier;
	}

	void Spawn() override
	{
		self.m_FormattedName = "Zombie Soldier";
		g_EntityFuncs.SetModel( self, "models/bts_rc/monsters/zombie_soldier3.mdl" );
		ASZombieBase::Spawn();
	}

	void RunAI()
	{
		BaseClass.RunAI();

		if( !m_bGrenadeHalftime && m_flGrenadeTimer > 0 && g_Engine.time > ( m_flGrenadeTimer - ( gpZombieGrenadier.grenade_timer * 0.5f ) ) )
		{
			m_bGrenadeHalftime = true;
		}
		else if( m_bRangedWeaponOut && m_flGrenadeTimer > 0 && g_Engine.time > m_flGrenadeTimer )
		{
			this.DropOrExplode( g_vecZero );
		}
	}

	void HandleAnimEvent( MonsterEvent@ pEvent ) override
	{
		if( pEvent.event == 11 )
		{
			Vector vecGutsPos;
			g_EngineFuncs.GetBonePosition( self.edict(), 17, vecGutsPos, void ); // using the hand bone

			Math.MakeVectors( self.pev.angles );
			Vector vecDir = g_Engine.v_forward;
			vecDir = vecDir + Vector( Math.RandomFloat( -0.05, 0.05 ), Math.RandomFloat( -0.05, 0.05 ), Math.RandomFloat( -0.05, 0 ) );

			g_Utility.BloodDrips( vecGutsPos, vecDir, self.BloodColor(), 42 );

			string sound;

			switch( Math.RandomLong( 0, 2 ) )
			{
				case 0:
				{
					sound = "bullchicken/bc_bite1.wav";
					break;
				}
				case 1:
				{
					sound = "bullchicken/bc_bite2.wav";
					break;
				}
				default:
				{
					sound = "bullchicken/bc_bite3.wav";
					break;
				}
			}

			g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_BODY, sound, VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) );
		}
		else
		{
			ASZombieBase::HandleAnimEvent( pEvent );
		}
	}

	// To trace attack.
	int TakeDamage( entvars_t@ pevInflictor, entvars_t@ pevAttacker, float flDamage, int bitsDamageType ) override
	{
		if( m_bRangedWeaponOut && self.m_LastHitGroup == 10 )
		{
			this.DropOrExplode( pevInflictor.origin );
			self.ChangeSchedule( self.GetScheduleOfType( SCHED_ARM_WEAPON ) );

			flDamage *= 0.1;
		}

		return ASZombieBase::TakeDamage( pevInflictor, pevAttacker, flDamage, bitsDamageType );
	}

	void Killed( entvars_t@ pevAttacker, int iGib )
	{
		if( m_bRangedWeaponOut )
		{
			this.DropOrExplode( g_vecZero );
		}

		BaseClass.Killed( pevAttacker, iGib );
	}

	void DropOrExplode( Vector vecAttacker )
	{
		m_bRangedWeaponOut = m_bHasRangedWeapon = false;

		Vector vecOrigin;
		g_EngineFuncs.GetBonePosition( self.edict(), 17, vecOrigin, void ); // using the hand bone

		if( !m_bGrenadeHalftime )
		{
			Vector vecVelocity = vecAttacker != g_vecZero ? ( vecOrigin - vecAttacker ).Normalize() * 240 : g_vecZero;
			g_EntityFuncs.ShootTimed( self.pev, vecOrigin, vecVelocity, Math.clamp( 0.0, gpZombieGrenadier.grenade_drop_maxtime, ( m_flGrenadeTimer - g_Engine.time ) ) );
		}
		else
		{
			g_EntityFuncs.CreateExplosion( vecOrigin, g_vecZero, self.edict(), int( gpZombieGrenadier.grenade_damage ), true );
			self.Killed( self.pev, GIB_ALWAYS );
		}

		m_flGrenadeTimer = 0;
	}

	void DropRangedWeapon() override
	{
		this.DropOrExplode( g_vecZero );
	}

	bool CheckRangeAttack1( float flDot, float flDist ) override // disable-line W119
	{
		if( m_bHasRangedWeapon
		&& !m_bRangedWeaponOut
		&& self.m_Activity != ACT_RUN
		&& self.pev.health <= ( self.pev.max_health * ( float( gpZombieGrenadier.grenade_trigger ) / 100.0f ) ) )
		{
			m_bRangedWeaponOut = true;
			self.ChangeSchedule( self.GetScheduleOfType( SCHED_RANGE_ATTACK1 ) ); // this shouldn't be needed but for some reason it is, blyat
			this.AttackSound();

			m_flGrenadeTimer = g_Engine.time + gpZombieGrenadier.grenade_timer;

			return true;
		}

		return false;
	}
}
