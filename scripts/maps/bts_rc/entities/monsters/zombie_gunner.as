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
// self.pev.weapons changes between barney and blackops
// 0 = Barney
// 1 = Blackops
// 2 = Random

final class ASZombieGunner : ASZombieConfig
{
	const string& GetName() const override
	{
		return "monster_zombie_gunner";
	}

	const string GetSchema() const override
	{
		return """{
			"type": "object",
			"unevaluatedProperties": false,
			"title": "Zombie gunner",
			"description": "Controls the zombie gunner behaviour.",
			"allOf":
			[
				"ASZombieConfig"
			],
			"properties":
			{
				"npc_dmg_both_slash":
				{
					"type": "integer",
					"minimum": 0,
					"description": "Damage dealt by a two-handed claw slash."
				},
				"gun_random_chance":
				{
					"type": "integer",
					"minimum": 1,
					"maximum": 100,
					"description": "Chance out of 100 to pull out the gun when spotting a player."
				},
				"gun_ammo_max1":
				{
					"type": "integer",
					"minimum": 0,
					"description": "Starting ammunition for the Barney variant."
				},
				"gun_ammo_max2":
				{
					"type": "integer",
					"minimum": 0,
					"description": "Starting ammunition for the Blackops variant."
				},
				"gun_damage1":
				{
					"type": "integer",
					"minimum": 0,
					"description": "Bullet damage for the Barney variant."
				},
				"gun_damage2":
				{
					"type": "integer",
					"minimum": 0,
					"description": "Bullet damage for the Blackops variant."
				},
				"gun_drop_lifetime":
				{
					"type": "number",
					"minimum": 0,
					"description": "Seconds the dropped gun model stays before disappearing."
				}
			}
		}""";
	}

	int npc_dmg_both_slash;
	int gun_random_chance;
	int gun_ammo_max1;
	int gun_ammo_max2;
	int gun_damage1;
	int gun_damage2;
	float gun_drop_lifetime;

	// Model indices cached once at map load.
	int m_iShell;
	int m_iBarneyGunModel;
	int m_iBlackopsGunModel;

	bool Register( meta_api::json::v2::json@ config ) override
	{
		this.npc_dmg_both_slash = config.ValueOrDefault( "npc_dmg_both_slash", this.npc_dmg_both_slash, false, false );
		this.gun_random_chance = config.ValueOrDefault( "gun_random_chance", this.gun_random_chance, false, false );
		this.gun_ammo_max1 = config.ValueOrDefault( "gun_ammo_max1", this.gun_ammo_max1, false, false );
		this.gun_ammo_max2 = config.ValueOrDefault( "gun_ammo_max2", this.gun_ammo_max2, false, false );
		this.gun_damage1 = config.ValueOrDefault( "gun_damage1", this.gun_damage1, false, false );
		this.gun_damage2 = config.ValueOrDefault( "gun_damage2", this.gun_damage2, false, false );
		this.gun_drop_lifetime = config.ValueOrDefault( "gun_drop_lifetime", this.gun_drop_lifetime, false, false );

		if( g_MapConfig.MapLoading )
		{
			g_Game.PrecacheModel( "models/bts_rc/monsters/zombie_barney3.mdl" );
			g_Game.PrecacheModel( "models/bts_rc/monsters/zombie_blackops3.mdl" );
			g_SoundSystem.PrecacheSound( "hlclassic/weapons/pl_gun2.wav" );
			g_SoundSystem.PrecacheSound( "weapons/357_cock1.wav" );

			this.m_iShell = g_Game.PrecacheModel( "models/shell.mdl" );
			this.m_iBarneyGunModel = g_ModelFuncs.ModelIndex( "models/bts_rc/weapons/w_beretta.mdl" );
			this.m_iBlackopsGunModel = g_ModelFuncs.ModelIndex( "models/bts_rc/weapons/w_9mmhandgunsd.mdl" );

			g_CustomEntityFuncs.RegisterCustomEntity( "monster_zombie_gunner", "monster_zombie_gunner" );
		}

		return ASZombieConfig::Register( config );
	}
}

ASZombieGunner gpZombieGunner;

final class monster_zombie_gunner : ASZombieBase
{
	protected int m_iAmmo;

	ASZombieConfig@ get_Config() const override
	{
		return @gpZombieGunner;
	}

	const bool IsBarney()
	{
		return self.pev.weapons == 0;
	}

	void Spawn() override
	{
		if( self.pev.weapons > 1 )
		{
			self.pev.weapons = Math.RandomLong( 0, 1 );
		}

		int iStartAmmo = gpZombieGunner.gun_ammo_max1;

		if( !this.IsBarney() )
		{
			iStartAmmo = gpZombieGunner.gun_ammo_max2;

			self.m_FormattedName = string_t( "Zombie Blackops" );
			g_EntityFuncs.SetModel( self, "models/bts_rc/monsters/zombie_blackops3.mdl" );
		}
		else
		{
			self.m_FormattedName = string_t( "Zombie Barney" );
			g_EntityFuncs.SetModel( self, "models/bts_rc/monsters/zombie_barney3.mdl" );
		}

		this.m_iAmmo = iStartAmmo;

		ASZombieBase::Spawn();
	}

	void AlertSound() override // disable-line W119
	{
		ASZombieBase::AlertSound();

		if( m_bHasRangedWeapon && !m_bRangedWeaponOut && Math.RandomLong( 1, 100 ) <= gpZombieGunner.gun_random_chance && self.m_Activity != ACT_RUN )
		{
			m_bRangedWeaponOut = true;
			self.ChangeSchedule( self.GetScheduleOfType( SCHED_RANGE_ATTACK1 ) );
			this.AttackSound();
		}
	}

	void HandleAnimEvent( MonsterEvent@ pEvent ) override
	{
		switch( pEvent.event )
		{
			case 3:
			{
				CBaseEntity@ pHurt = this.CheckTraceHullAttack( self, 70, gpZombieGunner.npc_dmg_both_slash, DMG_SLASH );

				if( pHurt !is null )
				{
					if( ( pHurt.pev.flags & ( FL_MONSTER | FL_CLIENT ) ) != 0 )
					{
						pHurt.pev.punchangle.x = 5;
						pHurt.pev.velocity = pHurt.pev.velocity + g_Engine.v_forward * -100;
					}
				}

				this.EmitSlashSound( pHurt !is null );

				if( Math.RandomLong( 0, 1 ) == 1 )
				{
					this.AttackSound();
				}
				break;
			}
			case 11:
			{
				if( !m_bHasRangedWeapon )
					break;

				int iPitchShift = Math.RandomLong( 0, 20 );

				// Only shift about half the time
				if( iPitchShift > 10 )
				{
					iPitchShift = 0;
				}
				else
				{
					iPitchShift -= 5;
				}

				if( this.m_iAmmo > 0 )
				{
					Vector vecShootOrigin, vecShootDir;
					self.GetAttachment( 0, vecShootOrigin, void );

					Math.MakeVectors( self.pev.angles );

					vecShootDir = g_Engine.v_forward;

					Vector vecShellVelocity = g_Engine.v_right * Math.RandomFloat( 40, 90 ) + g_Engine.v_up * Math.RandomFloat( 75, 200 ) + g_Engine.v_forward * Math.RandomFloat( -40, 40 );
					g_EntityFuncs.EjectBrass( vecShootOrigin + vecShootDir * 24 + g_Engine.v_right * 8, vecShellVelocity, self.pev.angles.y, gpZombieGunner.m_iShell, TE_BOUNCE_SHELL );
					bullet.FireMonster( self, vecShootOrigin, vecShootDir, VECTOR_CONE_2DEGREES,
						1024.0f, this.IsBarney() ? gpZombieGunner.gun_damage1 : gpZombieGunner.gun_damage2 );

					self.pev.effects |= EF_MUZZLEFLASH;

					this.m_iAmmo--;

					g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_WEAPON, this.IsBarney() ? "bts_rc/weapons/beretta_fire1.wav" : "hlclassic/weapons/pl_gun2.wav", VOL_NORM, ATTN_NORM, 0, 100 + iPitchShift );
					GetSoundEntInstance().InsertSound( bits_SOUND_COMBAT, self.pev.origin, 384, 0.3, self );
				}
				else
				{
					g_SoundSystem.EmitSoundDyn( self.edict(), CHAN_WEAPON, "weapons/357_cock1.wav", 0.8, ATTN_NORM, 0, 100 + iPitchShift );
				}
				break;
			}
			default:
			{
				ASZombieBase::HandleAnimEvent( pEvent );
				break;
			}
		}
	}

	int TakeDamage( entvars_t@ pevInflictor, entvars_t@ pevAttacker, float flDamage, int bitsDamageType ) override
	{
		// Take 30% damage from bullets
		if( bitsDamageType == DMG_BULLET )
		{
			Vector vecDir = self.pev.origin - ( pevInflictor.absmin + pevInflictor.absmax ) * 0.5;
			vecDir = vecDir.Normalize();
			float flForce = self.DamageForce( flDamage );
			self.pev.velocity = self.pev.velocity + vecDir * flForce;
			flDamage *= 0.3;
		}

		return ASZombieBase::TakeDamage( pevInflictor, pevAttacker, flDamage, bitsDamageType );
	}

	void DropRangedWeapon() override
	{
		Vector vecOrigin;
		g_EngineFuncs.GetBonePosition( self.edict(), 17, vecOrigin, void ); // using the hand bone

		NetworkMessage m1( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, vecOrigin );
			m1.WriteByte( TE_BREAKMODEL );
			m1.WriteCoord( vecOrigin.x );      // position
			m1.WriteCoord( vecOrigin.y );
			m1.WriteCoord( vecOrigin.z );
			m1.WriteCoord( 1.0 );              // size
			m1.WriteCoord( 1.0 );
			m1.WriteCoord( 1.0 );
			m1.WriteCoord( 0.0 );              // velocity
			m1.WriteCoord( 0.0 );
			m1.WriteCoord( 0.0 );
			m1.WriteByte( 0 );                 // random velocity in 10's
			m1.WriteShort( this.IsBarney() ? gpZombieGunner.m_iBarneyGunModel : gpZombieGunner.m_iBlackopsGunModel );
			m1.WriteByte( 1 );                 // count
			m1.WriteByte( int( gpZombieGunner.gun_drop_lifetime ) ); // life in 0.1 secs
			m1.WriteByte( 0 );
		m1.End();

		m_bRangedWeaponOut = m_bHasRangedWeapon = false;
	}
}
