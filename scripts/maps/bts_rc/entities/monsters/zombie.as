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

bool ASZombieConfigSchema = g_MapConfig.RegisterSchemaDefinition( "ASZombieConfig", // disable-line W117
"""{
	"health":
	{
		"type": "integer",
		"minimum": 1,
		"description": "Monster health."
	},
	"flinch_delay":
	{
		"type": "number",
		"minimum": 0,
		"description": "Minimum seconds between two flinches."
	},
	"damage_slash":
	{
		"type": "integer",
		"minimum": 0,
		"description": "Damage dealt by a single claw slash."
	},
	"npc_trigger":
	{
		"type": "integer",
		"minimum": 1,
		"maximum": 100,
		"description": "Health percentage at or below which the zombie uses its ranged attack."
	}
}""" );

// Config class for zombie. Author: Nero
abstract class ASZombieConfig : IConfigurable
{
	const string& GetName() const override
	{
		if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().critical.active )
		{
			g_MapConfig.m_Logger.get().critical( "Unnamed ASZombieConfig instance! Make sure to override the GetName method." );
		}

		array<int> arr( 0 ); arr[1]; // Stop the module somehow since no "throw" exists x[
		return String::EMPTY_STRING;
	}

	const string GetSchema() const override
	{
		return """{
			"type": "object",
			"unevaluatedProperties": false,
			"title": "Zombie config",
			"description": "zombie-related gameplay modifiers.",
			"allOf":
			[
				"ASZombieConfig"
			],
			"properties":
			{
			}
		}""";
	}

	int health = 120;
	float flinch_delay = 2.0f;
	int damage_slash = 25;
	int npc_trigger = 80;

	bool Register( meta_api::json::v2::json@ config ) override
	{
		this.health = config.ValueOrDefault( "health", this.health, false, false );
		this.flinch_delay = config.ValueOrDefault( "flinch_delay", this.flinch_delay, false, false );
		this.damage_slash = config.ValueOrDefault( "damage_slash", this.damage_slash, false, false );
		this.npc_trigger = config.ValueOrDefault( "npc_trigger", this.npc_trigger, false, false );

		return true;
	}
}

// Base class for CZombie. Author: Nero
abstract class ASZombieBase : ScriptBaseMonsterEntity
{
	protected bool m_bHasRangedWeapon = true;
	protected bool m_bRangedWeaponOut = false;
	protected float m_flNextFlinch;

	ASZombieConfig@ get_Config() const
	{
		if( g_MapConfig.m_Logger.get() !is null && g_MapConfig.m_Logger.get().critical.active )
			g_MapConfig.m_Logger.get().critical( "{} does not override ASZombieConfig@ ASZombieBase::get_Config()", { self.GetClassname() } );
		return null;
	}

	void Spawn()
	{
		g_EntityFuncs.SetSize( self.pev, VEC_HUMAN_HULL_MIN, VEC_HUMAN_HULL_MAX );

		self.pev.solid = SOLID_SLIDEBOX;
		self.pev.movetype = MOVETYPE_STEP;
		self.m_bloodColor = BLOOD_COLOR_RED;

		self.pev.health = this.Config.health;

		self.pev.view_ofs = VEC_VIEW;
		self.m_flFieldOfView = 0.5;
		self.m_MonsterState = MONSTERSTATE_NONE;
		self.m_afCapability = bits_CAP_DOORS_GROUP;

		self.MonsterInit();
	}

	void PainSound()
	{
		int pitch = 95 + Math.RandomLong( 0, 9 );

		if( RandomUint( 5, self ) <= 2 )
		{
			string sound;

			if( RandomUint( 1, self ) == 0 )
			{
				sound = "zombie/zo_pain1.wav";
			}
			else
			{
				sound = "zombie/zo_pain2.wav";
			}

			g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_NORM, 0, pitch );
		}
	}

	void AlertSound() // disable-line W119
	{
		int pitch = 95 + Math.RandomLong( 0, 9 );

		string sound;

		switch( RandomUint( 2, self ) )
		{
			case 0:
			{
				sound = "zombie/zo_alert10.wav";
				break;
			}
			case 1:
			{
				sound = "zombie/zo_alert20.wav";
				break;
			}
			case 2:
			{
				sound = "zombie/zo_alert30.wav";
				break;
			}
		}

		g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_NORM, 0, pitch );
	}

	void IdleSound()
	{
		string sound;

		switch( RandomUint( 3, self ) )
		{
			case 0:
			{
				sound = "zombie/zo_idle1.wav";
				break;
			}
			case 1:
			{
				sound = "zombie/zo_idle2.wav";
				break;
			}
			case 2:
			{
				sound = "zombie/zo_idle3.wav";
				break;
			}
			case 3:
			{
				sound = "zombie/zo_idle4.wav";
				break;
			}
		}

		g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) );
	}

	void AttackSound()
	{
		string sound;

		if( RandomUint( 1, self ) == 0 )
		{
			sound = "zombie/zo_attack1.wav";
		}
		else
		{
			sound = "zombie/zo_attack2.wav";
		}

		g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) );
	}

	void EmitSlashSound( bool bHit )
	{
		string sound;

		if( bHit )
		{
			switch( RandomUint( 2, self ) )
			{
				case 0:
				{
					sound = "zombie/claw_strike1.wav";
					break;
				}
				case 1:
				{
					sound = "zombie/claw_strike2.wav";
					break;
				}
				case 2:
				{
					sound = "zombie/claw_strike3.wav";
					break;
				}
			}
		}
		else
		{
			if( RandomUint( 1, self ) == 0 )
			{
				sound = "zombie/claw_miss1.wav";
			}
			else
			{
				sound = "zombie/claw_miss2.wav";
			}
		}

		g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_WEAPON, sound, VOL_NORM, ATTN_NORM, 0, 100 + Math.RandomLong( -5, 5 ) );
	}

	void SetYawSpeed() // disable-line W119
	{
		self.pev.yaw_speed = 120;
	}

	int Classify()
	{
		if( self.IsPlayerAlly() )
		{
			return CLASS_PLAYER_ALLY;
		}

		return CLASS_ALIEN_MONSTER;
	}

	int IgnoreConditions()
	{
		int iIgnore = 0;

		if( !self.FShouldEat() )
		{
			// not hungry? Ignore food smell.
			iIgnore |= bits_COND_SMELL_FOOD;
		}

		if( self.m_MonsterState == MONSTERSTATE_SCRIPT && self.m_hCine.GetEntity() !is null )
		{
			CCineMonster@ pCine = cast<CCineMonster@>( self.m_hCine.GetEntity() );

			if( pCine !is null )
			{
				iIgnore |= pCine.IgnoreConditions();
			}
		}

		if( self.m_Activity == ACT_MELEE_ATTACK1 || self.m_Activity == ACT_MELEE_ATTACK2 )
		{
			if( m_flNextFlinch >= g_Engine.time )
			{
				iIgnore |= ( bits_COND_LIGHT_DAMAGE | bits_COND_HEAVY_DAMAGE );
			}
		}

		if( self.m_Activity == ACT_SMALL_FLINCH || self.m_Activity == ACT_BIG_FLINCH )
		{
			if( m_flNextFlinch < g_Engine.time )
			{
				m_flNextFlinch = g_Engine.time + this.Config.flinch_delay;
			}
		}

		// don't run away at low health
		if( self.m_Activity == ACT_RANGE_ATTACK1 || self.m_Activity == ACT_RUN )
		{
			iIgnore |= bits_COND_SEE_FEAR | bits_COND_LIGHT_DAMAGE | bits_COND_HEAVY_DAMAGE;
		}

		return iIgnore;
	}

	void HandleAnimEvent( MonsterEvent@ pEvent )
	{
		switch( pEvent.event )
		{
			case 1:
			{
				this.MeleeAttack( -1.0f );
				break;
			}
			case 2:
			{
				this.MeleeAttack( 1.0f );
				break;
			}
			default:
			{
				BaseClass.HandleAnimEvent( pEvent );
				break;
			}
		}
	}

	CBaseEntity@ CheckTraceHullAttack( CBaseMonster@ pThis, float flDist, int iDamage, int iDmgType )
	{
		TraceResult tr;

		Math.MakeAimVectors( pThis.pev.angles );

		Vector vecStart = self.pev.origin;
		vecStart.z += self.pev.size.z * 0.5;
		Vector vecEnd = vecStart + ( g_Engine.v_forward * flDist );

		g_Utility.TraceHull( vecStart, vecEnd, dont_ignore_monsters, head_hull, pThis.edict(), tr );

		if( tr.pHit !is null )
		{
			CBaseEntity@ pEntity = g_EntityFuncs.Instance( tr.pHit );

			if( iDamage > 0 )
			{
				pEntity.TakeDamage( pThis.pev, pThis.pev, iDamage, iDmgType );
			}

			return pEntity;
		}

		return null;
	}

	void MeleeAttack( float direction )
	{
		CBaseEntity@ pHurt = this.CheckTraceHullAttack( self, 70, this.Config.damage_slash, DMG_SLASH );

		if( pHurt !is null )
		{
			if( ( pHurt.pev.flags & ( FL_MONSTER | FL_CLIENT ) ) != 0 )
			{
				pHurt.pev.punchangle.z = 18 * direction;
				pHurt.pev.punchangle.x = 5;
				pHurt.pev.velocity = pHurt.pev.velocity + g_Engine.v_right * ( 100 * direction );
			}
		}

		this.EmitSlashSound( pHurt !is null );

		if( Math.RandomLong( 0, 1 ) == 1 )
		{
			this.AttackSound();
		}
	}

	int TakeDamage( entvars_t@ pevInflictor, entvars_t@ pevAttacker, float flDamage, int bitsDamageType )
	{
		// take no damage when pulling out the ranged weapon
		if( self.m_Activity == ACT_RANGE_ATTACK1 )
		{
			return 0;
		}

		// pevAttacker.frags += self.GetPointsForDamage( flDamage ); //broken :aRage:
		pevAttacker.frags += ( flDamage / 40 );

		if( self.IsAlive() )
		{
			this.PainSound();
		}

		return BaseClass.TakeDamage( pevInflictor, pevAttacker, flDamage, bitsDamageType );
	}

	void StartTask( Task@ pTask )
	{
		if( pTask.iTask == TASK_RUN_PATH )
		{
			self.m_movementActivity = this.m_bRangedWeaponOut ? ACT_RUN : ACT_WALK;
			self.TaskComplete();
		}
		else
		{
			BaseClass.StartTask( pTask );
		}
	}

	// when in melee range; drop the ranged weapon and resume regular zombie behaviour
	bool CheckMeleeAttack1( float flDot, float flDist )
	{
		bool bCheckMeleeAttack1 = BaseClass.CheckMeleeAttack1( flDot, flDist );

		if( this.m_bRangedWeaponOut && self.m_Activity == ACT_RUN && bCheckMeleeAttack1 )
		{
			this.DropRangedWeapon();
		}

		return !this.m_bRangedWeaponOut && self.m_Activity != ACT_RANGE_ATTACK1 && bCheckMeleeAttack1;
	}

	void DropRangedWeapon() { }

	bool CheckRangeAttack1( float flDot, float flDist ) // disable-line W119
	{
		if( this.m_bHasRangedWeapon
		&& !this.m_bRangedWeaponOut
		&& self.m_Activity != ACT_RUN
		&& self.pev.health <= ( self.pev.max_health * ( float( this.Config.npc_trigger ) / 100.0f ) ) )
		{
			this.m_bRangedWeaponOut = true;
			self.ChangeSchedule( self.GetScheduleOfType( SCHED_RANGE_ATTACK1 ) ); // this shouldn't be needed but for some reason it is, blyat
			this.AttackSound();

			return true;
		}

		return false;
	}
}
