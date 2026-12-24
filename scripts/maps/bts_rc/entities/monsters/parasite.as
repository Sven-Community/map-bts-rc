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

array<string> ASPurpleBloodSprites =
{
	"sprites/bts_rc/zombie_parasite_blood_1.spr",
	"sprites/bts_rc/zombie_parasite_blood_2.spr",
	"sprites/bts_rc/zombie_parasite_blood_3.spr"
};

/*
	Original Author: Nero
	Rewrited by Mikk155 11/12/2026
*/

final class ASParasite : IConfigurable, EntityOverriden
{
	const string GetSchema() const override
	{
		return """{
			"type": "object",
			"unevaluatedProperties": true,
			"title": "Parasited NPC",
			"description": "Controls the parasited npc templates."
		}""";
	}

	const string& GetName() const override
	{
		return "parasite";
	}

	dictionary templates;
	int m_iPoisonSprite;

	bool Register( meta_api::json::v2::json@ config ) override
	{
		if( !g_MapConfig.MapLoading )
		{
			return true;
		}

		this.m_iPoisonSprite = g_Game.PrecacheModel( "sprites/bts_rc/zombie_parasite_explode.spr" );

		CustomKeyValues::Register( "$i_parasite" );
		EntityOverriden::Register( this );

		const array<string>@ keys = config.Keys;
		const uint length = config.Length();

		for( uint ui = 0; ui < length; ui++ )
		{
			string key = keys[ui];
			dictionary@ obj = {};
			meta_api::json::v2::fmt::ToStringDictionary( config[key], obj, false, false );
			obj[ "classname" ] = key;
			@this.templates[ key ] = obj;

			if( !Entity::Precache( obj ) && g_Logger.get() !is null && g_Logger.get().error.active )
				g_Logger.get().error( "Could not precache parasite object at {} with classname {}", { ui, string( obj[ "classname" ] ) } );
		}

		return true;
	}

	bool AddEntity( CBaseEntity@ entity, CBaseMonster@ monster ) override
	{
		if( entity.GetCustomKeyvalues().GetKeyvalue( "$i_parasite" ).GetInteger() != 1 )
		{
			return false;
		}

		const string classname = entity.GetClassname();
		dictionary@ keyvalues;

		if( !this.templates.get( classname, @keyvalues ) || keyvalues is null )
		{
			return false;
		}

		edict_t@ edict = entity.edict();

		const array<string>@ keys = keyvalues.getKeys();
		const uint length = keys.length();

		for( uint ui = 0; ui < length; ui++ )
		{
			string key = keys[ui];
			string value = string( keyvalues[ key ] );
			g_EntityFuncs.DispatchKeyValue( edict, key, value );
		}

		g_EntityFuncs.DispatchSpawn( edict );

		dictionary@ data = entity.GetUserData();
		@data[ "blood_sprites" ] = ASPurpleBloodSprites;

		return EntityOverriden::AddEntity( entity, monster );
	}

	private bool lock_cloud = false;

	uint TakeDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
	{
		// Ignore poison cloud damages.
		if( this.lock_cloud )
		{
			info.flDamage = 0;
		}

		return EntityOverridenAction::None;
	}

	void PlayerPoisoned( CBasePlayer@ player, dictionary@ data, CCharacter@ character )
	{
		float duration;
		if( !data.get( "parasite_duration", duration ) || g_Engine.time > duration )
		{
			data.delete( "parasite_dmg" );
			data.delete( "parasite_time" );
			data.delete( "parasite_duration" );
		}

		if( float( data[ "parasite_time" ] ) > g_Engine.time )
			return;

		data[ "parasite_time" ] = g_Engine.time + 1.0f;

		int parasite_dmg;

		if( !data.get( "parasite_dmg", parasite_dmg ) )
			return;

		if( parasite_dmg <= 0 )
		{
			data.delete( "parasite_dmg" );
			data.delete( "parasite_time" );
			data.delete( "parasite_duration" );
			return;
		}

		if( !data.exists( "antidote" ) && !character.IsHEV )
			return;

		int give = Math.min( parasite_dmg, 5 );

		player.TakeHealth( float( give ), DMG::DMG_MEDKITHEAL );

		data[ "parasite_dmg" ] = parasite_dmg - give;

	}

	uint DealsDamage( uint index, CBaseMonster@ monster, DamageInfo@ info ) override
	{
		CBaseEntity@ victim = info.pVictim;
		CBasePlayer@ player;

		if( victim !is null && victim.IsPlayer() && ( @player = cast<CBasePlayer@>( victim ) ) !is null )
		{
			dictionary@ data = player.GetUserData();

			if( !data.exists( "antidote" ) )
			{
				float damage = Math.max( info.flDamage, victim.pev.health - 1 );
				data[ "parasite_dmg" ] = int( Math.clamp( 0, player.pev.max_health, damage - info.flDamage ) );
				data[ "parasite_duration" ] = g_Engine.time + 30.0f; // After 30 seconds the health is unrecoverable.
				info.flDamage = damage;
				// Ignore armor.
				info.bitsDamageType = DMG::DMG_SNIPER;
			}
			return EntityOverridenAction::None;
		}

		info.bitsDamageType |= DMG::DMG_POISON;

		return EntityOverridenAction::None;
	}

	void PoisonCloud( Vector&in position, Handle&in handle, float expire )
	{
		if( g_Engine.time >= expire )
		{
			return;
		}

		CBaseEntity@ cloudEntity = handle.toEntity;

		if( cloudEntity is null )
		{
			return;
		}

		auto ckv = cloudEntity.GetCustomKeyvalues();

		float frequency = ckv.GetKeyvalue( "$f_cloud_frequency" ).GetFloat();
		float damage = ckv.GetKeyvalue( "$f_cloud_damage" ).GetFloat();
		float radius = ckv.GetKeyvalue( "$i_cloud_radius" ).GetFloat();

		this.lock_cloud = true;
		g_WeaponFuncs.RadiusDamage( position, cloudEntity.pev, cloudEntity.pev, damage, radius, CLASS_MACHINE, DMG_POISON | DMG_NEVERGIB );
		this.lock_cloud = false;

		g_Scheduler.SetTimeout( @this, "PoisonCloud", frequency, position, handle, expire );
	}

	uint Killed( uint index, CBaseMonster@ monster, CBaseEntity@ attacker, bool gibbed ) override
	{
		auto ckv = monster.GetCustomKeyvalues();
		float duration = ckv.GetKeyvalue( "$f_cloud_duration" ).GetFloat();
		int radius = int( ckv.GetKeyvalue( "$i_cloud_radius" ).GetFloat() );
		int particles = int( ckv.GetKeyvalue( "$i_cloud_particles" ).GetFloat() );

		NetworkMessage m( MSG_PVS, NetworkMessages::SVC_TEMPENTITY, monster.pev.origin );
			m.WriteByte( TE_FIREFIELD );
			m.WriteCoord( monster.pev.origin.x );
			m.WriteCoord( monster.pev.origin.y );
			m.WriteCoord( monster.pev.origin.z );
			m.WriteShort( radius );
			m.WriteShort( this.m_iPoisonSprite );
			m.WriteByte( particles );
			m.WriteByte( ( TEFIRE_FLAG_ALLFLOAT | TEFIRE_FLAG_ADDITIVE ) );
			m.WriteByte( int( duration * 10 ) );
		m.End();

		this.PoisonCloud( monster.pev.origin, Handle( monster ), g_Engine.time + duration );

		return EntityOverridenAction::Remove;
	}
}

ASParasite gpParasite;
