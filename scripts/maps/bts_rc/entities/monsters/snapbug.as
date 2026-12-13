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
    Refactored, Optimized and exported config by Mikk155 13/12/2026
*/

final class ASSnapbug : IConfigurable
{
    const string& GetName() const override
    {
        return "monster_snapbug";
    }

    const string GetSchema() const override
    {
        return """{
            "type": "object",
            "unevaluatedProperties": false,
            "title": "Monster snapbug",
            "description": "Controls snapbug settings.",
            "allOf":
            [
                "IConfigurable"
            ],
            "properties":
            {
                "health":
                {
                    "type": "number",
                    "minimum": 1,
                    "description": "Monster health."
                },
                "damage_bite":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Damage dealt by the initial leap bite."
                },
                "damage_poison":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Damage dealt every interval while attached to a player."
                },
                "damage_time_normal":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Seconds between damage ticks during the first 100 seconds."
                },
                "damage_time_fast":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Seconds between damage ticks after 100 seconds attached."
                },
                "damage_time_faster":
                {
                    "type": "number",
                    "minimum": 0,
                    "description": "Seconds between damage ticks after 240 seconds attached."
                },
                "arrs_larger_body":
                {
                    "type": "array",
                    "items":
                    {
                        "type": "string"
                    },
                    "description": "Player models that use the larger attached snapbug body."
                },
                "arrs_immune":
                {
                    "type": "array",
                    "items":
                    {
                        "type": "string"
                    },
                    "description": "Player models that snapbugs cannot attach to."
                },
                "hud_snapbug_x":
                {
                    "type": "number",
                    "description": "Horizontal position of the attached snapbug sprite."
                },
                "hud_snapbug_y":
                {
                    "type": "number",
                    "description": "Vertical position of the attached snapbug sprite."
                }
            }
        }""";
    }

    float health;
    float damage_bite;
    float damage_poison;
    float damage_time_normal;
    float damage_time_fast;
    float damage_time_faster;
    float hud_snapbug_x;
    float hud_snapbug_y;

    array<string> arrs_larger_body =
    {
        "bts_gus",
        "bts_op_gus"
    };

    array<string> arrs_immune =
    {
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

    array<ScriptSchedule@> m_Schedules =
    {
        ScriptSchedule( ( bits_COND_ENEMY_OCCLUDED | bits_COND_NO_AMMO_LOADED ), 0, "SBRangeAttack1" ),
        ScriptSchedule( ( bits_COND_ENEMY_OCCLUDED | bits_COND_NO_AMMO_LOADED ), 0, "SBRAFast" )
    };

    bool Register( meta_api::json::v2::json@ config ) override
    {
        this.health = float( config[ "health" ] );
        this.damage_bite = float( config[ "damage_bite" ] );
        this.damage_poison = float( config[ "damage_poison" ] );
        this.damage_time_normal = float( config[ "damage_time_normal" ] );
        this.damage_time_fast = float( config[ "damage_time_fast" ] );
        this.damage_time_faster = float( config[ "damage_time_faster" ] );
        this.hud_snapbug_x = float( config[ "hud_snapbug_x" ] );
        this.hud_snapbug_y = float( config[ "hud_snapbug_y" ] );

        meta_api::json::v2::json@ jLargerBody = config[ "arrs_larger_body" ];

        if( jLargerBody !is null )
        {
            this.arrs_larger_body.resize( 0 );
            uint length = jLargerBody.Length();

            for( uint ui = 0; ui < length; ui++ )
            {
                this.arrs_larger_body.insertLast( string( jLargerBody[ ui ] ) );
            }
        }

        meta_api::json::v2::json@ jImmune = config[ "arrs_immune" ];

        if( jImmune !is null )
        {
            this.arrs_immune.resize( 0 );
            uint length = jImmune.Length();

            for( uint ui = 0; ui < length; ui++ )
            {
                this.arrs_immune.insertLast( string( jImmune[ ui ] ) );
            }
        }

        if( g_MapConfig.MapLoading )
        {
            ScriptSchedule@ RangeAttack1 = this.m_Schedules[ 0 ];
            RangeAttack1.AddTask( ScriptTask( TASK_STOP_MOVING ) );
            RangeAttack1.AddTask( ScriptTask( TASK_FACE_IDEAL ) );
            RangeAttack1.AddTask( ScriptTask( TASK_RANGE_ATTACK1 ) );
            RangeAttack1.AddTask( ScriptTask( TASK_SET_ACTIVITY, float( ACT_IDLE ) ) );
            RangeAttack1.AddTask( ScriptTask( TASK_FACE_IDEAL ) );
            RangeAttack1.AddTask( ScriptTask( TASK_WAIT_RANDOM, 0.5 ) );

            ScriptSchedule@ RangeAttack1Fast = this.m_Schedules[ 1 ];
            RangeAttack1Fast.AddTask( ScriptTask( TASK_STOP_MOVING ) );
            RangeAttack1Fast.AddTask( ScriptTask( TASK_FACE_IDEAL ) );
            RangeAttack1Fast.AddTask( ScriptTask( TASK_RANGE_ATTACK1 ) );
            RangeAttack1Fast.AddTask( ScriptTask( TASK_SET_ACTIVITY, float( ACT_IDLE ) ) );

            g_Game.PrecacheModel( "models/bts_rc/monsters/snapbug.mdl" );
            g_Game.PrecacheModel( "models/bts_rc/monsters/snapbugattach.mdl" );
            g_Game.PrecacheModel( "sprites/bts_rc/bts_rc_snapbug.spr" );

            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_idle1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_idle2.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_alert3.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_pain1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_pain2.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_attack1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_attack2.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_die1.wav" );
            g_SoundSystem.PrecacheSound( "bts_rc/snapbug/sb_die2.wav" );

            g_CustomEntityFuncs.RegisterCustomEntity( "monster_snapbug", "monster_snapbug" );
            g_CustomEntityFuncs.RegisterCustomEntity( "snapbug_attached", "snapbug" );
        }

        return true;
    }

    void RemoveSnapbug( CBasePlayer@ player, float damage = 0 )
    {
        dictionary@ data = player.GetUserData();

        Entity@ handle;

        if( !data.get( "snapbugged", @handle ) )
            return;

        if( handle.Valid )
        {
            g_SoundSystem.EmitSound( handle.toEdict, CHAN_VOICE, ( RandomUint(1, player) == 1 ? "bts_rc/snapbug/sb_die1.wav" : "bts_rc/snapbug/sb_die2.wav" ), VOL_NORM, ATTN_IDLE );
            g_WeaponFuncs.SpawnBlood( handle.toEntvars.origin, BLOOD_COLOR_GREEN, damage );
            handle.Remove();
        }

        g_PlayerFuncs.HudToggleElement( player, 1, false );

        data.delete( "snapbugged" );
    }
}

ASSnapbug gpSnapbug;

// From Half-Life headcrab.cpp
class monster_snapbug : ScriptBaseMonsterEntity
{
    void Spawn()
    {
        g_EntityFuncs.SetModel( self, "models/bts_rc/monsters/snapbug.mdl" );
        g_EntityFuncs.SetSize( self.pev, Vector( -12, -12, 0 ), Vector( 12, 12, 24 ) );

        pev.solid = SOLID_SLIDEBOX;
        pev.movetype = MOVETYPE_STEP;
        self.m_bloodColor = BLOOD_COLOR_GREEN;
        pev.effects = 0;
        pev.health = gpSnapbug.health;
        pev.view_ofs = Vector( 0, 0, 20 );
        pev.yaw_speed = 5;
        self.m_flFieldOfView = 0.5;
        self.m_MonsterState = MONSTERSTATE_NONE;
        self.m_FormattedName = "Snapbug";

        @this.m_Schedules = @gpSnapbug.m_Schedules;

        self.MonsterInit();
    }

    void SetYawSpeed() // disable-line W119
    {
        pev.yaw_speed = 240;
    }

    void RunTask( Task@ pTask )
    {
        if( ( pTask.iTask == TASK_RANGE_ATTACK1 || pTask.iTask == TASK_RANGE_ATTACK2 ) && self.m_fSequenceFinished )
        {
            self.TaskComplete();
            SetTouch( null );
            self.m_IdealActivity = ACT_IDLE;
            return;
        }

        BaseClass.RunTask( pTask );
    }

    void StartTask( Task@ pTask )
    {
        self.m_iTaskStatus = 1; // TASKSTATUS_RUNNING

        switch( pTask.iTask )
        {
            case TASK_RANGE_ATTACK1:
            {
                g_SoundSystem.EmitSound( self.edict(), CHAN_WEAPON, "bts_rc/snapbug/sb_attack1.wav", VOL_NORM, ATTN_IDLE );
                self.m_IdealActivity = ACT_RANGE_ATTACK1;
                SetTouch( TouchFunction( this.LeapTouch ) );
                break;
            }

            default:
                BaseClass.StartTask( pTask );
                break;
        }
    }

    int Classify()
    {
        if( self.IsPlayerAlly() )
        {
            return CLASS_PLAYER_ALLY;
        }

        return CLASS_ALIEN_PREY;
    }

    void PainSound()
    {
        string sound;

        if( Math.RandomLong( 0, 2 ) == 1 )
        {
            sound = "bts_rc/snapbug/sb_pain2.wav";
        }
        else
        {
            sound = "bts_rc/snapbug/sb_pain1.wav";
        }

        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_IDLE );
    }

    void DeathSound() // disable-line W119
    {
        string sound;

        if( Math.RandomLong( 0, 1 ) == 0 )
        {
            sound = "bts_rc/snapbug/sb_die1.wav";
        }
        else
        {
            sound = "bts_rc/snapbug/sb_die2.wav";
        }

        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_IDLE );
    }

    void IdleSound()
    {
        string sound;

        if( Math.RandomLong( 0, 2 ) == 1 )
        {
            sound = "bts_rc/snapbug/sb_idle2.wav";
        }
        else
        {
            sound = "bts_rc/snapbug/sb_idle1.wav";
        }

        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_IDLE );
    }

    void AlertSound() // disable-line W119
    {
        g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, "bts_rc/snapbug/sb_alert3.wav", VOL_NORM, ATTN_IDLE );
    }

    void HandleAnimEvent( MonsterEvent@ pEvent )
    {
        if( pEvent.event == 2 )
        {
            pev.flags &= ~FL_ONGROUND;

            g_EntityFuncs.SetOrigin( self, pev.origin + Vector( 0, 0, 1 ) ); // take him off ground so engine doesn't instantly reset onground
            Math.MakeVectors( pev.angles );

            Vector vecJumpDir;
            CBaseEntity@ enemy = self.m_hEnemy.GetEntity();

            if( enemy !is null )
            {
                float gravity = g_EngineFuncs.CVarGetFloat( "sv_gravity" );

                if( gravity <= 1 )
                {
                    gravity = 1;
                }

                // How fast does the snapbug need to travel to reach that height given gravity?
                float height = enemy.pev.origin.z + enemy.pev.view_ofs.z - pev.origin.z;

                if( height < 16 )
                {
                    height = 16;
                }

                float speed = sqrt( 2 * gravity * height );
                float time = speed / gravity;

                // Scale the sideways velocity to get there at the right time
                vecJumpDir = ( enemy.pev.origin + enemy.pev.view_ofs - pev.origin ) * ( 1.0 / time );

                // Speed to offset gravity at the desired height
                vecJumpDir.z = speed;

                // Don't jump too far/fast
                float distance = vecJumpDir.Length();

                if( distance > 650 )
                {
                    vecJumpDir = vecJumpDir * ( 650.0 / distance );
                }
            }
            else
            {
                // jump hop, don't care where
                vecJumpDir = Vector( g_Engine.v_forward.x, g_Engine.v_forward.y, g_Engine.v_up.z ) * 350;
            }

            int iSound = Math.RandomLong( 0, 2 );

            if( iSound == 1 )
            {
                g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, "bts_rc/snapbug/sb_attack2.wav", VOL_NORM, ATTN_IDLE );
            }
            else if( iSound == 2 )
            {
                g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, "bts_rc/snapbug/sb_attack1.wav", VOL_NORM, ATTN_IDLE );
            }

            pev.velocity = vecJumpDir;
            self.m_flNextAttack = g_Engine.time + 6.0;
        }
        else
        {
            BaseClass.HandleAnimEvent( pEvent );
        }
    }

    bool CheckRangeAttack1( float flDot, float flDist ) // disable-line W119
    {
        return pev.FlagBitSet( FL_ONGROUND ) && flDist <= 256.0 && flDot >= 0.65;
    }

    Schedule@ GetScheduleOfType( int iType )
    {
        if( iType == SCHED_RANGE_ATTACK1 )
        {
            return gpSnapbug.m_Schedules[ 1 ];
        }

        return BaseClass.GetScheduleOfType( iType );
    }

    void LeapTouch( CBaseEntity@ other )
    {
        if( other is null
        // Don't hit if back on ground
        || ( self.pev.flags & EdictFlags::FL_ONGROUND ) == 0
        || other.pev.takedamage == DAMAGE::DAMAGE_NO
        || !other.IsMonster()
        || self.IRelationship( other ) == R_AL )
            return;

        g_SoundSystem.EmitSound( self.edict(), CHAN_WEAPON, "headcrab/hc_headbite.wav", VOL_NORM, ATTN_IDLE );

        other.TakeDamage( self.pev, self.pev, gpSnapbug.damage_bite, DMG_SLASH );

        CBasePlayer@ player;

        if( !other.IsPlayer() || ( @player = cast<CBasePlayer@>( other ) ) is null )
            return;

        dictionary@ data = player.GetUserData();

        Entity@ handle;

        if( data.get( "snapbugged", @handle ) && handle.Valid && handle.toEntity !is null )
            return;

        KeyValueBuffer@ kvb = g_EngineFuncs.GetInfoKeyBuffer( player.edict() );
        string model = kvb.GetValue( "model" );

        if( gpSnapbug.arrs_immune.find( model ) >= 0 )
            return;

        CBaseEntity@ snapbug = g_EntityFuncs.Create( "snapbug", player.pev.origin, g_vecZero, false, player.edict() );

        if( snapbug is null )
            return;

        @snapbug.pev.aiment = player.edict();
        snapbug.pev.movetype = MOVETYPE_FOLLOW;

        HUDSpriteParams hudParamsSnapbug;
        hudParamsSnapbug.fadeinTime = 0.0;
        hudParamsSnapbug.fadeoutTime = 0.0;
        hudParamsSnapbug.holdTime = 99999;
        hudParamsSnapbug.effect = 0;
        hudParamsSnapbug.channel = 1;
        hudParamsSnapbug.spritename = "bts_rc/bts_rc_snapbug.spr";
        hudParamsSnapbug.x = gpSnapbug.hud_snapbug_x;
        hudParamsSnapbug.y = gpSnapbug.hud_snapbug_y;
        hudParamsSnapbug.color1 = RGBA_WHITE;

        hudParamsSnapbug.frame = 0;
        g_PlayerFuncs.HudCustomSprite( player, hudParamsSnapbug );

        @data[ "snapbugged" ] = Entity( snapbug );

        self.pev.flags |= FL_KILLME;

        SetTouch( null );
    }
}

class snapbug_attached : ScriptBaseEntity
{
    private float m_flDealDamage;
    private float m_flAttachTime;

    void Spawn()
    {
        g_EntityFuncs.SetModel( self, "models/bts_rc/monsters/snapbugattach.mdl" );
        g_EntityFuncs.SetSize( self.pev, g_vecZero, g_vecZero );

        pev.scale = 0.3;
        m_flAttachTime = g_Engine.time;
        m_flDealDamage = g_Engine.time + gpSnapbug.damage_time_normal;

        SetThink( ThinkFunction( this.AttachedThink ) );
        pev.nextthink = g_Engine.time;
    }

    void AttachedThink()
    {
        CBasePlayer@ owner = cast<CBasePlayer@>( g_EntityFuncs.Instance( pev.owner ) );

        if( owner is null || !owner.IsConnected() )
        {
            string sound;

            if( Math.RandomLong( 0, 1 ) == 0 )
            {
                sound = "bts_rc/snapbug/sb_die1.wav";
            }
            else
            {
                sound = "bts_rc/snapbug/sb_die2.wav";
            }

            g_SoundSystem.EmitSound( self.edict(), CHAN_VOICE, sound, VOL_NORM, ATTN_IDLE );
            g_EntityFuncs.Remove( self );
            return;
        }

        if( !owner.IsAlive() )
        {
            gpSnapbug.RemoveSnapbug( owner );
            return;
        }

        if( m_flDealDamage > 0 && m_flDealDamage < g_Engine.time )
        {
            g_SoundSystem.EmitSoundDyn( owner.edict(), CHAN_WEAPON, "headcrab/hc_headbite.wav", VOL_NORM, ATTN_IDLE, 0, PITCH_HIGH );

            string idleSound;

            if( Math.RandomLong( 0, 2 ) == 1 )
            {
                idleSound = "bts_rc/snapbug/sb_idle2.wav";
            }
            else
            {
                idleSound = "bts_rc/snapbug/sb_idle1.wav";
            }

            g_SoundSystem.EmitSound( owner.edict(), CHAN_VOICE, idleSound, VOL_NORM, ATTN_IDLE );

            owner.pev.punchangle.x = -2;

            // This is all so the damage indicator shows damage from behind and the player doesn't get poisoned (damage over time) but still flashes the poisoned icon
            TraceResult tr;
            Math.MakeVectors( owner.pev.angles );

            Vector vecTraceEnd = owner.Center() + Vector( 0, 0, 16 );
            Vector vecBehindPlayer = vecTraceEnd + g_Engine.v_forward * -128.0;
            g_Utility.TraceLine( vecBehindPlayer, vecBehindPlayer + g_Engine.v_forward * 120.0, dont_ignore_monsters, self.edict(), tr );

            g_WeaponFuncs.SpawnBlood( vecTraceEnd + g_Engine.v_forward * -8.0, BLOOD_COLOR_RED, gpSnapbug.damage_poison );
            owner.TraceBleed( gpSnapbug.damage_poison, ( tr.vecEndPos - vecBehindPlayer ).Normalize(), tr, DMG_POISON );

            NetworkMessage m1( MSG_ONE, NetworkMessages::Damage, owner.edict() );
            m1.WriteByte( int( gpSnapbug.damage_poison ) ); // pev->dmg_save
            m1.WriteByte( int( gpSnapbug.damage_poison ) ); // pev->dmg_take
            m1.WriteLong( DMG_POISON );   // visibleDamageBits
            m1.WriteCoord( vecBehindPlayer.x );
            m1.WriteCoord( vecBehindPlayer.y );
            m1.WriteCoord( vecBehindPlayer.z );
            m1.End();

            // this deals the actual damage
            owner.pev.health -= gpSnapbug.damage_poison;

            if( owner.pev.health <= 0 )
            {
                owner.Killed( self.pev, GIB_NEVER );
            }

            float flElapsed = g_Engine.time - m_flAttachTime;
            float flInterval;

            if( flElapsed >= 240.0 )
            {
                flInterval = gpSnapbug.damage_time_faster;
            }
            else if( flElapsed >= 100.0 )
            {
                flInterval = gpSnapbug.damage_time_fast;
            }
            else
            {
                flInterval = gpSnapbug.damage_time_normal;
            }

            m_flDealDamage = g_Engine.time + flInterval;
        }

        pev.nextthink = g_Engine.time + 0.1;
    }
}

namespace monster_snapbug
{
    void Antidote( CBaseEntity@ activator, CBaseEntity@ caller, USE_TYPE useType, float value ) // disable-line W118
    {
        CBasePlayer@ player;
        CItemInventory@ itemInventory;

        if( activator !is null && caller !is null && ( @player = cast<CBasePlayer@>( activator )) !is null && ( @itemInventory = cast<CItemInventory@>( caller ) ) !is null )
        {
            gpSnapbug.RemoveSnapbug( player );
            itemInventory.Destroy();
        }
    }
}
